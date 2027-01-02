using SimsNative.Plugins;

namespace Local.Generations;

public sealed partial class GenerationsPlugin
{
    private const string AskToProm = "teen-invite", AdmitCrush = "teen-crush", JustFriends = "teen-friends";
    private sealed record DanceInvitation(uint Teen, uint Peer, int Sequence, string Entry);
    private readonly List<DanceInvitation> invitations = [];

    private bool Schoolmates(Dictionary<uint, Person> people, uint first, uint second) =>
        first != second && people.GetValueOrDefault(first) is { Child: true, Dead: false, School: not null } a &&
        people.GetValueOrDefault(second) is { Child: true, Dead: false, School: not null } b &&
        StageOf(a, Span) == PluginYouthStage.Teen && StageOf(b, Span) == PluginYouthStage.Teen &&
        !Kin(first, second, people);

    private static bool FreeTeen(PluginSimProfile sim) => sim is
        { YouthStage: PluginYouthStage.Teen, Child: true, AtWorkOrSchool: false, Asleep: false, Greeted: true, Npc: false, Dog: false, Cat: false };

    private IEnumerable<PluginMenuEntry> SchoolSocials(short simId, PluginObject target)
    {
        if (!target.IsPerson || simId == target.ObjectId) yield break;
        var lot = context.Simulation;
        if (lot.AwayLot || lot.SimlessBuildMode || lot.House <= 0 || invitations.Any(a => a.Teen == target.Guid || a.Peer == target.Guid)) yield break;
        var sims = lot.AllSims;
        var teen = sims.FirstOrDefault(x => x.ObjectId == simId && x.Household && FreeTeen(x));
        var peer = sims.FirstOrDefault(x => x.ObjectId == target.ObjectId && FreeTeen(x));
        if (teen == null || peer == null || invitations.Any(a => a.Teen == teen.Guid || a.Peer == teen.Guid)) yield break;
        var people = PeopleStore.Read(context.NeighborhoodValues);
        if (!Schoolmates(people, teen.Guid, peer.Guid)) yield break;
        var a = people[teen.Guid].School!;
        var b = people[peer.Guid].School!;
        if (a.Trip != null || b.Trip != null ||
            !lot.GetInteractions(simId, target.ObjectId).Any(IsThankYou)) yield break;
        var bond = lot.GetRelationships(simId).FirstOrDefault(x => x.TargetObjectId == target.ObjectId);
        if (a.Crush == peer.Guid)
            yield return new(JustFriends, "Ask.../To Be Just Friends");
        else if (a.Crush == 0 && b.Crush == 0 && bond is { Daily: >= 35 })
            yield return new(AdmitCrush, "Tell.../I Have a Crush on You");
        if (!a.Prom && !b.Prom && a.Invitation == 0 && b.Invitation == 0 && bond is { Daily: >= 20 })
            yield return new(AskToProm, a.Crush == peer.Guid ? "Ask.../To Prom" : "Ask.../To Prom as Friends");
    }

    private void InviteTeen(short simId, PluginObject target, string entryId)
    {
        var lot = context.Simulation;
        if (!SchoolSocials(simId, target).Any(e => e.Id == entryId)) return;
        var title = Thai
            ? entryId switch { AskToProm => "ชวนไปงานพรอม", JustFriends => "เป็นแค่เพื่อน", _ => "สารภาพรัก" }
            : entryId switch { AskToProm => "Ask to Prom", JustFriends => "Be Just Friends", _ => "Admit Crush" };
        if (lot.GetInteractions(simId, target.ObjectId).FirstOrDefault(IsThankYou) is not { } hug ||
            lot.QueueNamedInteraction(simId, target.ObjectId, hug, title) is not int sequence) return;
        invitations.Add(new(lot.AllSims.First(x => x.ObjectId == simId).Guid, target.Guid, sequence, entryId));
    }

    private void AnswerInvitations(IPluginSimulation lot)
    {
        if (lot.Paused || lot.SimlessBuildMode || lot.AwayLot) return;
        var sims = lot.AllSims;
        foreach (var request in invitations.ToArray())
        {
            var teen = sims.FirstOrDefault(x => x.Guid == request.Teen && x.Household && FreeTeen(x));
            var peer = sims.FirstOrDefault(x => x.Guid == request.Peer && FreeTeen(x));
            bool Matches(PluginQueuedAction? action) => action?.Sequence == request.Sequence &&
                (action.PartnerId == peer?.ObjectId || action.TargetObjectId == peer?.ObjectId);
            if (teen != null && peer != null && Matches(teen.CurrentAction))
            {
                if (teen.ActiveAnimation is not { } animation || !animation.Contains("-hugger-", StringComparison.Ordinal) ||
                    teen.ActivePhase < .36f || peer.ActiveAnimation?.Contains("-huggee-", StringComparison.Ordinal) != true) continue;
                var people = PeopleStore.Read(context.NeighborhoodValues);
                if (Schoolmates(people, teen.Guid, peer.Guid))
                {
                    var mine = people[teen.Guid].School!;
                    var theirs = people[peer.Guid].School!;
                    var bond = lot.GetRelationships(teen.ObjectId).FirstOrDefault(x => x.TargetObjectId == peer.ObjectId);
                    var yes = animation.EndsWith("-good", StringComparison.Ordinal) || animation.EndsWith("-tent", StringComparison.Ordinal);
                    if (request.Entry == JustFriends)
                    {
                        mine.Crush = theirs.Crush = 0;
                        Announce(Thai ? $"{teen.Name} กับ {peer.Name} ตัดสินใจเป็นแค่เพื่อนกัน" : $"{teen.Name} and {peer.Name} decided to stay friends.");
                    }
                    else if (request.Entry == AdmitCrush && yes && bond is { ReverseDaily: >= 35 })
                    {
                        mine.Crush = peer.Guid;
                        theirs.Crush = teen.Guid;
                        foreach (var sim in new[] { teen, peer })
                            lot.TryShowSimBalloon(sim.ObjectId, PluginBalloonStyle.None, spriteId: 504, durationTicks: 65);
                        Announce(Thai ? $"{peer.Name} ก็ชอบ {teen.Name} เหมือนกัน!" : $"{peer.Name} likes {teen.Name} too!");
                    }
                    else if (request.Entry == AskToProm && yes && bond is { ReverseDaily: >= 20 })
                    {
                        mine.AcceptedProm = theirs.AcceptedProm = true;
                        mine.Invitation = peer.Guid;
                        theirs.Invitation = teen.Guid;
                        lot.TryShowSimBalloon(peer.ObjectId, PluginBalloonStyle.Thought, teen.ObjectId, durationTicks: 65);
                        Announce(Thai ? $"{teen.Name} กับ {peer.Name} จะไปงานพรอมด้วยกัน!" : $"{teen.Name} and {peer.Name} are going to prom together!");
                    }
                    else
                    {
                        lot.ChangeMotive(teen.ObjectId, Social, -5);
                        Announce(Thai
                            ? request.Entry == AdmitCrush ? $"{peer.Name} ขอเป็นเพื่อนกันดีกว่า" : $"{peer.Name} มีแผนอื่นแล้ว"
                            : request.Entry == AdmitCrush ? $"{peer.Name} would rather stay friends." : $"{peer.Name} has other plans.");
                    }
                    PeopleStore.Write(context.NeighborhoodValues, people);
                }
            }
            else if (teen != null && peer != null && teen.ActionQueue.Any(Matches)) continue;
            invitations.Remove(request);
        }
    }

    private void CheckClassmates(Dictionary<uint, Person> people, uint id, SchoolYear school)
    {
        if (school.Crush != 0 && (!Schoolmates(people, id, school.Crush) || people[school.Crush].School!.Crush != id))
            school.Crush = 0;
        if (school.Invitation != 0 && (!Schoolmates(people, id, school.Invitation) || people[school.Invitation].School!.Invitation != id))
            school.Invitation = 0;
    }
}
