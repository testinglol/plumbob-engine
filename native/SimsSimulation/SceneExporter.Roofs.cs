using System.Numerics;
using SimsEngine.Formats;
using SimsEngine.Simulation;
using SimsEngine.World;

namespace SimsSimulation;

internal static partial class SceneExporter
{
    private static byte[] RoofStories(IffFile lot, int lotSize, int stories)
    {
        var top = new byte[lotSize * lotSize];
        Array.Fill(top, (byte)1);
        var span = Math.Min(lotSize, LotWalls.Size);
        for (var level = 2; level <= Math.Min(stories, LotGeometry.MaxSupportedStories); level++)
        {
            var rooms = RoomMap.Build(lot, level, LotWalls.Size, LotWalls.Size);
            for (var y = 0; y < span; y++)
            for (var x = 0; x < span; x++)
                if (rooms.RoomAt(x, y) is var room && room != RoomMap.NoRoom && !rooms.IsOutside(room))
                    top[y * lotSize + x] = (byte)level;
        }
        return top;
    }

    internal static (int Width, int Height, byte[] Bytes, float StoryFraction, int[] Feet)? FlattenWallFace(byte[] rgba, int width, int height, bool? descending)
    {
        if (width < 2 || height < 2 || rgba.Length < width * height * 4) return null;
        var top = new int[width];
        var bottom = new int[width];
        var runs = new List<int>(width);
        for (var x = 0; x < width; x++)
        {
            top[x] = -1;
            bottom[x] = -1;
            for (var y = 0; y < height; y++)
            {
                if (rgba[(y * width + x) * 4 + 3] == 0) continue;
                if (top[x] < 0) top[x] = y;
                bottom[x] = y;
            }
            if (top[x] >= 0) runs.Add(bottom[x] - top[x] + 1);
        }
        if (runs.Count < width / 2) return null;
        var first = Array.FindIndex(top, value => value >= 0);
        var last = Array.FindLastIndex(top, value => value >= 0);
        if (descending is { } wanted && (top[last] > top[first]) != wanted) return null;
        runs.Sort();
        var run = runs[runs.Count / 2];
        var skipBottom = run / 25;
        var rows = Math.Max(1, run * 22 / 25);
        var output = new byte[width * rows * 4];
        var feet = new int[width];
        for (var x = 0; x < width; x++)
        {
            var source = x;
            for (var step = 1; bottom[source] < 0 && step < width; step++)
                source = x - step >= 0 && bottom[x - step] >= 0 ? x - step : Math.Min(width - 1, x + step);
            feet[x] = bottom[source];
            for (var y = 0; y < rows; y++)
            {
                var sourceY = Math.Clamp(bottom[source] - skipBottom - rows + 1 + y, 0, height - 1);
                var from = (sourceY * width + source) * 4;
                var to = (y * width + x) * 4;
                output[to] = rgba[from];
                output[to + 1] = rgba[from + 1];
                output[to + 2] = rgba[from + 2];
                output[to + 3] = 255;
            }
        }
        return (width, rows, output, rows / (float)run, feet);
    }

    private const float NearPixelsPerHeight = 80f;
    private const float SeamlessMatch = 0.65f;

    internal static byte[] SeamlessSiding(byte[] rgba, int width, int rows)
    {
        var scores = new List<(int Period, float Score)>();
        for (var period = rows / 12 * 4 + 4; period <= rows - 24; period += 4)
        {
            long difference = 0;
            for (int at = 0, below = period * width * 4; below < rows * width * 4; at += 4, below += 4)
                for (var channel = 0; channel < 3; channel++)
                    difference += Math.Abs(rgba[at + channel] - rgba[below + channel]);
            scores.Add((period, difference / (float)((rows - period) * width * 3)));
        }
        byte[] Bottom(int kept) => rgba[((rows - kept) * width * 4)..];
        if (scores.Count == 0) return Bottom(rows / 4 * 4);
        var typical = scores.Select(entry => entry.Score).Order().ElementAt(scores.Count / 2);
        var best = scores.Min(entry => entry.Score);
        if (best > typical * SeamlessMatch) return Bottom(rows / 4 * 4);
        return Bottom(scores.Last(entry => entry.Score <= best * 1.05f).Period);
    }

    // The slant is baked in so a gable steps on the same pixels as the wall sprites below it; it repeats once the rise returns to a whole number of rows.
    internal static (int Width, byte[] Bytes) SlantSiding(byte[] siding, int width, int rows, int[] feet, bool descending)
    {
        var rise = width / 2;
        var across = width * (rows / (int)BigInteger.GreatestCommonDivisor(rows, rise));
        var output = new byte[across * rows * 4];
        for (var x = 0; x < across; x++)
        {
            var foot = feet[x % width] - feet[0] + (descending ? rise : -rise) * (x / width);
            for (var y = 0; y < rows; y++)
            {
                var above = ((foot - 1 - y) % rows + rows) % rows;
                Array.Copy(siding, ((rows - 1 - above) * width + x % width) * 4, output, (y * across + x) * 4, 4);
            }
        }
        return (across, output);
    }

    // The roofing's own edge along the top of the trim, a shade darker than the roof faces.
    private static readonly float[] RoofEdgeTint = [0.82f, 0.82f, 0.82f, 1f];
    private static readonly float[] RoofSelectedTint = [0.55f, 0.85f, 1f, 0.4f];
    private static readonly float[] RoofErasingTint = [1f, 0.2f, 0.15f, 0.35f];
    private static readonly float[] RoofErasingGhostTint = [1f, 0.55f, 0.5f, 0.6f];
    private static readonly float[] RoofGhostTint = [1f, 1f, 1f, 0.6f];
    private static readonly float[] RoofGhostWashTint = [0.55f, 0.8f, 1f, 0.42f];
    private static readonly float[] RoofOutlineTint = [1f, 1f, 1f, 0.95f];
    private static readonly float[] RoofRefusedOutlineTint = [1f, 0.35f, 0.3f, 0.95f];
    private const float RoofOutlineWidth = 0.07f;

    private static (Vector3 Position, float U, float V)[] RoofFootprintOutline(DrawnRoof roof, float altitude)
    {
        var result = new List<(Vector3 Position, float U, float V)>(48);
        void Strip(float x0, float y0, float x1, float y1)
        {
            Vector3 a = new(x0, altitude, y0), b = new(x1, altitude, y0), c = new(x1, altitude, y1), d = new(x0, altitude, y1);
            foreach (var corner in (Vector3[])[a, b, c, c, d, a, a, c, b, c, a, d]) result.Add((corner, 0.5f, 0.5f));
        }
        float left = roof.X, top = roof.Y, right = roof.Right, bottom = roof.Bottom, half = RoofOutlineWidth;
        Strip(left - half, top - half, right + half, top + half);
        Strip(left - half, bottom - half, right + half, bottom + half);
        Strip(left - half, top + half, left + half, bottom - half);
        Strip(right - half, top + half, right + half, bottom - half);
        return [.. result];
    }
    private const float RoofMarkBias = 0.0008f;
    private const float RoofGhostBias = 0.02f;
    private const string RoofSelectionTexture = "roof-selection.rgba";

    private const string RoofShadeTexture = "roof-shade.rgba";
    private const int RoofShadeRows = 64;
    private const float RoofShadeDarkest = 0.5f;
    private const float RoofShadeBias = 0.0002f;

    private static float RoofShadeV(float occlusion) => (1.5f + occlusion * (RoofShadeRows - 3)) / RoofShadeRows;

    private static byte[] RoofShadeBytes()
    {
        var bytes = new byte[2 * RoofShadeRows * 4];
        for (var row = 0; row < RoofShadeRows; row++)
        {
            var occlusion = Math.Clamp((row + 0.5f - 1.5f) / (RoofShadeRows - 3), 0f, 1f);
            var alpha = (byte)MathF.Round(255 * RoofShadeDarkest * occlusion * (2f - occlusion));
            for (var column = 0; column < 2; column++) bytes[(row * 2 + column) * 4 + 3] = alpha;
        }
        return bytes;
    }
    private const float RoofBoardShade = 0.55f;

    // The board under it takes its shape from the baseboard at the foot of the plain white wallpaper (a highlight line over
    // grey, 19 rows at near zoom) and its colour from the roof, darker.
    internal const ushort RoofBoardPattern = 1;
    internal const int RoofBoardRows = 19;

    internal static (float R, float G, float B)? AverageBmpColor(byte[] bmp)
    {
        if (bmp.Length < 54 || bmp[0] != 'B' || bmp[1] != 'M') return null;
        var offset = BitConverter.ToInt32(bmp, 10);
        var header = BitConverter.ToInt32(bmp, 14);
        var width = BitConverter.ToInt32(bmp, 18);
        var height = Math.Abs(BitConverter.ToInt32(bmp, 22));
        var bits = BitConverter.ToUInt16(bmp, 28);
        var compression = BitConverter.ToInt32(bmp, 30);
        if (compression != 0 || width < 1 || height < 1 || bits is not (8 or 24 or 32)) return null;
        var stride = (width * bits / 8 + 3) & ~3;
        if (offset + stride * height > bmp.Length) return null;
        double r = 0, g = 0, b = 0;
        for (var y = 0; y < height; y++)
        for (var x = 0; x < width; x++)
        {
            int at;
            if (bits == 8) at = 14 + header + bmp[offset + y * stride + x] * 4;
            else at = offset + y * stride + x * (bits / 8);
            if (at + 2 >= bmp.Length) return null;
            b += bmp[at];
            g += bmp[at + 1];
            r += bmp[at + 2];
        }
        var count = (double)width * height;
        return ((float)(r / count), (float)(g / count), (float)(b / count));
    }

    internal static void TintRoofBoard(byte[] band, (float R, float G, float B) roof)
    {
        double sum = 0;
        for (var at = 0; at < band.Length; at += 4) sum += (band[at] + band[at + 1] + band[at + 2]) / 3.0;
        var mean = (float)Math.Max(1, sum / (band.Length / 4));
        for (var at = 0; at < band.Length; at += 4)
        {
            var shape = (band[at] + band[at + 1] + band[at + 2]) / 3f / mean * RoofBoardShade;
            band[at] = (byte)Math.Clamp(roof.R * shape, 0, 255);
            band[at + 1] = (byte)Math.Clamp(roof.G * shape, 0, 255);
            band[at + 2] = (byte)Math.Clamp(roof.B * shape, 0, 255);
        }
    }

    internal static byte[]? RoofBoardBand(byte[] rgba, int width, int height)
    {
        if (width < 1 || height < RoofBoardRows || rgba.Length < width * height * 4) return null;
        var output = new byte[width * RoofBoardRows * 4];
        for (var x = 0; x < width; x++)
        {
            var bottom = -1;
            for (var y = height - 1; y >= 0 && bottom < 0; y--)
                if (rgba[(y * width + x) * 4 + 3] != 0) bottom = y;
            if (bottom < RoofBoardRows - 1) return null;
            for (var row = 0; row < RoofBoardRows; row++)
            {
                var from = ((bottom - RoofBoardRows + 1 + row) * width + x) * 4;
                var to = (row * width + x) * 4;
                output[to] = rgba[from];
                output[to + 1] = rgba[from + 1];
                output[to + 2] = rgba[from + 2];
                output[to + 3] = 255;
            }
        }
        return output;
    }

    internal static (int Width, int Height, byte[] Bytes)? FlattenWallObject(byte[] rgba, int width, int height)
    {
        if (width < 2 || height < 2 || rgba.Length < width * height * 4) return null;
        var tops = new int[width];
        for (var x = 0; x < width; x++)
        {
            tops[x] = -1;
            for (var y = 0; y < height; y++)
                if (rgba[(y * width + x) * 4 + 3] > 32) { tops[x] = y; break; }
        }
        int Shift(int x, int sign) => sign * x / 2;
        int Spread(int sign)
        {
            int low = int.MaxValue, high = int.MinValue;
            for (var x = 0; x < width; x++)
            {
                if (tops[x] < 0) continue;
                var y = tops[x] - Shift(x, sign);
                low = Math.Min(low, y);
                high = Math.Max(high, y);
            }
            return high - low;
        }
        var direction = Spread(1) <= Spread(-1) ? 1 : -1;
        var lift = Enumerable.Range(0, width).Max(x => -Shift(x, direction));
        var tall = height + width / 2 + 1;
        var flat = new byte[width * tall * 4];
        int minY = tall, maxY = -1, minX = width, maxX = -1;
        for (var x = 0; x < width; x++)
        for (var y = 0; y < height; y++)
        {
            var from = (y * width + x) * 4;
            if (rgba[from + 3] == 0) continue;
            var ty = y - Shift(x, direction) - lift + width / 2;
            if (ty < 0 || ty >= tall) continue;
            Array.Copy(rgba, from, flat, (ty * width + x) * 4, 4);
            minY = Math.Min(minY, ty); maxY = Math.Max(maxY, ty);
            minX = Math.Min(minX, x); maxX = Math.Max(maxX, x);
        }
        if (maxY < 0) return null;
        int cropWidth = maxX - minX + 1, cropHeight = maxY - minY + 1;
        var cropped = new byte[cropWidth * cropHeight * 4];
        for (var y = 0; y < cropHeight; y++)
            Array.Copy(flat, ((minY + y) * width + minX) * 4, cropped, y * cropWidth * 4, cropWidth * 4);
        return (cropWidth, cropHeight, cropped);
    }

    internal static (byte[] Bytes, int Height) ComposeDormerFront(byte[] siding, int width, int height,
        (int Width, int Height, byte[] Bytes) window, int sill)
    {
        var composedHeight = Math.Max(height, sill + window.Height + 2);
        var extra = composedHeight - height;
        var output = new byte[width * composedHeight * 4];
        for (var y = 0; y < composedHeight; y++)
        {
            var sourceY = ((y - extra) % height + height) % height;
            Array.Copy(siding, sourceY * width * 4, output, y * width * 4, width * 4);
        }
        var left = (width - window.Width) / 2;
        var top = composedHeight - sill - window.Height;
        byte[] interior = [34, 38, 48];
        for (var y = 0; y < window.Height; y++)
        {
            int first = -1, last = -1;
            for (var x = 0; x < window.Width; x++)
            {
                if (window.Bytes[(y * window.Width + x) * 4 + 3] <= 32) continue;
                if (first < 0) first = x;
                last = x;
            }
            for (var x = 0; x < window.Width; x++)
            {
                var column = left + x;
                if (column < 0 || column >= width) continue;
                var to = ((top + y) * width + column) * 4;
                if (first >= 0 && x > first && x < last)
                    for (var c = 0; c < 3; c++) output[to + c] = interior[c];
                var from = (y * window.Width + x) * 4;
                var alpha = window.Bytes[from + 3] / 255f;
                for (var c = 0; c < 3; c++)
                    output[to + c] = (byte)MathF.Round(output[to + c] * (1 - alpha) + window.Bytes[from + c] * alpha);
            }
        }
        return (output, composedHeight);
    }
}
