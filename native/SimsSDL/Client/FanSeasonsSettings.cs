using System.Globalization;
using System.Text.Json;
using SimsSDL.Core;

namespace SimsSDL;

internal sealed class FanSeasonsSettings
{
    public const string PanelId = "fan-seasons-options";
    private const string MarkerFile = "expansionpack8/seasonscareers.iff";
    private static readonly int[] Lengths = [7, 14, 21, 28, 35, 42];

    private sealed record Stored(bool Seasons = true, bool Weather = true, int SeasonLength = 7, bool Holidays = true);

    private readonly string _path;
    private Stored _values;

    private FanSeasonsSettings(string dataRoot)
    {
        _path = Path.Combine(dataRoot, "Settings", "fan-seasons.json");
        _values = Read(_path);
    }

    public static bool Applies(ContentPack pack) =>
        pack.Manifest.IsGameFolderOverlay && pack.Assets.ContainsKey(MarkerFile);

    public static IReadOnlyList<PackOptionsPageDeclaration>? OptionsPages(ContentPack pack) =>
        pack.Manifest.OptionsPages ?? (Applies(pack) ? [Page] : null);

    public static FanSeasonsSettings? For(GameContent content, string dataRoot) =>
        content.Packs.Ordered.FirstOrDefault(Applies) is { } pack ? Load(dataRoot, pack.Manifest.Id) : null;

    public static FanSeasonsSettings Load(string dataRoot, string packId) => new(dataRoot) { PackId = packId };

    public string PackId { get; private init; } = "";

    public static PackOptionsPageDeclaration Page { get; } = new(
        "play",
        PanelId,
        [
            new("seasons", "Seasons", "toggle-seasons",
                PopupTitle: "About Seasons",
                PopupBody: "When off, it is always summer: no falling leaves, no snow and no weather."),
            new("weather", "Weather", "toggle-weather",
                PopupTitle: "About Weather",
                PopupBody: "When off, the skies stay dry: no rain, snow or thunderstorms."),
            new("holidays", "Weekend Holidays", "toggle-holidays",
                PopupTitle: "About Weekend Holidays",
                PopupBody: "When off, Sims get no weekend days off from work and school."),
            new("seasonLength", "Days per Season", Kind: "stepper", DefaultValue: "7",
                Choices: Lengths.Select(static days => new PackOptionsChoiceDeclaration(
                    days.ToString(CultureInfo.InvariantCulture),
                    days == 7 ? "1 Week" : $"{days / 7} Weeks",
                    "length-" + days.ToString(CultureInfo.InvariantCulture))).ToArray(),
                PopupTitle: "About Days per Season",
                PopupBody: "Sets how many Sim days each season lasts, from one week to six."),
        ]);

    public IReadOnlyDictionary<string, string> Values => new Dictionary<string, string>(StringComparer.Ordinal)
    {
        ["seasons"] = _values.Seasons ? "on" : "off",
        ["weather"] = _values.Weather ? "on" : "off",
        ["holidays"] = _values.Holidays ? "on" : "off",
        ["seasonLength"] = _values.SeasonLength.ToString(CultureInfo.InvariantCulture),
    };

    public Dictionary<string, object?> Request => new()
    {
        ["seasons"] = _values.Seasons,
        ["weather"] = _values.Weather,
        ["seasonLength"] = _values.SeasonLength,
        ["holidays"] = _values.Holidays,
    };

    public bool Apply(string action)
    {
        var next = action switch
        {
            "toggle-seasons" => _values with { Seasons = !_values.Seasons },
            "toggle-weather" => _values with { Weather = !_values.Weather },
            "toggle-holidays" => _values with { Holidays = !_values.Holidays },
            _ when action.StartsWith("length-", StringComparison.Ordinal) &&
                   int.TryParse(action["length-".Length..], NumberStyles.None, CultureInfo.InvariantCulture, out int days) &&
                   Lengths.Contains(days) => _values with { SeasonLength = days },
            _ => null,
        };
        if (next is null || next == _values) return false;
        _values = next;
        try
        {
            Directory.CreateDirectory(Path.GetDirectoryName(_path)!);
            File.WriteAllBytes(_path, JsonSerializer.SerializeToUtf8Bytes(_values));
        }
        catch (Exception error) when (error is IOException or UnauthorizedAccessException)
        {
        }
        return true;
    }

    private static Stored Read(string path)
    {
        try
        {
            var stored = JsonSerializer.Deserialize<Stored>(File.ReadAllBytes(path)) ?? new Stored();
            return Lengths.Contains(stored.SeasonLength) ? stored : stored with { SeasonLength = 7 };
        }
        catch (Exception error) when (error is IOException or UnauthorizedAccessException or JsonException)
        {
            return new Stored();
        }
    }
}
