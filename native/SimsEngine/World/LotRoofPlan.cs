using System.Buffers.Binary;
using SimsEngine.Formats;
using SimsEngine.Simulation;

namespace SimsEngine.World;

public enum AutoRoofStyle : byte
{
    Classic = 0,
    Gable = 1,
    None = 2,
}

public enum RoofTrim : byte
{
    None = 0,
    Thin = 1,
    Medium = 2,
    Thick = 3,
}

public enum RoofTrimColor : byte
{
    Matching = 0,
    White = 1,
}

public enum RoofEdge : byte
{
    None = 0,
    Matching = 1,
    White = 2,
}

public static class RoofTrimExtensions
{
    public static float Depth(this RoofTrim trim) => trim switch
    {
        RoofTrim.Thin => 0.08f,
        RoofTrim.Medium => 0.15f,
        RoofTrim.Thick => 0.25f,
        _ => 0f,
    };
}

public enum RoofShape : byte
{
    Gable = 0,
    Hip = 1,
    Shed = 2,
    Dormer = 3,
}

public readonly record struct DrawnRoof(int Level, int X, int Y, int Width, int Depth, RoofShape Shape, int Facing, float? Pitch = null,
    uint Window = 0, float? Rise = null, RoofEdge? Edge = null, bool Baked = false)
{
    public bool SamePlace(DrawnRoof other) =>
        Level == other.Level && X == other.X && Y == other.Y && Width == other.Width && Depth == other.Depth &&
        Shape == other.Shape && Facing == other.Facing;

    public int Right => X + Width;
    public int Bottom => Y + Depth;

    public bool Overlaps(int x, int y, int width, int depth) =>
        X < x + width && x < Right && Y < y + depth && y < Bottom;

    public bool Covers(int x, int y) => x >= X && x < Right && y >= Y && y < Bottom;

    public static int DefaultFacing(RoofShape shape, int width, int depth) =>
        shape == RoofShape.Shed ? (depth > width ? 1 : 2) : depth > width ? 1 : 0;

    public static int FacingCount(RoofShape shape) => shape == RoofShape.Shed ? 4 : 2;
}

public sealed class LotRoofPlan
{
    public static readonly ResourceType ChunkType = ResourceType.Parse("PBRf");
    private static readonly ResourceType SelectionChunkType = ResourceType.Parse("PBRs");
    private static readonly ResourceType ErasingChunkType = ResourceType.Parse("PBRe");
    private static readonly ResourceType GhostChunkType = ResourceType.Parse("PBRg");
    public const ushort ChunkId = 1;
    public const int MaxRoofs = 512;
    private const byte Version = 3;
    public const RoofTrim DefaultTrim = RoofTrim.Medium;
    private const byte BakedFlag = 0x80;
    private const int EntrySize = 14;
    private const float RiseSteps = 50f;
    private const float PitchSteps = 50f;

    private readonly List<DrawnRoof> roofs;

    private LotRoofPlan(AutoRoofStyle auto, RoofTrim trim, RoofTrimColor trimColor, List<DrawnRoof> roofs)
    {
        Auto = auto;
        Trim = trim;
        TrimColor = trimColor;
        this.roofs = roofs;
    }

    public AutoRoofStyle Auto { get; private set; }

    public AutoRoofStyle Shown => Auto == AutoRoofStyle.None && roofs.Any(roof => roof.Baked) ? AutoRoofStyle.Gable : Auto;

    public RoofTrim Trim { get; private set; }

    public RoofTrimColor TrimColor { get; private set; }

    public IReadOnlyList<DrawnRoof> Roofs => roofs;

    public bool IsDefault => Auto == AutoRoofStyle.Classic && Trim == DefaultTrim && TrimColor == RoofTrimColor.Matching && roofs.Count == 0;

    public IEnumerable<DrawnRoof> OnLevel(int level) => roofs.Where(roof => roof.Level == level);

    public static LotRoofPlan Read(IffFile lot)
    {
        var chunk = lot.Find(ChunkType, ChunkId);
        if (chunk is null) return new LotRoofPlan(AutoRoofStyle.Classic, DefaultTrim, RoofTrimColor.Matching, []);
        var data = chunk.Data.Span;
        var header = data.Length > 0 && data[0] == Version ? 6 : 4;
        if (data.Length < header || data[0] is not (1 or 2 or Version))
            return new LotRoofPlan(AutoRoofStyle.Classic, DefaultTrim, RoofTrimColor.Matching, []);
        var entrySize = data[0] == 1 ? 8 : EntrySize;
        var auto = data[1] <= (byte)AutoRoofStyle.None ? (AutoRoofStyle)data[1] : AutoRoofStyle.Classic;
        var trim = header == 6 && data[4] <= (byte)RoofTrim.Thick ? (RoofTrim)data[4] : DefaultTrim;
        var trimColor = header == 6 && data[5] <= (byte)RoofTrimColor.White ? (RoofTrimColor)data[5] : RoofTrimColor.Matching;
        var count = Math.Min(data[2] | (data[3] << 8), MaxRoofs);
        var list = new List<DrawnRoof>(count);
        for (var i = 0; i < count && header + (i + 1) * entrySize <= data.Length; i++)
        {
            var entry = data.Slice(header + i * entrySize, entrySize);
            if (entry[5] > (byte)RoofShape.Dormer) continue;
            var shape = (RoofShape)entry[5];
            var roof = new DrawnRoof(entry[0], entry[1], entry[2], entry[3], entry[4], shape, entry[6] % DrawnRoof.FacingCount(shape),
                entry[7] == 0 ? null : Math.Min((entry[7] - 1) / PitchSteps, LotRoof.MaxPitch));
            if (entrySize == EntrySize && (entry[13] & 0x7f) is > 0 and <= (byte)RoofEdge.White + 1)
                roof = roof with { Edge = (RoofEdge)((entry[13] & 0x7f) - 1) };
            if (entrySize == EntrySize && (entry[13] & BakedFlag) != 0)
                roof = roof with { Baked = true };
            if (entrySize == EntrySize && shape == RoofShape.Dormer)
                roof = roof with
                {
                    Window = BinaryPrimitives.ReadUInt32LittleEndian(entry[8..]),
                    Rise = entry[12] == 0 ? null : entry[12] / RiseSteps,
                };
            if (IsValid(roof)) list.Add(roof);
        }
        return new LotRoofPlan(auto, trim, trimColor, list);
    }

    public static bool IsValid(DrawnRoof roof) =>
        roof.Level is >= 1 and <= LotGeometry.MaxSupportedStories &&
        roof.Width >= 1 && roof.Depth >= 1 && roof.X >= 0 && roof.Y >= 0 &&
        roof.Right <= LotWalls.Size && roof.Bottom <= LotWalls.Size;

    public IffFile WriteTo(IffFile lot)
    {
        if (IsDefault)
            return lot.Find(ChunkType, ChunkId) is null ? lot : lot.WithoutChunk(ChunkType, ChunkId);
        var data = new byte[6 + roofs.Count * EntrySize];
        data[0] = Version;
        data[1] = (byte)Auto;
        data[2] = (byte)roofs.Count;
        data[3] = (byte)(roofs.Count >> 8);
        data[4] = (byte)Trim;
        data[5] = (byte)TrimColor;
        for (var i = 0; i < roofs.Count; i++)
        {
            var roof = roofs[i];
            var at = 6 + i * EntrySize;
            data[at] = (byte)roof.Level;
            data[at + 1] = (byte)roof.X;
            data[at + 2] = (byte)roof.Y;
            data[at + 3] = (byte)roof.Width;
            data[at + 4] = (byte)roof.Depth;
            data[at + 5] = (byte)roof.Shape;
            data[at + 6] = (byte)roof.Facing;
            data[at + 7] = roof.Pitch is { } pitch ? (byte)(Math.Round(Math.Clamp(pitch, 0f, LotRoof.MaxPitch) * PitchSteps) + 1) : (byte)0;
            BinaryPrimitives.WriteUInt32LittleEndian(data.AsSpan(at + 8), roof.Window);
            data[at + 12] = roof.Rise is { } rise ? (byte)Math.Clamp(Math.Round(rise * RiseSteps), 1, 255) : (byte)0;
            data[at + 13] = (byte)((roof.Edge is { } edge ? (byte)(edge + 1) : 0) | (roof.Baked ? BakedFlag : 0));
        }
        return lot.WithAddedOrReplacedChunk(ChunkType, ChunkId, data);
    }

    public bool SetAuto(AutoRoofStyle style)
    {
        var cleared = style != AutoRoofStyle.Gable && roofs.RemoveAll(roof => roof.Baked) > 0;
        if (Auto == style) return cleared;
        Auto = style;
        return true;
    }

    public bool SetTrim(RoofTrim trim)
    {
        if (Trim == trim) return false;
        Trim = trim;
        return true;
    }

    public bool SetTrimColor(RoofTrimColor color)
    {
        if (TrimColor == color) return false;
        TrimColor = color;
        return true;
    }

    public bool Add(DrawnRoof roof)
    {
        if (!IsValid(roof)) throw new ArgumentOutOfRangeException(nameof(roof));
        if (roofs.Contains(roof)) return false;
        if (roofs.Count >= MaxRoofs) throw new InvalidOperationException("This lot cannot hold any more roofs");
        roofs.Add(roof);
        return true;
    }

    public bool Remove(DrawnRoof roof) => roofs.Remove(roof);

    public DrawnRoof? Find(DrawnRoof place) =>
        roofs.Where(roof => roof.SamePlace(place)).Select(roof => (DrawnRoof?)roof).LastOrDefault();

    public int Bake(IReadOnlyCollection<DrawnRoof> generated)
    {
        var removed = roofs.RemoveAll(roof => roof.Shape != RoofShape.Dormer &&
            generated.Any(piece => piece.Level == roof.Level && piece.Overlaps(roof.X, roof.Y, roof.Width, roof.Depth)));
        var added = 0;
        foreach (var piece in generated.Select(piece => piece with { Baked = true }))
        {
            if (roofs.Count >= MaxRoofs) break;
            if (!IsValid(piece) || roofs.Contains(piece)) continue;
            roofs.Add(piece);
            added++;
        }
        return removed + added;
    }

    public static IffFile WithSelection(IffFile lot, DrawnRoof roof) =>
        lot.WithAddedOrReplacedChunk(SelectionChunkType, ChunkId,
            new[] { (byte)roof.Level, (byte)roof.X, (byte)roof.Y, (byte)roof.Width, (byte)roof.Depth, (byte)roof.Shape, (byte)roof.Facing });

    public static IffFile WithGhost(IffFile lot, DrawnRoof roof) =>
        lot.WithAddedOrReplacedChunk(GhostChunkType, ChunkId,
            new[] { (byte)roof.Level, (byte)roof.X, (byte)roof.Y, (byte)roof.Width, (byte)roof.Depth, (byte)roof.Shape, (byte)roof.Facing });

    public static DrawnRoof? Ghost(IffFile lot)
    {
        if (lot.Find(GhostChunkType, ChunkId) is not { Data.Length: 7 } chunk) return null;
        var data = chunk.Data.Span;
        return new DrawnRoof(data[0], data[1], data[2], data[3], data[4], (RoofShape)data[5], data[6]);
    }

    public static IffFile WithErasing(IffFile lot, IEnumerable<DrawnRoof> doomed) =>
        lot.WithAddedOrReplacedChunk(ErasingChunkType, ChunkId, doomed
            .SelectMany(roof => new[] { (byte)roof.Level, (byte)roof.X, (byte)roof.Y, (byte)roof.Width, (byte)roof.Depth, (byte)roof.Shape, (byte)roof.Facing })
            .ToArray());

    public static DrawnRoof[] Erasing(IffFile lot)
    {
        if (lot.Find(ErasingChunkType, ChunkId) is not { } chunk) return [];
        var data = chunk.Data.Span;
        var result = new DrawnRoof[data.Length / 7];
        for (var i = 0; i < result.Length; i++)
        {
            var entry = data.Slice(i * 7, 7);
            result[i] = new DrawnRoof(entry[0], entry[1], entry[2], entry[3], entry[4], (RoofShape)entry[5], entry[6]);
        }
        return result;
    }

    public static DrawnRoof? Selection(IffFile lot)
    {
        if (lot.Find(SelectionChunkType, ChunkId) is not { Data.Length: 7 } chunk) return null;
        var data = chunk.Data.Span;
        return new DrawnRoof(data[0], data[1], data[2], data[3], data[4], (RoofShape)data[5], data[6]);
    }

    public int Erase(int level, int x, int y, int width, int depth) =>
        roofs.RemoveAll(roof => roof.Level == level && roof.Overlaps(x, y, width, depth));

    public IEnumerable<DrawnRoof> Overlapping(int level, int x, int y, int width, int depth) =>
        roofs.Where(roof => roof.Level == level && roof.Overlaps(x, y, width, depth));

    public DrawnRoof? DormerAt(int level, int x, int y) =>
        roofs.Where(roof => roof.Shape == RoofShape.Dormer && roof.Level == level && roof.Covers(x, y))
            .Select(roof => (DrawnRoof?)roof).LastOrDefault();

    public bool Replace(DrawnRoof old, DrawnRoof updated)
    {
        var index = roofs.IndexOf(old);
        if (index < 0 || old == updated) return false;
        roofs[index] = updated;
        return true;
    }

    public LotRoofPlan Clone() => new(Auto, Trim, TrimColor, [.. roofs]);
}
