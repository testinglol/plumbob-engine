using System.Text.Json;
using System.Text.RegularExpressions;
using SimsSDL.Core;

namespace SimsEngine.Tests.Client;

[Collection("UI rendering")]
public sealed class ThaiUiTextCoverageTests : IDisposable
{
    private static readonly Regex CallStart = new(
        @"\b(Value|Family|Sim|Pick|Camera|BudgetLabel|PanelTip|OptionString|Album|HouseLabel|HouseSize|HousePopup|PeoplePanel|Motive|Career|Fame|Job|Skill|Pet|ReportCard|Interest|BuildTooltip|Lot|Dialog)\s*\(",
        RegexOptions.Compiled);

    private static readonly Regex StringLiteral = new(@"""((?:\\.|[^""\\])*)""", RegexOptions.Compiled);

    private static readonly Regex UiTextLiteral = new(@"UiText\.T\(""((?:\\.|[^""\\])*)""\)", RegexOptions.Compiled);

    public ThaiUiTextCoverageTests() => UiText.Activate(19);

    public void Dispose() => UiText.Activate(1);

    [Fact]
    public void EveryOriginalUIStringsFallbackLiteralHasThai()
    {
        string path = Path.Combine(RepoRoot, "native", "SimsSDL", "UI", "OriginalUIStrings.cs");
        foreach (string literal in FallbackLiterals(File.ReadAllText(path)))
            AssertTranslated(literal);
    }

    [Fact]
    public void EveryUiTextLiteralArgumentHasThai()
    {
        foreach (string file in Directory.EnumerateFiles(Path.Combine(RepoRoot, "native", "SimsSDL"), "*.cs", SearchOption.AllDirectories))
        {
            string source = File.ReadAllText(file);
            foreach (Match match in UiTextLiteral.Matches(source))
            {
                string literal = Decode(match.Groups[1].Value);
                AssertTranslated(literal, Path.GetFileName(file));
            }
        }
    }

    [Fact]
    public void EveryBuiltInPackLabelHasThai()
    {
        foreach (string file in Directory.EnumerateFiles(Path.Combine(RepoRoot, "packs"), "pack.json", SearchOption.AllDirectories))
        {
            using var document = JsonDocument.Parse(File.ReadAllText(file));
            var root = document.RootElement;
            if (root.TryGetProperty("name", out var name) && name.ValueKind == JsonValueKind.String)
                AssertTranslated(name.GetString()!, Path.GetFileName(Path.GetDirectoryName(file)));
            if (!root.TryGetProperty("optionsPages", out var pages) || pages.ValueKind != JsonValueKind.Array)
                continue;
            foreach (var page in pages.EnumerateArray())
            {
                AssertOptionalLabel(page, "title", file);
                if (!page.TryGetProperty("items", out var items) || items.ValueKind != JsonValueKind.Array)
                    continue;
                foreach (var item in items.EnumerateArray())
                {
                    AssertOptionalLabel(item, "label", file);
                    if (!item.TryGetProperty("choices", out var choices) || choices.ValueKind != JsonValueKind.Array)
                        continue;
                    foreach (var choice in choices.EnumerateArray())
                        AssertOptionalLabel(choice, "label", file);
                }
            }
        }
    }

    [Theory]
    [InlineData("Household")]
    [InlineData("Language & Time")]
    [InlineData("Language")]
    [InlineData("Automatic")]
    [InlineData("Use 24-hour time format")]
    [InlineData("Restart Plumbob Engine to change languages.")]
    [InlineData("Day Length")]
    [InlineData("Needs Decay")]
    [InlineData("Click % for Auto")]
    [InlineData("Paused")]
    [InlineData("Search")]
    [InlineData("Search catalog")]
    [InlineData("Searching...")]
    [InlineData("No matches")]
    [InlineData("Catalog unavailable")]
    [InlineData("Family Recipes")]
    [InlineData("Forecast")]
    [InlineData("Build Snowman Here")]
    [InlineData("Wear Winter Coat")]
    [InlineData("Auto Outerwear")]
    [InlineData("Obsessions, crushes & chaos")]
    [InlineData("Family Tree")]
    [InlineData("Senior Prom")]
    [InlineData("Velvet Dress")]
    [InlineData("Tuxedo")]
    [InlineData("All custom content")]
    [InlineData("Folders")]
    [InlineData("21 days")]
    [InlineData("Toggle 3D Grass")]
    [InlineData("Toggle Atmospheric Effects")]
    [InlineData("Grandparent 1")]
    [InlineData("Partner")]
    [InlineData("Only child")]
    [InlineData("Selected relative")]
    [InlineData("morning")]
    [InlineData("afternoon")]
    [InlineData("evening")]
    [InlineData("at night")]
    [InlineData("mild")]
    [InlineData("temperate")]
    [InlineData("harsh")]
    [InlineData("Spring has arrived")]
    [InlineData("One velvet dress waiting at the gym!")]
    public void ImportantEngineUiLabelHasThai(string label) => AssertTranslated(label);

    [Fact]
    public void PluginPanelBoundValuesUseThai()
    {
        var panel = PanelDescription.FromJson(
            "{\"schemaVersion\":1,\"id\":\"p\",\"title\":\"T\",\"frame\":{\"x\":0,\"y\":0,\"width\":300,\"height\":120}," +
            "\"elements\":[{\"id\":\"weather\",\"kind\":\"label\",\"frame\":{\"x\":8,\"y\":8,\"width\":280,\"height\":24},\"binding\":\"weather\"}]}");
        var element = Assert.Single(panel.Elements);
        string english = panel.DisplayText(element, new Dictionary<string, string> { ["weather"] = "Fair skies" });
        Assert.Equal(UiText.T("Fair skies"), english);
        Assert.NotEqual("Fair skies", english);
    }

    [Theory]
    [InlineData("Adjusts interface and camera scale for high-resolution displays. Click the scale readout to reset to automatic scaling. Shortcuts: Ctrl/Cmd +/- and Ctrl/Cmd+0.")]
    [InlineData("Longer days slow the clock while your Sims move at their usual pace. At 2×, they have twice as much time each day.")]
    [InlineData("Choose how quickly your household’s needs drop over time. At 100% they drop at the usual rate. At 0% they stay steady.")]
    [InlineData("Sims get every sixth and seventh day off. Children stay home from school and working Sims get holiday pay. Neighbors have the day off, too.")]
    public void OptionsHelpTextHasThai(string text) => AssertTranslated(text);

    private static void AssertOptionalLabel(JsonElement element, string property, string source)
    {
        if (element.TryGetProperty(property, out var value) && value.ValueKind == JsonValueKind.String)
            AssertTranslated(value.GetString()!, source);
    }

    private static void AssertTranslated(string text, string? source = null)
    {
        if (!text.Any(char.IsAsciiLetter)) return;
        string translated = UiText.T(text);
        Assert.True(
            translated != text && translated.Any(static ch => ch is >= 'ก' and <= '๛'),
            $"Missing Thai translation{(source is null ? string.Empty : " in " + source)} for \"{text}\"");
    }

    private static IEnumerable<string> FallbackLiterals(string source)
    {
        var found = new HashSet<string>(StringComparer.Ordinal);
        int position = 0;
        while (CallStart.Match(source, position) is { Success: true } match)
        {
            int open = match.Index + match.Length - 1;
            int close = MatchingParen(source, open);
            string arguments = source[(open + 1)..close];
            position = close + 1;
            if (!Regex.IsMatch(arguments, @"\b\d+\b")) continue;
            MatchCollection literals = StringLiteral.Matches(arguments);
            if (literals.Count == 0) continue;
            string literal = Decode(literals[^1].Groups[1].Value);
            string method = match.Groups[1].Value;
            if (method == "Pick")
            {
                if (literal is "Leaving?" or "AM" or "PM" || literal.StartsWith("You have chosen to leave", StringComparison.Ordinal))
                    found.Add(literal);
                continue;
            }
            if (literal.Any(char.IsAsciiLetter) && !literal.StartsWith('%') && !literal.StartsWith('$') && !literal.Contains("IFF", StringComparison.Ordinal))
                found.Add(literal);
        }
        return found;
    }

    private static int MatchingParen(string source, int open)
    {
        int depth = 0;
        bool inString = false;
        bool escaped = false;
        for (int index = open; index < source.Length; index++)
        {
            char ch = source[index];
            if (inString)
            {
                if (escaped) escaped = false;
                else if (ch == '\\') escaped = true;
                else if (ch == '"') inString = false;
                continue;
            }
            if (ch == '"') inString = true;
            else if (ch == '(') depth++;
            else if (ch == ')' && --depth == 0) return index;
        }
        throw new InvalidDataException("Unbalanced parentheses in OriginalUIStrings.cs");
    }

    private static string Decode(string escaped) => JsonSerializer.Deserialize<string>($"\"{escaped}\"")!;

    private static string RepoRoot
    {
        get
        {
            var directory = new DirectoryInfo(AppContext.BaseDirectory);
            while (directory is not null)
            {
                if (Directory.Exists(Path.Combine(directory.FullName, "packs")) &&
                    Directory.Exists(Path.Combine(directory.FullName, "native")))
                    return directory.FullName;
                directory = directory.Parent;
            }
            throw new DirectoryNotFoundException("Could not locate repository root");
        }
    }
}
