using SimsNative.Plugins;

namespace Local.Generations;

public sealed partial class GenerationsPlugin
{
    private const uint PromBallotBox = 0xec5a500c;
    private readonly HashSet<uint> promDancers = [];
    private bool promCrowned;

    private readonly Dictionary<uint, (string Entry, Func<bool?> Advance)> preparations = [];

    private IEnumerable<PluginMenuEntry> PromFurniture(short id, PluginObject item)
    {
        var lot = context.Simulation;
        if (item.IsPerson || lot.AwayLot || lot.SimlessBuildMode ||
            item.RepairState != 0) yield break;
        bool Named(string word) => item.Name.Contains(word, StringComparison.OrdinalIgnoreCase);
        var mirror = Named("Mirror");
        var dresser = Named("Dresser") || Named("Armoire") || Named("Wardrobe");
        if (!mirror && !dresser && !IsStereo(item)) yield break;
        var sim = lot.AllSims.FirstOrDefault(x => x.ObjectId == id && AtHome(x));
        if (sim == null || preparations.ContainsKey(sim.Guid)) yield break;
        var people = PeopleStore.Read(context.NeighborhoodValues);
        if (mirror && people.ContainsKey(sim.Guid))
            foreach (var style in lot.HairStyles(id))
                yield return new("prepare-hair-" + style.Id, "Change Hairstyle.../" + style.Name);
        if (sim.YouthStage != PluginYouthStage.Teen) yield break;
        if (lot.HomeMinute % 1440 >= 1200 ||
            people.GetValueOrDefault(sim.Guid) is not { School: { AcceptedProm: true } year } teen ||
            !PromOpen(teen, people, lot.HomeMinute)) yield break;
        if (mirror)
        {
            yield return new("prepare-steps", "Prom.../Practice Steps");
            yield return new("prepare-speech", "Prom.../Practice Acceptance Speech");
            yield return new("prepare-check", "Prom.../Check Appearance");
        }
        else if (dresser)
        {
            if (!sim.EverydayOutfitSelected || dressed.ContainsKey(sim.Guid)) yield break;
            yield return new("prepare-velvet", "Dress for Prom.../Velvet Dress");
            yield return new("prepare-tux", "Dress for Prom.../Tuxedo");
        }
        else if (Offered(lot.GetInteractions(id, item.ObjectId), "Dance") != null)
        {
            yield return new("prepare-dance", "Prom.../Practice Dancing");
            if (lot.AllSims.FirstOrDefault(p => p.Guid == year.Invitation && AtHome(p) && FreeTeen(p)) is { } partner &&
                !preparations.ContainsKey(partner.Guid) && Offered(lot.GetInteractions(partner.ObjectId, item.ObjectId), "Dance") != null)
                yield return new("prepare-duet", "Prom.../Rehearse with Date");
        }
    }

    private void PrepareForProm(short id, PluginObject item, string entry)
    {
        if (PromFurniture(id, item).FirstOrDefault(e => e.Id == entry) is not { } option) return;
        var lot = context.Simulation;
        var sim = lot.AllSims.First(x => x.ObjectId == id);
        var title = option.Name.Split('/')[^1];
        if (entry is "prepare-dance" or "prepare-duet")
        {
            void Practice(PluginSimProfile actor)
            {
                if (Offered(lot.GetInteractions(actor.ObjectId, item.ObjectId), "Dance") is not { } dance ||
                    lot.QueueNamedInteraction(actor.ObjectId, item.ObjectId, dance, title) is not int sequence) return;
                preparations[actor.Guid] = (entry, () =>
                {
                    if (lot.AllSims.FirstOrDefault(s => s.Guid == actor.Guid) is not { } current) return false;
                    if (current.CurrentAction?.Sequence != sequence) return current.ActionQueue.Any(a => a.Sequence == sequence) ? null : false;
                    return Dancing(current) && current.ActivePhase > .6f ? true : null;
                });
            }
            Practice(sim);
            if (entry == "prepare-duet" && preparations.ContainsKey(sim.Guid))
            {
                var partner = PeopleStore.Read(context.NeighborhoodValues)[sim.Guid].School!.Invitation;
                Practice(lot.AllSims.First(x => x.Guid == partner));
            }
            return;
        }
        var practice = entry switch
        {
            "prepare-check" => PluginPromPractice.Appearance,
            _ when entry.StartsWith("prepare-hair-", StringComparison.Ordinal) => PluginPromPractice.Hairstyle,
            "prepare-steps" => PluginPromPractice.Steps,
            "prepare-speech" => PluginPromPractice.Speech,
            _ => PluginPromPractice.Dress
        };
        if (lot.StartPromPractice(id, item.ObjectId, practice, title) is { } advance)
            preparations[sim.Guid] = (entry, advance);
        else lot.TryShowSimBalloon(id, PluginBalloonStyle.Thought, item.ObjectId, crossedOut: true);
    }

    private void AdvancePreparations()
    {
        var lot = context.Simulation;
        if (lot.Paused) return;
        foreach (var (guid, prep) in preparations.ToArray())
        {
            if (prep.Advance() is not bool done) continue;
            preparations.Remove(guid);
            if (!done || lot.AllSims.FirstOrDefault(s => s.Guid == guid && AtHome(s)) is not { } sim) continue;
            var people = PeopleStore.Read(context.NeighborhoodValues);
            if (prep.Entry.StartsWith("prepare-hair-", StringComparison.Ordinal))
            {
                if (!people.TryGetValue(guid, out var owner)) continue;
                owner.Hair = prep.Entry == "prepare-hair-original" ? null : prep.Entry["prepare-hair-".Length..];
                if (owner.School != null) owner.School.Hair = null;
                lot.SetHairStyle(sim.ObjectId, owner.Hair);
                PeopleStore.Write(context.NeighborhoodValues, people);
                continue;
            }
            if (people.GetValueOrDefault(guid)?.School is not { AcceptedProm: true, Prom: false, Trip: null } year) continue;
            switch (prep.Entry)
            {
                case "prepare-check":
                    year.BrushedUntil = lot.HomeMinute + 480;
                    break;
                case "prepare-velvet":
                case "prepare-tux":
                    year.VelvetDress = prep.Entry == "prepare-velvet";
                    year.FormalUntil = lot.HomeMinute + 360;
                    WearFormal(sim, year, true);
                    break;
                case "prepare-speech":
                    lot.ChangeMotive(sim.ObjectId, Social, 10);
                    break;
                default:
                    year.Rehearsals = Math.Min(2, year.Rehearsals + 1);
                    people[guid].KnowsDance = true;
                    lot.TryShowSimBalloon(sim.ObjectId, PluginBalloonStyle.Thought, spriteId: IdeaSprite, durationTicks: 56);
                    break;
            }
            PeopleStore.Write(context.NeighborhoodValues, people);
        }
    }

    private const string PromPanel = "prom-invitation";
    private uint promDresser;

    private readonly Dictionary<uint, short> dressed = [];

    private void WearFormal(PluginSimProfile actor, SchoolYear school, bool spin)
    {
        var suit = school.VelvetDress ? "b723fcchd_ct,gen-velvet-{skin}" : "b002mcchd_01,gen-tux-{skin}";
        dressed[actor.Guid] = actor.ObjectId;
        context.SetSimAppearanceOverride(actor.ObjectId, suit, spin);
    }

    private void OccasionTick(IPluginSimulation lot,List<PluginSimProfile> family)
    {
        foreach (var (guid,style) in dressed.ToArray())
        {
            var actor = family.FirstOrDefault(x => x.Guid == guid && x.ObjectId == style);
            var outfit = familyTree?.GetValueOrDefault(guid)?.School;
            if (actor is {YouthStage:PluginYouthStage.Teen, EverydayOutfitSelected:true} &&
                (actor.OnSchoolTrip || AtHome(actor) && outfit?.FormalUntil > lot.HomeMinute)) continue;
            if (outfit != null) outfit.FormalUntil = 0;
            if (actor != null) context.SetSimAppearanceOverride(actor.ObjectId,null,false);
            dressed.Remove(guid);
        }
    }

    private void PickPromOutfit(PluginSimProfile sim, string? date)
    {
        promDresser = sim.Guid;
        var question = date == null
            ? Thai ? "ฉันควรใส่อะไรดี?" : "What should I wear?"
            : Thai ? $"ฉันจะไปกับ {date}! ฉันควรใส่อะไรดี?" : $"I'm going with {date}! What should I wear?";
        if (date == null)
            question = Thai ? "ชมรมละครให้ยืมชุดสำหรับงานพรอม ฉันควรใส่อะไรดี?" : "The drama club's lending out costumes for prom. What should I wear?";
        context.SetPanelPortrait(PromPanel, "teen", sim.Guid, sim.Name);
        context.SetPanelValue(PromPanel, "invitation", question);
        context.ShowPanel(PromPanel);
    }

    private void ChoosePromOutfit(string action)
    {
        var lot = context.Simulation;
        var guid = promDresser;
        promDresser = 0;
        if (guid == 0 || action is not ("h-formal" or "h-tux") || lot.AwayLot ||
            lot.AllSims.FirstOrDefault(x => x.Guid == guid && x.Household && AtHome(x)) is not { } sim ||
            lot.Objects.FirstOrDefault(o => o.ObjectId == sim.ObjectId) is not { } self ||
            !SchoolMenu(sim.ObjectId, self).Any(e => e.Id == "school-outfit")) return;
        {
            var people = PeopleStore.Read(context.NeighborhoodValues);
            var year = people[guid].School!;
            year.LoanerDress = action == "h-formal";
            PeopleStore.Write(context.NeighborhoodValues, people);
            Announce(year.LoanerDress.Value ? "One velvet dress waiting at the gym!" : "One tuxedo waiting at the gym!");
        }
        PublishClientState(lot, [], []);
    }

    private static int PromScore(SchoolYear school, SchoolOuting trip, int now) =>
        (trip.Formal ? 1 : 0) + (trip.Friend != 0 ? 1 : 0) + (school.BrushedUntil >= now ? 1 : 0) +
        Math.Min(2, school.Rehearsals);

    private static uint HomePromWinner(IReadOnlyList<PluginSimProfile> sims, Dictionary<uint, Person> people, int now)
    {
        uint winner = 0;
        var best = 2;
        foreach (var sim in sims)
        {
            if (people[sim.Guid].School is not { Trip: { Activity: PromNight, Walk: null } trip } school ||
                now < trip.Due) continue;
            if (trip.Ballot is { Winner: not 0 }) return 0;
            if (school.Prom || !sim.OnSchoolTrip || sim.ReturningEarly) continue;
            var score = PromScore(school, trip, trip.Due);
            if (score > best || score == best && sim.Guid < winner)
            {
                best = score;
                winner = sim.Guid;
            }
        }
        return winner;
    }

    private static bool Dancing(PluginSimProfile sim) => sim.ActiveAnimation is { } clip &&
        (clip.Contains("-df-", StringComparison.OrdinalIgnoreCase) || clip.Contains("-dance", StringComparison.OrdinalIgnoreCase));

    private static string VoteEntry(PluginSimProfile candidate) => $"prom-vote-{candidate.Guid:x8}";

    private IEnumerable<PluginMenuEntry> PromMenu(short simId, PluginObject target)
    {
        var lot = context.Simulation;
        var students = lot.AllSims;
        if (lot.Prom is not { } prom ||
            students.FirstOrDefault(x => x.ObjectId == simId && x.Household) is not { } voter) yield break;
        bool CanVote() => lot.HomeMinute < prom.Ends - 30 &&
            PeopleStore.Read(context.NeighborhoodValues).GetValueOrDefault(voter.Guid)?.School?.Trip?.Ballot is { Vote: 0 };
        if (!target.IsPerson)
        {
            if (target.Guid == PromBallotBox && CanVote())
            {
                foreach (var nominee in students.Where(s => s.ObjectId != simId && FreeTeen(s))
                    .OrderBy(s => s.Name, StringComparer.CurrentCultureIgnoreCase).ThenBy(s => s.Guid))
                    yield return new(VoteEntry(nominee), Thai ? $"โหวตให้.../{nominee.Name.Replace('/', '-')}" : $"Vote for.../{nominee.Name.Replace('/', '-')}");
            }
            if (target.Guid == 0xec5a5003)
            {
                var mic = lot.PromMicrophoneState(simId, target.ObjectId);
                if (mic == PluginMicrophoneState.Ready) yield return new("prom-mic", "Test Microphone");
                if (mic != PluginMicrophoneState.OutOfRange) yield break;
            }
            if (target.Guid is 0xec5a5001 or 0xec5a5003 or >= 0xec5a5120 and <= 0xec5a5127)
                yield return new("prom-stage", "Go on Stage");
            yield break;
        }
        if (target.ObjectId == simId)
        {
            yield return new("prom-home", "Go Home");
            yield break;
        }
        if (students.FirstOrDefault(x => x.ObjectId == target.ObjectId && FreeTeen(x)) is not { } peer) yield break;
        if (lot.CanDanceAtProm(simId, peer.ObjectId))
            yield return new("prom-dance", "Ask to Dance");
        if (CanVote()) yield return new("prom-vote", Thai ? $"โหวตให้ {peer.Name}" : $"Vote for {peer.Name}");
    }

    private void ChoosePromAction(short simId, PluginObject target, string entryId)
    {
        if (!PromMenu(simId, target).Any(e => e.Id == entryId)) return;
        var lot = context.Simulation;
        if (entryId == "prom-mic")
        {
            lot.TestPromMicrophone(simId, target.ObjectId);
            return;
        }
        if (entryId == "prom-stage")
        {
            lot.GoOnStage(simId);
            return;
        }
        if (entryId == "prom-home")
        {
            lot.LeaveProm(simId);
            return;
        }
        var students = lot.AllSims;
        var voter = students.First(p => p.ObjectId == simId);
        var peer = target.Guid == PromBallotBox
            ? students.First(p => VoteEntry(p) == entryId)
            : students.First(p => p.ObjectId == target.ObjectId);
        var people = PeopleStore.Read(context.NeighborhoodValues);
        if (people.GetValueOrDefault(voter.Guid)?.School is not { Trip: { Ballot: { } ballot } trip } school) return;
        if (entryId == "prom-dance")
        {
            if (!lot.DanceAtProm(simId, peer.ObjectId))
            {
                Announce("The dance floor is full. Try again in a minute.");
                PublishClientState(lot, [], []);
                return;
            }
            lot.TryShowSimBalloon(simId, PluginBalloonStyle.Speech, spriteId: 418, durationTicks: 65);
            promDancers.Remove(voter.Guid);
            school.Trip = trip with { Ballot = ballot with { Partner = peer.Guid, Asked = lot.HomeMinute } };
        }
        else
        {
            school.Trip = trip with { Ballot = ballot with { Vote = peer.Guid } };
            lot.TryShowSimBalloon(simId, PluginBalloonStyle.Thought, peer.ObjectId, durationTicks: 85);
            Announce(Thai ? $"หนึ่งคะแนนให้ {peer.Name}! มงกุฎจะถูกสวมตอน 21:30" : $"One vote for {peer.Name}! The crown goes on at 9:30.");
            PublishClientState(lot, [], []);
        }
        PeopleStore.Write(context.NeighborhoodValues, people);
    }

    private void EnterProm(IPluginSimulation lot, PluginPromNight prom)
    {
        var people = PeopleStore.Read(context.NeighborhoodValues);
        var ballot = people.GetValueOrDefault(prom.Student)?.School?.Trip?.Ballot;
        promDancers.Clear();
        promCrowned = ballot is { Winner: not 0 };
        string[] dresses = ["peacock", "iris", "champagne", "sapphire"];
        string[] jackets = ["ivory", "claret", "slate"];
        int dress = 0, jacket = 0;
        foreach (var sim in lot.AllSims.OrderBy(s => s.Guid))
        {
            if (!sim.Child || sim.Dog || sim.Cat || sim.Npc) continue;
            var school = people.GetValueOrDefault(sim.Guid)?.School;
            context.SetYouthStage(sim.ObjectId, PluginYouthStage.Teen, TeenOutfit(TeenStyle(sim, school)), false);
            if (school != null && (school.Trip?.Formal == true || school.FormalUntil > lot.HomeMinute))
                WearFormal(sim, school, false);
            else if (sim.Guid == prom.Student || sim.Guid == prom.Date)
                WearFormal(sim, new SchoolYear { VelvetDress = school?.LoanerDress ?? (sim.Gender == 1) }, false);
            else
            {
                var suit = sim.Gender == 1
                    ? $"b723fcchd_ct,gen-velvet-{dresses[dress++ % dresses.Length]}-{{skin}}"
                    : $"b002mcchd_01,gen-tux-{jackets[jacket++ % jackets.Length]}-{{skin}}";
                context.SetSimAppearanceOverride(sim.ObjectId, suit, false);
            }
            if (school != null && (sim.Guid == prom.Student || sim.Guid == prom.Date))
            {
                school.Prom = true;
                if (school.Trip is { Ballot: null } trip)
                    school.Trip = trip with { Ballot = new(), Follow = false };
                if (school.Trip?.Ballot is { Danced: true, Partner: 0 }) promDancers.Add(sim.Guid);
            }
            if (ballot?.Winner == sim.Guid)
            {
                context.SetSimAccessory(sim.ObjectId, "gen-coronet", "prom");
                if (prom.Royalty == 0) lot.GoOnStage(sim.ObjectId, ceremony: true);
            }
        }
        if (ballot == null) Announce("Ask a friend to dance to win their vote! Cast yours by 9:30.");
        PublishClientState(lot, [], []);
        PeopleStore.Write(context.NeighborhoodValues, people);
    }

    private void PromTick(IPluginSimulation lot, PluginPromNight prom, IReadOnlyList<PluginSimProfile> students)
    {
        var closing = !promCrowned && lot.HomeMinute >= prom.Ends - 30;
        if (!closing && !students.Any(x => x.Household && !promDancers.Contains(x.Guid) && Dancing(x))) return;
        var people = PeopleStore.Read(context.NeighborhoodValues);
        if (people.GetValueOrDefault(prom.Student)?.School is not { Trip.Ballot: { } ballot } school) return;
        var changed = false;
        foreach (var sim in students.Where(s => s.Household && !promDancers.Contains(s.Guid) && Dancing(s)))
        {
            if (people.GetValueOrDefault(sim.Guid)?.School is not { Trip: { Ballot: { } vote } outing } year) continue;
            var partner = lot.HomeMinute > vote.Asked + 20 ? 0u : vote.Partner;
            var peer = students.FirstOrDefault(p => p.Guid == partner && Dancing(p) && p.Level == sim.Level &&
                Math.Abs(p.X - sim.X) <= 4 && Math.Abs(p.Y - sim.Y) <= 4);
            if (peer != null && lot.PlayWithClassmate(sim.ObjectId, peer.ObjectId, 5))
            {
                lot.ChangeMotive(sim.ObjectId, Social, 12);
                lot.TryShowSimBalloon(sim.ObjectId, PluginBalloonStyle.None, spriteId: 615, durationTicks: 70);
                lot.TryShowSimBalloon(peer.ObjectId, PluginBalloonStyle.None, spriteId: 615, durationTicks: 70);
                if (!closing && !peer.Household && !students.Any(p =>
                        people.GetValueOrDefault(p.Guid)?.School?.Trip?.Ballot?.Supporters?.Contains(peer.Guid) == true) &&
                    lot.GetRelationships(peer.ObjectId).Any(r => r.TargetObjectId == sim.ObjectId && r.Daily >= 20))
                {
                    vote = vote with { Supporters = [.. vote.Supporters ?? [], peer.Guid] };
                    Announce(Thai ? $"{peer.Name} โหวตให้ {sim.Name}! การเต้นรำนั้นคุ้มค่าแล้ว" : $"{peer.Name} voted for {sim.Name}! That dance paid off.");
                    PublishClientState(lot, [], []);
                }
                partner = 0;
            }
            if (partner == 0) promDancers.Add(sim.Guid);
            if (vote.Danced && vote.Partner == partner) continue;
            year.Trip = outing with { Ballot = vote with { Danced = true, Partner = partner } };
            changed = true;
        }
        if (closing && ballot.Winner == 0)
        {
            var candidates = students.Where(x => x.YouthStage == PluginYouthStage.Teen && !x.Npc && x.X >= 0).ToArray();
            PromBallot? Entry(PluginSimProfile sim) => people.GetValueOrDefault(sim.Guid)?.School?.Trip?.Ballot;
            var votes = new Dictionary<uint, int>();
            foreach (var voter in candidates)
            {
                var choice = voter.Household ? Entry(voter)?.Vote ?? 0 :
                    candidates.FirstOrDefault(c => Entry(c)?.Supporters?.Contains(voter.Guid) == true)?.Guid ??
                    lot.GetRelationships(voter.ObjectId)
                        .Where(r => r.MutualFriend && candidates.Any(c => c.ObjectId == r.TargetObjectId && c.Guid != voter.Guid))
                        .OrderByDescending(r => r.Daily).ThenBy(r => r.TargetGuid)
                        .Select(r => r.TargetGuid).FirstOrDefault();
                if (choice != 0 && choice != voter.Guid) votes[choice] = votes.GetValueOrDefault(choice) + 1;
            }
            int Score(PluginSimProfile student)
            {
                var score = people.GetValueOrDefault(student.Guid)?.School is { Trip: { Ballot: { } entry } trip } year
                    ? PromScore(year, trip, prom.Ends) + (entry.Danced ? 2 : 0)
                    : 1 + (Dancing(student) ? 1 : 0);
                return score + 3 * votes.GetValueOrDefault(student.Guid);
            }
            if (candidates.OrderByDescending(Score).ThenBy(x => x.Guid).FirstOrDefault() is { } winner)
            {
                school.Trip = school.Trip with { Ballot = school.Trip.Ballot! with { Winner = winner.Guid } };
                if (people.GetValueOrDefault(winner.Guid)?.School is { } royal && winner.Household)
                    royal.CrownUntil = Today(prom.Ends) + 1440;
                promCrowned = true;
                context.SetSimAccessory(winner.ObjectId, "gen-coronet", "prom");
                if (lot.Objects.FirstOrDefault(o => o.Guid == PromBallotBox) is { } box)
                    context.SetObjectGraphic(box.ObjectId, 1);
                lot.GoOnStage(winner.ObjectId, ceremony: true);
                foreach (var fan in candidates.Where(p => p.Guid != winner.Guid && p.Level == winner.Level && !p.Asleep)
                    .OrderBy(p => Math.Abs(p.X - winner.X) + Math.Abs(p.Y - winner.Y)).Take(2))
                    lot.TryShowSimBalloon(fan.ObjectId, PluginBalloonStyle.Speech, winner.ObjectId, durationTicks: 145);
                if (winner.Household) lot.ChangeMotive(winner.ObjectId, Fun, 40);
                Announce(Thai ? $"{winner.Name} ถูกโหวตให้เป็นราชา/ราชินีงานพรอม! เต้นรำครั้งสุดท้ายก่อนสี่ทุ่ม" : $"{winner.Name} was voted prom royalty! One last dance before 10.");
                PublishClientState(lot, [], []);
                changed = true;
            }
        }
        if (changed) PeopleStore.Write(context.NeighborhoodValues, people);
    }
}
