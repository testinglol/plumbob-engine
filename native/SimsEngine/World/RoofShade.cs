namespace SimsEngine.World;

public sealed class RoofShade
{
    private const int PerTile = 8;
    private const float Cell = 0.25f;
    private static readonly float[] Radii = [0.12f, 0.3f, 0.55f, 0.85f];
    private static readonly (float X, float Y)[] Directions = Enumerable.Range(0, 8)
        .Select(i => (MathF.Cos(i * MathF.PI / 4), MathF.Sin(i * MathF.PI / 4))).ToArray();
    private readonly float[] top;
    private readonly int size;

    public RoofShade(int tiles)
    {
        size = tiles * PerTile;
        top = new float[size * size];
        Array.Fill(top, float.NegativeInfinity);
    }

    public void AddSurface(IReadOnlyList<RoofMeshVertex> triangles)
    {
        for (var i = 0; i + 2 < triangles.Count; i += 3)
        {
            var (a, b, c) = (triangles[i], triangles[i + 1], triangles[i + 2]);
            var denom = (b.Y - c.Y) * (a.X - c.X) + (c.X - b.X) * (a.Y - c.Y);
            if (MathF.Abs(denom) < 1e-8f) continue;
            int x0 = Math.Max(0, (int)MathF.Floor(MathF.Min(a.X, MathF.Min(b.X, c.X)) * PerTile));
            int x1 = Math.Min(size - 1, (int)MathF.Ceiling(MathF.Max(a.X, MathF.Max(b.X, c.X)) * PerTile));
            int y0 = Math.Max(0, (int)MathF.Floor(MathF.Min(a.Y, MathF.Min(b.Y, c.Y)) * PerTile));
            int y1 = Math.Min(size - 1, (int)MathF.Ceiling(MathF.Max(a.Y, MathF.Max(b.Y, c.Y)) * PerTile));
            for (var cy = y0; cy <= y1; cy++)
            for (var cx = x0; cx <= x1; cx++)
            {
                float x = (cx + 0.5f) / PerTile, y = (cy + 0.5f) / PerTile;
                var wa = ((b.Y - c.Y) * (x - c.X) + (c.X - b.X) * (y - c.Y)) / denom;
                var wb = ((c.Y - a.Y) * (x - c.X) + (a.X - c.X) * (y - c.Y)) / denom;
                var wc = 1f - wa - wb;
                if (wa < -1e-3f || wb < -1e-3f || wc < -1e-3f) continue;
                ref var cell = ref top[cy * size + cx];
                cell = MathF.Max(cell, wa * a.Height + wb * b.Height + wc * c.Height);
            }
        }
    }

    public void AddBlock(int x, int y, float height)
    {
        for (var cy = y * PerTile; cy < (y + 1) * PerTile; cy++)
        for (var cx = x * PerTile; cx < (x + 1) * PerTile; cx++)
            if ((uint)cx < (uint)size && (uint)cy < (uint)size)
                top[cy * size + cx] = MathF.Max(top[cy * size + cx], height);
    }

    private float Top(float x, float y)
    {
        int cx = (int)MathF.Floor(x * PerTile), cy = (int)MathF.Floor(y * PerTile);
        return (uint)cx < (uint)size && (uint)cy < (uint)size ? top[cy * size + cx] : float.NegativeInfinity;
    }

    public RoofMeshVertex[] Film(IReadOnlyList<RoofMeshVertex> triangles)
    {
        var output = new List<RoofMeshVertex>();
        for (var i = 0; i + 2 < triangles.Count; i += 3)
        {
            RoofMeshVertex[] corners = [triangles[i], triangles[i + 1], triangles[i + 2]];
            var (p, q, r) = (corners[0], corners[1], corners[2]);
            var denom = (q.X - p.X) * (r.Y - p.Y) - (q.Y - p.Y) * (r.X - p.X);
            if (MathF.Abs(denom) < 1e-6f) continue;
            var slopeX = ((q.Height - p.Height) * (r.Y - p.Y) - (r.Height - p.Height) * (q.Y - p.Y)) / denom;
            var slopeY = ((r.Height - p.Height) * (q.X - p.X) - (q.Height - p.Height) * (r.X - p.X)) / denom;
            int x0 = (int)MathF.Floor(corners.Min(v => v.X) / Cell), x1 = (int)MathF.Ceiling(corners.Max(v => v.X) / Cell);
            int y0 = (int)MathF.Floor(corners.Min(v => v.Y) / Cell), y1 = (int)MathF.Ceiling(corners.Max(v => v.Y) / Cell);
            for (var cy = y0; cy < y1; cy++)
            for (var cx = x0; cx < x1; cx++)
            {
                IReadOnlyList<RoofMeshVertex> piece = corners;
                piece = RoofShapeMesh.ClipAxis(piece, true, cx * Cell, true);
                piece = RoofShapeMesh.ClipAxis(piece, true, (cx + 1) * Cell, false);
                piece = RoofShapeMesh.ClipAxis(piece, false, cy * Cell, true);
                piece = RoofShapeMesh.ClipAxis(piece, false, (cy + 1) * Cell, false);
                if (piece.Count < 3) continue;
                var shaded = piece.Select(v => v with { U = 0.5f, V = Occlusion(v.X, v.Y, v.Height, slopeX, slopeY) }).ToArray();
                if (shaded.All(v => v.V < 0.01f)) continue;
                for (var k = 1; k + 1 < shaded.Length; k++)
                {
                    output.Add(shaded[0]);
                    output.Add(shaded[k]);
                    output.Add(shaded[k + 1]);
                }
            }
        }
        return [.. output];
    }

    private float Occlusion(float x, float y, float height, float slopeX, float slopeY)
    {
        var sum = 0f;
        foreach (var (dx, dy) in Directions)
        {
            var best = 0f;
            foreach (var radius in Radii)
            {
                var rise = Top(x + dx * radius, y + dy * radius) - (height + (slopeX * dx + slopeY * dy) * radius);
                if (rise <= 0.03f) continue;
                best = MathF.Max(best, rise / MathF.Sqrt(rise * rise + radius * radius) * (1f - radius * 0.55f));
            }
            sum += best;
        }
        return Math.Clamp(sum / Directions.Length * 1.6f, 0f, 1f);
    }
}
