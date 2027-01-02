using SimsNative.Plugins;

namespace Local.Generations;

public sealed partial class GenerationsPlugin
{
    private int curfewIcon;

    private void RegisterYouthIcons()
    {
        curfewIcon = context.TryRegisterBalloonIcon(16851, StoryIcons.Curfew) ? 16851 : IdeaSprite;
    }

    internal sealed record YouthWords(string Toddler, string Teen, string Peek, string Curfew)
    {
        public static YouthWords For(int language) => language switch
        {
            3 => new("Bambin", "Ado", "Jouer à coucou", "Discuter du couvre-feu"),
            4 => new("Kleinkind", "Teenager", "Guckguck spielen", "Ausgehzeit besprechen"),
            5 => new("Bebè", "Adolescente", "Gioca a cucù", "Discuti l'orario di rientro"),
            6 => new("Peque", "Adolescente", "Jugar al cucú", "Negociar la hora de volver"),
            7 => new("Peuter", "Tiener", "Kiekeboe spelen", "Thuiskomst bespreken"),
            8 => new("Tumling", "Teenager", "Lege tittebøh", "Aftal hjemkomst"),
            9 => new("Småbarn", "Tonåring", "Leka tittut", "Prata om hemkomst"),
            10 => new("Småbarn", "Tenåring", "Leke titt-tei", "Avtale innetid"),
            11 => new("Taapero", "Teini", "Leiki kukkuuta", "Sovi kotiintuloajasta"),
            14 => new("Criança pequena", "Adolescente", "Brincar de cadê", "Negociar horário de volta"),
            19 => new("เด็กหัดเดิน", "วัยรุ่น", "เล่นจ๊ะเอ๋", "คุยเรื่องเวลาเข้าบ้าน"),
            _ => new("Toddler", "Teen", "Play Peekaboo", "Talk About Curfew")
        };
    }

    private YouthWords YouthText => YouthWords.For(context.LanguageCode);

    private static PluginYouthStage StageOf(Person person, Lifespan span) =>
        !person.Child ? PluginYouthStage.Child :
        person.Days >= span.TeenStart ? PluginYouthStage.Teen :
        person.FromCrib && person.Days < span.SchoolStart ? PluginYouthStage.Toddler : PluginYouthStage.Child;

    private static int StageEnd(Person person, Lifespan span) =>
        !person.Child ? span.ElderStart : StageOf(person, span) switch
        {
            PluginYouthStage.Toddler => span.SchoolStart,
            PluginYouthStage.Teen => span.ChildDays,
            _ => span.TeenStart
        };

    private static int StageStart(Person person, Lifespan span) => StageOf(person, span) switch
    {
        PluginYouthStage.Teen => span.TeenStart,
        PluginYouthStage.Child when person.FromCrib || person.Days >= span.SchoolStart => span.SchoolStart,
        _ => 0
    };

    private static int ResizeYouth(Person person, Lifespan previous, Lifespan next)
    {
        var start = StageStart(person, previous);
        var end = StageEnd(person, previous);
        var (first, last) = StageOf(person, previous) switch
        {
            PluginYouthStage.Toddler => (0, next.SchoolStart),
            PluginYouthStage.Teen => (next.TeenStart, next.ChildDays),
            _ => (next.SchoolStart, next.TeenStart)
        };
        return first + (person.Days - start) * (last - first) / (end - start);
    }

    private string NextBirthday(Person person, int left)
    {
        if (!person.Child || left <= 1 || StageOf(person, Span) == PluginYouthStage.Teen)
            return Words.Next(person.Child, person.Elder, left);
        var next = StageOf(person, Span) == PluginYouthStage.Toddler ? Words.Child : YouthText.Teen;
        var days = Words.Count(left);
        return context.LanguageCode switch
        {
            3 => $"{next} dans {days}",
            4 => $"{next} in {days}",
            5 => $"{next} tra {days}",
            6 => $"{next} en {days}",
            7 => $"{next} over {days}",
            8 or 9 or 10 => $"{next} om {days}",
            11 => $"{next} · {days}",
            14 => $"{next} em {days}",
            19 => $"{next} ในอีก {days}",
            _ => $"{next} in {days}"
        };
    }

    private static string ToddlerOutfit(int clothes) =>
        "downloads/local.generations/gen-dungarees" + (clothes == 0 ? "" : "#" + clothes);

    private static int TeenStyle(PluginSimProfile sim, SchoolYear? school)
    {
        if (school?.EverydayLook is >= 0 and <= 3) return school.EverydayLook.Value;
        var alternate = (sim.Guid ^ sim.Guid >> 13) % 3 == 0;
        return sim.Gender == 0 ? alternate ? 3 : 1 : alternate ? 0 : 2;
    }

    private static string TeenOutfit(int style) =>
        "downloads/local.generations/gen-varsity" + (style == 0 ? "" : "#" + style);

    private void ApplyYouth(PluginSimProfile sim, PluginYouthStage stage, bool celebrate, Person person)
    {
        var outfit = stage switch
        {
            PluginYouthStage.Toddler => ToddlerOutfit(person.Clothes),
            PluginYouthStage.Teen => TeenOutfit(TeenStyle(sim, person.School)),
            _ => null
        };
        context.SetYouthStage(sim.ObjectId, stage, outfit, celebrate);
        context.Simulation.SetHairStyle(sim.ObjectId, stage == PluginYouthStage.Toddler ? null : person.Hair ?? person.School?.Hair);
        if (stage != PluginYouthStage.Toddler) return;
        var lot = context.Simulation;
        person.WagonLessons = lot.ToddlerSteps(sim.ObjectId, person.WagonLessons);
        if (!person.CanWalk && (lot.TookLesson(sim.ObjectId, PluginToddlerAction.Walk) ||
            person.WagonLessons == 3 && lot.ToddlerPlaying(sim.ObjectId) == null))
        {
            person.CanWalk = true;
            Learned("first-steps");
        }
        if (!person.CanTalk && lot.TookLesson(sim.ObjectId, PluginToddlerAction.Words))
        {
            person.CanTalk = true;
            Learned("first-words");
        }
        context.SetToddlerWalking(sim.ObjectId, person.CanWalk);
        var learning = person.PottyLessons < 3;
        (person.PottyLessons, person.KnowsRhyme) = lot.ToddlerSkills(sim.ObjectId, person.PottyLessons, person.KnowsRhyme);
        if (learning && person.PottyLessons == 3) Learned("potty");

        void Learned(string lesson)
        {
            if (lot.CarriedToddlers.FirstOrDefault(p => p.Toddler == sim.ObjectId) is { } pair &&
                lot.AllSims.FirstOrDefault(s => s.ObjectId == pair.Holder) is { } teacher)
            {
                SharedMemory(teacher.Guid, sim.Guid, lesson);
                lot.TryShowSimMemory(teacher.ObjectId, sim.Guid, 48);
            }
            lot.TryShowSimBalloon(sim.ObjectId, PluginBalloonStyle.Thought, spriteId: IdeaSprite, durationTicks: 48);
        }
    }

    private string AgeLabel(Person person)
    {
        var words = Words;
        var label = StageOf(person, Span) switch
        {
            PluginYouthStage.Toddler => YouthText.Toddler,
            PluginYouthStage.Teen => YouthText.Teen,
            _ => person.Child ? words.Child : person.Elder ? words.Elder : words.Adult
        };
        return !Aging ? label : words.Age.Replace("{stage}", label).Replace("{days}", words.Count(person.Days));
    }

    private IEnumerable<(PluginMenuEntry Menu, PluginInteraction Interaction, string Label, uint Actor)> YouthActivities(short simId, PluginObject target)
    {
        var lot = context.Simulation;
        if (!target.IsPerson || simId == target.ObjectId || lot.AwayLot || lot.SimlessBuildMode || lot.House <= 0) yield break;
        var sims = lot.AllSims;
        var actor = sims.FirstOrDefault(sim => sim.ObjectId == simId);
        var partner = sims.FirstOrDefault(sim => sim.ObjectId == target.ObjectId);
        if (actor is not { Household: true, Child: false, Dog: false, Cat: false, AtWorkOrSchool: false, Asleep: false } ||
            partner is not { Household: true, Child: true, Dog: false, Cat: false, AtWorkOrSchool: false, Asleep: false } ||
            dying.ContainsKey(actor.Guid) || !PeopleStore.Read(context.NeighborhoodValues).TryGetValue(partner.Guid, out var person))
            yield break;
        if (lot.CarriedToddlers.Any(pair => pair.Toddler == partner.ObjectId || pair.Holder == simId)) yield break;
        if (StageOf(person, Span) != PluginYouthStage.Teen ||
            lot.GetInteractions(simId, partner.ObjectId).FirstOrDefault(item => item.Id == TellJoke && !item.Global) is not { } choice)
            yield break;
        yield return (new PluginMenuEntry("curfew", EnglishMenus ? "Talk.../About Curfew" : $"{Words.Family}.../{YouthText.Curfew}"), choice, YouthText.Curfew, actor.Guid);
    }

    private IEnumerable<PluginMenuEntry> YouthRequests(short simId, PluginObject target)
    {
        if (!target.IsPerson || simId == target.ObjectId) yield break;
        var lot = context.Simulation;
        if (!lot.AllSims.Any(sim => sim.ObjectId == simId && sim.Child && sim.YouthStage == PluginYouthStage.Teen))
            yield break;
        var young = lot.Objects.FirstOrDefault(item => item.ObjectId == simId);
        if (young == null) yield break;
        foreach (var choice in YouthActivities(target.ObjectId, young))
            yield return new PluginMenuEntry("ask-" + choice.Menu.Id, EnglishMenus ? "Ask.../To Stay Out Later" : choice.Menu.Name);
    }

    private void BindYouth(short actor, short child, Visit visit)
    {
        const string resource = "downloads/local.generations/youth.bcf";
        context.BindSocialGesture(actor, child, visit.Sequence, false, "a2c-joker1-tell", resource, "gen-curfew");
        foreach (var answer in new[] { "listen", "respond-positive", "respond-negative" })
            context.BindSocialGesture(actor, child, visit.Sequence, true, "c2a-jokee1-" + answer, resource, "gen-five-more-minutes");
    }
}
