using System.Numerics;
using System.Runtime.InteropServices;

namespace SimsSDL;

public sealed partial class LotRenderer
{
    internal bool? Grass3DOverride { get; set; }

    internal static (uint Stride, float Lod) GrassDetail(float visualZoom)
    {
        float far = LotZoom.Far.Factor();
        float lod = visualZoom >= far
            ? Math.Clamp((FarToMediumZoomMidpoint - visualZoom) / (FarToMediumZoomMidpoint - far), 0f, 1f)
            : 1f + Math.Clamp((far - visualZoom) / (far - LotZoom.Farthest.Factor()), 0f, 1f);
        return (1u << (int)(lod + 0.2f), lod);
    }

    private bool GrassBeforeGrid => ShowsPlacement && BuildGridEnabled && _buildGridLevel1Buffer is not null;

    private bool DrawsGrass(float snowPack) =>
        LiveMode && TerrainDetail > 0 && snowPack < 0.5f &&
        (Grass3DOverride ?? (SuppressVanillaLightingActive && ClientPlugins?.Blackboard.GetValueOrDefault("lighting.grass3d") > 0.5f));

    private GrassPatch[]? _grassPatches;
    private GrassPatch[] _outerPatches = [];
    private int _outerFrontStart;
    private readonly List<GrassPatch> _nearbyGrass = [];
    private int _nearbyFrontStart;
    private Vector4 _nearbyBounds;
    private GPUBuffer? _outerLawn;
    private Vector4 _outerGrid;
    private bool _grassSkipRing;
    private uint _grassColorKey;
    private uint _roofColorKey;
    private (AvatarVertex[]? Brush, GrassPatch[]? Source, GrassPatch[]? Patches) _brushedGrass;

    internal readonly record struct GrassPatch(uint Index, Vector4 Bounds)
    {
        public bool Intersects(Vector4 clip) =>
            Bounds.Z >= clip.X && Bounds.W >= clip.Y && Bounds.X <= clip.Z && Bounds.Y <= clip.W;
    }

    private ReadOnlySpan<GrassPatch> NearbyGrass(Vector4 clip)
    {
        if (clip.X < _nearbyBounds.X || clip.Y < _nearbyBounds.Y || clip.Z > _nearbyBounds.Z || clip.W > _nearbyBounds.W)
        {
            _nearbyBounds = clip + new Vector4(-128, -128, 128, 128);
            _nearbyGrass.Clear();
            _nearbyFrontStart = 0;
            for (int i = 0; i < _outerPatches.Length; i++)
            {
                ref readonly var patch = ref _outerPatches[i];
                if (!patch.Intersects(_nearbyBounds)) continue;
                _nearbyGrass.Add(patch);
                if (i < _outerFrontStart) _nearbyFrontStart++;
            }
        }
        return CollectionsMarshal.AsSpan(_nearbyGrass);
    }

    private static (bool ReverseX, bool ReverseY) GrassTraversal(LotCamera camera) =>
        (camera is LotCamera.BottomLeft or LotCamera.BottomRight, camera is LotCamera.TopRight or LotCamera.BottomRight);

    internal static (TerrainVertex[] Grid, GrassPatch[] Patches, int FrontStart) SurroundingGrass(
        LotSurroundings terrain, IReadOnlyList<TerrainVertex> vertices, LotCamera camera)
    {
        int width = terrain.SurfaceMaskWidth, height = terrain.SurfaceMaskHeight;
        int margin = terrain.SurfaceMaskMargin, pitch = width + 1;
        var points = terrain.GrassPoints;
        if (points.Length == 0) return ([], [], 0);
        var grid = new TerrainVertex[points.Length];
        for (int y = 0; y <= height; y++)
        for (int x = 0; x <= width; x++)
        {
            if (x > margin + 1 && x < width - margin - 1 && y > margin + 1 && y < height - margin - 1) continue;
            int i = y * pitch + x;
            if (points[i] > 0)
            {
                grid[i] = vertices[points[i] - 1];
                continue;
            }

            // The coarse terrain spans two tiles. Missing points lie halfway along an edge or its diagonal.
            int dx = (x - margin) & 1, dy = (y - margin) & 1;
            if (x < dx || x + dx > width || y < dy || y + dy > height) continue;
            int step = dx + pitch * dy;
            if (points[i - step] == 0 || points[i + step] == 0) continue;
            var a = vertices[points[i - step] - 1];
            var b = vertices[points[i + step] - 1];
            grid[i] = new TerrainVertex((a.Position + b.Position) * 0.5f, (a.Grass + b.Grass) * 0.5f,
                (a.Color + b.Color) * 0.5f, (a.Dark + b.Dark) * 0.5f);
        }
        var (reverseX, reverseY) = GrassTraversal(camera);
        var patches = new GrassPatch[width * height];
        int back = 0, front = patches.Length;
        for (int row = 0; row < height; row++)
        for (int col = 0; col < width; col++)
        {
            bool foreground = col >= width - margin - 1 || row >= height - margin - 1;
            if (!foreground && col > margin && row > margin) continue;
            int x = reverseX ? width - 1 - col : col;
            int y = reverseY ? height - 1 - row : row;
            if (terrain.SurfaceMask[y * width + x] != 0) continue;
            int i = y * pitch + x;
            ref var a = ref grid[i];
            ref var b = ref grid[i + 1];
            ref var c = ref grid[i + pitch + 1];
            ref var d = ref grid[i + pitch];
            if (a.Dark.W == 0 || b.Dark.W == 0 || c.Dark.W == 0 || d.Dark.W == 0) continue;
            Vector2 lo = Vector2.Min(Vector2.Min(a.Position, b.Position), Vector2.Min(c.Position, d.Position));
            Vector2 hi = Vector2.Max(Vector2.Max(a.Position, b.Position), Vector2.Max(c.Position, d.Position));
            patches[foreground ? --front : back++] = new GrassPatch((uint)i, new Vector4(lo.X - 6, lo.Y - 8, hi.X + 6, hi.Y));
        }
        int count = patches.Length - front;
        Array.Reverse(patches, front, count);
        Array.Copy(patches, front, patches, back, count);
        Array.Resize(ref patches, back + count);
        return (grid, patches, back);
    }

    internal static GrassPatch[] GrassPatches(LotScene scene, bool skipRing)
    {
        if (scene.LotWidth is not (> 0 and <= 256) || scene.LotHeight is not (> 0 and <= 256) ||
            scene.TerrainVertices is not { } vertices || scene.ViewingBasement)
            return [];

        int width = scene.LotWidth.Value, height = scene.LotHeight.Value;
        if (vertices.Count != width * height * 6) return [];

        var indoors = scene.UnflooredGround?.Select(tile => tile.Y * width + tile.X).ToHashSet();
        var beds = new List<Vector2>();
        foreach (var sprite in scene.Sprites)
        {
            // A planted bed reaches the front corner of a 64 by 32 tile. Tree parts stop at the trunk.
            if (sprite is { Foliage: { } plant, Level: 1, Width: >= 64 } && sprite.Height - plant.RootY >= 15)
                beds.Add(new Vector2(sprite.X + sprite.Width * 0.5f, sprite.Y + plant.RootY));
        }
        int margin = skipRing ? 1 : 0;
        var patches = new List<GrassPatch>();
        var (reverseX, reverseY) = GrassTraversal(scene.Camera);
        for (int row = margin; row < height - margin; row++)
        for (int col = margin; col < width - margin; col++)
        {
            int x = reverseX ? width - 1 - col : col;
            int y = reverseY ? height - 1 - row : row;
            int start = (y * width + x) * 6;
            var a = vertices[start];
            if (a.GrassDepth is not (> 0f and < 1f) || (a.GrassHalf == 0 && indoors?.Contains(y * width + x) == true)) continue;
            var b = vertices[start + 1];
            var c = vertices[start + 2];
            var d = vertices[start + 4];
            if (a.X == b.X && a.Y == b.Y) continue;
            Vector2 top = new(a.X, a.Y), right = new(b.X, b.Y), bottom = new(c.X, c.Y), left = new(d.X, d.Y);
            Vector2 lo = Vector2.Min(Vector2.Min(top, right), Vector2.Min(bottom, left));
            Vector2 hi = Vector2.Max(Vector2.Max(top, right), Vector2.Max(bottom, left));
            if (CoversTile(beds, (lo + hi) * 0.5f)) continue;
            uint slot = (uint)((y - margin) * (width - 2 * margin) + x - margin);
            uint index = slot | ((uint)x << 16) | ((uint)y << 24);
            patches.Add(new GrassPatch(index, new Vector4(lo.X - 6, lo.Y - 8, hi.X + 6, hi.Y)));
        }
        return patches.ToArray();

        static bool CoversTile(List<Vector2> beds, Vector2 centre)
        {
            foreach (var bed in beds)
                if (MathF.Abs(bed.X - centre.X) < 3f && MathF.Abs(bed.Y - centre.Y) < 8f) return true;
            return false;
        }
    }

    private const int GrassBatchSize = 512;

    [StructLayout(LayoutKind.Sequential)]
    private unsafe struct Lawn
    {
        public Vector4 Rect, Canvas, Wind, Sun, Tint, Season, Phase, OuterGrid, Rooms;
        public fixed uint Patches[GrassBatchSize];
    }

    private readonly record struct GrassDraw(Vector4 Clip, Quad Transform, float Wetness, Vector2 Sun, bool Seasonal, Vector2 Turf = default);
    private GrassDraw? _litGrass;

    private GrassDraw? LitLawn(Quad transform, Vector2 canvas)
    {
        if (GrassBeforeGrid || _terrainBuffer is null || ClientPlugins?.Blackboard is not { } sky || !DrawsGrass(sky.GetValueOrDefault("sky.snowPack")))
            return null;
        Vector3 sun = SunOverride ?? new Vector3(sky.GetValueOrDefault("lighting.sunUp", 1f),
            sky.GetValueOrDefault("lighting.sunToward"), sky.GetValueOrDefault("lighting.sunRight"));
        return new GrassDraw(new Vector4(0f, 0f, canvas.X, canvas.Y), transform, sky.GetValueOrDefault("sky.wetness"),
            new Vector2(sun.Z, sun.Y), ClientPlugins.ActiveTerrainShaderPath is not null,
            new Vector2(sky.GetValueOrDefault("sky.autumnTurf"), sky.GetValueOrDefault("sky.springBloom")));
    }

    private unsafe void DrawLitGrass(nint command, GPUTexture color, GPUTexture depth, GPUTexture light, LotScene scene, GrassDraw draw,
        SimsSDL.Core.SceneViewport viewport, Vector2 canvas)
    {
        if (_terrainBuffer is not { } buffer) return;
        nint pass = BeginPass(command, color, depth, clearColor: false, clearDepth: false, label: "Grass");
        try
        {
            SDL_BindGPUGraphicsPipeline(pass, GPU.Pipeline(GPUContext.Program.Grass, GPUContext.DepthMode.MeshEdge));
            nint terrain = buffer.Handle;
            SDL_BindGPUVertexStorageBuffers(pass, 0, &terrain, 1);
            SDL_GPUTextureSamplerBinding* bindings = stackalloc SDL_GPUTextureSamplerBinding[2];
            bindings[0] = new SDL_GPUTextureSamplerBinding { texture = light.Handle, sampler = GPU.Sampler };
            bindings[1] = new SDL_GPUTextureSamplerBinding { texture = (_indoorCells ?? EmptyTransparent()).Handle, sampler = GPU.PixelSampler };
            SDL_BindGPUFragmentSamplers(pass, 0, bindings, 2);
            DrawGrass(command, pass, scene, draw);
            EncodeBuildPreviews(pass, command, viewport, canvas, SDL_GPU_SAMPLECOUNT_1);
        }
        finally
        {
            SDL_EndGPURenderPass(pass);
        }
    }

    private GrassPatch[] OutsideFloorBrush(GrassPatch[] patches)
    {
        var brush = _floorBrushVertices;
        if (!ShowsPlacement || !_floorBrushOnGround || brush.Length == 0) return patches;
        if (_brushedGrass.Brush != brush || _brushedGrass.Source != patches)
            _brushedGrass = (brush, patches, patches.Where(patch => !Brushed(patch.Bounds)).ToArray());
        return _brushedGrass.Patches!;

        bool Brushed(Vector4 bounds)
        {
            var centre = new Vector2(bounds.X + bounds.Z, bounds.Y + bounds.W + 8f) * 0.5f;
            for (int i = 0; i + 2 < brush.Length; i += 3)
            {
                Vector4 a = brush[i].Position, b = brush[i + 1].Position, c = brush[i + 2].Position;
                float ab = Side(a, b), bc = Side(b, c), ca = Side(c, a);
                if ((ab >= 0f && bc >= 0f && ca >= 0f) || (ab <= 0f && bc <= 0f && ca <= 0f)) return true;
            }
            return false;

            float Side(Vector4 from, Vector4 to) =>
                (to.X - from.X) * (centre.Y - from.Y) - (to.Y - from.Y) * (centre.X - from.X);
        }
    }

    private unsafe void DrawGrass(nint command, nint pass, LotScene scene, GrassDraw draw)
    {
        var (clip, transform, wetness, sun, seasonal, turf) = draw;
        var patches = _grassPatches ??= GrassPatches(scene, _grassSkipRing);
        if (patches.Length == 0 && _outerPatches.Length == 0) return;
        patches = OutsideFloorBrush(patches);
        float scale = transform.Rect.Z;
        Vector2 right = LotWind.Right(scene.CameraOrientation ?? 0);
        var (stride, lod) = GrassDetail(VisualZoomFactor);
        bool dense = TerrainDetail >= 2 && (!seasonal || (lod == 0f && scale >= MediumToNearZoomMidpoint));
        uint grid = seasonal || EffectiveVisualZoom <= LotZoom.Medium ? 32u : 64u;
        uint vertices = grid * grid / stride * (seasonal && dense ? 6u : 3u);
        var lawn = new Lawn
        {
            Rect = transform.Rect with { W = lod },
            Canvas = new Vector4(transform.CanvasPadding.X, transform.CanvasPadding.Y, right.X, right.Y),
            Wind = new Vector4(_wind.Direction, _wind.Seconds, _wind.Strength),
            Phase = _wind.Phase,
            Sun = new Vector4(sun, Math.Clamp(wetness, 0f, 1f), dense ? 2f : 1f),
            Tint = transform.Tint with { W = seasonal ? 1f : 0f },
            Season = new Vector4(turf, grid, stride),
            Rooms = new Vector4(scene.LotWidth ?? 0, scene.LotHeight ?? 0, (int)scene.Camera, (int)_heightMargin),
        };
        clip = (clip - new Vector4(transform.Rect.X, transform.Rect.Y, transform.Rect.X, transform.Rect.Y)) / scale;
        _grassColorKey = (uint)HashCode.Combine(lawn.Wind, lawn.Sun, turf) | 1u;
        if (_outerLawn is not { } outer || _terrainBuffer is not { } inner)
        {
            DrawGrassPatches(command, pass, patches, clip, &lawn, vertices);
            return;
        }
        var nearby = NearbyGrass(clip);
        DrawOuter(command, pass, nearby[.._nearbyFrontStart], clip, &lawn, vertices, outer, inner);
        DrawGrassPatches(command, pass, patches, clip, &lawn, vertices);
        DrawOuter(command, pass, nearby[_nearbyFrontStart..], clip, &lawn, vertices, outer, inner);
    }

    private unsafe void DrawOuter(nint command, nint pass, ReadOnlySpan<GrassPatch> patches, Vector4 clip, Lawn* lawn,
        uint vertices, GPUBuffer outer, GPUBuffer inner)
    {
        if (patches.IsEmpty) return;
        nint handle = outer.Handle;
        SDL_BindGPUVertexStorageBuffers(pass, 0, &handle, 1);
        lawn->OuterGrid = _outerGrid;
        DrawGrassPatches(command, pass, patches, clip, lawn, vertices);
        handle = inner.Handle;
        SDL_BindGPUVertexStorageBuffers(pass, 0, &handle, 1);
        lawn->OuterGrid = Vector4.Zero;
    }

    private static unsafe void DrawGrassPatches(nint command, nint pass, ReadOnlySpan<GrassPatch> patches, Vector4 clip, Lawn* lawn, uint vertices)
    {
        uint count = 0;
        static void Submit(nint command, nint pass, Lawn* batch, uint vertices, uint count)
        {
            SDL_PushGPUVertexUniformData(command, 0, (nint)batch, (uint)sizeof(Lawn));
            SDL_DrawGPUPrimitives(pass, vertices, count, 0, 0);
        }

        foreach (var patch in patches)
        {
            if (!patch.Intersects(clip)) continue;
            lawn->Patches[count++] = patch.Index;
            if (count < GrassBatchSize) continue;
            Submit(command, pass, lawn, vertices, count);
            count = 0;
        }
        if (count > 0) Submit(command, pass, lawn, vertices, count);
    }
}
