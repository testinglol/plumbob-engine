using SimsEngine.Simulation;
using SimsNative.Plugins;

namespace SimsSimulation;

internal sealed partial class SimulationServer
{
    internal const short PromHouse = 100;
    private XObject? promMicrophone;
    private short[]? promSpeakers;
    private int nextPromDanceVoice;
    private XPerson? promDj;

    private void StaffPromBooth(SimulationWorld current)
    {
        if (promDj != null && current.ObjectById(promDj.Id) == promDj) return;
        var dj = current.WalkOrder.OfType<XPerson>().FirstOrDefault(p => p.TypeRecord?.Key == PromDj);
        if (dj?.SavedCharacter is not { } character) return;
        promDj = dj;
        dj.Name = "DJ Detention";
        dj[PersonData.PersonAge] = 15;
        dj.Youth = YouthStage.Teen;
        dj.SavedCharacter = character with
        {
            Parts = [("b002mcchd_01.apr", "BODY=gen-tux-claret-lgt"), ("", ""),
                ("hulo.apr", "HAND=huaolgt"), ("huro.apr", "HAND=huaolgt"),
                ("c004mc_nerd.apr", "HEAD=c004mclgt_nerd")]
        };
        foreach (var (key, clip) in current.ObjectAvatarAnimationTable.Where(pair =>
                     pair.Key.TableId == 129 && (uint)pair.Key.ObjectKey is 0xf82ec245 or 0x8bb4d5bb or 0x1a40d92e &&
                     pair.Value.Name.StartsWith("a2o-dj-", StringComparison.OrdinalIgnoreCase)).ToArray())
            current.ObjectAvatarAnimationTable[(key.ObjectKey, 130, key.Index)] = clip;
    }

    private bool HoldPromDanceVoice(SimulationWorld current, HitAudioRuntime sound) =>
        current.Clock.Ticks < nextPromDanceVoice || pluginWorld?.Prom is { Royalty: not 0, Celebrated: false } ||
        sound.HasAmplifiedVoice;

    internal static bool AtPromMicrophone(XPerson sim, XObject mic) =>
        (uint?)mic.TypeRecord?.Key == PromMicrophone && sim.NativeRoute == null &&
        sim[ObjectData.Hidden] == 0 && sim[PersonData.Sitting] == 0 && sim[ObjectData.Direction] == 4 &&
        sim.Position.Height == mic.Position.Height && Math.Abs(sim.Position.X - mic.Position.X) <= 5 &&
        Math.Abs(sim.Position.Y - (mic.Position.Y - 16)) <= 5;

    private short[]? PromSpeakersFor(short person)
    {
        if (house != PromHouse || world is not { } current || pluginWorld?.Prom == null ||
            current.ObjectById(person) is not XPerson sim) return null;
        promMicrophone ??= current.WalkOrder.FirstOrDefault(o => (uint?)o.TypeRecord?.Key == PromMicrophone);
        if (promMicrophone is not { } mic || current.ObjectById(mic.Id) != mic || !AtPromMicrophone(sim, mic)) return null;
        promSpeakers ??= current.WalkOrder.Where(o => (uint?)o.TypeRecord?.Key == PromSpeaker)
            .OrderBy(o => o.Position.X).Select(o => o.Id).ToArray();
        return promSpeakers.Length == 2 && (uint?)current.ObjectById(promSpeakers[0])?.TypeRecord?.Key == PromSpeaker &&
            (uint?)current.ObjectById(promSpeakers[1])?.TypeRecord?.Key == PromSpeaker ? promSpeakers : null;
    }

    private static void CheckOrdinaryLot(short requested, short destination)
    {
        if (requested == PromHouse || destination == PromHouse)
            throw new PlayerProblem("The school gym opens on prom night.", "Select a teen at home to go to prom.");
    }

    private void SetProm(PluginPromNight? prom)
    {
        promDj = null;
        promMicrophone = null;
        promSpeakers = null;
        nextPromDanceVoice = 0;
        if (pluginWorld == null) return;
        pluginWorld.PendingProm = null;
        pluginWorld.PromEnding = false;
        pluginWorld.Prom = prom;
    }

    private bool AdvanceProm(SimulationWorld current)
    {
        if (pluginWorld?.PendingProm is { } departure)
        {
            var key = unchecked((int)departure.Student);
            var student = current.WalkOrder.OfType<XPerson>().FirstOrDefault(p => p.TypeRecord?.Key == key);
            var partner = departure.Date == 0 ? null : current.WalkOrder.OfType<XPerson>()
                .FirstOrDefault(p => p.TypeRecord?.Key == unchecked((int)departure.Date));
            if (student == null || !IsHouseholdPerson(student) || IsVisitingAwayLot ||
                !Ready(student) || partner != null && !Ready(partner) || pluginWorld.HomeMinute >= departure.Ends)
            {
                pluginWorld.PendingProm = null;
                return false;
            }
            if (current.OffLotTransit.DepartingPeople.Any(p => p.Person == student || p.Person == partner)) return false;
            var opened = TryApplyPendingLotSwitch(current, new(PromHouse, key, student[PersonData.FamilyNumber]), prom: departure);
            pluginWorld.PendingProm = null;
            if (opened) pluginWorld.PromGuests(departure, entering: true);
            return opened;

            bool Ready(XPerson attendee) => attendee.Youth == YouthStage.Teen &&
                attendee.Trip is { CancelRequested: false } trip && trip.Due == departure.Ends;
        }
        if (pluginWorld?.Prom is not { } dance) return false;
        if (!pluginWorld.PromEnding && pluginWorld.HomeMinute < dance.Ends)
        {
            StaffPromBooth(current);
            pluginWorld.FacePromAudience();
            if (current.Clock.Ticks % 60 == 0) pluginWorld.PromGuests(dance);
            return false;
        }
        return TryApplyPendingLotSwitch(current, new(-1, unchecked((int)dance.Student), 0));
    }

    private static void AdmitStudents(SimulationWorld current, SimulationWorld home, PluginPromNight prom)
    {
        var family = (current.FamilyBudget as FamilyBudget)?.ActiveFamily?.Members;
        var positions = new (int X, int Y)[]
        {
            (19, 24), prom.Date == 0 ? (22, 24) : (20, 24), (17, 16), (22, 16), (23, 19),
            (16, 17), (23, 21), (16, 21), (21, 23), (15, 22), (15, 16),
            (24, 23), (26, 23), (15, 19), (15, 20), (24, 17), (26, 17),
            (18, 24), (17, 24), (23, 25)
        };
        int index = 0;
        var guests = current.Neighbors.Values
            .Where(n => n.PersonData[(int)PersonData.FamilyNumber] is >= 3000 and <= 3009 &&
                PersonAgeCategory.IsChild(n.PersonData[(int)PersonData.PersonAge]))
            .OrderBy(n => (uint)n.TypeRecordKey ^ prom.Student)
            .Select(n => unchecked((uint)n.TypeRecordKey));
        var candidates = new[] { prom.Student, prom.Date }.Concat(prom.Classmates).Concat(guests);
        foreach (var guid in candidates.Distinct())
        {
            if (index >= positions.Length) break;
            if (guid == 0 || guid != prom.Student && guid != prom.Date && family?.Contains(guid) == true) continue;
            var key = unchecked((int)guid);
            var peer = current.Neighbors.Values.FirstOrDefault(n => n.TypeRecordKey == key);
            if (peer == null || current.IsInUseElsewhere(peer) || !PersonAgeCategory.IsChild(peer.PersonData[(int)PersonData.PersonAge]) ||
                peer.PersonData[(int)PersonData.IsGhost] != 0 || peer.PersonData[(int)PersonData.Gender] is not (0 or 1) ||
                current.ScopedNeighborPersonRecordId(key) is not { } id || current.ObjectById(id) is not XPerson sim) continue;
            var origin = home.WalkOrder.OfType<XPerson>().FirstOrDefault(p => p.TypeRecord?.Key == key);
            if (origin != null) origin.Motives.CopyTo(sim.Motives, 0);
            else
                foreach (var motive in new[] { Motive.Comfort, Motive.Energy, Motive.Hunger, Motive.Hygiene, Motive.Bladder, Motive.Social, Motive.Fun })
                    sim.Motives[(int)motive] = 65f;
            sim[PersonData.PersonType] = family?.Contains(guid) == true ? (short)0 : (short)1;
            sim[PersonData.GreetStatus] = 1;
            sim.GuestStayUntilTick = current.Clock.Ticks + 24000;
            sim[PersonData.IsPersonAtWorkSchool] = 0;
            sim[ObjectData.Hidden] = 0;
            sim[ObjectData.Direction] = (short)(index < 2 ? 0 : (index * 2) % 8);
            var (x, y) = positions[index++];
            current.PlaceCreatedObject(sim, new(x * 16 + 8, y * 16 + 8, 1));
        }
        current.RefreshNeighborInteractionManager();
    }

    private void ReturnStudents(SimulationWorld home, SimulationWorld gym, PluginPromNight prom)
    {
        foreach (var sim in home.WalkOrder.OfType<XPerson>().ToArray())
        {
            if (sim.TypeRecord?.Key is not { } key ||
                unchecked((uint)key) != prom.Student && unchecked((uint)key) != prom.Date) continue;
            var attendee = gym.WalkOrder.OfType<XPerson>().FirstOrDefault(p => p.TypeRecord?.Key == key);
            attendee?.Motives.CopyTo(sim.Motives, 0);
            sim.Trip ??= new SchoolTrip("Go to Prom", prom.Ends);
            home.OffLotTransit.ReturnFromSchoolTrip(home, sim);
            if (prom.Royalty == unchecked((uint)key)) pluginWorld?.BringHomePromCrown(sim.Id);
        }
    }
}
