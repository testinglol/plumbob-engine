using System.Text.Json;
using SimsEngine.Formats;
using SimsEngine.Simulation;
using SimsSDL;
using SimsSDL.Core;
using SimsSDL.UI;
using SimsSimulation;

namespace SimsEngine.Tests.Client;

[Collection("UI rendering")]
public sealed class GameLanguageSettingsTests
{
    [InstalledFact]
    public void PortugueseVisitMenuKeepsFamilyNamesAndFontInputLiteral()
    {
        var game = TestGameLocator.Locate();
        Assert.NotNull(game);
        var content = new GameContent(game, languageCode: 14);
        var font = new SimsBitmapFont(content.Read("UIGraphics/Fonts/variablesans_10.ffn"));
        Assert.Equal("Verão", UiText.T("Summer"));
        Assert.Equal("Summer", Assert.Single(font.WrappedLines("Summer", 200)));
        var action = new SimInteraction(0, 0, false, "Visit.../Summer", plugin: "plumbob.visit", entry: "visit:2");
        var root = Assert.Single(OriginalPieNode.Build([action]));
        Assert.Equal("Visitar...", root.Label);
        var family = Assert.Single(root.Children);
        Assert.Equal("Summer", family.Label);
        Assert.Same(action, family.Action);
    }

    [InstalledTheory]
    [InlineData(14)]
    [InlineData(17)]
    [InlineData(18)]
    public void PlayOptionsUseTheInstalledTranslation(int code)
    {
        var game = TestGameLocator.Locate();
        Assert.NotNull(game);
        var content = new GameContent(game, languageCode: code);
        var strings = new OriginalUIStrings(content);
        var file = IffFile.Open(Path.Combine(game, "GameData", "UIText.iff"));
        var chunk = file.Find(ResourceType.Str, 145);
        Assert.NotNull(chunk);
        var entries = StringTable.Read(file, chunk).Entries.Where(e => e.Language == code).ToArray();
        Assert.Equal(code, content.Language.Code);
        Assert.True(entries.Length > 11);
        Assert.False(string.IsNullOrWhiteSpace(entries[11].Value));
        Assert.Equal(entries[11].Value, strings.OptionString(11, ""));
    }

    [InstalledFact]
    public void ThaiWordSeparatorsDoNotRenderAsUnderscores()
    {
        var game = TestGameLocator.Locate();
        Assert.NotNull(game);
        var content = new GameContent(game, languageCode: 19);
        var font = new SimsBitmapFont(content.Read("UIGraphics/Fonts/variablesans_10.ffn"));
        Assert.Equal("ภาษาไทย", Assert.Single(font.WrappedLines("ภาษา_ไทย", 500)));
        Assert.Equal(new[] { "ภาษา", "ไทย" }, font.WrappedLines("ภาษา_ไทย",
            Math.Max(font.TextWidth("ภาษา"), font.TextWidth("ไทย"))));
        Assert.Equal(font.TextWidth("ภาษาไทย"), font.TextWidth("ภาษา_ไทย"));
        Assert.Equal(font.Rasterize("ภาษาไทย", 255, 255, 255).Rgba,
            font.Rasterize("ภาษา_ไทย", 255, 255, 255).Rgba);
        Assert.Equal("family_name", Assert.Single(font.WrappedLines("family_name", 500)));
        Assert.Equal("เกม The Sims", Assert.Single(font.WrappedLines("เกม_The Sims", 500)));
        Assert.Equal("ผสม 3 อย่าง", Assert.Single(font.WrappedLines("ผสม_3_อย่าง", 500)));
        Assert.Equal(font.TextWidth("เกม The Sims"), font.TextWidth("เกม_The Sims"));
    }

    [InstalledFact]
    public void ThaiInterfaceUsesBundledTranslationForUntranslatedText()
    {
        var game = TestGameLocator.Locate();
        Assert.NotNull(game);
        var content = new GameContent(game, languageCode: 19);
        try
        {
            Assert.NotEqual("Summer", UiText.T("Summer"));
            var strings = new OriginalUIStrings(content);
            Assert.Equal(UiText.T("Cancel"), strings.Family(11, "Cancel"));
            Assert.NotEqual("Cancel", strings.Family(11, "Cancel"));
            var root = Assert.Single(OriginalPieNode.Build([new SimInteraction(0, 0, false, "Greet.../Hug")]));
            Assert.Equal(UiText.T("Greet..."), root.Label);
            Assert.NotEqual("Greet...", root.Label);
            Assert.Equal(UiText.T("Hug"), Assert.Single(root.Children).Label);
        }
        finally
        {
            UiText.Activate(1);
        }
    }

    [Fact]
    public void ThaiTranslationCoversEveryEngineString()
    {
        string directory = Path.Combine(AppContext.BaseDirectory, "lang");
        using var portuguese = JsonDocument.Parse(File.ReadAllText(Path.Combine(directory, "pt-BR.json")));
        using var thai = JsonDocument.Parse(File.ReadAllText(Path.Combine(directory, "th.json")));
        var thaiStrings = thai.RootElement.GetProperty("strings");
        foreach (var property in portuguese.RootElement.GetProperty("strings").EnumerateObject())
        {
            Assert.True(thaiStrings.TryGetProperty(property.Name, out var value), property.Name);
            Assert.Contains(value.GetString()!, static ch => ch is >= 'ก' and <= '๛');
        }
        var englishPatterns = portuguese.RootElement.GetProperty("patterns").EnumerateArray()
            .Select(static item => item.GetProperty("match").GetString()).ToArray();
        var thaiPatterns = thai.RootElement.GetProperty("patterns").EnumerateArray()
            .Select(static item => item.GetProperty("match").GetString()).ToArray();
        Assert.Equal(englishPatterns, thaiPatterns);
    }

    [InstalledFact]
    public void PlayableLotUsesTheSelectedLanguageForDialogsAndScripts()
    {
        var game = E2E.E2EHarness.RequireGameDir(5);
        var content = new GameContent(game, languageCode: 14);
        var house = Path.Combine(game, "UserData", "Houses", "House05.iff");
        var world = WorldBootstrap.Load(game, house, (byte)content.Language.Code).World;
        Assert.Equal(14, world.Language);
        Assert.Equal(14, world[SimulationGlobal.CurrentLanguage]);
        Assert.Equal(new OriginalUIStrings(content).CancelButton(), world.UiTextString(152, 1));
    }

    [InstalledFact]
    public void PortuguesePlayLabelsLeaveAdjacentCheckboxesClickable()
    {
        var game = TestGameLocator.Locate();
        Assert.NotNull(game);
        var content = new GameContent(game, languageCode: 14);
        var font = new SimsBitmapFont(content.Read("UIGraphics/Fonts/variablesans_10.ffn"));
        var panel = new OriginalOptionsPanelOverlay(content, new UIDevice(), new OriginalUIStrings(content), font);
        panel.SelectSubpage(OriginalOptionsPanelOverlay.Page.Play, 0);
        var controls = panel.Controls(new CGSize(800, 600));
        foreach (var (label, a) in controls)
        foreach (var (other, b) in controls)
        {
            if (label == other) continue;
            Assert.False(a.MinX < b.MaxX && b.MinX < a.MaxX && a.MinY < b.MaxY && b.MinY < a.MaxY,
                $"{label} overlaps {other}");
        }
    }

    [Theory]
    [InlineData(17, "Chinese (Simplified)", "zh-CN")]
    [InlineData(18, "Chinese (Traditional)", "zh-TW")]
    public void WebPagesPreferTheSelectedTemplatesAndFallBackToEnglish(int code, string name, string tag)
    {
        var root = Directory.CreateTempSubdirectory();
        try
        {
            void Template(string folder, string language)
            {
                var dir = root.CreateSubdirectory(Path.Combine("UserData", folder, language));
                File.WriteAllText(Path.Combine(dir.FullName, "neighborhood.html"), language + " ^^^^sims_web_language_code^^^^");
            }

            var language = InstalledGameLanguage.ForCode(code);
            string Export() => File.ReadAllText(NeighborhoodWebExport.Export(root.FullName, [],
                Path.Combine(root.FullName, "export"), language));
            Template("Web_Templates", "English");
            Assert.Equal("English en", Export());
            Template("Web Templates", name);
            Assert.Equal($"{name} {tag}", Export());
        }
        finally
        {
            root.Delete(recursive: true);
        }
    }

    [InstalledFact]
    public void PausedBannerKeepsThaiLowerVowel()
    {
        var game = TestGameLocator.Locate();
        Assert.NotNull(game);
        var content = new GameContent(game, languageCode: 19);
        string paused = new OriginalUIStrings(content).PausedText();
        Assert.Contains('\u0E38', paused);
        var font = new SimsBitmapFont(content.Read("UIGraphics/Fonts/variablesans_48.ffn"));
        static int Ink(byte[] rgba) => rgba.Where((_, i) => i % 4 == 3).Count(a => a > 0);
        var banner = font.RasterizeHiDpi(paused, (255, 0, 0), logicalMargin: LiveUI.PauseTextMargin(paused));
        var full = font.RasterizeHiDpi(paused, (255, 0, 0), logicalMargin: 40);
        Assert.Equal(Ink(full.Rgba), Ink(banner.Rgba));
    }
}
