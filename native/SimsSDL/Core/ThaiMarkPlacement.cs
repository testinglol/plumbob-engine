namespace SimsSDL.Core;

/// <summary>
/// Places Thai vowels and tone marks for text drawn one glyph per character, without the font's GSUB/GPOS tables.
/// </summary>
internal static class ThaiMarkPlacement
{
    private const char SaraAm = 'ำ';
    private const char Nikhahit = '\u0E4D';

    /// <summary>Shift for the character at <paramref name="index"/>, in font units with Y pointing up.</summary>
    public static (float X, float Y) Offset(string text, int index, TrueTypeFont font)
    {
        char mark = text[index];
        bool tone = IsTone(mark), lower = IsLowerVowel(mark);
        if (!tone && !lower && !IsUpperVowel(mark)) return default;

        char upper = '\0';
        int start = index;
        for (; start > 0 && IsMark(text[start - 1]); start--)
            if (IsUpperVowel(text[start - 1])) upper = text[start - 1];
        if (start == 0) return default;

        char consonant = text[start - 1];
        if (font.InkBounds(mark) is not { } ink || font.InkBounds(consonant) is not { } body) return default;

        float gap = font.UnitsPerEm * 0.02f;
        if (lower)
        {
            // ฎ ฏ ญ ฐ reach below the baseline, so their lower vowel goes underneath the tail.
            return consonant is 'ฎ' or 'ฏ' or 'ญ' or 'ฐ' ? (0, Math.Min(0, body.Bottom - gap - ink.Top)) : default;
        }

        // SARA AM carries its own ring above the consonant, and the tone belongs on top of that ring.
        bool beforeSaraAm = tone && index + 1 < text.Length && text[index + 1] == SaraAm;
        float x = 0, y = 0;
        if (tone && (upper != '\0' || beforeSaraAm) &&
            font.InkBounds(upper != '\0' ? upper : Nikhahit) is { } under)
            y = Math.Max(0, under.Top + gap - ink.Bottom);

        // ป ฝ ฟ ฬ have an ascender on the right; marks move left of it.
        if (consonant is 'ป' or 'ฝ' or 'ฟ' or 'ฬ' && !beforeSaraAm)
            x = Math.Min(0, body.Right * 0.65f - font.AdvanceWidthUnits(consonant) - ink.Right);

        return (x, y);
    }

    /// <summary>
    /// Keeps the shifted glyph inside the raster. Labels drawn without margin would otherwise lose the part
    /// of a raised or side-shifted mark that falls past the edge.
    /// </summary>
    public static (float X, float Y) FitRaster((float Left, float Bottom, float Right, float Top) ink,
        float dx, float dy, float penX, float baselineY, float size, int width, int height)
    {
        float minX = -penX / size - ink.Left, maxX = (width - penX) / size - ink.Right;
        float minY = (baselineY - height) / size - ink.Bottom, maxY = baselineY / size - ink.Top;
        return (Clamp(dx, minX, maxX), Clamp(dy, minY, maxY));
    }

    private static float Clamp(float value, float min, float max) =>
        min <= max ? Math.Clamp(value, min, max) : Math.Clamp(value, max, min);

    private static bool IsUpperVowel(char c) => c is '\u0E31' or (>= '\u0E34' and <= '\u0E37') or '\u0E47' or Nikhahit;

    private static bool IsTone(char c) => c is >= '\u0E48' and <= '\u0E4C';

    private static bool IsLowerVowel(char c) => c is >= '\u0E38' and <= '\u0E3A';

    private static bool IsMark(char c) => IsUpperVowel(c) || IsTone(c) || IsLowerVowel(c);
}
