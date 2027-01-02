using System.Text.Json;
using System.Text.Json.Serialization;
using SimsNative.Plugins;

namespace Local.Generations;

internal sealed record SchoolOuting(string Activity, int Due, PluginSchoolWalk? Walk, uint Friend = 0, bool Formal = false,
    bool Together = false, bool Follow = false, PromBallot? Ballot = null);

internal sealed record PromBallot(uint Vote = 0, uint Winner = 0, bool Danced = false, uint Partner = 0, int Asked = 0,
    uint[]? Supporters = null);

internal sealed class SchoolYear
{
    private static readonly JsonSerializerOptions Options = new() { DefaultIgnoreCondition = JsonIgnoreCondition.WhenWritingDefault };
    public int Curfew { get; set; }
    public int GroundedUntil { get; set; }
    public int LastShift { get; set; }
    public int Shifts { get; set; }
    public int LastNight { get; set; }
    public int Trust { get; set; }
    public uint Guardian { get; set; }
    public uint Crush { get; set; }
    public uint Invitation { get; set; }
    public int Grade { get; set; }
    [JsonIgnore(Condition = JsonIgnoreCondition.Never)]
    public PluginPracticeSkill Elective { get; set; } = PluginPracticeSkill.Logic;
    public int ArrivedAtSchool { get; set; }
    public int LastLesson { get; set; }
    public string? Hair { get; set; }
    public int? EverydayLook { get; set; }
    public bool AwaitingParents { get; set; }
    public bool? LoanerDress { get; set; }
    public bool VelvetDress { get; set; }
    public int FormalUntil { get; set; }
    public int BrushedUntil { get; set; }
    public int Rehearsals { get; set; }
    public bool AcceptedProm { get; set; }
    public bool PromNotice { get; set; }
    public bool Prom { get; set; }
    public int CrownUntil { get; set; }
    public SchoolOuting? Trip { get; set; }

    public string Write() => JsonSerializer.Serialize(this, Options);

    public static SchoolYear? Read(string data)
    {
        try { return JsonSerializer.Deserialize<SchoolYear>(data, Options); }
        catch (JsonException) { return null; }
    }
}

public sealed partial class GenerationsPlugin
{
    private const string PaperRoute = "school-papers", NightOut = "school-out", SlipAway = "school-sneak",
        PromNight = "school-prom", FollowProm = "school-prom-play", MovieDate = "school-movie";
    private const int Energy = 5;
    private static bool HasSchool(PluginSimProfile sim) => sim.Career is { IsSchool: true };
    private static bool IsThankYou(PluginInteraction choice) => !choice.Global && choice.Id is NiceHug or 65 or 102;

    private static int Today(int now) => now / 1440 * 1440;

    private static int Deadline(SchoolYear school, int now) =>
        Math.Max(school.Curfew, Today(now) + 21 * 60);

    private bool PromWeek(Person person) => person.Days >= Span.ChildDays - 2 && person.Days < Span.ChildDays;

    private bool PromOpen(Person teen, Dictionary<uint, Person> people, int now) =>
        teen.School is { Prom: false, Trip: null } year && now % 1440 < 1200 &&
        (PromWeek(teen) || people.GetValueOrDefault(year.Invitation) is { } date && PromWeek(date));

    private bool PreparingForProm(uint guid)
    {
        var people = PeopleStore.Read(context.NeighborhoodValues);
        return people.GetValueOrDefault(guid) is { School.AcceptedProm: true } teen &&
            PromOpen(teen, people, context.Simulation.HomeMinute);
    }

    private static readonly (string Entry, string Subject, PluginPracticeSkill Skill)[] Electives =
    [
        ("school-science", "Science", PluginPracticeSkill.Logic),
        ("school-drama", "Drama", PluginPracticeSkill.Charisma),
        ("school-athletics", "Athletics", PluginPracticeSkill.Body)
    ];

    private static string CourseName(string subject) => subject switch
    {
        "Science" => "วิทยาศาสตร์",
        "Drama" => "ศิลปะการแสดง",
        "Athletics" => "กรีฑา",
        _ => subject
    };

    private static void AttendHighSchool(IPluginSimulation lot, PluginSimProfile sim, SchoolYear year, int now)
    {
        if (!HasSchool(sim) || !sim.AtWorkOrSchool || sim.OnSchoolTrip || year.Trip != null ||
            sim.YouthStage != PluginYouthStage.Teen || now % 1440 is < 480 or >= 900)
        {
            year.ArrivedAtSchool = 0;
            return;
        }
        var today = Today(now);
        if (year.ArrivedAtSchool == 0 || Today(year.ArrivedAtSchool) != today || year.ArrivedAtSchool > now)
            year.ArrivedAtSchool = now;
        if (now < today + 840 || now - year.ArrivedAtSchool < 180 || year.LastLesson > today) return;
        if (lot.PracticeFamilySkill(sim.ObjectId, year.Elective, 20)) year.LastLesson = now;
    }

    private string SchoolStatus(Person person, int now, Dictionary<uint, Person> people)
    {
        if (person.School is not { } school || !person.Child || StageOf(person, Span) != PluginYouthStage.Teen) return "";
        var subject = Electives.First(e => e.Skill == school.Elective).Subject;
        var text = $"\nHigh School  ·  {subject}";
        text += school.GroundedUntil > now ? "\nGrounded" :
            school.Guardian == 0 ? "" : $"\nCurfew  {Deadline(school, now) / 60 % 24 - 12} PM";
        if (!school.Prom && PromWeek(person))
            text += now % 1440 < 20 * 60 ? "\nProm  7–10 PM" : person.Days < Span.ChildDays - 1 ? "\nProm tomorrow" : "";
        if (!school.Prom && people.TryGetValue(school.Invitation, out var partner)) text += $"\nProm with {partner.Name}";
        else if (people.TryGetValue(school.Crush, out var crush)) text += $"\nCrush on {crush.Name}";
        if (!school.Prom && school.LoanerDress is { } dress && school.FormalUntil <= now)
            text += dress ? "\nVelvet dress reserved" : "\nTuxedo reserved";
        if (school.AcceptedProm && !school.Prom && school.Rehearsals != 0)
            text += school.Rehearsals == 2 ? "\nProm steps mastered" : "\nLearning prom steps";
        else if (school.AcceptedProm && !school.Prom && PromWeek(person) && now % 1440 < 1200)
            text += "\nPractice steps at a mirror or dance to a stereo";
        return text;
    }

    private static string TripName(string activity) => activity switch
    {
        PaperRoute => "Deliver Papers",
        NightOut => "Go Out with Friends",
        SlipAway => "Sneak Out",
        MovieDate => "Go to the Movies",
        _ => "Go to Prom"
    };

    private static int RoutePay(SchoolYear school) => 30 + Math.Min(3, school.Shifts) * 10;

    private IEnumerable<PluginMenuEntry> SchoolMenu(short simId, PluginObject target)
    {
        var lot = context.Simulation;
        if (lot.AwayLot || lot.SimlessBuildMode || lot.House <= 0 ||
            !(target.IsPerson && target.ObjectId == simId)) yield break;
        var sim = lot.AllSims.FirstOrDefault(s => s.ObjectId == simId && AtHome(s) && s.YouthStage == PluginYouthStage.Teen);
        if (sim == null || !HasSchool(sim)) yield break;
        var people = PeopleStore.Read(context.NeighborhoodValues);
        if (!people.TryGetValue(sim.Guid, out var person) || person.School is not { Trip: null } school) yield break;
        int now = lot.HomeMinute, today = Today(now), minute = now - today;
        var grounded = school.GroundedUntil > now;
        bool Available(uint partner) => partner == 0 || Schoolmates(people, sim.Guid, partner) &&
            (lot.AllSims.FirstOrDefault(x => x.Guid == partner) is not { } other ||
             FreeTeen(other) && people[partner].School is { Trip: null } year && (!other.Household || year.GroundedUntil <= now));
        var invited = PromOpen(person, people, now);
        if (invited && !school.AcceptedProm && target.IsPerson)
            yield return new("school-accept", "Accept Prom Invitation");
        if (invited && school.AcceptedProm && target.IsPerson)
        {
            if (school.FormalUntil <= now && sim.EverydayOutfitSelected)
                yield return new("school-outfit", school.LoanerDress == null
                    ? "Get Ready for Prom.../Pick an Outfit" : "Get Ready for Prom.../Change Reservation");
        }
        if (!grounded && invited && school.AcceptedProm && minute >= 1110 && Available(school.Invitation) &&
            (school.Invitation == 0 || people[school.Invitation].School is { Prom: false, Trip: null }))
        {
            var date = people.GetValueOrDefault(school.Invitation);
            var title = date == null ? "Go to Prom" : $"Go to Prom with {date.Name}";
            yield return new(FollowProm, $"{title}.../Go Along");
            yield return new(PromNight, $"{title}.../Stay with Family");
        }
        if (!target.IsPerson) yield break;
        foreach (var course in Electives)
            if (course.Skill != school.Elective)
                yield return new(course.Entry, "Change Elective.../" + course.Subject);
        if (minute is >= 900 and < 990 && school.LastShift <= today && school.Grade <= 7)
            yield return new(PaperRoute, $"After School.../Deliver Papers (§{RoutePay(school)})");
        if (minute < 960 || minute >= 1320 || school.LastNight > today) yield break;
        if (!grounded && now + 120 <= Deadline(school, now))
        {
            yield return new(NightOut, "Go Out.../With Friends");
            if (people.GetValueOrDefault(school.Crush) is { Child: true, Dead: false } crush &&
                Available(crush.Guid))
                yield return new(MovieDate, $"Go Out.../Movie with {crush.Name}");
        }
        else if (school.Guardian != 0 && minute >= 1140)
            yield return new(SlipAway, "Sneak Out");
    }

    private void LeaveSchoolMenu(short simId, PluginObject target, string entryId)
    {
        var lot = context.Simulation;
        if (!SchoolMenu(simId, target).Any(e => e.Id == entryId)) return;
        var sim = lot.AllSims.First(s => s.ObjectId == simId);
        var people = PeopleStore.Read(context.NeighborhoodValues);
        var school = people[sim.Guid].School!;
        var now = lot.HomeMinute;
        foreach (var course in Electives)
        {
            if (entryId != course.Entry) continue;
            school.Elective = course.Skill;
            PeopleStore.Write(context.NeighborhoodValues, people);
            Announce(Thai
                ? $"{sim.Name} ลงทะเบียนเรียน {CourseName(course.Subject)} ที่โรงเรียนมัธยมซิมซิตี้แล้ว"
                : $"{sim.Name} signed up for {course.Subject} at SimCity High.");
            PublishClientState(lot, lot.AllSims.Where(s => s.Household && people.ContainsKey(s.Guid)).ToList(), people);
            return;
        }
        if (entryId == "school-accept")
        {
            school.AcceptedProm = true;
            school.PromNotice = true;
            PeopleStore.Write(context.NeighborhoodValues, people);
            Announce(Thai ? $"{sim.Name} จะไปงานพรอม! ออกเดินทางระหว่าง 18:30 ถึง 20:00" : $"{sim.Name} is going to prom! Leave between 6:30 and 8.");
            PublishClientState(lot, [], []);
            return;
        }
        if (entryId == "school-outfit")
        {
            PickPromOutfit(sim, people.GetValueOrDefault(school.Invitation)?.Name);
            return;
        }
        var follow = entryId == FollowProm;
        if (follow) entryId = PromNight;
        var due = entryId switch
        {
            PromNight => Today(now) + 1320,
            PaperRoute => now + 90,
            _ => now + 120
        };
        var friend = entryId == PromNight ? school.Invitation : entryId == MovieDate ? school.Crush : 0;
        var walk = lot.WalkToSchoolExit(simId, TripName(entryId));
        if (walk == null) return;
        var companion = friend == 0 ? null : lot.AllSims.FirstOrDefault(s => s.Guid == friend);
        if (companion != null)
        {
            var second = lot.WalkToSchoolExit(companion.ObjectId, TripName(entryId));
            if (second == null)
            {
                lot.StopWalk(simId, walk.Sequence);
                return;
            }
            var other = people[friend].School!;
            other.Trip = new(entryId, due, second, sim.Guid, other.FormalUntil > now, true);
        }
        school.Trip = new(entryId, due, walk, friend, school.FormalUntil > now, companion != null, follow);
        PeopleStore.Write(context.NeighborhoodValues, people);
    }

    private void CancelSchoolWalk(short simId, short marker)
    {
        var lot = context.Simulation;
        if (lot.AllSims.FirstOrDefault(s => s.ObjectId == simId && s.YouthStage == PluginYouthStage.Teen) is not { } sim) return;
        var people = PeopleStore.Read(context.NeighborhoodValues);
        if (people.GetValueOrDefault(sim.Guid)?.School is not { Trip.Walk.Target: var id } school || id != marker) return;
        school.Trip = null;
        PeopleStore.Write(context.NeighborhoodValues, people);
    }

    private void AgreeCurfew(IPluginSimulation lot, PluginSimProfile adult, PluginSimProfile teen, Person person, bool agreed)
    {
        var school = person.School ??= new();
        school.Guardian = adult.Guid;
        var now = lot.HomeMinute;
        if (school.GroundedUntil > now)
        {
            Announce(Thai ? $"{teen.Name} ถูกกักบริเวณ ทำงานบ้านให้เสร็จเพื่อออกไปอีกครั้ง" : $"{teen.Name} is grounded. Finish a chore to go out again.");
            return;
        }
        var grade = teen.Career?.JobPerformance ?? 0;
        var extension = !agreed || grade > 7 || school.Trust < 0 ? 0 : grade <= 4 || school.Trust > 0 ? 2 : 1;
        school.Curfew = Today(now) + (21 + extension) * 60;
        Announce(Thai
            ? extension == 0 ? $"ต้องกลับบ้านภายใน 21:00 นะ {teen.Name} ไม่มีข้อยกเว้น" : $"ตกลง {teen.Name} กลับบ้านภายในเวลา {9 + extension}:00 คืนนี้"
            : extension == 0 ? $"Home by 9, {teen.Name}. No exceptions." : $"All right, {teen.Name}. Be home by {9 + extension} tonight.");
    }

    private void EarnFreedom(PluginSimProfile sim)
    {
        if (familyTree?.GetValueOrDefault(sim.Guid)?.School is not { } school) return;
        school.Trust = Math.Min(3, school.Trust + 1);
        if (school.GroundedUntil <= context.Simulation.HomeMinute) return;
        school.GroundedUntil = 0;
        Announce(Thai ? $"เรียบร้อยแล้ว! {sim.Name} ออกไปข้างนอกคืนนี้ได้" : $"All done! {sim.Name} can go out tonight.");
    }

    private void SchoolTick(IPluginSimulation lot, IReadOnlyList<PluginSimProfile> sims, IReadOnlyList<PluginSimProfile> all, Dictionary<uint, Person> people)
    {
        int now = lot.HomeMinute;
        foreach (var sim in sims)
        {
            var person = people[sim.Guid];
            if (person.School is { CrownUntil: > 0 } winner)
            {
                if (now >= winner.CrownUntil || sim.Asleep || !sim.EverydayOutfitSelected ||
                    !sim.Child || StageOf(person, Span) != PluginYouthStage.Teen)
                    winner.CrownUntil = 0;
                context.SetSimAccessory(sim.ObjectId, winner.CrownUntil > 0 ? "gen-coronet" : null, "prom");
            }
            if (!sim.Child || StageOf(person, Span) != PluginYouthStage.Teen)
            {
                if (sim.OnSchoolTrip) lot.ReturnFromSchoolActivity(sim.ObjectId);
                person.School = null;
                continue;
            }
            var school = person.School ??= new();
            school.Grade = sim.Career?.JobPerformance ?? school.Grade;
            AttendHighSchool(lot, sim, school, now);
            if (!sims.Any(a => a.Guid == school.Guardian && !a.Child))
                school.Guardian = sims.FirstOrDefault(a => !a.Child && (a.Guid == person.FirstParent || a.Guid == person.SecondParent))?.Guid ??
                    sims.FirstOrDefault(a => !a.Child)?.Guid ?? 0;
            CheckClassmates(people, sim.Guid, school);
            if (school.Trip == null && !school.Prom && !school.PromNotice && PromWeek(person) && AtHome(sim) && now % 1440 is >= 900 and < 1190)
            {
                school.PromNotice = true;
                var partner = sims.FirstOrDefault(s => s.Guid == school.Invitation);
                if (partner != null) lot.TryShowSimBalloon(sim.ObjectId, PluginBalloonStyle.Thought, partner.ObjectId);
                else if (school.AcceptedProm && lot.Objects.FirstOrDefault(o => IsStereo(o) && school.Rehearsals < 2) is { } floor)
                    lot.TryShowSimBalloon(sim.ObjectId, PluginBalloonStyle.Thought, floor.ObjectId);
                Announce(school.AcceptedProm
                    ? Thai ? $"งานพรอมคืนนี้ตอน 19:00! ได้เวลาเตรียมตัวของ {sim.Name} แล้ว ออกเดินทางหลัง 18:30" : $"Prom tonight at 7! Time for {sim.Name} to get ready. Leave after 6:30."
                    : Thai ? $"งานพรอมคืนนี้ตอน 19:00! คลิก {sim.Name} เพื่อรับคำชวน" : $"Prom tonight at 7! Click {sim.Name} to accept the invitation.");
            }
            if (school.FormalUntil > now && !dressed.ContainsKey(sim.Guid) && sim.YouthStage == PluginYouthStage.Teen && sim.EverydayOutfitSelected)
                WearFormal(sim, school, false);
        }
        var promWinner = HomePromWinner(sims, people, now);
        foreach (var sim in all)
        {
            if (people.GetValueOrDefault(sim.Guid)?.School is not { Trip: { } trip } school) continue;
            if (trip.Together && trip.Ballot == null)
            {
                var other = all.FirstOrDefault(x => x.Guid == trip.Friend);
                var paired = people.GetValueOrDefault(trip.Friend)?.School?.Trip;
                if (other == null || (now < trip.Due && paired?.Friend != sim.Guid) || !Schoolmates(people, sim.Guid, trip.Friend) ||
                    other.ReturningEarly || sim.ReturningEarly)
                {
                    if (sim.OnSchoolTrip) lot.ReturnFromSchoolActivity(sim.ObjectId);
                    if (trip.Walk != null && sim.Household) lot.StopWalk(sim.ObjectId, trip.Walk.Sequence);
                    school.Trip = null;
                    continue;
                }
            }
            if (trip.Follow && trip.Walk == null && sim.OnSchoolTrip && !sim.ReturningEarly && now < trip.Due)
            {
                if (trip.Together && !all.Any(p => p.Guid == trip.Friend && p.OnSchoolTrip)) continue;
                var classmates = people.Values.Where(p => p.Child && !p.Dead && p.School != null &&
                        p.School.Trip == null && StageOf(p, Span) == PluginYouthStage.Teen && !sims.Any(s => s.Guid == p.Guid))
                    .Select(p => p.Guid).ToArray();
                lot.VisitProm(sim.ObjectId, trip.Friend, classmates);
                continue;
            }
            AdvanceTrip(lot, sims, sim, school, trip, now, promWinner);
        }
    }

    private void AdvanceTrip(IPluginSimulation lot, IReadOnlyList<PluginSimProfile> sims, PluginSimProfile sim, SchoolYear school,
        SchoolOuting trip, int now, uint promWinner)
    {
        if (trip.Walk is { } walk)
        {
            bool Walking(PluginQueuedAction? action) => action?.Sequence == walk.Sequence && action.TargetObjectId == walk.Target;
            if (Walking(sim.CurrentAction) || sim.ActionQueue.Any(Walking)) return;
            school.Trip = null;
            if (sim.X != walk.X || sim.Y != walk.Y || sim.Level != 1 || now >= trip.Due - 20 || !FreeTeen(sim) ||
                !lot.LeaveForSchoolActivity(sim.ObjectId, TripName(trip.Activity), trip.Due)) return;
            school.Trip = trip with { Walk = null };
            return;
        }
        var played = trip.Activity == PromNight && school.Prom;
        if (!played && !sim.ReturningEarly && now < trip.Due)
        {
            if (sim.OnSchoolTrip || sim.YouthStage != PluginYouthStage.Teen ||
                lot.LeaveForSchoolActivity(sim.ObjectId, TripName(trip.Activity), trip.Due)) return;
            school.Trip = null;
            return;
        }
        var returned = lot.ReturnFromSchoolActivity(sim.ObjectId);
        school.Trip = null;
        if (played)
        {
            school.LastNight = now;
            return;
        }
        if (!returned || sim.ReturningEarly) return;
        if (!sim.Household)
        {
            if (trip.Activity == PromNight) school.Prom = true;
            return;
        }
        var guardian = sims.FirstOrDefault(x => x.Guid == school.Guardian && !x.Child);
        var name = sim.Name;
        lot.ChangeMotive(sim.ObjectId, Energy, -15);
        if (trip.Activity == PaperRoute)
        {
            school.LastShift = now;
            var wage = RoutePay(school);
            if (lot.TryPay(wage)) Announce(Thai ? $"{name} ได้รับ §{wage} จากการส่งหนังสือพิมพ์รอบเย็น" : $"{name} earned §{wage} delivering the evening paper.");
            school.Shifts++;
            return;
        }
        lot.ChangeMotive(sim.ObjectId, Social, 25);
        lot.ChangeMotive(sim.ObjectId, Fun, 35);
        school.LastNight = now;
        if (trip.Activity == PromNight)
        {
            school.Prom = true;
            if (promWinner == sim.Guid)
            {
                school.CrownUntil = Today(trip.Due) + 1440;
                context.SetSimAccessory(sim.ObjectId, "gen-coronet", "prom");
                lot.BringHomePromCrown(sim.ObjectId);
                lot.ChangeMotive(sim.ObjectId, Fun, 40);
                Announce(Thai ? $"{name} ได้รับเลือกเป็นราชา/ราชินีงานพรอม!" : $"{name} was voted prom royalty!");
            }
            else if (promWinner == 0)
                Announce(Thai
                    ? trip.Friend != 0 ? $"{name} เต้นรำทุกเพลงยกเว้นเพลงเดียว ต้องมีใครสักคนไปเอาน้ำพุ้นี่นา"
                        : trip.Formal ? $"{name} ได้รางวัลแต่งตัวดีที่สุดในงานพรอม!" : $"{name} อยู่จนถึงการเต้นรำครั้งสุดท้าย"
                    : trip.Friend != 0 ? $"{name} danced every dance but one. Somebody had to get the punch." :
                        trip.Formal ? $"{name} won Best Dressed at prom!" : $"{name} stayed for the very last dance.");
            return;
        }
        if (trip.Activity == SlipAway && guardian != null)
        {
            school.Trust = Math.Max(-2, school.Trust - 2);
            school.GroundedUntil = Today(trip.Due - 120) + 2880;
            lot.AdjustDailyFriendship(sim.ObjectId, guardian.ObjectId, -10);
            lot.TryShowSimBalloon(guardian.ObjectId, PluginBalloonStyle.Speech, spriteId: curfewIcon);
            Announce(Thai ? $"{guardian.Name} เห็นเตียงว่าง {name} จะถูกกักบริเวณพรุ่งนี้" : $"{guardian.Name} noticed the empty bed. {name} is grounded tomorrow.");
            return;
        }
        school.Trust = Math.Min(3, school.Trust + 1);
        if (guardian != null) lot.AdjustDailyFriendship(sim.ObjectId, guardian.ObjectId, 4);
        Announce(Thai
            ? trip.Activity == MovieDate ? $"{name} มีเดตดูภาคต่อแล้ว!" : $"{name} กลับบ้านตรงเวลา"
            : trip.Activity == MovieDate ? $"{name} has a date for the sequel!" : $"{name} made it home on time.");
    }

    private string Graduation(IPluginSimulation lot, Person person, string name)
    {
        if (person.School is not { } school) return Words.GrownUpMessage(name);
        person.School = null;
        if (school.Grade <= 1 && lot.TryPay(500)) return Thai
            ? $"{name} จบการศึกษาด้วยเกียรตินิยมและได้รับทุน §500!"
            : $"{name} graduated with honors and earned a §500 scholarship!";
        return Thai
            ? school.Grade <= 7 ? $"{name} จบการศึกษามัธยมปลายแล้ว!" : $"{name} ออกจากโรงเรียนเพื่อเข้าสู่โลกการทำงาน"
            : school.Grade <= 7 ? $"{name} graduated from high school!" : $"{name} left school for the working world.";
    }
}
