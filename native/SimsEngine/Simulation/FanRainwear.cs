namespace SimsEngine.Simulation;

public readonly record struct FanRaincoat(int Coat, int Colour, string Suit, string Texture)
{
    public int Code => 10 * Coat + Colour;
}

public static class FanRainwear
{
    public const short Outfit = 61;
    public const short UmbrellaPreviewOutfit = 62;
    public const int CoatField = 240;
    public const int UmbrellaField = 241;
    public const int ClothingTypeRaincoat = 6;
    public const int ClothingTypeUmbrella = 7;
    public const int Colours = 6;
    public const int TryOnBase = 100;

    private const int Trench = 1;
    private const int Anorak = 2;
    private const int Cape = 3;
    private const int Slicker = 4;

    public static readonly string[] UmbrellaSuits =
    [
        "", "suit-seasons-umbrella-yellow", "suit-seasons-umbrella-striped", "suit-seasons-umbrella",
        "suit-seasons-umbrella-navy", "suit-seasons-umbrella-red", "suit-seasons-umbrella-green", "suit-seasons-umbrella-white",
        "suit-seasons-umbrella-polka", "suit-seasons-umbrella-tartan", "suit-seasons-umbrella-floral",
        "suit-seasons-umbrella-rainbow", "suit-seasons-umbrella-bubble", "suit-seasons-umbrella-duck",
    ];

    public sealed record Wearer(uint Guid, bool Child, bool Female, string Body, string Skin, short OwnedCode, short TryOnOffset);

    public interface ICatalog
    {
        bool HasSuit(string name);
        bool HasTexture(string name);
    }

    public sealed class Catalog(Func<string, bool> hasSuit, Func<string, bool> hasTexture) : ICatalog
    {
        public bool HasSuit(string name) => hasSuit(name);
        public bool HasTexture(string name) => hasTexture(name);
    }

    public static Wearer WearerOf(XPerson person)
    {
        var age = person[PersonData.PersonAge];
        var bodyName = person.SavedCharacter?.Parts.Count > 0 ? person.SavedCharacter.Parts[0].Item1 : "";
        var skin = person[PersonData.SkinColor] switch { 2 => "drk", 3 => "med", _ => "lgt" };
        return new Wearer(unchecked((uint)(person.TypeRecord?.Key ?? 0)), age is > 0 and < 18, (person[PersonData.Gender] & 1) != 0,
            BodyFit(bodyName), skin, person.PersonData[CoatField], person[PersonData.CostumeTrunkOffsetHouseParty]);
    }

    public static string BodyFit(string appearance)
    {
        var comma = appearance.IndexOf(',');
        var stem = (comma >= 0 ? appearance[..comma] : appearance).Trim();
        if (stem.EndsWith(".apr", StringComparison.OrdinalIgnoreCase)) stem = stem[..^4];
        var underscore = stem.IndexOf('_');
        if (underscore >= 0) stem = stem[..underscore];
        if (stem.EndsWith("fat", StringComparison.OrdinalIgnoreCase)) return "fat";
        if (stem.EndsWith("skn", StringComparison.OrdinalIgnoreCase)) return "skn";
        return "fit";
    }

    public static bool Fits(int coat, bool child) => child ? coat is Anorak or Slicker : coat is >= Trench and <= Cape;

    public static FanRaincoat? Resolve(Wearer wearer, ICatalog catalog)
    {
        var (coat, colour) = Choice(wearer);
        int[] order = [coat, Anorak, Trench, Cape, Slicker];
        int[] colours = [colour, (colour - 1) % 3 + 1, 1];
        for (var i = 0; i < order.Length; i++)
        {
            var candidate = order[i];
            if (!Fits(candidate, wearer.Child) || i > 0 && candidate == coat) continue;
            foreach (var shade in colours)
                if (Exact(wearer, catalog, candidate, shade) is { } found)
                    return found;
        }
        return null;
    }

    public static IReadOnlyList<int> InstalledCodes(Wearer wearer, ICatalog catalog)
    {
        var codes = new List<int>();
        for (var coat = Trench; coat <= Slicker; coat++)
        {
            if (!Fits(coat, wearer.Child)) continue;
            for (var colour = 1; colour <= Colours; colour++)
                if (Exact(wearer, catalog, coat, colour) is not null)
                    codes.Add(10 * coat + colour);
        }
        return codes;
    }

    public static short TryOnOffsetAfterChange(short previous) => previous >= TryOnBase ? previous : (short)0;

    private static (int Coat, int Colour) Choice(Wearer wearer)
    {
        var hash = Hash32(wearer.Guid);
        var coat = wearer.Child ? (hash & 1) != 0 ? Slicker : Anorak : 1 + (int)(hash % 3);
        var colour = 1 + (int)((hash >> 8) % Colours);
        foreach (var code in new[] { (int)wearer.OwnedCode, wearer.TryOnOffset - TryOnBase })
        {
            if (code is < 10 or > 49 || !Fits(code / 10, wearer.Child)) continue;
            coat = code / 10;
            if (code % 10 is >= 1 and <= Colours) colour = code % 10;
        }
        return (coat, colour);
    }

    private static FanRaincoat? Exact(Wearer wearer, ICatalog catalog, int coat, int colour)
    {
        var suit = Suit(wearer, catalog, coat, wearer.Child ? "chd" : wearer.Body)
            ?? Suit(wearer, catalog, coat, wearer.Child ? "chd" : "fit");
        if (suit is null) return null;
        var shared = suit[..Math.Min(16, suit.Length)];
        foreach (var stem in new[] { suit, shared })
        foreach (var tone in new[] { wearer.Skin, "" })
        {
            var texture = $"{stem}{tone}_{colour}";
            if (catalog.HasTexture(texture)) return new FanRaincoat(coat, colour, suit, texture);
        }
        return null;
    }

    private static string? Suit(Wearer wearer, ICatalog catalog, int coat, string body)
    {
        var age = wearer.Child ? 'c' : 'a';
        foreach (var gender in new[] { wearer.Female ? 'f' : 'm', 'u' })
        {
            var name = $"seasons-rain{coat}-{gender}{age}{body}";
            if (catalog.HasSuit(name)) return name;
        }
        return null;
    }

    private static uint Hash32(uint x)
    {
        unchecked
        {
            x ^= x >> 16;
            x *= 0x7feb352d;
            x ^= x >> 15;
            x *= 0x846ca68b;
            x ^= x >> 16;
            return x;
        }
    }
}
