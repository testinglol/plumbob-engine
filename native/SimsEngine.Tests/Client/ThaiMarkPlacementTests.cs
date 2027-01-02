using System.Buffers.Binary;
using SimsSDL.Core;

namespace SimsEngine.Tests.Client;

[Collection("UI rendering")]
public sealed class ThaiMarkPlacementTests
{
    // Font units, Y up. Marks have no advance and sit left of the pen, and by default they collide.
    private static readonly (char Char, int Advance, int Left, int Bottom, int Right, int Top)[] Shapes =
    [
        ('H', 600, 50, 0, 550, 700),
        ('ก', 600, 50, 0, 550, 500),
        ('ฎ', 600, 50, -250, 550, 500),
        ('ป', 600, 50, 0, 550, 700),
        ('Ж', 600, 50, 0, 550, 700),
        ('ั', 0, -450, 560, -50, 700),
        ('ำ', 400, -100, 0, 300, 500),
        ('ุ', 0, -300, -230, 20, -60),
        ('๊', 0, -450, 600, -50, 760),
        ('ํ', 0, -300, 560, -100, 700),
    ];

    private static readonly TrueTypeFont Face = new(BuildTrueType());

    [Theory]
    [InlineData("กั๊", 2, 'ั')]
    [InlineData("ปั๊", 2, 'ั')]
    [InlineData("ก๊ำ", 1, 'ํ')]
    public void ToneClearsTheMarkBelowIt(string text, int index, char below)
    {
        var (_, y) = ThaiMarkPlacement.Offset(text, index, Face);
        Assert.True(Face.InkBounds(text[index])!.Value.Bottom + y > Face.InkBounds(below)!.Value.Top);
    }

    [Theory]
    [InlineData("ปั", 1)]
    [InlineData("ป๊", 1)]
    [InlineData("ปั๊", 2)]
    public void MarksMoveLeftOfATallAscender(string text, int index)
    {
        var (x, _) = ThaiMarkPlacement.Offset(text, index, Face);
        // The ascender occupies the right side of the consonant, which ends at the pen position.
        float markRight = Face.InkBounds(text[index])!.Value.Right + x;
        Assert.True(markRight <= Face.InkBounds('ป')!.Value.Right * 0.65f - Face.AdvanceWidthUnits('ป'));
    }

    [Fact]
    public void ClassicLettersAndThaiGlyphsUseTheirOwnFaces()
    {
        var font = new SimsBitmapFont(BuildFfn());
        Assert.Contains(font.FaceFor('A'), new[] { TrueTypeFont.DefaultRegular, TrueTypeFont.DefaultBold });
        Assert.Contains(font.FaceFor('ก'), new[] { TrueTypeFont.ThaiRegular, TrueTypeFont.ThaiBold });
        Assert.NotSame(font.FaceFor('A'), font.FaceFor('ก'));
    }

    [Fact]
    public void LowerVowelDropsBelowADescender()
    {
        var (_, y) = ThaiMarkPlacement.Offset("ฎุ", 1, Face);
        Assert.True(Face.InkBounds('ุ')!.Value.Top + y < Face.InkBounds('ฎ')!.Value.Bottom);
    }

    [Theory]
    [InlineData("ก๊", 1)]
    [InlineData("กุ๊", 2)]
    [InlineData("กุ", 1)]
    [InlineData("กั", 1)]
    [InlineData("๊", 0)]
    [InlineData("ป๊ำ", 2)]
    public void OtherCharactersKeepTheFontPosition(string text, int index) =>
        Assert.Equal((0f, 0f), ThaiMarkPlacement.Offset(text, index, Face));

    [Fact]
    public void ToneBeforeSaraAmStaysOverItsRingOnATallConsonant() =>
        Assert.Equal(0f, ThaiMarkPlacement.Offset("ป๊ำ", 1, Face).X);

    [Fact]
    public void ShiftsStayInsideTheRaster()
    {
        var ink = Face.InkBounds('๊')!.Value;
        // The mark sits at the pen of a 10 px tall label with no margin and reaches past the left edge.
        var (x, _) = ThaiMarkPlacement.FitRaster(ink, dx: -250, dy: 0, penX: 10, baselineY: 10, size: 0.01f,
            width: 20, height: 20);
        Assert.True(10 + (ink.Left + x) * 0.01f >= 0);

        // A raised tone stops below the top edge instead of disappearing.
        var (_, y) = ThaiMarkPlacement.FitRaster(ink, dx: 0, dy: 500, penX: 0, baselineY: 10, size: 0.01f,
            width: 20, height: 20);
        Assert.True(10 - (ink.Top + y) * 0.01f >= 0);
    }

    [Fact]
    public void BothRasterPathsDrawTheRaisedTone()
    {
        var font = new SimsBitmapFont(BuildFfn()) { FaceOverride = Face };
        static int TopRow(byte[] rgba, int width) => Array.FindIndex(Alpha(rgba), a => a > 127) / width;

        var plain = font.Rasterize("ก๊", 0, 0, 0);
        var stacked = font.Rasterize("กั๊", 0, 0, 0);
        Assert.True(TopRow(stacked.Rgba, stacked.Width) < TopRow(plain.Rgba, plain.Width));

        var plainSharp = font.RasterizeHiDpi("ก๊", 0, 0, 0);
        var stackedSharp = font.RasterizeHiDpi("กั๊", 0, 0, 0);
        Assert.True(TopRow(stackedSharp.Rgba, stackedSharp.PixelWidth) < TopRow(plainSharp.Rgba, plainSharp.PixelWidth));
    }

    [Fact]
    public void LabelsWithoutMarginKeepTheLoweredVowel()
    {
        var font = new SimsBitmapFont(BuildFfn()) { FaceOverride = Face };
        int Ink(string text) => Alpha(font.RasterizeHiDpi(text, 0, 0, 0, logicalMargin: 0).Rgba).Count(a => a > 127);
        Assert.True(Ink("ฎุ") > Ink("ฎ"));
    }

    [Fact]
    public void ThaiFallbackAdvanceRoundsToNearestPixelInsteadOfCeiling()
    {
        var font = new SimsBitmapFont(BuildFfn()) { FaceOverride = Face };
        Assert.Equal(8, font.Advance('ก'));
        Assert.Equal(0, font.Advance('ั'));
        Assert.Equal(9, font.Advance('Ж'));
        Assert.Equal(16, font.TextWidth("กก"));
        Assert.Equal(16, font.RasterizeHiDpi("กก", 0, 0, 0, logicalMargin: 0).LogicalWidth);
    }

    private static byte[] Alpha(byte[] rgba) => rgba.Where((_, i) => i % 4 == 3).ToArray();

    private static byte[] BuildTrueType()
    {
        static byte[] Words(params int[] values)
        {
            var bytes = new byte[values.Length * 2];
            for (int i = 0; i < values.Length; i++)
                BinaryPrimitives.WriteUInt16BigEndian(bytes.AsSpan(i * 2), unchecked((ushort)values[i]));
            return bytes;
        }

        var glyf = new List<byte>();
        var loca = new List<int> { 0, 0 }; // glyph 0 is the empty missing glyph
        var hmtx = new List<int> { 0, 0 };
        foreach (var s in Shapes)
        {
            glyf.AddRange(Words(1, s.Left, s.Bottom, s.Right, s.Top, 3, 0));
            glyf.AddRange([1, 1, 1, 1]); // four on-curve points with 16-bit deltas
            glyf.AddRange(Words(s.Left, s.Right - s.Left, 0, s.Left - s.Right));
            glyf.AddRange(Words(s.Bottom, 0, s.Top - s.Bottom, 0));
            loca.Add(glyf.Count / 2);
            hmtx.AddRange([s.Advance, s.Left]);
        }

        var map = Shapes.Select((s, i) => (Code: (int)s.Char, Glyph: i + 1))
            .OrderBy(m => m.Code).Append((Code: 0xFFFF, Glyph: 0)).ToArray();
        int[] cmap =
        [
            0, 1, 3, 1, 0, 12, // one Windows BMP subtable at offset 12
            4, 16 + map.Length * 8, 0, map.Length * 2, 0, 0, 0,
            .. map.Select(m => m.Code), 0,
            .. map.Select(m => m.Code),
            .. map.Select(m => m.Glyph - m.Code),
            .. map.Select(_ => 0),
        ];

        var head = new int[27];
        head[9] = 1000; // unitsPerEm; indexToLocFormat stays 0
        var hhea = new int[18];
        hhea[2] = 800;
        hhea[3] = -300;
        hhea[17] = Shapes.Length + 1;

        (string Tag, byte[] Data)[] tables =
        [
            ("head", Words(head)),
            ("hhea", Words(hhea)),
            ("maxp", Words(0, 0x5000, Shapes.Length + 1)),
            ("hmtx", Words([.. hmtx])),
            ("loca", Words([.. loca])),
            ("glyf", [.. glyf]),
            ("cmap", Words(cmap)),
        ];

        var font = new List<byte>(Words(1, 0, tables.Length, 0, 0, 0));
        int offset = 12 + tables.Length * 16;
        foreach (var (tag, data) in tables)
        {
            font.AddRange(tag.Select(c => (byte)c));
            font.AddRange(Words(0, 0, offset >> 16, offset, data.Length >> 16, data.Length));
            offset += data.Length;
        }
        foreach (var table in tables) font.AddRange(table.Data);
        return [.. font];
    }

    /// <summary>A 10 px capital H on a 14 px line, which leaves little room under the baseline.</summary>
    private static byte[] BuildFfn()
    {
        (char Char, int Height, int OffsetY)[] glyphs = [('H', 10, 1), ('p', 14, 0)];
        const int Table = 32, Side = 16;
        int atlas = Table + glyphs.Length * 11;
        var data = new byte[atlas + 16 + Side * Side / 2];
        "FNTF"u8.CopyTo(data);
        void U16(int at, int value) => BinaryPrimitives.WriteUInt16LittleEndian(data.AsSpan(at), (ushort)value);
        void U32(int at, int value) => BinaryPrimitives.WriteInt32LittleEndian(data.AsSpan(at), value);
        U32(4, data.Length);
        U16(8, 101);
        U16(10, glyphs.Length);
        U32(20, Table);
        U32(28, atlas);
        for (int i = 0; i < glyphs.Length; i++)
        {
            int at = Table + i * 11;
            U16(at, glyphs[i].Char);
            data[at + 2] = 8;
            data[at + 3] = (byte)glyphs[i].Height;
            data[at + 10] = (byte)glyphs[i].OffsetY;
        }
        U32(atlas, 0x7A);
        U16(atlas + 4, Side);
        U16(atlas + 6, Side);
        data.AsSpan(atlas + 16).Fill(0xFF);
        return data;
    }
}
