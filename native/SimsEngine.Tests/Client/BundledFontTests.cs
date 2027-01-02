using SimsSDL.Core;

namespace SimsEngine.Tests.Client;

public sealed class BundledFontTests
{
    [Fact]
    public void DefaultFontsCoverLatinAndThai()
    {
        foreach (var font in new[] { TrueTypeFont.DefaultRegular, TrueTypeFont.DefaultBold })
        {
            Assert.NotNull(font);
            Assert.Equal(1000, font.UnitsPerEm);
            for (uint code = 0x20; code <= 0x7E; code++)
                Assert.True(font.HasGlyph(code), $"U+{code:X4}");
            for (uint code = 0xA1; code <= 0xFF; code++)
                Assert.True(font.HasGlyph(code), $"U+{code:X4}");
            for (uint code = 0x0E01; code <= 0x0E3A; code++)
                Assert.True(font.HasGlyph(code), $"U+{code:X4}");
            foreach (char mark in "\u0E3F\u0E40\u0E41\u0E42\u0E43\u0E44\u0E45\u0E46\u0E47\u0E48\u0E49\u0E4A\u0E4B\u0E4C\u0E4D\u0E4E\u0E4F\u0E50\u0E51\u0E52\u0E53\u0E54\u0E55\u0E56\u0E57\u0E58\u0E59")
                Assert.True(font.HasGlyph(mark), $"U+{(uint)mark:X4}");
        }
    }

    [Fact]
    public void DefaultRegularAndBoldAreSeparateFonts()
    {
        Assert.NotNull(TrueTypeFont.DefaultRegular);
        Assert.NotNull(TrueTypeFont.DefaultBold);
        Assert.NotSame(TrueTypeFont.DefaultRegular, TrueTypeFont.DefaultBold);
    }

    [Fact]
    public void ThaiPlacementRulesUseTheDefaultFont()
    {
        var font = Assert.IsType<TrueTypeFont>(TrueTypeFont.DefaultRegular);
        var raised = ThaiMarkPlacement.Offset("ปั๊ม", 2, font);
        Assert.True(raised.Y > 0);
        Assert.True(raised.X < 0);
        Assert.True(ThaiMarkPlacement.Offset("ฎุ", 1, font).Y < 0);
    }
}
