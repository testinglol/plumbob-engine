using SimsEngine.Formats;
using SimsSDL.UI;
using System.Numerics;
using SimsSDL.Core;
using LotCamera = SimsSDL.Core.LotCamera;

namespace SimsEngine.Tests.Client;

public sealed class LotSurroundingsTests
{
    [Fact]
    public void ShadowMapReplacementChecksTheCurrentPixelsAndLayout()
    {
        var scene = new LotScene.OverheadMapData(4, 2, 8, new byte[32]);
        var animation = scene with { Pixels = scene.Pixels.ToArray() };
        animation.Pixels[^1] = 45;
        var reloaded = scene with { Pixels = scene.Pixels.ToArray() };

        Assert.True(SimsSDL.LotRenderer.SameEnvironmentMap(null, null));
        Assert.False(SimsSDL.LotRenderer.SameEnvironmentMap(null, scene));
        Assert.True(SimsSDL.LotRenderer.SameEnvironmentMap(scene, reloaded));
        Assert.False(SimsSDL.LotRenderer.SameEnvironmentMap(scene, animation));
        Assert.False(SimsSDL.LotRenderer.SameEnvironmentMap(animation, reloaded));
        Assert.False(SimsSDL.LotRenderer.SameEnvironmentMap(animation, null));
        Assert.False(SimsSDL.LotRenderer.SameEnvironmentMap(scene, scene with { Width = 2, Height = 4 }));
        Assert.False(SimsSDL.LotRenderer.SameEnvironmentMap(scene, scene with { SamplesPerTile = 4 }));
    }

    [Theory]
    [InlineData(44, 48, 255)]
    [InlineData(44, 41, 0)]
    [InlineData(48, 44, 65)]
    public void VacationGroundExtendsPastTheNeighborBeforeBlendingIntoTheSurroundings(int house, int neighbor, byte wear)
    {
        var scene = BuildTestScene(16, 16) with { House = house, TerrainHeights = new short[256] };
        var original = new LotSurroundings(scene, 40);
        var ground = new LotSurroundings(scene, 40, [new(neighbor, new(36, 0), new(48, 16))]);
        int Index(int x)
        {
            var point = new Vector2(x, 8);
            var size = new Vector2(16);
            var cam = scene.Camera.CameraPoint(point, size);
            var projected = scene.Camera.ProjectedPoint(point, size);
            return Enumerable.Range(0, ground.Terrain.Count).First(i =>
                ground.Terrain[i].X == projected.X && MathF.Abs(ground.Depths[i] - (0.62f - 0.003f * (cam.X + cam.Y))) < 0.00001f);
        }

        Assert.Equal(original.Terrain[Index(22)], ground.Terrain[Index(22)]);
        Assert.Equal(wear, ground.Terrain[Index(40)].Grass);
        Assert.Equal(wear, ground.Terrain[Index(34)].Grass);
        int middle = Index(30);
        Assert.NotEqual(wear, ground.Terrain[middle].Grass);
        Assert.NotEqual(original.Terrain[middle].Grass, ground.Terrain[middle].Grass);
    }

    [Fact]
    public void AdjacentBeachesAndWoodsShareTheTransitionBetweenThem()
    {
        LotSurroundings.NeighborGround beach = new(48, new(0, 0), new(30, 30));
        LotSurroundings.NeighborGround woods = new(44, new(34, 0), new(64, 30));
        var middle = LotSurroundings.VacationWeights([beach, woods], 32, 16);
        Assert.Equal(middle.X, middle.Y);
        Assert.True(middle.X > 0.4f);
        Assert.Equal(middle, LotSurroundings.VacationWeights([woods, beach], 32, 16));
    }

    private static IffFile ReadHouse(int number)
    {
        var game = TestGameLocator.Locate();
        Assert.NotNull(game);
        return IffFile.Open(Path.Combine(game, "UserData", "Houses", $"House{number:D2}.iff"));
    }

    private static LotSurroundings.StreetMap Streets(IffFile lot, int size, int margin)
    {
        var floors = SimsEngine.World.LotFloors.Read(lot, 1);
        var meshes = new List<LotScene.Mesh>();
        for (int x = 1; x < size - 1; x++)
        for (int y = 1; y < size - 1; y++)
            if (floors[x, y] is >= 9 and <= 12)
                meshes.Add(RoadTileMesh(LotCamera.TopLeft, new(size), x, y, floors[x, y], floors[x, y] == 12 ? 2 : 0));
        return new LotSurroundings(BuildTestScene(size, size, meshes: meshes), margin).Streets;
    }

    [InstalledTheory]
    [InlineData(7, 0, 3, 36, 41)]
    [InlineData(10, 1, 0, 11, 52)]
    public void NeighborPathsMeetHouseFiveSidewalks(int house, int cellX, int turns, int pathEdge, int sidewalkEdge)
    {
        var active = ReadHouse(5);
        var streets = LotThumbnailGenerator.StreetBands(active, 52, 52);
        var layout = new LotThumbnailGenerator.NeighborLayout(52, 52, streets, Streets(active, 52, 24));
        var placement = layout.Place(cellX, 1, ReadHouse(house));
        Assert.NotNull(placement);
        Assert.Equal(46.5f, streets[0].Center);
        Assert.Equal(turns, placement.Value.Turns);
        Assert.Equal(sidewalkEdge, pathEdge + placement.Value.Offset.X);
        Assert.Equal(150f, placement.Value.ElevationOffset);
    }

    [InstalledFact]
    public void CornerNeighborsFaceTheStreetAtTheirOwnPathAndClearTheDividedRoad()
    {
        var active = ReadHouse(7);
        var streets = LotThumbnailGenerator.StreetBands(active, 48, 48);
        var roads = Streets(active, 48, 96);
        var layout = new LotThumbnailGenerator.NeighborLayout(48, 48, streets, Streets(active, 48, 16));
        var placed = new List<LotThumbnailGenerator.NeighborPlacement>();
        foreach (var (house, x, y) in new[] { (5, 0, -1), (10, 1, 0), (3, -1, -1), (6, -1, 1) })
        {
            var result = layout.Place(x, y, ReadHouse(house));
            Assert.NotNull(result);
            var p = result.Value;
            Assert.False(roads.Overlaps(p.Min, p.Max));
            Assert.DoesNotContain(placed, other => other.Min.X < p.Max.X && other.Max.X > p.Min.X &&
                other.Min.Y < p.Max.Y && other.Max.Y > p.Min.Y);
            placed.Add(p);
        }
        Assert.Equal(0, placed[0].Turns);
        Assert.Equal(0, placed[1].Turns);
        Assert.Equal(52f, placed[1].Offset.X + 11);
        Assert.Equal(3, placed[2].Turns);
        Assert.True(roads.HasRoad(placed[2].Offset + new Vector2(28, -3.5f)));
        Assert.Equal(3, placed[3].Turns);
        Assert.Equal(48f, placed[3].Offset.Y - 32);

        var opposite = new LotThumbnailGenerator.NeighborLayout(48, 48, streets, roads);
        var across = opposite.Place(0, 1, ReadHouse(10));
        Assert.NotNull(across);
        Assert.True(roads.HasRoad(new(14, 80)));
        Assert.True(roads.HasRoad(new(22, 80)));
        Assert.False(roads.Overlaps(across.Value.Min, across.Value.Max));
        Assert.True(across.Value.Max.X <= 9 || across.Value.Min.X >= 28);
    }

    private static LotScene BuildTestScene(
        int width,
        int height,
        int cameraOrientation = 0,
        List<LotScene.Mesh>? meshes = null,
        IReadOnlyList<IReadOnlyList<LotScene.Sprite>>? scenery = null)
    {
        var camera = (LotCamera)(((cameraOrientation % 4) + 4) % 4);
        var size = new Vector2(width, height);
        var vertices = new LotScene.TerrainVertex[width * height * 6];
        ReadOnlySpan<(int Dx, int Dy)> corners = [(0, 0), (1, 0), (1, 1), (1, 1), (0, 1), (0, 0)];
        for (int ty = 0; ty < height; ty++)
        {
            for (int tx = 0; tx < width; tx++)
            {
                bool padding = tx == 0 || ty == 0 || tx == width - 1 || ty == height - 1;
                for (int c = 0; c < 6; c++)
                {
                    int vx = tx + corners[c].Dx;
                    int vy = ty + corners[c].Dy;
                    Vector2 p = camera.ProjectedPoint(new Vector2(vx, vy), size);
                    byte r = padding ? (byte)10 : (byte)(50 + vx);
                    byte g = padding ? (byte)20 : (byte)(120 + vy);
                    byte b = padding ? (byte)30 : (byte)40;
                    vertices[(ty * width + tx) * 6 + c] = new LotScene.TerrainVertex(p.X, p.Y, r, g, b, 15, 60, 20, 80);
                }
            }
        }

        return new LotScene
        {
            SchemaVersion = 1,
            House = 5,
            Width = 2048f,
            Height = 1024f,
            LotWidth = width,
            LotHeight = height,
            CameraOrientation = cameraOrientation,
            OriginX = 0f,
            OriginY = 0f,
            Textures = [new LotScene.Texture("road0.bmp", 64, 32), new LotScene.Texture("road1.bmp", 64, 32), new LotScene.Texture("sidewalk.bmp", 64, 32)],
            Sprites = [],
            Limitations = [],
            TerrainVertices = vertices,
            Meshes = meshes ?? [],
            Scenery = scenery,
        };
    }

    [Fact]
    public void WiderViewsUseTheNextUncoveredMarginWithinTheVertexBudget()
    {
        var canvas = new Vector2(2560, 1916);
        int next = SimsSDL.LotRenderer.NextSurroundingsMargin(canvas, 2.5f, 64, 52, 52, 512 * 1024);
        Assert.Equal(120, next);
        int available = 512 * 1024 - LotSurroundings.TerrainVertexCount(52, 52, next);
        Assert.Equal(178, SimsSDL.LotRenderer.NextSurroundingsMargin(canvas, 2.5f, next, 52, 52, available));
        Assert.Equal(0, SimsSDL.LotRenderer.NextSurroundingsMargin(canvas, 2.5f, 178, 52, 52, available));
        Assert.Equal(0, SimsSDL.LotRenderer.NextSurroundingsMargin(canvas, 2.5f, 64, 52, 52,
            LotSurroundings.TerrainVertexCount(52, 52, next) - 1));
    }

    [Theory]
    [InlineData(16, 16, 4)]
    [InlineData(15, 23, 35)]
    [InlineData(32, 19, 64)]
    public void TerrainBudgetIncludesTheTransitionBetweenGridSizes(int width, int height, int margin)
    {
        var surroundings = new LotSurroundings(BuildTestScene(width, height), margin);
        Assert.Equal(LotSurroundings.TerrainVertexCount(width, height, margin), surroundings.Terrain.Count);
        Assert.Equal(surroundings.Terrain.Count, surroundings.Depths.Length);
        Assert.False(surroundings.UsesLotSprites);
    }

    [Fact]
    public void TerrainEditsOnlyInvalidateSurroundingsAtTheBoundary()
    {
        var scene = BuildTestScene(16, 16);
        var vertices = scene.TerrainVertices!.ToArray();
        var edited = scene with { TerrainVertices = vertices };
        vertices[6 * (8 * 16 + 8)] = new(0, 0, 0, 0, 0);
        Assert.True(LotSurroundings.SameTerrainBoundary(scene, edited));
        vertices[6 * (8 * 16 + 2)] = new(0, 0, 0, 0, 0);
        Assert.False(LotSurroundings.SameTerrainBoundary(scene, edited));
    }

    [Theory]
    [InlineData(0)]
    [InlineData(1)]
    [InlineData(2)]
    [InlineData(3)]
    public void SurroundingGrassCoversBothTerrainGridsAndSkipsTheLotAndPaving(int rotation)
    {
        const int size = 16, margin = 14;
        var scene = BuildTestScene(size, size, rotation);
        var terrain = new LotSurroundings(scene, margin);
        int width = terrain.SurfaceMaskWidth;
        var vertices = terrain.Terrain.Select(v => new SimsSDL.TerrainVertex
        {
            Position = new(v.X, v.Y),
            Dark = new(0, 0, 0, v.GrassDepth)
        }).ToArray();
        foreach (byte mask in new byte[] { 0x10, 0x20, 0x40, 0x80 })
            terrain.SurfaceMask[margin * width + mask / 16] = mask;
        var (grid, patches, frontStart) = SimsSDL.LotRenderer.SurroundingGrass(terrain, vertices, scene.Camera);
        Assert.Equal(width * width - (size - 2) * (size - 2) - 4, patches.Length);
        Assert.Equal(patches.Length, patches.Select(p => p.Index).Distinct().Count());
        var order = new HashSet<(int, int)>();
        for (int j = 0; j < patches.Length; j++)
        {
            var patch = patches[j];
            int i = (int)patch.Index, x = i % (width + 1), y = i / (width + 1);
            Assert.Equal(0, terrain.SurfaceMask[y * width + x]);
            x -= margin;
            y -= margin;
            Assert.True(x < 1 || y < 1 || x >= size - 1 || y >= size - 1);
            var view = scene.Camera.CameraPoint(new(x + 0.5f, y + 0.5f), new(size));
            Assert.Equal(view.X >= size - 1 || view.Y >= size - 1, j >= frontStart);
            int vx = (int)MathF.Floor(view.X), vy = (int)MathF.Floor(view.Y);
            Assert.DoesNotContain((vx + 1, vy), order);
            Assert.DoesNotContain((vx, vy + 1), order);
            order.Add((vx, vy));
            Assert.Equal(scene.Camera.ProjectedPoint(new Vector2(x, y), new Vector2(size)), grid[i].Position);
            Assert.InRange(grid[i].Dark.W, 0.001f, 0.999f);
        }
        Assert.Empty(new LotSurroundings(scene with { TerrainFrost = 1f }, margin).GrassPoints);
        Assert.Empty(new LotSurroundings(scene with { House = 28 }, margin).GrassPoints);
    }

    private static LotScene.Mesh RoadTileMesh(LotCamera camera, Vector2 lotSize, int x, int y, ushort pattern, int texture)
    {
        ReadOnlySpan<(int Dx, int Dy, float U, float V)> quad =
        [
            (0, 0, 0.5f, 0f),
            (1, 0, 1f, 0.5f),
            (1, 1, 0.5f, 1f),
            (1, 1, 0.5f, 1f),
            (0, 1, 0f, 0.5f),
            (0, 0, 0.5f, 0f),
        ];
        var verts = new LotScene.MeshVertex[6];
        for (int i = 0; i < 6; i++)
        {
            Vector2 p = camera.ProjectedPoint(new Vector2(x + quad[i].Dx, y + quad[i].Dy), lotSize);
            verts[i] = new LotScene.MeshVertex(p.X, p.Y, 1f, quad[i].U, quad[i].V, 0f, 1f, 0f);
        }

        return new LotScene.Mesh(
            texture: texture,
            objectID: 0,
            depth: 0f,
            vertices: verts,
            level: 1,
            unlit: true,
            floor: new LotScene.FloorSurface(x, y, pattern, 0, level: 1));
    }

    [Theory]
    [InlineData(0)]
    [InlineData(1)]
    [InlineData(2)]
    [InlineData(3)]
    public void GrassUsesTheSameRootsWithOrWithoutSurroundings(int rotation)
    {
        var scene = BuildTestScene(8, 8, rotation);
        var terrain = scene.TerrainVertices!.ToArray();
        const int tile = 3 * 8 + 4;
        int start = tile * 6;
        for (int i = start; i < start + 6; i++) terrain[i] = terrain[i] with { GrassDepth = 0.5f };
        Array.Fill(terrain, terrain[start], start + 6, 6);
        scene = scene with { TerrainVertices = terrain };
        var full = Assert.Single(SimsSDL.LotRenderer.GrassPatches(scene, false));
        var inner = Assert.Single(SimsSDL.LotRenderer.GrassPatches(scene, true));
        Assert.Equal((uint)tile, full.Index & 65535u);
        Assert.Equal(2u * 6 + 3, inner.Index & 65535u);
        Assert.Equal(0x0304u, inner.Index >> 16);
        Assert.Equal(full.Index >> 16, inner.Index >> 16);
        Assert.Equal(full.Bounds, inner.Bounds);
        foreach (var corner in terrain[start..(start + 6)])
        {
            Assert.InRange(corner.X, full.Bounds.X, full.Bounds.Z);
            Assert.InRange(corner.Y - 8f, full.Bounds.Y, full.Bounds.W);
        }
        var bed = new LotScene.Sprite
        {
            X = (terrain[start].X + terrain[start + 2].X) * 0.5f - 32,
            Y = (terrain[start].Y + terrain[start + 2].Y) * 0.5f - 33,
            Width = 64, Height = 49, Foliage = new(33, 4, 3), Level = 1, Texture = 0, Flip = false,
        };
        Assert.Empty(SimsSDL.LotRenderer.GrassPatches(scene with { Sprites = [bed] }, true));
        Assert.Single(SimsSDL.LotRenderer.GrassPatches(scene with { Sprites = [bed with { Height = 35 }] }, true));
        Assert.Empty(SimsSDL.LotRenderer.GrassPatches(scene with { UnflooredGround = [new(4, 3, 0, 1, 0)] }, true));
        Assert.Empty(SimsSDL.LotRenderer.GrassPatches(scene with { TerrainVertices = [] }, true));
    }

    [Theory]
    [InlineData(0)]
    [InlineData(1)]
    [InlineData(2)]
    [InlineData(3)]
    public void SteepLawnStaysInCameraOrderEvenWhenTheFrontTileProjectsHigher(int rotation)
    {
        var scene = BuildTestScene(8, 8, rotation);
        var terrain = scene.TerrainVertices!.ToArray();
        int[] slots = [2 * 6 + 2, 2 * 6 + 3];
        if (rotation >= 2) Array.Reverse(slots);
        for (int i = 0; i < slots.Length; i++)
        {
            int start = (3 * 8 + 1 + slots[i] % 6) * 6;
            for (int j = start; j < start + 6; j++)
                terrain[j] = terrain[j] with { GrassDepth = 0.5f, Y = terrain[j].Y - i * 24 };
        }
        var patches = SimsSDL.LotRenderer.GrassPatches(scene with { TerrainVertices = terrain }, true);
        Assert.Equal(slots, patches.Select(p => (int)(p.Index & 65535u)));
        Assert.True(patches[0].Bounds.W > patches[1].Bounds.W);
    }

    [Theory]
    [InlineData(0, 1, 1)]
    [InlineData(1, 1, -1)]
    [InlineData(2, -1, -1)]
    [InlineData(3, -1, 1)]
    public void OnlyForegroundLawnReachesAcrossGroundFloorEdges(int rotation, int dx, int dy)
    {
        var path = RoadTileMesh((LotCamera)rotation, new Vector2(8), 3, 3, 9, 0);
        var scene = BuildTestScene(8, 8, rotation, [path]);
        var terrain = scene.TerrainVertices!.ToArray();
        scene = scene with { TerrainVertices = terrain };
        void SetLawn(int x, int y)
        {
            int start = (y * 8 + x) * 6;
            for (int i = start; i < start + 6; i++) terrain[i] = terrain[i] with { GrassDepth = 0.5f };
        }

        const int tile = 3 * 8 + 3;
        SetLawn(3 - dx, 3);
        SetLawn(3, 3 - dy);
        Assert.Equal(Vector2.Zero, SimsSDL.LotRenderer.LawnBorders(scene)[tile]);
        SetLawn(3 + dx, 3);
        Assert.Equal(new Vector2(dx, 0), SimsSDL.LotRenderer.LawnBorders(scene)[tile]);
        SetLawn(3, 3 + dy);
        Assert.Equal(new Vector2(dx, dy), SimsSDL.LotRenderer.LawnBorders(scene)[tile]);
        var lighting = new SimsSDL.Core.SceneLighting(new SimsSDL.Core.SceneLighting.RGB(255, 255, 255),
            [new(0, true, 0, 0, 255, 255, 255), new(1, false, 0, 0, 255, 255, 255)]);
        Assert.Equal(Vector2.Zero, SimsSDL.LotRenderer.LawnBorders(scene with { Lighting = lighting, Meshes = [path with { Room = 1 }] })[tile]);
        Assert.Equal(new Vector2(dx, dy), SimsSDL.LotRenderer.LawnBorders(scene with { Lighting = lighting, Meshes = [path with { Room = 0 }] })[tile]);
        foreach (var excluded in new[] { path with { Raised = true }, path with { Level = 2 },
            path with { Floor = path.Floor! with { Pattern = 65535 } }, path with { Floor = path.Floor! with { Half = 1 } } })
            Assert.Equal(Vector2.Zero, SimsSDL.LotRenderer.LawnBorders(scene with { Meshes = [excluded] })[tile]);
    }

    [Theory]
    [InlineData(0f)]
    [InlineData(0.6f)]
    [InlineData(1f)]
    public void TerrainExtensionKeepsSavedSnowAcrossTheMargin(float frost)
    {
        var scene = BuildTestScene(16, 16);
        var ground = new LotSurroundings(scene with
        {
            TerrainHeights = new short[256],
            TerrainFrost = frost,
            TerrainVertices = scene.TerrainVertices!.Select(v =>
                new LotScene.TerrainVertex(v.X, v.Y, 230, 240, 255, 161, 180, 210, 0)).ToArray()
        }, margin: 24);
        Assert.NotEmpty(ground.Terrain);
        Assert.InRange(ground.Terrain.Min(v => v.DB!.Value), (byte)(7 + 202 * frost), (byte)(15 + 202 * frost));
        if (frost == 1f)
            Assert.All(ground.Terrain, v => Assert.True(v.B > v.G && v.G > v.R));
    }

    [Fact]
    public void TerrainExtension_UsesInteriorBoundaryAndIgnoresPaddingRing()
    {
        var scene = BuildTestScene(16, 16);
        var surroundings = new LotSurroundings(scene, margin: 12);

        Assert.NotEmpty(surroundings.Terrain);
        Assert.Equal(surroundings.Terrain.Count, surroundings.Depths.Length);
        Assert.Equal(0, surroundings.Terrain.Count % 6);
        Assert.All(surroundings.Terrain, v =>
        {
            Assert.NotEqual((byte)10, v.R);
            Assert.InRange(v.R, (byte)51, (byte)65);
            Assert.InRange(v.G, (byte)121, (byte)135);
        });
        Assert.All(surroundings.Depths, d => Assert.InRange(d, 0.001f, 0.999f));
    }

    [Theory]
    [InlineData(true, 24)]
    [InlineData(false, 24)]
    [InlineData(true, 7)]
    [InlineData(false, 7)]
    public void Roads_DoNotRepeatCrosswalksBeyondNarrowExits(bool alongX, int length)
    {
        const int size = 26;
        var meshes = new List<LotScene.Mesh>();
        for (int along = 1; along <= length; along++)
        for (int across = 12; across <= 13; across++)
        {
            var (x, y) = alongX ? (along, across) : (across, along);
            bool stripe = along is 1 or 3;
            ushort pattern = stripe ? (ushort)(alongX ? 11 : 10) : (ushort)9;
            meshes.Add(RoadTileMesh(LotCamera.TopLeft, new Vector2(size), x, y, pattern, stripe ? 1 : 0));
        }

        var scene = BuildTestScene(size, size, cameraOrientation: 0, meshes: meshes);
        var surroundings = new LotSurroundings(scene, margin: 12);
        Assert.Equal((length == 24 ? 2 : 1) * 2 * 12 * 6, surroundings.Roads.Sum(m => m.Vertices.Count));
        Assert.All(surroundings.Roads, mesh => Assert.Equal(0, mesh.Texture));
    }

    [Theory]
    [InlineData(2, true)]
    [InlineData(17, true)]
    [InlineData(1, false)]
    [InlineData(18, false)]
    public void Roads_ContinueThroughCornerOnlyWhenTheSideStreetPassesTheJunction(int start, bool through)
    {
        const int size = 26;
        var lotSize = new Vector2(size);
        var camera = LotCamera.TopLeft;
        var meshes = new List<LotScene.Mesh>();
        for (int x = 1; x <= size - 2; x++)
        for (int y = 1; y <= size - 2; y++)
        {
            if (y <= 2 || (x >= start && x < start + 7))
                meshes.Add(RoadTileMesh(camera, lotSize, x, y, 9, 0));
            else if (y == 3)
                meshes.Add(RoadTileMesh(camera, lotSize, x, y, 12, 2));
        }

        var scene = BuildTestScene(size, size, cameraOrientation: 0, meshes: meshes);
        var surroundings = new LotSurroundings(scene, margin: 12);
        var point = camera.ProjectedPoint(new Vector2(start + 3.5f, -6.5f), lotSize);
        var asphalt = surroundings.Roads.Single(m => m.Texture == 0);
        Assert.Equal(through, asphalt.Vertices.Chunk(6).Any(tile =>
            Vector2.Distance(new Vector2(tile.Average(v => v.X), tile.Average(v => v.Y)), point) < 1.5f));
    }

    [Fact]
    public void Roads_MirrorLengthwiseEdgeAndContinuePerpendicularExitWithSixTileCycle()
    {
        const int size = 20;
        var lotSize = new Vector2(size, size);
        var camera = LotCamera.TopLeft;
        var meshes = new List<LotScene.Mesh>();

        for (int x = 1; x <= size - 2; x++)
        {
            int phase = (x - 1) % 6;
            int roadTex = phase < 3 ? 0 : 1;
            meshes.Add(RoadTileMesh(camera, lotSize, x, size - 2, 10, roadTex));
            meshes.Add(RoadTileMesh(camera, lotSize, x, size - 3, 11, roadTex));
            meshes.Add(RoadTileMesh(camera, lotSize, x, size - 4, 12, 2));
        }

        var scene = BuildTestScene(size, size, cameraOrientation: 0, meshes: meshes);
        var surroundings = new LotSurroundings(scene, margin: 24);

        Assert.NotEmpty(surroundings.Roads);
        int totalVertices = surroundings.Roads.Sum(m => m.Vertices.Count);
        int mirroredAlongBottom = (size - 2) * 3 * 6;
        int continuedLeftAndRight = 2 * 6 * 24 * 6;
        Assert.Equal(mirroredAlongBottom + continuedLeftAndRight, totalVertices);

        int tex0Verts = surroundings.Roads.Where(m => m.Texture == 0).Sum(m => m.Vertices.Count);
        int tex1Verts = surroundings.Roads.Where(m => m.Texture == 1).Sum(m => m.Vertices.Count);
        Assert.True(tex0Verts > 0);
        Assert.True(tex1Verts > 0);
    }

    [Fact]
    public void Roads_CenterlineBorderHalfStreet_CompletesCornerTurnOuterSidewalksAndDividedBoulevard()
    {
        const int size = 48;
        var lotSize = new Vector2(size, size);
        var camera = LotCamera.BottomLeft;
        var meshes = new List<LotScene.Mesh>();

        for (int y = 1; y <= 38; y++)
        {
            if (y <= 37)
                meshes.Add(RoadTileMesh(camera, lotSize, 41, y, 12, 2));
            meshes.Add(RoadTileMesh(camera, lotSize, 43, y, 9, 0));
            meshes.Add(RoadTileMesh(camera, lotSize, 44, y, 9, 0));
            meshes.Add(RoadTileMesh(camera, lotSize, 45, y, 9, 0));
            bool dash = ((y - 2) % 6) < 3 && y >= 2;
            meshes.Add(RoadTileMesh(camera, lotSize, 46, y, dash ? (ushort)11 : (ushort)9, dash ? 1 : 0));
        }

        for (int x = 1; x <= 41; x++)
            meshes.Add(RoadTileMesh(camera, lotSize, x, 37, 12, 2));

        for (int y = 39; y <= 45; y++)
        {
            for (int x = 1; x <= 46; x++)
            {
                bool dash = y == 42 && x < 43 && ((x - 1) % 6) < 3;
                meshes.Add(RoadTileMesh(camera, lotSize, x, y, dash ? (ushort)10 : (ushort)9, dash ? 1 : 0));
            }
        }

        meshes.Add(RoadTileMesh(camera, lotSize, 9, 46, 12, 2));
        meshes.Add(RoadTileMesh(camera, lotSize, 27, 46, 12, 2));
        for (int x = 11; x <= 17; x++)
            meshes.Add(RoadTileMesh(camera, lotSize, x, 46, x == 14 ? (ushort)11 : (ushort)9, x == 14 ? 1 : 0));
        for (int x = 19; x <= 25; x++)
            meshes.Add(RoadTileMesh(camera, lotSize, x, 46, x == 22 ? (ushort)11 : (ushort)9, x == 22 ? 1 : 0));

        Vector2 hedgeAnchor = camera.ProjectedPoint(new Vector2(18.5f, 46.5f), lotSize);
        var medianHedge = new LotScene.Sprite
        {
            Texture = 0,
            X = hedgeAnchor.X - 16f,
            Y = hedgeAnchor.Y - 32f,
            Width = 32f,
            Height = 32f,
            Flip = false,
            ObjectID = 42,
            Layer = 1,
            Level = 1,
        };

        var scene = BuildTestScene(size, size, cameraOrientation: 3, meshes: meshes) with
        {
            Sprites = [medianHedge],
        };
        var surroundings = new LotSurroundings(scene, margin: 18);
        Assert.True(surroundings.UsesLotSprites);

        bool HasTileNear(int tx, int ty, int expectedTex)
        {
            Vector2 c = (camera.ProjectedPoint(new Vector2(tx, ty), lotSize)
                       + camera.ProjectedPoint(new Vector2(tx + 1, ty + 1), lotSize)) * 0.5f;
            var batch = surroundings.Roads.FirstOrDefault(r => r.Texture == expectedTex);
            if (batch is null)
                return false;
            for (int i = 0; i + 5 < batch.Vertices.Count; i += 6)
            {
                Vector2 mc = Vector2.Zero;
                for (int k = 0; k < 6; k++)
                    mc += new Vector2(batch.Vertices[i + k].X, batch.Vertices[i + k].Y);
                mc /= 6f;
                if (Vector2.Distance(mc, c) < 1.5f)
                    return true;
            }
            return false;
        }

        Assert.True(HasTileNear(47, 20, 0));
        Assert.True(HasTileNear(49, 20, 0));
        Assert.False(HasTileNear(50, 20, 0));
        Assert.False(HasTileNear(50, 20, 2));
        Assert.True(HasTileNear(51, 20, 2));

        Assert.True(HasTileNear(48, 42, 0));
        Assert.False(HasTileNear(54, 42, 0));
        Assert.False(HasTileNear(55, 37, 2));

        Assert.True(HasTileNear(48, -6, 0));
        Assert.True(HasTileNear(51, -6, 2));

        Assert.True(HasTileNear(51, 47, 2));
        Assert.True(HasTileNear(35, 47, 2));
        Assert.True(HasTileNear(27, 47, 2));
        Assert.False(HasTileNear(26, 47, 2));
        Assert.False(HasTileNear(18, 47, 2));
        Assert.False(HasTileNear(10, 47, 2));
        Assert.True(HasTileNear(9, 47, 2));
        Assert.True(HasTileNear(-5, 47, 2));

        for (int y = 47; y <= 52; y++)
        {
            Assert.True(HasTileNear(14, y, 0));
            Assert.False(HasTileNear(14, y, 1));
            Assert.True(HasTileNear(22, y, 0));
            Assert.False(HasTileNear(22, y, 1));
        }

        Assert.Equal(18, surroundings.Decorations.Count);
        Assert.Equal(18, surroundings.SceneryInstances.Count);
        Assert.All(surroundings.SceneryInstances, inst => Assert.Equal(18.5f, inst.X));
    }

    [Fact]
    public void Roads_OneLaneClippedBorderStreet_RestoresSymmetricSeventhLaneAndOuterSidewalk()
    {
        const int size = 30;
        var lotSize = new Vector2(size, size);
        var camera = LotCamera.TopLeft;
        var meshes = new List<LotScene.Mesh>();

        for (int y = 1; y <= 28; y++)
        {
            bool dash = ((y - 1) % 6) < 3;
            meshes.Add(RoadTileMesh(camera, lotSize, 1, y, 9, 0));
            meshes.Add(RoadTileMesh(camera, lotSize, 2, y, 9, 0));
            meshes.Add(RoadTileMesh(camera, lotSize, 3, y, dash ? (ushort)11 : (ushort)9, dash ? 1 : 0));
            meshes.Add(RoadTileMesh(camera, lotSize, 4, y, 9, 0));
            meshes.Add(RoadTileMesh(camera, lotSize, 5, y, 9, 0));
            meshes.Add(RoadTileMesh(camera, lotSize, 6, y, 9, 0));
            meshes.Add(RoadTileMesh(camera, lotSize, 7, y, 12, 2));
        }

        var scene = BuildTestScene(size, size, cameraOrientation: 0, meshes: meshes);
        var surroundings = new LotSurroundings(scene, margin: 10);

        bool HasTileNear(int tx, int ty, int expectedTex)
        {
            Vector2 c = (camera.ProjectedPoint(new Vector2(tx, ty), lotSize)
                       + camera.ProjectedPoint(new Vector2(tx + 1, ty + 1), lotSize)) * 0.5f;
            var batch = surroundings.Roads.FirstOrDefault(r => r.Texture == expectedTex);
            if (batch is null)
                return false;
            for (int i = 0; i + 5 < batch.Vertices.Count; i += 6)
            {
                Vector2 mc = Vector2.Zero;
                for (int k = 0; k < 6; k++)
                    mc += new Vector2(batch.Vertices[i + k].X, batch.Vertices[i + k].Y);
                mc /= 6f;
                if (Vector2.Distance(mc, c) < 1.5f)
                    return true;
            }
            return false;
        }

        Assert.True(HasTileNear(0, 15, 0));
        Assert.True(HasTileNear(-1, 15, 2));
        Assert.True(HasTileNear(0, -4, 0));
        Assert.True(HasTileNear(-1, -4, 2));
        Assert.True(HasTileNear(7, -4, 2));
    }

    [Fact]
    public void Roads_SkipsBorderCrosswalksAndIgnoresPerimeterSidewalksAndDrivewayAprons()
    {
        const int size = 30;
        var lotSize = new Vector2(size, size);
        var camera = LotCamera.TopLeft;
        var meshes = new List<LotScene.Mesh>();

        for (int y = 1; y <= 28; y++)
        {
            meshes.Add(RoadTileMesh(camera, lotSize, 1, y, 12, 2));
            meshes.Add(RoadTileMesh(camera, lotSize, 23, y, (y is 13 or 14) ? (ushort)10 : (ushort)12, (y is 13 or 14) ? 1 : 2));
            for (int x = 24; x <= 28; x++)
                meshes.Add(RoadTileMesh(camera, lotSize, x, y, 9, 0));
        }

        for (int x = 2; x <= 22; x++)
        {
            meshes.Add(RoadTileMesh(camera, lotSize, x, 1, 12, 2));
            if (x >= 10)
            {
                meshes.Add(RoadTileMesh(camera, lotSize, x, 13, 9, 0));
                meshes.Add(RoadTileMesh(camera, lotSize, x, 14, 9, 0));
            }
        }

        var scene = BuildTestScene(size, size, cameraOrientation: 0, meshes: meshes);
        var surroundings = new LotSurroundings(scene, margin: 12);

        int expectedTiles = 2 * 6 * 12;
        Assert.Equal(expectedTiles * 6, surroundings.Roads.Sum(m => m.Vertices.Count));
    }

    [Fact]
    public void SceneryDecorations_StayOutsideBufferAndClearOfStreets()
    {
        const int size = 16;
        var lotSize = new Vector2(size, size);
        var meshes = new List<LotScene.Mesh>();
        for (int x = 1; x <= size - 2; x++)
        {
            meshes.Add(RoadTileMesh(LotCamera.TopLeft, lotSize, x, size - 2, 10, 0));
            meshes.Add(RoadTileMesh(LotCamera.TopLeft, lotSize, x, size - 3, 12, 2));
        }

        var prototypes = new IReadOnlyList<LotScene.Sprite>[]
        {
            [
                new LotScene.Sprite
                {
                    Texture = 0,
                    X = -16f,
                    Y = -48f,
                    Width = 32f,
                    Height = 64f,
                    Flip = false,
                    DepthTexture = 0,
                    DepthNear = -0.002f,
                    DepthFar = 0.002f,
                }
            ]
        };

        var scene = BuildTestScene(size, size, meshes: meshes, scenery: prototypes) with
        {
            SceneryTypes = [new LotScene.SceneryType(0x1468C3A7u, "Trees - Birch")],
        };
        var first = new LotSurroundings(scene, margin: 40);
        var second = new LotSurroundings(scene, margin: 40);
        var rotated = new LotSurroundings(scene with { CameraOrientation = 1 }, margin: 40);

        Assert.NotEmpty(first.Decorations);
        Assert.Equal(first.Decorations.Count, second.Decorations.Count);
        Assert.Equal(first.Decorations.Count, first.SceneryInstances.Count);
        Assert.Equal(first.SceneryInstances, rotated.SceneryInstances);
        Assert.All(first.SceneryInstances, inst =>
        {
            Assert.Equal(0x1468C3A7u, inst.Guid);
            Assert.Equal("Trees - Birch", inst.Name);
            Assert.True(inst.X < 0f || inst.X > size || inst.Y < 0f || inst.Y > size);
            Vector2 expectedAnchor = LotCamera.TopLeft.ProjectedPoint(new Vector2(inst.X, inst.Y), lotSize);
            Assert.Contains(first.Decorations, d => MathF.Abs(d.X - (expectedAnchor.X - 16f)) < 0.01f);
        });
        for (int i = 0; i < first.Decorations.Count; i++)
        {
            Assert.Equal(first.Decorations[i].X, second.Decorations[i].X);
            Assert.Equal(first.Decorations[i].Y, second.Decorations[i].Y);
            Assert.Equal(255, first.Decorations[i].Room);
            if (i > 0)
            {
                Assert.True((first.Decorations[i].Depth ?? 0f) >= (first.Decorations[i - 1].Depth ?? 0f));
            }
        }
    }

    [Fact]
    public void SceneryDecorations_FormOrganicGrovesWithOpenMeadowsAndPreserveInnerTreesOnZoomOut()
    {
        const int size = 32;
        static LotScene.Sprite MakeProtoSprite(int tex, float h) => new()
        {
            Texture = tex,
            X = -16f,
            Y = -h,
            Width = 32f,
            Height = h,
            Flip = false,
            DepthTexture = 0,
            DepthNear = -0.002f,
            DepthFar = 0.002f,
        };

        var prototypes = new IReadOnlyList<LotScene.Sprite>[]
        {
            [MakeProtoSprite(0, 120f)],
            [MakeProtoSprite(1, 110f)],
            [MakeProtoSprite(2, 105f)],
            [MakeProtoSprite(0, 36f)],
        };

        var scene = BuildTestScene(size, size, scenery: prototypes) with
        {
            SceneryTypes =
            [
                new LotScene.SceneryType(0x39319021u, "Trees - Pine"),
                new LotScene.SceneryType(0x1468C3A7u, "Trees - Birch"),
                new LotScene.SceneryType(0x5C198CBEu, "Trees - Willow"),
                new LotScene.SceneryType(0x154522AFu, "Shrub - Juniper Bush"),
            ],
        };

        LotSurroundings.NeighborGround yard = new(7, new(36, 0), new(64, 32));
        var withYard = new LotSurroundings(scene, 36, [yard]);
        Assert.NotEmpty(withYard.SceneryInstances);
        Assert.Equal(withYard.Decorations.Count, withYard.SceneryInstances.Count);
        Assert.All(withYard.SceneryInstances, plant =>
            Assert.True(yard.Distance(new(plant.X, plant.Y)) >= (plant.Guid == 0x154522AFu ? 3.5f : 4.2f)));

        var nearZoom = new LotSurroundings(scene, margin: 36);
        Assert.Contains(nearZoom.SceneryInstances, plant => yard.Distance(new(plant.X, plant.Y)) == 0f);
        var farZoom = new LotSurroundings(scene, margin: 72);

        var nearTrees = nearZoom.SceneryInstances.Where(i => i.Guid != 0x154522AFu).ToList();
        var farTreeSet = farZoom.SceneryInstances.Where(i => i.Guid != 0x154522AFu).ToHashSet();
        Assert.NotEmpty(nearTrees);
        Assert.All(nearTrees, t => Assert.Contains(t, farTreeSet));

        var farTrees = farZoom.SceneryInstances.Where(i => i.Guid != 0x154522AFu).ToList();
        var farShrubs = farZoom.SceneryInstances.Where(i => i.Guid == 0x154522AFu).ToList();

        for (int i = 0; i < farTrees.Count; i++)
        {
            for (int j = i + 1; j < farTrees.Count; j++)
            {
                float dist = Vector2.Distance(new Vector2(farTrees[i].X, farTrees[i].Y), new Vector2(farTrees[j].X, farTrees[j].Y));
                Assert.True(dist >= 2.95f, $"Trees too close: {dist}");
            }
        }

        Assert.All(farShrubs, shrub =>
        {
            float nearestTree = farTrees.Min(t => Vector2.Distance(new Vector2(shrub.X, shrub.Y), new Vector2(t.X, t.Y)));
            Assert.True(nearestTree <= 3.6f);
        });

        int openPatches = 0;
        int woodedPatches = 0;
        for (int py = -60; py <= size + 48; py += 16)
        {
            for (int px = -60; px <= size + 48; px += 16)
            {
                if (px + 16 >= -5 && px <= size + 5 && py + 16 >= -5 && py <= size + 5)
                    continue;
                int count = farTrees.Count(t => t.X >= px && t.X < px + 16 && t.Y >= py && t.Y < py + 16);
                if (count == 0) openPatches++;
                else if (count >= 2) woodedPatches++;
            }
        }

        Assert.True(openPatches >= 8, $"Expected clear open meadows, got {openPatches} open 16x16 patches");
        Assert.True(woodedPatches >= 4, $"Expected clustered groves, got {woodedPatches} wooded 16x16 patches");

        int sameSpeciesNeighbors = 0;
        int closePairs = 0;
        for (int i = 0; i < farTrees.Count; i++)
        {
            for (int j = i + 1; j < farTrees.Count; j++)
            {
                float d = Vector2.Distance(new Vector2(farTrees[i].X, farTrees[i].Y), new Vector2(farTrees[j].X, farTrees[j].Y));
                if (d <= 8f)
                {
                    closePairs++;
                    if (farTrees[i].Guid == farTrees[j].Guid)
                        sameSpeciesNeighbors++;
                }
            }
        }

        Assert.True(closePairs >= 10);
        Assert.True(sameSpeciesNeighbors > closePairs / 2, $"Expected cohesive species stands, got {sameSpeciesNeighbors}/{closePairs}");
    }

    [Fact]
    public void HillBoundary_EasesSmoothlyTowardBaselineWithoutSeam()
    {
        const int size = 20;
        var lotSize = new Vector2(size, size);
        var camera = LotCamera.TopLeft;
        var heights = new short[size * size];
        for (int x = 1; x < size - 1; x++)
        {
            heights[1 * size + x] = 8;
        }

        var vertices = new LotScene.TerrainVertex[size * size * 6];
        ReadOnlySpan<(int Dx, int Dy)> corners = [(0, 0), (1, 0), (1, 1), (1, 1), (0, 1), (0, 0)];
        for (int ty = 0; ty < size; ty++)
        {
            for (int tx = 0; tx < size; tx++)
            {
                for (int c = 0; c < 6; c++)
                {
                    int vx = tx + corners[c].Dx;
                    int vy = ty + corners[c].Dy;
                    float elev = vy <= 2 ? 60f : 0f;
                    Vector2 p = camera.ProjectedPoint(new Vector2(vx, vy), lotSize, elev);
                    vertices[(ty * size + tx) * 6 + c] = new LotScene.TerrainVertex(p.X, p.Y, 60, 100, 50, 15, 50, 10, 90);
                }
            }
        }

        var scene = new LotScene
        {
            SchemaVersion = 1,
            House = 5,
            Width = 2048f,
            Height = 1024f,
            LotWidth = size,
            LotHeight = size,
            CameraOrientation = 0,
            OriginX = 0f,
            OriginY = 0f,
            TerrainHeights = heights,
            Textures = [new LotScene.Texture("road0.bmp", 64, 32)],
            Sprites = [],
            Limitations = [],
            TerrainVertices = vertices,
            Meshes = [],
        };

        var surroundings = new LotSurroundings(scene, margin: 28);
        Assert.NotEmpty(surroundings.Terrain);

        Vector2 seamExpected = camera.ProjectedPoint(new Vector2(10, 1), lotSize, 60f);
        Assert.Contains(surroundings.Terrain, v => MathF.Abs(v.X - seamExpected.X) < 0.01f && MathF.Abs(v.Y - seamExpected.Y) < 0.01f);

        Vector2 farFlat = camera.ProjectedPoint(new Vector2(10, -20), lotSize, 0f);
        var farMatches = surroundings.Terrain.Where(v => MathF.Abs(v.X - farFlat.X) < 0.5f && MathF.Abs(v.Y - farFlat.Y) < 80f).ToList();
        Assert.NotEmpty(farMatches);
        float farElev = farFlat.Y - farMatches[0].Y;
        Assert.InRange(farElev, 5f, 65f);

        var edgeCounts = new Dictionary<((int X, int Y) A, (int X, int Y) B), int>();
        static (int X, int Y) Quantize(LotScene.TerrainVertex v) =>
            ((int)MathF.Round(v.X * 16f), (int)MathF.Round(v.Y * 16f));

        for (int t = 0; t < surroundings.Terrain.Count; t += 3)
        {
            var p0 = Quantize(surroundings.Terrain[t]);
            var p1 = Quantize(surroundings.Terrain[t + 1]);
            var p2 = Quantize(surroundings.Terrain[t + 2]);
            ReadOnlySpan<((int X, int Y) U, (int X, int Y) V)> triEdges = [(p0, p1), (p1, p2), (p2, p0)];
            foreach (var (u, v) in triEdges)
            {
                var rev = (v, u);
                if (edgeCounts.TryGetValue(rev, out int revCnt) && revCnt > 0)
                {
                    if (revCnt == 1) edgeCounts.Remove(rev);
                    else edgeCounts[rev] = revCnt - 1;
                }
                else
                {
                    edgeCounts[(u, v)] = edgeCounts.GetValueOrDefault((u, v)) + 1;
                }
            }
        }

        int innerLo = -6;
        int innerHi = (size + 7) & ~1;
        int outerLo = Math.Min(innerLo - 2, -((28 + 7) & ~1));
        int outerHi = Math.Max(innerHi + 2, (size + 28 + 7) & ~1);
        int expectedInnerBoundaryEdges = (size - 2) * 4;
        int expectedOuterBoundaryEdges = ((outerHi - outerLo) / 2) * 4;
        Assert.Equal(expectedInnerBoundaryEdges + expectedOuterBoundaryEdges, edgeCounts.Count);
        Assert.All(edgeCounts.Values, c => Assert.Equal(1, c));
    }
}
