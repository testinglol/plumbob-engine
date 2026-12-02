using System.Reflection;
using SimsNative.Plugins;
using SimsSDL.Client;
using SimsSDL.Core;
using StbImageSharp;

namespace SimsSDL.UI;

internal static class ExtendedNeighborhoodBackdrop
{
    public const double LogicalOffsetX = 0.0;
    public const double LogicalOffsetY = 0.0;
    public const double LogicalWidth = 800.0;
    public const double LogicalHeight = 600.0;

    private const int Width4K = 3200;
    private const int Height4K = 2400;
    private const int WaterOutW = 1600;
    private const int WaterOutH = 1200;

    private static readonly object CacheLock = new();
    private static readonly Dictionary<string, WeakReference<byte[]>> s_cachedTemplatesRgb = new(StringComparer.OrdinalIgnoreCase);
    private static string[]? s_manifestResourceNames;

    private static readonly IReadOnlyDictionary<string, string> ResourceToEmbeddedAsset =
        new Dictionary<string, string>(StringComparer.OrdinalIgnoreCase)
        {
            ["UIGraphics/Community/NScreen_unleashed.bmp"] = "nscreen_unleashed_coastal_4k.jpg",
            ["UIGraphics/Downtown/DScreen.bmp"] = "dscreen_downtown_4k.jpg",
            ["UIGraphics/VIsland/visland.bmp"] = "visland_vacation_4k.jpg",
            ["UIGraphics/Studiotown/DScreen.bmp"] = "dscreen_studiotown_4k.jpg",
            ["UIGraphics/Magicland/DScreen.bmp"] = "dscreen_magictown_4k.jpg",
        };

    public sealed record Result(
        OriginalGameplayOverlay.Image Image,
        double OffsetX,
        double OffsetY,
        double Width,
        double Height);

    internal sealed record WaterScratch(
        byte[] FinalBackdrop3200Rgba,
        byte[] FinalBackdrop1600Rgb,
        byte[] BaseBackdrop1600Rgb);

    public static bool Supports(GameContent content, string backgroundResource)
    {
        if (!ResourceToEmbeddedAsset.TryGetValue(backgroundResource, out string? assetFileName))
            return false;

        if (content.Packs.Assets.ContainsKey(PackContentPaths.ResourceKey(backgroundResource)))
            return false;

        return ResolveManifestResourceName(assetFileName) is not null;
    }

    public static Result? TryCreate(
        GameContent content,
        UIDevice device,
        string backgroundResource,
        ReadOnlySpan<byte> compositedCoreRgba,
        int coreWidth,
        int coreHeight,
        out WaterScratch? waterScratch,
        ClientPluginHost? clientPlugins = null,
        int neighborhood = 1,
        int mapMode = 1)
    {
        _ = device;
        _ = neighborhood;
        waterScratch = null;
        if (coreWidth != 800 || coreHeight != 600
            || !ResourceToEmbeddedAsset.TryGetValue(backgroundResource, out string? assetFileName)
            || content.Packs.Assets.ContainsKey(PackContentPaths.ResourceKey(backgroundResource)))
        {
            return null;
        }

        try
        {
            byte[]? templateRgb = LoadTemplateRgb(assetFileName);
            if (templateRgb is null)
                return null;

            byte[] outRgba = new byte[Width4K * Height4K * 4];

            Span<int> sx0 = stackalloc int[Width4K];
            Span<int> sx1 = stackalloc int[Width4K];
            Span<float> sfx = stackalloc float[Width4K];
            const float scaleX = 800f / Width4K;
            const float scaleY = 600f / Height4K;
            for (int cx = 0; cx < Width4K; cx++)
            {
                float u = Math.Clamp((cx + 0.5f) * scaleX - 0.5f, 0f, 799f);
                int i0 = (int)MathF.Floor(u);
                sx0[cx] = i0;
                sx1[cx] = Math.Min(i0 + 1, 799);
                sfx[cx] = u - i0;
            }

            for (int cy = 0; cy < Height4K; cy++)
            {
                float v = Math.Clamp((cy + 0.5f) * scaleY - 0.5f, 0f, 599f);
                int y0 = (int)MathF.Floor(v);
                int y1 = Math.Min(y0 + 1, 599);
                float fy = v - y0;

                int row0 = y0 * 800 * 4;
                int row1 = y1 * 800 * 4;
                int dstRow = cy * Width4K;

                for (int cx = 0; cx < Width4K; cx++)
                {
                    int c00 = row0 + sx0[cx] * 4;
                    int c10 = row0 + sx1[cx] * 4;
                    int c01 = row1 + sx0[cx] * 4;
                    int c11 = row1 + sx1[cx] * 4;
                    float fx = sfx[cx];

                    float topR = compositedCoreRgba[c00] + (compositedCoreRgba[c10] - compositedCoreRgba[c00]) * fx;
                    float botR = compositedCoreRgba[c01] + (compositedCoreRgba[c11] - compositedCoreRgba[c01]) * fx;
                    float ubR = topR + (botR - topR) * fy;

                    float topG = compositedCoreRgba[c00 + 1] + (compositedCoreRgba[c10 + 1] - compositedCoreRgba[c00 + 1]) * fx;
                    float botG = compositedCoreRgba[c01 + 1] + (compositedCoreRgba[c11 + 1] - compositedCoreRgba[c01 + 1]) * fx;
                    float ubG = topG + (botG - topG) * fy;

                    float topB = compositedCoreRgba[c00 + 2] + (compositedCoreRgba[c10 + 2] - compositedCoreRgba[c00 + 2]) * fx;
                    float botB = compositedCoreRgba[c01 + 2] + (compositedCoreRgba[c11 + 2] - compositedCoreRgba[c01 + 2]) * fx;
                    float ubB = topB + (botB - topB) * fy;

                    int p = dstRow + cx;
                    int s = p * 3;
                    int d = p * 4;
                    float r = ubR + (templateRgb[s] - 128f);
                    float g = ubG + (templateRgb[s + 1] - 128f);
                    float b = ubB + (templateRgb[s + 2] - 128f);

                    outRgba[d] = (byte)Math.Clamp((int)MathF.Round(r), 0, 255);
                    outRgba[d + 1] = (byte)Math.Clamp((int)MathF.Round(g), 0, 255);
                    outRgba[d + 2] = (byte)Math.Clamp((int)MathF.Round(b), 0, 255);
                    outRgba[d + 3] = 255;
                }
            }

            byte[] base1600 = DownsampleRgbaToRgb(outRgba, WaterOutW, WaterOutH);
            byte[] final1600 = base1600;

            if (clientPlugins is { HasClientPlugins: true })
            {
                clientPlugins.TransformNeighborhoodTexture(
                    new PluginNeighborhoodTexture("backdrop4k", backgroundResource, Width4K, Height4K, mapMode),
                    outRgba);
                final1600 = DownsampleRgbaToRgb(outRgba, WaterOutW, WaterOutH);
            }

            waterScratch = new WaterScratch(outRgba, final1600, base1600);
            var image = new OriginalGameplayOverlay.Image(
                new UITexture(Width4K, Height4K, outRgba),
                new CGSize(LogicalWidth, LogicalHeight));

            return new Result(image, LogicalOffsetX, LogicalOffsetY, LogicalWidth, LogicalHeight);
        }
        catch (OutOfMemoryException oom)
        {
            ClearCachedTemplates();
            waterScratch = null;
            AppLog.Warn($"Extended neighborhood backdrop skipped due to low memory ({backgroundResource}): {oom.Message}");
            return null;
        }
    }

    public static (CGPoint Position, OriginalGameplayOverlay.Image Image)? TryCreateStaticForegroundLayer(
        WaterScratch scratch,
        SimsBitmap layerBitmap,
        int offsetX,
        int offsetY)
    {
        int bw = layerBitmap.Width;
        int bh = layerBitmap.Height;
        if (bw <= 0 || bh <= 0)
            return null;

        bool[] mask800 = new bool[800 * 600];
        int minX = 800, minY = 600, maxX = -1, maxY = -1;
        for (int y = 0; y < bh; y++)
        {
            int dy = offsetY + y;
            if (dy is < 0 or >= 600)
                continue;
            for (int x = 0; x < bw; x++)
            {
                int dx = offsetX + x;
                if (dx is < 0 or >= 800)
                    continue;
                int src = (y * bw + x) * 4;
                byte r = layerBitmap.Rgba[src], g = layerBitmap.Rgba[src + 1], b = layerBitmap.Rgba[src + 2];
                if (r >= 180 && g <= 70 && b >= 180)
                    continue;
                mask800[dy * 800 + dx] = true;
                if (dx < minX) minX = dx;
                if (dx > maxX) maxX = dx;
                if (dy < minY) minY = dy;
                if (dy > maxY) maxY = dy;
            }
        }

        if (maxX < minX || maxY < minY)
            return null;

        int logW = maxX - minX + 1;
        int logH = maxY - minY + 1;
        int outW = logW * 4;
        int outH = logH * 4;
        byte[] outRgba = new byte[outW * outH * 4];
        byte[] bg3200 = scratch.FinalBackdrop3200Rgba;

        for (int hy = 0; hy < outH; hy++)
        {
            int gy = minY * 4 + hy;
            float lyF = Math.Clamp((gy + 0.5f) * 0.25f - 0.5f, 0f, 599f);
            int y0 = (int)MathF.Floor(lyF);
            int y1 = Math.Min(y0 + 1, 599);
            float fy = lyF - y0;

            for (int hx = 0; hx < outW; hx++)
            {
                int gx = minX * 4 + hx;
                float lxF = Math.Clamp((gx + 0.5f) * 0.25f - 0.5f, 0f, 799f);
                int x0 = (int)MathF.Floor(lxF);
                int x1 = Math.Min(x0 + 1, 799);
                float fx = lxF - x0;

                float m00 = mask800[y0 * 800 + x0] ? 1f : 0f;
                float m10 = mask800[y0 * 800 + x1] ? 1f : 0f;
                float m01 = mask800[y1 * 800 + x0] ? 1f : 0f;
                float m11 = mask800[y1 * 800 + x1] ? 1f : 0f;
                float cov = (m00 + (m10 - m00) * fx) * (1f - fy) + (m01 + (m11 - m01) * fx) * fy;
                if (cov < 0.5f)
                    continue;

                int src = (gy * Width4K + gx) * 4;
                int dst = (hy * outW + hx) * 4;
                outRgba[dst] = bg3200[src];
                outRgba[dst + 1] = bg3200[src + 1];
                outRgba[dst + 2] = bg3200[src + 2];
                outRgba[dst + 3] = 255;
            }
        }

        var img = new OriginalGameplayOverlay.Image(
            new UITexture(outW, outH, outRgba),
            new CGSize(logW, logH));
        return (new CGPoint(minX, minY), img);
    }

    private static byte[] DownsampleRgbaToRgb(byte[] srcRgba, int dstW, int dstH)
    {
        byte[] dst = new byte[dstW * dstH * 3];
        float scaleX = Width4K / (float)dstW;
        float scaleY = Height4K / (float)dstH;

        Span<int> sx0 = stackalloc int[dstW];
        Span<int> sx1 = stackalloc int[dstW];
        Span<float> sfx = stackalloc float[dstW];
        for (int x = 0; x < dstW; x++)
        {
            float u = Math.Clamp((x + 0.5f) * scaleX - 0.5f, 0f, Width4K - 1f);
            int i0 = (int)MathF.Floor(u);
            sx0[x] = i0;
            sx1[x] = Math.Min(i0 + 1, Width4K - 1);
            sfx[x] = u - i0;
        }

        for (int y = 0; y < dstH; y++)
        {
            float v = Math.Clamp((y + 0.5f) * scaleY - 0.5f, 0f, Height4K - 1f);
            int y0 = (int)MathF.Floor(v);
            int y1 = Math.Min(y0 + 1, Height4K - 1);
            float fy = v - y0;
            int row0 = y0 * Width4K * 4;
            int row1 = y1 * Width4K * 4;
            int dstRow = y * dstW * 3;

            for (int x = 0; x < dstW; x++)
            {
                int c00 = row0 + sx0[x] * 4;
                int c10 = row0 + sx1[x] * 4;
                int c01 = row1 + sx0[x] * 4;
                int c11 = row1 + sx1[x] * 4;
                float fx = sfx[x];

                float r = (srcRgba[c00] + (srcRgba[c10] - srcRgba[c00]) * fx) * (1f - fy)
                    + (srcRgba[c01] + (srcRgba[c11] - srcRgba[c01]) * fx) * fy;
                float g = (srcRgba[c00 + 1] + (srcRgba[c10 + 1] - srcRgba[c00 + 1]) * fx) * (1f - fy)
                    + (srcRgba[c01 + 1] + (srcRgba[c11 + 1] - srcRgba[c01 + 1]) * fx) * fy;
                float b = (srcRgba[c00 + 2] + (srcRgba[c10 + 2] - srcRgba[c00 + 2]) * fx) * (1f - fy)
                    + (srcRgba[c01 + 2] + (srcRgba[c11 + 2] - srcRgba[c01 + 2]) * fx) * fy;

                int d = dstRow + x * 3;
                dst[d] = (byte)Math.Clamp((int)MathF.Round(r), 0, 255);
                dst[d + 1] = (byte)Math.Clamp((int)MathF.Round(g), 0, 255);
                dst[d + 2] = (byte)Math.Clamp((int)MathF.Round(b), 0, 255);
            }
        }

        return dst;
    }

    // Bake bg + wave deltas at alpha=255 on modified pixels only to avoid sRGB premultiplication gamma blow-up.
    public static OriginalGameplayOverlay.Image[]? TryCreateExtendedWaterFrames(
        UIDevice device,
        WaterScratch scratch,
        SimsBitmap rawBaseBitmap,
        IReadOnlyList<SimsBitmap> waveBitmaps,
        int offsetX,
        int offsetY,
        out bool outOfMemory)
    {
        outOfMemory = false;
        if (waveBitmaps.Count <= 1 || rawBaseBitmap.Width != 800 || rawBaseBitmap.Height != 600)
            return null;

        try
        {
            return CreateExtendedWaterFramesCore(device, scratch, rawBaseBitmap, waveBitmaps, offsetX, offsetY);
        }
        catch (Exception ex) when (IsOutOfMemory(ex))
        {
            outOfMemory = true;
            ClearCachedTemplates();
            AppLog.Warn($"Extended neighborhood water animation skipped due to low memory: {ex.Message}");
            return null;
        }
    }

    private static OriginalGameplayOverlay.Image[]? CreateExtendedWaterFramesCore(
        UIDevice device,
        WaterScratch scratch,
        SimsBitmap rawBaseBitmap,
        IReadOnlyList<SimsBitmap> waveBitmaps,
        int offsetX,
        int offsetY)
    {
        _ = device;

        byte[] ref800 = (byte[])rawBaseBitmap.Rgba.Clone();
        var f0Bmp = waveBitmaps[0];
        int waveW = f0Bmp.Width;
        int waveH = f0Bmp.Height;
        for (int y = 0; y < waveH; y++)
        {
            int dy = offsetY + y;
            if (dy is < 0 or >= 600) continue;
            for (int x = 0; x < waveW; x++)
            {
                int dx = offsetX + x;
                if (dx is < 0 or >= 800) continue;
                int src = (y * waveW + x) * 4;
                byte r = f0Bmp.Rgba[src], g = f0Bmp.Rgba[src + 1], b = f0Bmp.Rgba[src + 2];
                if (r >= 180 && g <= 70 && b >= 180) continue;
                int dst = (dy * 800 + dx) * 4;
                ref800[dst] = r;
                ref800[dst + 1] = g;
                ref800[dst + 2] = b;
            }
        }

        int frameCount = waveBitmaps.Count;
        short[][] coreDeltasRgb = new short[frameCount][];
        bool[][] nonZero800 = new bool[frameCount][];
        coreDeltasRgb[0] = [];
        nonZero800[0] = [];
        bool anyActive = false;

        for (int f = 1; f < frameCount; f++)
        {
            short[] delta = new short[800 * 600 * 3];
            bool[] nz = new bool[800 * 600];
            var bmp = waveBitmaps[f];
            for (int y = 0; y < bmp.Height; y++)
            {
                int dy = offsetY + y;
                if (dy is < 0 or >= 600) continue;
                for (int x = 0; x < bmp.Width; x++)
                {
                    int dx = offsetX + x;
                    if (dx is < 0 or >= 800) continue;
                    int src = (y * bmp.Width + x) * 4;
                    byte r = bmp.Rgba[src], g = bmp.Rgba[src + 1], b = bmp.Rgba[src + 2];
                    if (r >= 180 && g <= 70 && b >= 180) continue;
                    int p = dy * 800 + dx;
                    int dr = r - ref800[p * 4];
                    int dg = g - ref800[p * 4 + 1];
                    int db = b - ref800[p * 4 + 2];
                    if (dr == 0 && dg == 0 && db == 0) continue;
                    delta[p * 3] = (short)dr;
                    delta[p * 3 + 1] = (short)dg;
                    delta[p * 3 + 2] = (short)db;
                    nz[p] = true;
                    anyActive = true;
                }
            }
            coreDeltasRgb[f] = delta;
            nonZero800[f] = nz;
        }

        if (!anyActive)
            return null;

        var logicalSize = new CGSize(LogicalWidth, LogicalHeight);
        var result = new OriginalGameplayOverlay.Image[frameCount];
        result[0] = new OriginalGameplayOverlay.Image(new UITexture(2, 2, new byte[2 * 2 * 4]), logicalSize);

        byte[] bg1600 = scratch.FinalBackdrop1600Rgb;
        byte[] base1600 = scratch.BaseBackdrop1600Rgb;
        bool dampTransformedWater = !ReferenceEquals(bg1600, base1600);

        var parallelOptions = new ParallelOptions { MaxDegreeOfParallelism = 2 };
        Parallel.For(1, frameCount, parallelOptions, f =>
        {
            short[] cd = coreDeltasRgb[f];
            bool[] nz = nonZero800[f];
            byte[] rgba = new byte[WaterOutW * WaterOutH * 4];

            for (int hy = 0; hy < WaterOutH; hy++)
            {
                float lyF = Math.Clamp((hy + 0.5f) * 0.5f - 0.5f, 0f, 599f);
                int y0 = (int)MathF.Floor(lyF);
                int y1 = Math.Min(y0 + 1, 599);
                float fy = lyF - y0;
                int r0 = y0 * 800;
                int r1 = y1 * 800;
                int outRow = hy * WaterOutW;

                for (int hx = 0; hx < WaterOutW; hx++)
                {
                    float lxF = Math.Clamp((hx + 0.5f) * 0.5f - 0.5f, 0f, 799f);
                    int x0 = (int)MathF.Floor(lxF);
                    int x1 = Math.Min(x0 + 1, 799);
                    if (!nz[r0 + x0] && !nz[r0 + x1] && !nz[r1 + x0] && !nz[r1 + x1])
                        continue;

                    float fx = lxF - x0;
                    int p00 = (r0 + x0) * 3, p10 = (r0 + x1) * 3;
                    int p01 = (r1 + x0) * 3, p11 = (r1 + x1) * 3;

                    float dR = (cd[p00] + (cd[p10] - cd[p00]) * fx) * (1f - fy)
                        + (cd[p01] + (cd[p11] - cd[p01]) * fx) * fy;
                    float dG = (cd[p00 + 1] + (cd[p10 + 1] - cd[p00 + 1]) * fx) * (1f - fy)
                        + (cd[p01 + 1] + (cd[p11 + 1] - cd[p01 + 1]) * fx) * fy;
                    float dB = (cd[p00 + 2] + (cd[p10 + 2] - cd[p00 + 2]) * fx) * (1f - fy)
                        + (cd[p01 + 2] + (cd[p11 + 2] - cd[p01 + 2]) * fx) * fy;

                    int pOut = outRow + hx;
                    int sBg = pOut * 3;
                    if (dampTransformedWater)
                    {
                        int lumaJump = ((bg1600[sBg] - base1600[sBg]) + (bg1600[sBg + 1] - base1600[sBg + 1])) >> 1;
                        if (lumaJump > 32)
                        {
                            float damp = Math.Clamp(1f - (lumaJump - 32f) / 40f, 0f, 1f);
                            dR *= damp;
                            dG *= damp;
                            dB *= damp;
                        }
                    }

                    int idR = (int)MathF.Round(dR);
                    int idG = (int)MathF.Round(dG);
                    int idB = (int)MathF.Round(dB);
                    if (idR == 0 && idG == 0 && idB == 0)
                        continue;

                    int dst = pOut * 4;
                    rgba[dst] = (byte)Math.Clamp(bg1600[sBg] + idR, 0, 255);
                    rgba[dst + 1] = (byte)Math.Clamp(bg1600[sBg + 1] + idG, 0, 255);
                    rgba[dst + 2] = (byte)Math.Clamp(bg1600[sBg + 2] + idB, 0, 255);
                    rgba[dst + 3] = 255;
                }
            }

            result[f] = new OriginalGameplayOverlay.Image(new UITexture(WaterOutW, WaterOutH, rgba), logicalSize);
        });

        return result;
    }

    private static bool IsOutOfMemory(Exception ex) =>
        ex is OutOfMemoryException
        || (ex is AggregateException agg && agg.Flatten().InnerExceptions.Any(static inner => inner is OutOfMemoryException));

    private static void ClearCachedTemplates()
    {
        lock (CacheLock)
        {
            s_cachedTemplatesRgb.Clear();
        }
    }

    private static string? ResolveManifestResourceName(string assetFileName)
    {
        lock (CacheLock)
        {
            s_manifestResourceNames ??= typeof(ExtendedNeighborhoodBackdrop).Assembly.GetManifestResourceNames();
            return s_manifestResourceNames.FirstOrDefault(n => n.EndsWith(assetFileName, StringComparison.OrdinalIgnoreCase));
        }
    }

    private static byte[]? LoadTemplateRgb(string assetFileName)
    {
        lock (CacheLock)
        {
            if (s_cachedTemplatesRgb.TryGetValue(assetFileName, out WeakReference<byte[]>? cachedRef)
                && cachedRef.TryGetTarget(out byte[]? cached))
            {
                return cached;
            }

            string? resName = ResolveManifestResourceName(assetFileName);
            if (resName is null)
                return null;

            Assembly asm = typeof(ExtendedNeighborhoodBackdrop).Assembly;
            using Stream? stream = asm.GetManifestResourceStream(resName);
            if (stream is null)
                return null;

            var decoded = ImageResult.FromStream(stream, ColorComponents.RedGreenBlue);
            if (decoded.Width != Width4K || decoded.Height != Height4K || decoded.Data.Length != Width4K * Height4K * 3)
                return null;

            s_cachedTemplatesRgb[assetFileName] = new WeakReference<byte[]>(decoded.Data);
            return decoded.Data;
        }
    }
}
