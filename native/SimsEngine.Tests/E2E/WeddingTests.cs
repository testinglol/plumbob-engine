using System.Text.Json;
using SimsEngine.Formats;
using SimsEngine.Simulation;
using SimsSDL.Core;
using Xunit;

namespace SimsEngine.Tests.E2E;

public sealed partial class GenerationsE2ETests
{
    private const string Engage = "Proposition.../Get Engaged";
    private const string Ceremony = "Wedding.../Host Ceremony";
    private const string CancelEngagement = "Wedding.../Call Off Engagement";

    private sealed class Couple
    {
        public readonly ServerSession Server;
        public readonly SimulationWorld World;
        public readonly XPerson Actor;
        public readonly XPerson Partner;
        public readonly List<string> Dialogs = [];
        public readonly HashSet<string> Clips = [];
        public readonly HashSet<short> Witnesses = [];
        public readonly HashSet<string> Reactions = [];
        public readonly List<(short Sim, string Cue)> Sounds = [];
        public readonly HashSet<OverheadFeedbackEvent> Expenses = [];
        public bool Ring;
        public bool Formal;

        public Couple(ServerSession server, bool sameHome = false, bool sameGender = false, int actorGender = 0,
            short visitorFamily = 1)
        {
            Server = server;
            World = server.World!;
            var play = World.PlaySoundEvent;
            World.PlaySoundEvent = (cue, sim, a, b) =>
            {
                Sounds.Add((sim, cue));
                return play?.Invoke(cue, sim, a, b) ?? true;
            };
            var families = World.NeighborhoodFamilies!;
            var residents = World.WalkOrder.OfType<XPerson>().Where(p =>
                p[PersonData.FamilyNumber] == families.ActiveFamilyNumber && !PersonAgeCategory.IsChild(p)).ToArray();
            Actor = residents.First(p => p[PersonData.Gender] == actorGender);
            Select(Actor);
            var key = sameHome ? residents.First(p => p != Actor).TypeRecord!.Key : families.MemberGuids(visitorFamily).First(guid =>
                World.Neighbors.Values.Any(n => n.TypeRecordKey == guid &&
                    (n.PersonData[(int)PersonData.Gender] == Actor[PersonData.Gender]) == sameGender));
            Partner = World.WalkOrder.OfType<XPerson>().FirstOrDefault(p => p.TypeRecord?.Key == key) ??
                VisitingNeighbor(World, Actor, key);
            foreach (var sim in new[] { Actor, Partner })
            {
                sim[PersonData.JobType] = 0;
                foreach (var motive in new[] { 3, 5, 6, 7, 8, 9, 14, 15 }) sim.Motives[motive] = 90;
            }
        }

        public void Romance()
        {
            foreach (var (from, to) in new[] { (Actor, Partner), (Partner, Actor) })
            {
                InLove(World, from, to);
                from.Relationships.Set(to.Id, 3, 1);
                var neighbor = World.Neighbors[from[PersonData.NeighborId]];
                var other = World.Neighbors[to[PersonData.NeighborId]];
                neighbor.Relationships.Set(other.Id, 3, 1);
                World.MarkRelationshipsChanged(neighbor, other);
            }
        }

        public JsonElement Request(string op, object args)
        {
            var response = Server.HandleJson(op, args);
            Assert.True(response.GetProperty("ok").GetBoolean(), response.ToString());
            return response.GetProperty("result");
        }

        public void Select(XPerson sim) => Request("selectSim", new { objectID = sim.Id });

        public XObject Buy(uint guid, int tileX, int tileY, int direction)
        {
            if (World.HasVisibleBlockingDialog) Answer(Server, World, Dialogs);
            var purchase = Request("buyObject", new { guid, x = tileX * 16 + 8, y = tileY * 16 + 8, level = 1, direction });
            return World.ObjectById(purchase.GetProperty("objectID").GetInt16())!;
        }

        public void PrepareGarden()
        {
            Romance();
            Request("freeWill", new { enabled = false });
            Request("cheat", new { code = "set_hour 14 0" });
            Server.BatchRun(60);
            Answer(Server, World, Dialogs);
        }

        public void CheckBond(WeddingStatus expected, ServerSession? loaded = null)
        {
            var session = loaded ?? Server;
            var state = session.State().GetProperty("sims").EnumerateArray().ToArray();
            var world = session.World!;
            foreach (var (from, to) in new[] { (Actor, Partner), (Partner, Actor) })
            {
                var first = world.Neighbors[from[PersonData.NeighborId]];
                var second = world.Neighbors[to[PersonData.NeighborId]];
                Assert.Equal(expected, Weddings.Status(first, second));
                if (!world.NeighborhoodFamilies!.HasMember(world.NeighborhoodFamilies.ActiveFamilyNumber, first.TypeRecordKey)) continue;
                var sim = Assert.Single(state, s => s.GetProperty("neighborID").GetInt32() == first.Id);
                var record = Assert.Single(sim.GetProperty("relationships").EnumerateArray(),
                    r => r.GetProperty("neighborID").GetInt32() == second.Id).Deserialize<GameplayPanelState.Relationship>()!;
                record.Validate();
                Assert.Equal(expected, record.Wedding);
            }
        }

        public SimInteraction[] Menu(XObject? target = null) =>
            Request("menu", new { objectID = (target ?? Partner).Id }).Deserialize<SimInteraction[]>()!;

        public SimInteraction Choose(string label, XObject? target = null)
        {
            var menu = Menu(target);
            var choice = Assert.Single(menu, item => item.Name == label);
            Request("interact", choice.InteractParameters((target ?? Partner).Id));
            return choice;
        }

        public void Run(Func<bool>? until = null)
        {
            for (var tick = 0; tick < 2400; tick++)
            {
                Server.BatchRun(1);
                Answer(Server, World, Dialogs);
                foreach (var sim in new[] { Actor, Partner })
                    if (sim.AnimationPlayback?.Clip.Name is { } clip) Clips.Add(clip);
                Ring |= Actor.SavedCharacter?.ExtraParts.Any(part => part.Item1.Contains("ringbox-open")) == true;
                Formal |= Actor[PersonData.CurrentOutfit] == 4 && Partner[PersonData.CurrentOutfit] == 4;
                Expenses.UnionWith(World.ActiveOverheadFeedback().Where(e => e.Kind == OverheadFeedbackKind.Currency &&
                    (e.PersonId == Actor.Id || e.PersonId == Partner.Id)));
                foreach (var sim in World.WalkOrder.OfType<XPerson>())
                    if (sim.CurrentActionRecord?.ActionTree == 4242)
                    {
                        Witnesses.Add(sim.Id);
                        if (sim.AnimationPlayback?.Clip.Name is { } reaction) Reactions.Add(reaction);
                    }
                if (until?.Invoke() ?? (tick > 5 && new[] { Actor, Partner }.All(sim =>
                        sim.CurrentActionRecord?.Owner == null && sim.ActionQueueCurrent == sim.ActionQueueEnd))) return;
            }
            Assert.Fail($"{Actor.CurrentActionRecord?.ActionTree}, {Partner.CurrentActionRecord?.ActionTree}. " +
                string.Join(", ", Clips.Concat(Dialogs)));
        }
    }

    [Fact]
    public void WeddingAcrossHouseholdsWaitsForCeremonyAfterSave()
    {
        using var profile = E2EHarness.CreateIsolatedProfile(E2EHarness.RequireGameDir(5), 5);
        using var server = E2EHarness.StartServer(profile, house: 5);
        var couple = new Couple(server);
        couple.Romance();
        var funds = couple.World.FamilyBudget!.ReadFamilyBudget();
        var family = couple.Partner[PersonData.FamilyNumber];
        var engagement = couple.Choose(Engage);
        couple.Run();
        Assert.Contains("a2a-proposer-yes", couple.Clips);
        Assert.Contains("a2a-proposee-yes", couple.Clips);
        Assert.Contains((couple.Actor.Id, "vox_marry_proposer"), couple.Sounds);
        Assert.Contains((couple.Partner.Id, "vox_marry_proposee_accept"), couple.Sounds);
        Assert.DoesNotContain(couple.Sounds, s => s.Cue == "sting_wedding_march");
        Assert.True(couple.Ring);
        Assert.DoesNotContain("a2a-marryer", couple.Clips);
        Assert.Empty(couple.Witnesses);
        Assert.Equal(family, couple.Partner[PersonData.FamilyNumber]);
        Assert.Equal(funds, couple.World.FamilyBudget.ReadFamilyBudget());
        couple.CheckBond(WeddingStatus.Engaged);
        Assert.False(server.HandleJson("interact", engagement.InteractParameters(couple.Partner.Id)).GetProperty("ok").GetBoolean());
        couple.Request("save", new { canonical = true });

        using var restored = E2EHarness.StartServer(profile, house: 5);
        var wedding = new Couple(restored);
        wedding.CheckBond(WeddingStatus.Engaged);
        Assert.DoesNotContain(wedding.Menu(), item => item.Name is Engage or "Proposition.../Marriage");
        wedding.Choose(Ceremony);
        wedding.Run();
        Assert.DoesNotContain("a2a-proposer", wedding.Clips);
        Assert.Contains("a2a-marryer", wedding.Clips);
        Assert.Contains("a2a-marryee", wedding.Clips);
        Assert.True(wedding.Formal);
        Assert.NotEmpty(wedding.Witnesses);
        Assert.True(wedding.Reactions.Any(clip => clip.EndsWith("-enthralled2")), string.Join(", ", wedding.Reactions));
        Assert.DoesNotContain(wedding.Reactions, clip => clip.Contains("route-failure"));
        Assert.Equal(wedding.Actor[PersonData.FamilyNumber], wedding.Partner[PersonData.FamilyNumber]);
        wedding.CheckBond(WeddingStatus.Married);
        Assert.Equal(funds, wedding.World.FamilyBudget!.ReadFamilyBudget());
        Assert.Empty(wedding.Expenses);
        Assert.DoesNotContain(wedding.Menu(), item => item.Name is Ceremony or CancelEngagement or Engage);
        wedding.Request("save", new { canonical = true });
        using var reloaded = E2EHarness.StartServer(profile, house: 5);
        wedding.CheckBond(WeddingStatus.Married, reloaded);
    }

    [Theory]
    [InlineData(false)]
    [InlineData(true)]
    public void WeddingCanBeHostedAtTheOtherHomeAfterSwitchingHouses(bool lastResidentMoves)
    {
        using var profile = E2EHarness.CreateIsolatedProfile(E2EHarness.RequireGameDir(5), 5, 7);
        using var server = E2EHarness.StartServer(profile, house: 5);
        var first = new Couple(server);
        var sourceFamily = first.World.NeighborhoodFamilies!.ActiveFamilyNumber;
        var actorGuid = first.Actor.TypeRecord!.Key;
        if (lastResidentMoves)
        {
            foreach (var neighbor in first.World.Neighbors.Values.Where(n =>
                         n.TypeRecordKey != actorGuid && first.World.NeighborhoodFamilies.HasMember(sourceFamily, n.TypeRecordKey)).ToArray())
            {
                Assert.True(GenericSimsCallPrimitive.RemoveFromFamily(first.World, neighbor));
                var resident = first.World.WalkOrder.OfType<XPerson>().FirstOrDefault(p => p.TypeRecord?.Key == neighbor.TypeRecordKey);
                if (resident is not null) first.World.Remove(resident.Id);
            }
            Assert.Equal(actorGuid, Assert.Single(first.World.NeighborhoodFamilies.MemberGuids(sourceFamily)));
        }
        first.Romance();
        first.Choose(Engage);
        first.Run();
        first.CheckBond(WeddingStatus.Engaged);
        first.Request("save", new { canonical = true });

        using var other = E2EHarness.StartServer(profile, house: 7);
        other.World![SimulationGlobal.IsTutorialHouseNoYes] = 0;
        var second = new Couple(other, actorGender: 1, visitorFamily: 5);
        Assert.Equal(first.Partner.TypeRecord!.Key, second.Actor.TypeRecord!.Key);
        Assert.Equal(first.Actor.TypeRecord!.Key, second.Partner.TypeRecord!.Key);
        second.CheckBond(WeddingStatus.Engaged);
        second.Choose(Ceremony);
        second.Run();
        second.CheckBond(WeddingStatus.Married);
        Assert.Equal(1, second.Partner[PersonData.FamilyNumber]);
        second.Request("save", new { canonical = true });
        var neighborhoodPath = Path.Combine(profile.UserData, "Neighborhood.iff");
        var neighborhood = IffFile.Open(neighborhoodPath);
        var familyType = ResourceType.Parse("FAMI");
        var sourceChunk = neighborhood.Find(familyType, unchecked((ushort)sourceFamily));
        if (lastResidentMoves)
        {
            Assert.Null(sourceChunk);
            Assert.Null(neighborhood.Find(ResourceType.Parse("FAMs"), unchecked((ushort)sourceFamily)));
        }
        else
        {
            Assert.NotNull(sourceChunk);
            Assert.NotEmpty(Family.Read(neighborhood, sourceChunk).Members);
        }

        second.Request("closeLot", new { });
        second.Request("neighborhood", new { mode = 1 });
        using var manifest = JsonDocument.Parse(File.ReadAllBytes(Path.Combine(profile.Session, "neighborhood.json")));
        var previousHome = Assert.Single(manifest.RootElement.GetProperty("entries").EnumerateArray(),
            entry => entry.GetProperty("house").GetInt32() == 5);
        Assert.Equal(!lastResidentMoves, previousHome.GetProperty("occupied").GetBoolean());
        second.Request("openLot", new { house = 5 });
        Assert.DoesNotContain(other.World!.WalkOrder.OfType<XPerson>(),
            member => member.TypeRecord?.Key == actorGuid);
        if (lastResidentMoves)
        {
            Assert.Equal(1, other.World[SimulationGlobal.SimlessBuildMode]);
            second.Request("closeLot", new { });
            const ushort incomingId = 2;
            var incoming = Family.Read(neighborhood, neighborhood.Find(familyType, incomingId)!);
            var funded = neighborhood.WithChunkDataResized(familyType, incomingId, incoming.WithBudget(100_000).Write(incomingId));
            File.WriteAllBytes(neighborhoodPath, funded.Bytes.ToArray());
            second.Request("openLot", new { house = 5, moveInFamily = incomingId });
            Assert.Equal((short)incomingId, other.World!.NeighborhoodFamilies!.ActiveFamilyNumber);
            Assert.DoesNotContain(other.World.WalkOrder.OfType<XPerson>(), member => member.TypeRecord?.Key == actorGuid);
        }
    }

    [Fact]
    public void WeddingWithinOneHouseholdAllowsTheOtherPartnerToHost()
    {
        using var profile = E2EHarness.CreateIsolatedProfile(E2EHarness.RequireGameDir(5), 5);
        using var server = E2EHarness.StartServer(profile, house: 5);
        var couple = new Couple(server, sameHome: true);
        var funds = couple.World.FamilyBudget!.ReadFamilyBudget();
        var family = couple.World.NeighborhoodFamilies!;
        var members = family.MemberGuids(family.ActiveFamilyNumber).ToArray();
        server.BatchRun(60);
        Answer(server, couple.World, couple.Dialogs);
        Assert.DoesNotContain(couple.Menu(), item => item.Name is Engage or Ceremony or CancelEngagement);
        couple.Choose("Kiss.../Passionate");
        couple.Run();
        couple.Choose(Engage);
        couple.Run();
        couple.CheckBond(WeddingStatus.Engaged);
        Assert.DoesNotContain(couple.Clips, clip => clip.Contains("marry"));
        Assert.Single(couple.Dialogs, text => text.Contains("engaged"));
        couple.Select(couple.Partner);
        couple.Clips.Clear();
        couple.Choose(Ceremony, couple.Actor);
        couple.Run();
        Assert.Contains("a2a-marryer", couple.Clips);
        Assert.Contains("a2a-marryee", couple.Clips);
        Assert.Contains("a2a-kisser1", couple.Clips);
        Assert.Contains("a2a-kissee1", couple.Clips);
        Assert.Contains("c2a-enthralled2", couple.Reactions);
        Assert.Equal(funds, couple.World.FamilyBudget.ReadFamilyBudget());
        Assert.Empty(couple.Expenses);
        Assert.Equal(members, family.MemberGuids(family.ActiveFamilyNumber));
        Assert.Single(couple.Dialogs, text => text.Contains("married"));
        couple.CheckBond(WeddingStatus.Married);
    }

    [Theory]
    [InlineData(0)]
    [InlineData(1)]
    public void WeddingSameGenderCoupleUsesComplementaryVows(int gender)
    {
        using var profile = E2EHarness.CreateIsolatedProfile(E2EHarness.RequireGameDir(5), 5);
        using var server = E2EHarness.StartServer(profile, house: 5);
        var couple = new Couple(server, sameGender: true, actorGender: gender);
        couple.Romance();
        Assert.Contains(couple.Menu(), item => item.Name == "Proposition.../Marriage");
        couple.Choose(Engage);
        couple.Run();
        couple.CheckBond(WeddingStatus.Engaged);
        couple.Choose(Ceremony);
        couple.Run();
        Assert.Contains("a2a-marryer", couple.Clips);
        Assert.Contains("a2a-marryee", couple.Clips);
        couple.CheckBond(WeddingStatus.Married);
    }

    [Fact]
    public void WeddingCallOffEndsOnlyThePromiseAndFreesBothPartners()
    {
        using var profile = E2EHarness.CreateIsolatedProfile(E2EHarness.RequireGameDir(5), 5);
        using var server = E2EHarness.StartServer(profile, house: 5);
        var couple = new Couple(server, sameHome: true);
        couple.Romance();
        var funds = couple.World.FamilyBudget!.ReadFamilyBudget();
        couple.Choose(Engage);
        couple.Run();
        var invitation = Assert.Single(couple.Menu(), item => item.Name == Ceremony);
        var visitor = VisitingNeighbor(couple.World, couple.Actor);
        foreach (var sim in new[] { couple.Actor, couple.Partner })
        {
            InLove(couple.World, sim, visitor);
            var from = couple.World.Neighbors[sim[PersonData.NeighborId]];
            from.Relationships.Set(visitor[PersonData.NeighborId], 3, 1);
            couple.Select(sim);
            Assert.DoesNotContain(couple.Menu(visitor), item => item.Name is Engage or "Proposition.../Marriage");
        }
        var partner = couple.World.Neighbors[couple.Partner[PersonData.NeighborId]];
        var actor = couple.World.Neighbors[couple.Actor[PersonData.NeighborId]];
        partner.Relationships.Set(actor.Id, 3, 0);
        couple.World.MarkRelationshipsChanged(partner, actor);
        Assert.DoesNotContain(couple.Menu(couple.Actor), item => item.Name == Ceremony);
        couple.Choose(CancelEngagement, couple.Actor);
        couple.Run(() => couple.Actor.AnimationPlayback?.Clip.Name == "a2a-apologizee-reject");
        var facing = couple.Actor[ObjectData.Direction];
        couple.Run();
        Assert.Contains("a2a-apologizer", couple.Clips);
        Assert.Contains("a2a-apologizee-reject", couple.Clips);
        Assert.Equal((facing + 4) & 7, couple.Actor[ObjectData.Direction]);
        Assert.Contains((couple.Partner.Id, "vox_apologizer"), couple.Sounds);
        Assert.Contains((couple.Actor.Id, "vox_apologizee_reject"), couple.Sounds);
        Assert.Equal(funds, couple.World.FamilyBudget.ReadFamilyBudget());
        couple.CheckBond(WeddingStatus.None);
        couple.Select(couple.Actor);
        Assert.False(server.HandleJson("interact", invitation.InteractParameters(couple.Partner.Id)).GetProperty("ok").GetBoolean());
        Assert.Contains(couple.Menu(), item => item.Name == Engage);
        couple.Request("save", new { canonical = true });
        using var restored = E2EHarness.StartServer(profile, house: 5);
        couple.CheckBond(WeddingStatus.None, restored);
    }

    [Fact]
    public void WeddingRequiresEligiblePartnersAndAnAcceptedProposal()
    {
        using var profile = E2EHarness.CreateIsolatedProfile(E2EHarness.RequireGameDir(5), 5);
        using var server = E2EHarness.StartServer(profile, house: 5);
        var couple = new Couple(server, sameHome: true);
        var funds = couple.World.FamilyBudget!.ReadFamilyBudget();
        couple.Romance();
        var relatives = couple.World.AreRelatives;
        couple.World.AreRelatives = (_, _) => true;
        Assert.DoesNotContain(couple.Menu(), item => item.Name == Engage);
        couple.World.AreRelatives = relatives;
        var age = couple.Partner[PersonData.PersonAge];
        couple.Partner[PersonData.PersonAge] = 17;
        Assert.DoesNotContain(couple.Menu(), item => item.Name == Engage);
        couple.Partner[PersonData.PersonAge] = age;
        couple.Partner[PersonData.IsGhost] = 1;
        Assert.DoesNotContain(couple.Menu(), item => item.Name == Engage);
        couple.Partner[PersonData.IsGhost] = 0;
        couple.Partner[Motive.Hunger] = -70;
        couple.Partner[Motive.Mood] = -70;
        couple.Choose(Engage);
        couple.Run();
        Assert.True(couple.Ring);
        Assert.DoesNotContain("a2a-proposer-yes", couple.Clips);
        Assert.False(couple.Formal);
        Assert.Equal(funds, couple.World.FamilyBudget.ReadFamilyBudget());
        couple.CheckBond(WeddingStatus.None);
        Assert.DoesNotContain(couple.Menu(), item => item.Name is Ceremony or CancelEngagement);
    }

    [Theory]
    [InlineData(false, false)]
    [InlineData(true, false)]
    [InlineData(true, true)]
    public void WeddingCancelledBeforeTheKissLeavesNoSideEffects(bool duringVows, bool partnerCancels)
    {
        using var profile = E2EHarness.CreateIsolatedProfile(E2EHarness.RequireGameDir(5), 5);
        using var server = E2EHarness.StartServer(profile, house: 5);
        var couple = new Couple(server, sameHome: true);
        var funds = couple.World.FamilyBudget!.ReadFamilyBudget();
        couple.Romance();
        couple.Choose(Engage);
        if (duringVows)
        {
            couple.Run();
            couple.Choose(Ceremony);
        }
        couple.Run(() => couple.Actor.AnimationPlayback?.Clip.Name == (duringVows ? "a2a-marryer" : "a2a-proposer"));
        var sim = partnerCancels ? couple.Partner : couple.Actor;
        couple.Select(sim);
        var token = $"native-{sim.Id}-{sim.CurrentActionRecord!.Sequence}";
        couple.Request("cancelAction", new { objectID = sim.Id, token });
        couple.Run();
        couple.CheckBond(duringVows ? WeddingStatus.Engaged : WeddingStatus.None);
        Assert.Equal(funds, couple.World.FamilyBudget.ReadFamilyBudget());
        Assert.DoesNotContain("a2a-kisser1", couple.Clips);
        foreach (var person in new[] { couple.Actor, couple.Partner })
        {
            Assert.NotEqual(4, person[PersonData.CurrentOutfit]);
            Assert.DoesNotContain(person.SavedCharacter!.ExtraParts, part => part.Item1.Contains("ringbox"));
        }
        couple.Select(couple.Actor);
        Assert.Contains(couple.Menu(), item => item.Name == (duringVows ? Ceremony : Engage));
    }

    [Fact]
    public void WeddingCanBePostponedWhenAPartnerIsUnhappy()
    {
        using var profile = E2EHarness.CreateIsolatedProfile(E2EHarness.RequireGameDir(5), 5);
        using var server = E2EHarness.StartServer(profile, house: 5);
        var couple = new Couple(server, sameHome: true);
        var funds = couple.World.FamilyBudget!.ReadFamilyBudget();
        couple.Romance();
        couple.Choose(Engage);
        couple.Run();
        couple.Partner[Motive.Hunger] = -70;
        couple.Partner[Motive.Mood] = -70;
        couple.Clips.Clear();
        couple.Dialogs.Clear();
        couple.Choose(Ceremony);
        couple.Run();
        couple.CheckBond(WeddingStatus.Engaged);
        Assert.Equal(funds, couple.World.FamilyBudget.ReadFamilyBudget());
        Assert.False(couple.Formal);
        Assert.DoesNotContain(couple.Clips, clip => clip.Contains("propose"));
        Assert.Single(couple.Sounds, s => s == (couple.Actor.Id, "vox_hinviter_rejecta"));
        Assert.Single(couple.Sounds, s => s == (couple.Partner.Id, "vox_hinvitee_rejectb"));
        Assert.DoesNotContain(couple.Sounds, s => s.Cue == "vox_marry_refusee_nice");
        Assert.NotEmpty(couple.Dialogs);
        Assert.Contains(couple.Menu(), item => item.Name == Ceremony);
    }

    [Theory]
    [InlineData(false)]
    [InlineData(true)]
    public void WeddingSaveMidSocialResumesOnlyTheChosenAction(bool duringVows)
    {
        using var profile = E2EHarness.CreateIsolatedProfile(E2EHarness.RequireGameDir(5), 5);
        using var server = E2EHarness.StartServer(profile, house: 5);
        var couple = new Couple(server, sameHome: true);
        var funds = couple.World.FamilyBudget!.ReadFamilyBudget();
        couple.Romance();
        couple.Choose(Engage);
        if (duringVows)
        {
            couple.Run();
            couple.Choose(Ceremony);
        }
        couple.Run(() => duringVows ? couple.Actor.AnimationPlayback?.Clip.Name == "a2a-marryer" : couple.Ring);
        couple.Request("save", new { canonical = true });
        using var loaded = E2EHarness.StartServer(profile, house: 5);
        var resumed = new Couple(loaded, sameHome: true);
        resumed.Run();
        resumed.CheckBond(duringVows ? WeddingStatus.Married : WeddingStatus.Engaged);
        Assert.Equal(funds, resumed.World.FamilyBudget!.ReadFamilyBudget());
        Assert.Equal(duringVows, resumed.Clips.Contains("a2a-kisser1"));
        Assert.DoesNotContain(resumed.Actor.SavedCharacter!.ExtraParts, part => part.Item1.Contains("ringbox"));
    }

    [Theory]
    [InlineData(27, 33, 1, true)]
    [InlineData(30, 29, 4, false)]
    [InlineData(30, 33, 16, false)]
    [InlineData(30, 32, 64, true)]
    public void WeddingArchSeatsGuestsForVowsAndCostsOnlyItsCatalogPrice(int x, int y, int direction, bool fromArch)
    {
        using var profile = E2EHarness.CreateIsolatedProfile(E2EHarness.RequireGameDir(5), 5);
        using var server = E2EHarness.StartServer(profile, house: 5);
        var couple = new Couple(server, sameHome: true);
        var world = couple.World;
        var budget = world.FamilyBudget!;
        var funds = budget.ReadFamilyBudget();
        couple.PrepareGarden();
        var arch = couple.Buy(0xec51d000, x, y, direction);
        var posts = world.MultiTileMembers(arch);
        Assert.Equal(2, posts.Count);
        Assert.Equal(funds - 500, budget.ReadFamilyBudget());
        Assert.DoesNotContain(couple.Menu(arch), option => option.Name == "Host Ceremony");
        var alongY = direction is 4 or 64;
        var chairs = posts.Select(p => couple.Buy(0x6da8b998, (p.Position.X >> 4) + (alongY ? 2 : 0),
            (p.Position.Y >> 4) + (alongY ? 0 : 2), alongY ? 64 : 1)).ToArray();
        Assert.Equal(funds - 750, budget.ReadFamilyBudget());
        couple.Choose(Engage);
        couple.Run();
        Assert.All(posts, post => Assert.Single(couple.Menu(post), option => option.Name == "Host Ceremony"));
        var child = Assert.Single(world.WalkOrder.OfType<XPerson>(), p =>
            p[PersonData.FamilyNumber] == 5 && PersonAgeCategory.IsChild(p));
        var adult = VisitingNeighbor(world, couple.Actor);
        if (fromArch) couple.Choose("Host Ceremony", posts[1]);
        else couple.Choose(Ceremony);
        couple.Run(() => couple.Actor.AnimationPlayback?.Clip.Name == "a2a-marryer");
        server.BatchRun(2);
        Assert.Equal("a2a-marryee", couple.Partner.AnimationPlayback?.Clip.Name);
        var marks = alongY ? new ObjectPosition[] { new(488, 488, 1), new(488, 504, 1) }
            : [new(456, 536, 1), new(472, 536, 1)];
        Assert.Contains(couple.Actor.Position, marks);
        Assert.Contains(couple.Partner.Position, marks);
        Assert.NotEqual(couple.Actor.Position, couple.Partner.Position);
        Assert.Equal(4, (couple.Actor[ObjectData.Direction] - couple.Partner[ObjectData.Direction]) & 7);
        foreach (var guest in new[] { child, adult })
        {
            Assert.Equal(1, guest[PersonData.Sitting]);
            Assert.Contains(chairs, chair => guest[ObjectData.ParentId] == chair.Id);
        }
        Assert.NotEqual(child[ObjectData.ParentId], adult[ObjectData.ParentId]);
        couple.Run();
        couple.CheckBond(WeddingStatus.Married);
        Assert.Contains("c2a-enthralled2", couple.Reactions);
        Assert.Contains("a2o-enthralled2", couple.Reactions);
        Assert.DoesNotContain(couple.Menu(arch), option => option.Name == "Host Ceremony");
        Assert.Equal(funds - 750, budget.ReadFamilyBudget());
        Assert.Empty(couple.Expenses);
    }

    [Theory]
    [InlineData(false)]
    [InlineData(true)]
    public void WeddingArchResumesTheProcessionAndSeatedGuestsAfterSaving(bool atVows)
    {
        using var profile = E2EHarness.CreateIsolatedProfile(E2EHarness.RequireGameDir(5), 5);
        using var server = E2EHarness.StartServer(profile, house: 5);
        var couple = new Couple(server, sameHome: true);
        couple.PrepareGarden();
        var arch = couple.Buy(0xec51d000, 27, 33, 1);
        couple.Buy(0x6da8b998, 27, 35, 1);
        var funds = couple.World.FamilyBudget!.ReadFamilyBudget();
        couple.Choose(Engage);
        couple.Run();
        couple.Choose("Host Ceremony", arch);
        couple.Run(() => atVows ? couple.Actor.AnimationPlayback?.Clip.Name == "a2a-marryer" :
            couple.Actor.CurrentActionRecord?.ActionTree == 4239 && couple.Actor.NativeRoute != null);
        couple.Request("save", new { canonical = true });
        using var loaded = E2EHarness.StartServer(profile, house: 5);
        var resumed = new Couple(loaded, sameHome: true);
        var posts = resumed.World.WalkOrder.Where(o => unchecked((uint)(o.TypeRecord?.Key ?? 0)) == 0xec51d001);
        Assert.Equal(2, resumed.World.MultiTileMembers(Assert.Single(posts)).Count);
        resumed.Run();
        resumed.CheckBond(WeddingStatus.Married);
        Assert.Contains("a2a-kisser1", resumed.Clips);
        Assert.Contains("c2a-enthralled2", resumed.Reactions);
        Assert.Equal(funds, resumed.World.FamilyBudget!.ReadFamilyBudget());
    }

    [Fact]
    public void WeddingArchAllowsStandingGuestsAndIgnoresSeatsFacingAway()
    {
        using var profile = E2EHarness.CreateIsolatedProfile(E2EHarness.RequireGameDir(5), 5);
        using var server = E2EHarness.StartServer(profile, house: 5);
        var couple = new Couple(server, sameHome: true);
        couple.PrepareGarden();
        var arch = couple.Buy(0xec51d000, 27, 33, 1);
        var seat = couple.Buy(0x6da8b998, 27, 35, 1);
        couple.Buy(0x6da8b998, 30, 35, 16);
        couple.Choose(Engage);
        couple.Run();
        var visitor = VisitingNeighbor(couple.World, couple.Actor);
        couple.Choose("Host Ceremony", arch);
        couple.Run(() => couple.Actor.AnimationPlayback?.Clip.Name == "a2a-marryer");
        var guests = couple.World.WalkOrder.OfType<XPerson>().Where(p => p.CurrentActionRecord?.ActionTree == 4242).ToArray();
        Assert.Equal(2, guests.Length);
        Assert.Contains(visitor, guests);
        Assert.Equal(seat.Id, Assert.Single(guests, p => p[PersonData.Sitting] == 1)[ObjectData.ParentId]);
        var standing = Assert.Single(guests, p => p[PersonData.Sitting] == 0);
        Assert.NotInRange(standing.Position.X, 448, 479);
        couple.Run();
        couple.CheckBond(WeddingStatus.Married);
        Assert.Contains("a2o-enthralled2", couple.Reactions);
        Assert.Contains("c2a-enthralled2", couple.Reactions);
    }

    [Fact]
    public void WeddingArchRequiresBothPlacesFreeBeforeCallingGuests()
    {
        using var profile = E2EHarness.CreateIsolatedProfile(E2EHarness.RequireGameDir(5), 5);
        using var server = E2EHarness.StartServer(profile, house: 5);
        var couple = new Couple(server, sameHome: true);
        couple.PrepareGarden();
        var arch = couple.Buy(0xec51d000, 27, 33, 1);
        var bouquet = couple.Buy(0x8eb8e1a6, 28, 33, 1);
        couple.Choose(Engage);
        couple.Run();
        var funds = couple.World.FamilyBudget!.ReadFamilyBudget();
        var positions = (couple.Actor.Position, couple.Partner.Position);
        couple.Choose("Host Ceremony", arch);
        couple.Run();
        couple.CheckBond(WeddingStatus.Engaged);
        Assert.Single(couple.Dialogs, line => line.Contains("both squares"));
        Assert.Equal(positions, (couple.Actor.Position, couple.Partner.Position));
        Assert.Empty(couple.Witnesses);
        Assert.Equal(funds, couple.World.FamilyBudget.ReadFamilyBudget());
        couple.Request("moveObject", new { objectID = bouquet.Id, x = 26 * 16 + 8, y = 33 * 16 + 8, level = 1, direction = 1 });
        couple.Choose("Host Ceremony", arch);
        couple.Run();
        couple.CheckBond(WeddingStatus.Married);
    }

    [Fact]
    public void WeddingArchCanBeCancelledOnTheWayAndReused()
    {
        using var profile = E2EHarness.CreateIsolatedProfile(E2EHarness.RequireGameDir(5), 5);
        using var server = E2EHarness.StartServer(profile, house: 5);
        var couple = new Couple(server, sameHome: true);
        couple.PrepareGarden();
        var arch = couple.Buy(0xec51d000, 27, 33, 1);
        couple.Choose(Engage);
        couple.Run();
        couple.Choose("Host Ceremony", arch);
        var sim = couple.Actor;
        couple.Run(() => sim.CurrentActionRecord?.ActionTree == 4239 && sim.NativeRoute != null);
        couple.Request("cancelAction", new { objectID = sim.Id, token = $"native-{sim.Id}-{sim.CurrentActionRecord!.Sequence}" });
        couple.Run();
        couple.CheckBond(WeddingStatus.Engaged);
        Assert.DoesNotContain("a2a-marryer", couple.Clips);
        couple.Choose("Host Ceremony", arch);
        couple.Run();
        couple.CheckBond(WeddingStatus.Married);
    }

    [Fact]
    public void WeddingDoesNotChargeForHostingEvenWhenMoneyIsTight()
    {
        using var profile = E2EHarness.CreateIsolatedProfile(E2EHarness.RequireGameDir(5), 5);
        using var server = E2EHarness.StartServer(profile, house: 5);
        var couple = new Couple(server, sameHome: true);
        couple.Romance();
        var budget = couple.World.FamilyBudget!;
        budget.AlterFamilyBudget(0, budget.ReadFamilyBudget() - 600);
        couple.Choose(Engage);
        couple.Run();
        Assert.Equal(600, budget.ReadFamilyBudget());
        couple.Choose(Ceremony);
        couple.Run();
        couple.CheckBond(WeddingStatus.Married);
        Assert.Equal(600, budget.ReadFamilyBudget());
        Assert.Empty(couple.Expenses);
    }

    [Fact]
    public void WeddingQueuedProposalCanBeCancelledAndRetried()
    {
        using var profile = E2EHarness.CreateIsolatedProfile(E2EHarness.RequireGameDir(5), 5);
        using var server = E2EHarness.StartServer(profile, house: 5);
        var couple = new Couple(server, sameHome: true);
        couple.Romance();
        var choice = couple.Choose(Engage);
        Assert.False(server.HandleJson("interact", choice.InteractParameters(couple.Partner.Id)).GetProperty("ok").GetBoolean());
        var actor = couple.Actor;
        var queued = Assert.Single(actor.ActionQueue, action => action.Owner != null && action.ActionTree == 4239);
        couple.Request("cancelAction", new { objectID = actor.Id, token = $"native-{actor.Id}-{queued.Sequence}" });
        couple.Run();
        couple.CheckBond(WeddingStatus.None);
        Assert.False(couple.Ring);
        couple.Choose(Engage);
        couple.Run();
        couple.CheckBond(WeddingStatus.Engaged);
    }

    [Theory]
    [InlineData(600, 300)]
    [InlineData(999, 499)]
    [InlineData(1000, 1000)]
    [InlineData(1500, 1000)]
    [InlineData(2500, 1000)]
    public void WeddingStatusAlsoSurvivesTheOriginalImmediateMarriage(int funds, int fee)
    {
        using var profile = E2EHarness.CreateIsolatedProfile(E2EHarness.RequireGameDir(5), 5);
        using var server = E2EHarness.StartServer(profile, house: 5);
        var couple = new Couple(server);
        couple.Romance();
        var budget = couple.World.FamilyBudget!;
        budget.AlterFamilyBudget(0, budget.ReadFamilyBudget() - funds);
        couple.Choose("Proposition.../Marriage");
        couple.Run();
        Assert.True(couple.Ring && couple.Formal);
        Assert.Equal(funds - fee, budget.ReadFamilyBudget());
        couple.CheckBond(WeddingStatus.Married);
        couple.Request("save", new { canonical = true });
        using var restored = E2EHarness.StartServer(profile, house: 5);
        couple.CheckBond(WeddingStatus.Married, restored);
    }

    [Fact]
    public void WeddingActionsFollowTheSelectedGameLanguage()
    {
        using var profile = E2EHarness.CreateIsolatedProfile(E2EHarness.RequireGameDir(5), 5);
        using var server = E2EHarness.StartServer(profile, house: 5, language: 4);
        var couple = new Couple(server, sameHome: true);
        couple.Romance();
        var label = Assert.Single(couple.Menu(), item => item.Name?.EndsWith("/Verloben") == true).Name!;
        couple.Choose(label);
        couple.Run();
        Assert.Contains(couple.Dialogs, line => line.Contains("verlobt"));
        Assert.Contains(couple.Menu(), item => item.Name == "Hochzeit.../Verlobung lösen");
        var items = couple.Request("catalog", new { forSearch = true }).EnumerateArray();
        var arch = Assert.Single(items, item => item.GetProperty("name").GetString() == "Hochzeitsbogen Rosenzeit");
        Assert.Equal("Plumbob Engine", arch.GetProperty("pack").GetString());
        Assert.Equal(500, arch.GetProperty("price").GetInt32());
        couple.Choose("Hochzeit.../Hochzeit feiern");
        couple.Run();
        couple.CheckBond(WeddingStatus.Married);
        Assert.Contains(couple.Dialogs, line => line.Contains("verheiratet"));
    }

    [Theory]
    [InlineData(0)]
    [InlineData(30)]
    [InlineData(90)]
    public void WeddingOnThePorchKeepsTheCoupleTogether(int pause)
    {
        using var profile = E2EHarness.CreateIsolatedProfile(E2EHarness.RequireGameDir(5), 5);
        using var server = E2EHarness.StartServer(profile, house: 5);
        var couple = new Couple(server, sameHome: true);
        couple.Romance();
        couple.Request("cheat", new { code = "set_hour 12 0" });
        couple.Request("freeWill", new { enabled = false });
        couple.Choose(Engage);
        couple.Run();
        couple.CheckBond(WeddingStatus.Engaged);
        if (pause > 0) server.BatchRun(pause);
        couple.Choose(Ceremony);
        couple.Run(() => couple.Actor.AnimationPlayback?.Clip.Name == "a2a-marryer");
        server.BatchRun(2);
        Assert.Equal("a2a-marryee", couple.Partner.AnimationPlayback?.Clip.Name);
        Assert.True(couple.Formal);
        var a = couple.Actor.Position;
        var b = couple.Partner.Position;
        Assert.InRange(Math.Sqrt((a.X - b.X) * (a.X - b.X) + (a.Y - b.Y) * (a.Y - b.Y)), 14, 18);
        couple.Run();
        Assert.Contains("a2a-kisser1", couple.Clips);
        Assert.Contains("a2a-kissee1", couple.Clips);
        couple.CheckBond(WeddingStatus.Married);
    }

    [Theory]
    [InlineData(-1)]
    [InlineData(0)]
    [InlineData(2)]
    public void WeddingInvitesAGreetedVisitorToWatch(short otherStatus)
    {
        using var profile = E2EHarness.CreateIsolatedProfile(E2EHarness.RequireGameDir(5), 5);
        using var server = E2EHarness.StartServer(profile, house: 5);
        var couple = new Couple(server, sameHome: true);
        couple.Romance();
        couple.Choose(Engage);
        couple.Run();
        var visitor = VisitingNeighbor(couple.World, couple.Actor);
        var passerby = VisitingNeighbor(couple.World, couple.Actor, couple.World.NeighborhoodFamilies!.MemberGuids(1).Last());
        couple.World.SetObjectPosition(passerby, new(430, 408, 1));
        passerby[PersonData.GreetStatus] = otherStatus;
        couple.Choose(Ceremony);
        couple.Run();
        couple.CheckBond(WeddingStatus.Married);
        Assert.DoesNotContain(passerby.Id, couple.Witnesses);
        Assert.Contains(visitor.Id, couple.Witnesses);
        Assert.Contains("a2o-enthralled2", couple.Reactions);
        Assert.Contains((visitor.Id, "wedding_comeseeme_vox"), couple.Sounds);
        Assert.Contains((visitor.Id, "comeseeme_clap"), couple.Sounds);
        Assert.Equal([couple.Actor.Id, couple.Partner.Id],
            couple.Sounds.Where(s => s.Cue == "vox_marry_i_do").Select(s => s.Sim));
        Assert.Single(couple.Sounds, s => s.Cue == "sting_wedding_march");
    }

    [Fact]
    public void WeddingGuestCanComeByPhoneAndJoinAfterBeingGreeted()
    {
        using var profile = E2EHarness.CreateIsolatedProfile(E2EHarness.RequireGameDir(5), 5, 7);
        using var server = E2EHarness.StartServer(profile, house: 5);
        var couple = new Couple(server, sameHome: true);
        var world = couple.World;
        var actor = couple.Actor;
        couple.Romance();
        couple.Request("cheat", new { code = "set_hour 12 0" });
        couple.Request("freeWill", new { enabled = false });
        couple.Choose(Engage);
        couple.Run();
        var host = world.Neighbors[actor[PersonData.NeighborId]];
        var friend = world.Neighbors.Values.First(n => world.NeighborhoodFamilies!.HasMember(1, n.TypeRecordKey) &&
            n.PersonData[(int)PersonData.Gender] == 1);
        foreach (var (from, to) in new[] { (friend, host), (host, friend) })
        {
            from.Relationships.Resize(to.Id, 5);
            from.Relationships.Set(to.Id, 0, 100);
            from.Relationships.Set(to.Id, 1, 1);
            from.Relationships.Set(to.Id, 2, 100);
            world.MarkRelationshipsChanged(from, to);
        }
        var phone = world.WalkOrder.First(o => o.TypeRecord?.Interactions?.Interactions.Any(i => i.ActionTree == 8325) == true &&
            couple.Menu(o).Any(item => item.Name == "Call Neighbor"));
        couple.Choose("Call Neighbor", phone);
        XPerson? guest = null;
        bool invited = false, greeted = false;
        for (var tick = 0; tick < 4500; tick++)
        {
            server.BatchRun(1);
            if (world.DialogRecords.FirstOrDefault(d => d.Visible && d.Blocking && d.State < 2) is { } dialog)
            {
                couple.Dialogs.Add($"{dialog.Kind} {dialog.Message} {dialog.Yes}");
                var book = dialog.Kind == 10;
                invited |= dialog.Yes == "Invite Over";
                couple.Request("dialogResponse", new { token = dialog.Token, code = book ? 1 : 0,
                    text = book ? friend.Id.ToString() : "" });
            }
            if (tick % 12 != 0 || actor.CurrentActionRecord?.Owner != null || actor.ActionQueueCurrent != actor.ActionQueueEnd)
                continue;
            guest ??= world.WalkOrder.OfType<XPerson>().FirstOrDefault(p => p[PersonData.NeighborId] == friend.Id);
            if (guest == null) continue;
            if (guest[PersonData.GreetStatus] == 1) break;
            if (!greeted && guest[PersonData.GreetStatus] == 0 &&
                couple.Menu(guest).FirstOrDefault(i => i.Name is "Greet" or "Greet.../Wave") is { } greeting)
            {
                couple.Request("interact", greeting.InteractParameters(guest.Id));
                greeted = true;
            }
        }
        Assert.True(invited && greeted, $"Invited {invited}, greeted {greeted}, guest {guest?.Id} {guest?[PersonData.GreetStatus]}, {friend.Id}. " +
            string.Join(" / ", couple.Dialogs));
        Assert.NotNull(guest);
        Assert.Equal(1, guest[PersonData.GreetStatus]);
        couple.Choose(Ceremony);
        couple.Run();
        couple.CheckBond(WeddingStatus.Married);
        Assert.Contains(guest.Id, couple.Witnesses);
        Assert.Contains((guest.Id, "wedding_comeseeme_vox"), couple.Sounds);
        Assert.Contains((guest.Id, "comeseeme_clap"), couple.Sounds);
        Assert.Equal(1, guest[PersonData.FamilyNumber]);
    }

    internal static XPerson VisitingNeighbor(SimulationWorld world, XPerson host, int? visitorKey = null)
    {
        var key = visitorKey ?? world.NeighborhoodFamilies!.MemberGuids(1).First();
        var visitor = Assert.IsType<XPerson>(world.ObjectFactory!(key));
        world.Add(visitor);
        world.InitializeCreatedPerson(visitor);
        world.InitializeCreatedObject(visitor);
        world.InitializeCreatedPerson(visitor);
        world.RefreshNeighborInteractionManager();
        visitor[PersonData.GreetStatus] = 1;
        visitor[PersonData.PersonType] = 1;
        foreach (int motive in new[] { 5, 6, 7, 8, 9, 14, 15 }) visitor.Motives[motive] = 80;
        var choices = from x in Enumerable.Range(-2, 5)
                      from y in Enumerable.Range(-2, 5)
                      select new ObjectPosition((short)(host.Position.X + 16 * x), (short)(host.Position.Y + 16 * y), host.Position.Height);
        world.PlaceCreatedObject(visitor, choices.First(point => world.CanPlaceCreatedObject(visitor, point)));
        return visitor;
    }
}
