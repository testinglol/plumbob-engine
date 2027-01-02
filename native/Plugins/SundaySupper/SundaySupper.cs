using SimsNative.Plugins;

public sealed class SundaySupper : ISimsPlugin, IPluginProductArt
{
    private const uint Plate = 0xbf62f653, Platter = 0x15866694;
    private const uint BakersOven = 0x68897ff8, ToasterOven = 0xad08fdc0;

    private enum Method { Stovetop, Bake, Roast }

    private sealed record Recipe(string Key, string Name, int Skill, uint Art, Method Method = Method.Stovetop)
    {
        public bool Accepts(uint guid) => Method switch
        {
            Method.Roast => guid == BakersOven,
            Method.Bake => guid is BakersOven or ToasterOven,
            _ => Range(guid)
        };
    }
    private static readonly Recipe[] Recipes =
    [
        new("chili", "Garden Chili", 0, 0xea4d0001),
        new("pancakes", "Blueberry Pancakes", 100, 0xea4d0006),
        new("pasta", "Spaghetti and Meatballs", 200, 0xea4d0002),
        new("shortcake", "Strawberry Shortcake", 300, 0xea4d0005, Method.Bake),
        new("salmon", "Lemon Salmon", 400, 0xea4d0007),
        new("turkey", "Roast Turkey", 500, 0xea4d0003, Method.Roast),
        new("risotto", "Wild Mushroom Risotto", 600, 0xea4d0008),
        new("chocolate", "Chocolate Cherry Cake", 700, 0xea4d0004, Method.Bake),
        new("crepes", "Orange Crêpes", 800, 0xea4d0009),
        new("lobster", "Butter Poached Lobster", 900, 0xea4d000a),
        new("tart", "Caramel Apple Tart", 1000, 0xea4d000b, Method.Bake)
    ];
    private IPluginContext context = null!;
    private IPluginSimulation Lot => context.Simulation;
    private bool Thai => context.LanguageCode == 19;

    public void Initialize(IPluginContext context) => this.context = context;

    private string DishName(Recipe recipe) => !Thai ? recipe.Name : recipe.Key switch
    {
        "chili" => "ชิลีสวนผัก",
        "pancakes" => "แพนเค้กบลูเบอร์รี่",
        "pasta" => "สปาเกตตีลูกชิ้น",
        "shortcake" => "ชอร์ตเค้กสตรอว์เบอร์รี่",
        "salmon" => "แซลมอนมะนาว",
        "turkey" => "ไก่งวงย่าง",
        "risotto" => "ริซอตโต้เห็ดป่า",
        "chocolate" => "เค้กช็อกโกแลตเชอร์รี่",
        "crepes" => "เครปส้ม",
        "lobster" => "ล็อบสเตอร์ต้มเนย",
        "tart" => "ทาร์ตแอปเปิลคาราเมล",
        _ => recipe.Name
    };

    private readonly HashSet<short> guests = [];
    private int rounds, elapsed;

    public void OnWorldLoaded()
    {
        guests.Clear();
        foreach (var recipe in Recipes)
        {
            const string file = "Downloads/local.supper/local.supper.bcf";
            if (!context.RegisterObjectGesture(recipe.Art, "a2o-counter-foodprep", file, recipe.Key + "-prep", additive: true) ||
                recipe.Method == Method.Stovetop &&
                !context.RegisterObjectGesture(recipe.Art, "a2o-stove-cook", file, recipe.Key + "-cook", additive: true))
                throw new InvalidDataException($"Missing cooking art for {recipe.Name}");
            void Use(string source, string replacement)
            {
                if (!context.RegisterObjectAccessory(recipe.Art, source, replacement))
                    throw new InvalidDataException($"Missing utensil binding for {recipe.Name}");
            }
            if (recipe.Key is "chocolate" or "shortcake" or "pancakes" or "crepes")
                Use("suit-knife", "suit-spoon");
            if (recipe.Key is "pancakes" or "crepes" or "salmon")
                Use("suit-spoon", "suit-spatula-left");
            if (recipe.Key is "chili" or "risotto")
            {
                Use("suit-fork", "suit-spoon");
                Use("suit-butterknife", "NONE");
            }
        }
    }

    private static bool Range(uint guid) => guid is 0xeb686709 or 0xff9f18e0 or 0xf2010049 or 0xe542c148 or
        0x882480a6 or 0x404ee381 or 0x77920ca4 or 0x9fa361b2;

    public bool? AllowsCookingAppliance(uint art, uint applianceGuid) =>
        Recipes.FirstOrDefault(r => r.Art == art)?.Accepts(applianceGuid);

    private bool Available(PluginObject item, int level)
    {
        if (item.RepairState != 0 || item.Level != level) return false;
        if (item.Guid != BakersOven) return item.CookValue > 0;
        return item.UseCount == 0 && item.AttributeCount >= 3 && item.PrimaryAttribute == 0 &&
            context.GetObjectAttribute(item.ObjectId, 1) == 0 && context.GetObjectAttribute(item.ObjectId, 2) == 0;
    }

    private Recipe[] Menu(int level, int skill)
    {
        var appliances = Lot.Objects.Where(o => Available(o, level)).Select(o => o.Guid).Distinct().ToArray();
        return Recipes.Where(r => skill >= r.Skill && appliances.Any(r.Accepts)).ToArray();
    }

    private static bool Fridge(uint guid) => guid is 0x675c18af or 0x42c078b3 or 0xb94755df or 0xcdd887b1 or 0x849207af;

    private IEnumerable<(PluginMenuEntry Entry, PluginInteraction Action, string Verb, Recipe Dish)> Options(short simId, PluginObject target)
    {
        if (!Fridge(target.Guid) || target.RepairState != 0 || Lot.AwayLot || Lot.SimlessBuildMode) yield break;
        var sim = Lot.AllSims.FirstOrDefault(s => s.ObjectId == simId);
        if (sim is not { Household: true, Child: false, Dog: false, Cat: false, Asleep: false, AtWorkOrSchool: false }) yield break;
        var dishes = Menu(target.Level, sim.Cooking);
        if (dishes.Length == 0) yield break;
        var choices = Lot.GetInteractions(simId, target.ObjectId);
        foreach (var group in new[] { false, true })
        {
            var verb = group ? "Serve" : "Cook";
            var native = group ? "Serve Meal" : "Have A Meal";
            var cost = group ? 20 : 10;
            var displayVerb = Thai ? group ? "เสิร์ฟ" : "ทำ" : verb;
            var action = choices.FirstOrDefault(a => !a.Global && string.Equals(a.EnglishName ?? a.Name, native, StringComparison.OrdinalIgnoreCase));
            if (action == null || Lot.HouseholdFunds < cost) continue;
            foreach (var dish in dishes)
            {
                var section = Thai
                    ? dish.Key switch
                    {
                        "shortcake" or "chocolate" or "crepes" or "tart" => "ของหวาน.../",
                        "salmon" or "lobster" => "อาหารทะเล.../",
                        _ => ""
                    }
                    : dish.Key switch
                    {
                        "shortcake" or "chocolate" or "crepes" or "tart" => "Desserts.../",
                        "salmon" or "lobster" => "Seafood.../",
                        _ => ""
                    };
                yield return (new((group ? "serve-" : "cook-") + dish.Key, $"{displayVerb}.../{section}{DishName(dish)} (§{cost})"), action, verb, dish);
            }
        }
    }

    private PluginInteraction? Serving(short sim, PluginObject food) =>
        Lot.GetInteractions(sim, food.ObjectId).FirstOrDefault(a => !a.Global && a.Id == 0 && a.Param0 == food.ObjectId);

    private bool Ready(short sim, PluginObject target) =>
        target.Guid == Platter && Recipes.Any(r => r.Art == target.ProductArt) &&
        !Lot.AwayLot && !Lot.SimlessBuildMode && target.ContainerId > 0 &&
        Lot.Objects.Any(o => o.ObjectId == target.ContainerId && !o.IsPerson && !Range(o.Guid) && o.Guid is not (BakersOven or ToasterOven)) &&
        context.GetObjectAttribute(target.ObjectId, 2) > 0 && Serving(sim, target) != null;

    public IEnumerable<PluginMenuEntry> GetMenuEntries(short simId, PluginObject target)
    {
        if (Ready(simId, target))
            yield return new("family", Thai ? "เรียกครอบครัวมาทานข้าวเย็น" : "Call Family to Dinner");
        foreach (var option in Options(simId, target)) yield return option.Entry;
    }

    private static bool CanJoin(PluginSimProfile sim) => sim.Household && !sim.Dog && !sim.Cat &&
        !sim.Asleep && !sim.AtWorkOrSchool && sim.YouthStage != PluginYouthStage.Toddler &&
        !sim.ActionQueue.Any(a => a.TargetGuid is Plate or Platter) && sim.CurrentAction?.TargetGuid is not (Plate or Platter);

    private void Dinner(short caller, PluginObject target)
    {
        var items = Lot.Objects;
        if (items.FirstOrDefault(o => o.ObjectId == target.ContainerId) is not { } surface) return;
        var table = items.Where(o => !o.IsPerson && o.LeadObjectId == surface.LeadObjectId && o.Level == target.Level)
            .Select(o => o.ObjectId).ToHashSet();
        var dishes = items.Where(o => o.Guid == Platter && Recipes.Any(r => r.Art == o.ProductArt) && table.Contains(o.ContainerId) &&
            (o.ObjectId == target.ObjectId || Serving(caller, o) != null))
            .OrderBy(o => o.ObjectId != target.ObjectId).ToArray();
        if (dishes.Length == 0) return;
        var available = dishes.Select(d => (int)context.GetObjectAttribute(d.ObjectId, 2)).ToArray();
        guests.Clear();
        elapsed = rounds = 0;
        var index = 0;
        var family = Lot.AllSims.Where(CanJoin).OrderBy(s => s.ObjectId != caller).ToArray();
        foreach (var sim in family)
        {
            for (var attempt = 0; attempt < dishes.Length; attempt++)
            {
                var slot = index++ % dishes.Length;
                var food = dishes[slot];
                if (available[slot] < 1 || Serving(sim.ObjectId, food) is not { } entry ||
                    !Lot.TryQueueInteraction(sim.ObjectId, food.ObjectId, entry.Id, entry.Param0, entry.Global)) continue;
                guests.Add(sim.ObjectId);
                available[slot]--;
                break;
            }
        }
    }

    public void OnMenuEntry(short simId, PluginObject target, string entryId)
    {
        if (entryId == "family" && Ready(simId, target))
        {
            Dinner(simId, target);
            return;
        }
        foreach (var option in Options(simId, target))
            if (option.Entry.Id == entryId)
            {
                var dish = option.Dish;
                var actionTitle = Thai
                    ? $"{(option.Verb == "Serve" ? "เสิร์ฟ" : "ทำ")} {DishName(dish)}"
                    : $"{option.Verb} {dish.Name}";
                if (Lot.QueueNamedInteraction(simId, target.ObjectId, option.Action, actionTitle) is int sequence)
                    context.Values[Order(simId, sequence)] = option.Verb == "Serve" ? "serve-" + dish.Key : dish.Key;
                return;
            }
    }

    private string Order(short simId, int sequence) => $"order.{Lot.House}.{simId}.{sequence}";

    private Recipe? OrderedRecipe(short simId, int sequence, out bool serving)
    {
        serving = false;
        if (!context.Values.TryGetValue(Order(simId, sequence), out var value)) return null;
        serving = value.StartsWith("serve-", StringComparison.Ordinal);
        var key = serving ? value[6..] : value;
        return Recipes.FirstOrDefault(r => r.Key == key);
    }

    public PluginProductIcon ActionIcon(short actorId, int sequence, uint targetGuid, uint targetArt)
    {
        if (Fridge(targetGuid))
        {
            if (OrderedRecipe(actorId, sequence, out var serving) is not { } recipe) return default;
            return new(recipe.Art, (ushort)(serving ? 226 : 112));
        }
        if (targetGuid is not (Plate or Platter) || !Recipes.Any(r => r.Art == targetArt)) return default;
        return new(targetArt, (ushort)(targetGuid == Platter ? 226 : 112));
    }

    public void OnTick(long update)
    {
        if (guests.Count > 1 && ++elapsed % 30 == 0)
        {
            var diners = Lot.AllSims.Where(s => guests.Contains(s.ObjectId) &&
                (s.CurrentAction?.TargetGuid is Plate or Platter || s.ActionQueue.Any(a => a.TargetGuid is Plate or Platter))).ToArray();
            var seated = diners.Where(s => s.Sitting && s.CurrentAction?.TargetGuid == Plate).OrderBy(s => s.ObjectId).ToArray();
            if (seated.Length > 1 && Lot.TryDinnerTopic(seated[rounds % seated.Length].ObjectId,
                seated[(rounds + 1) % seated.Length].ObjectId, rounds)) rounds++;
            if (diners.Length < 2 || elapsed >= 3000) guests.Clear();
        }
        if (update % 30 != 0 || context.Values.Count == 0) return;
        var prefix = $"order.{Lot.House}.";
        var pending = context.Values.Keys.Where(k => k.StartsWith(prefix, StringComparison.Ordinal)).ToHashSet();
        if (pending.Count == 0) return;
        foreach (var sim in Lot.AllSims)
        {
            if (sim.CurrentAction is { } current) pending.Remove(Order(sim.ObjectId, current.Sequence));
            foreach (var queued in sim.ActionQueue) pending.Remove(Order(sim.ObjectId, queued.Sequence));
        }
        foreach (var key in pending) context.Values.Remove(key);
    }

    public uint ProductArt(short actorId, uint sourceGuid, uint sourceArt, uint productGuid)
    {
        if (productGuid is not (Plate or Platter)) return 0;
        if (productGuid == Plate && sourceGuid == Platter)
            return Recipes.Any(r => r.Art == sourceArt) ? sourceArt : 0;
        if (!Fridge(sourceGuid)) return 0;
        var sim = Lot.AllSims.FirstOrDefault(s => s.ObjectId == actorId);
        if (sim is not { Household: true, Child: false, CurrentAction: { } action } || action.TargetGuid != sourceGuid) return 0;
        if (OrderedRecipe(actorId, action.Sequence, out _) is { } recipe)
            return recipe.Skill <= sim.Cooking ? recipe.Art : 0;
        if (!action.Autonomous) return 0;
        var dishes = Menu(sim.Level, sim.Cooking);
        var count = dishes.Length;
        if (count == 0) return 0;
        var index = context.Values.TryGetValue("next", out var value) && int.TryParse(value, out var last) && last >= 0 ? last % count : 0;
        context.Values["next"] = (index + 1).ToString();
        return dishes[index].Art;
    }
}
