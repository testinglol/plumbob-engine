using System.Numerics;
using SimsSDL;
using SimsSDL.Core;
using Xunit;

namespace SimsEngine.Tests.Client;

public sealed class FoundationAimingTests
{
    private const int Size = 6;
    private const float Lift = 30f;

    private static Vector2 Ground(int vx, int vy) => new(320f + (vx - vy) * 32f, 100f + (vx + vy) * 16f);

    private static bool Raised(int x, int y) => x is 2 or 3 && y == 2;

    private static LotScene Scene()
    {
        var vertices = new LotScene.TerrainVertex[Size * Size * 6];
        for (int y = 0; y < Size; y++)
        {
            for (int x = 0; x < Size; x++)
            {
                var up = new Vector2(0f, Raised(x, y) ? Lift : 0f);
                Vector2[] corners = [Ground(x, y), Ground(x + 1, y), Ground(x + 1, y + 1), Ground(x + 1, y + 1), Ground(x, y + 1), Ground(x, y)];
                for (int corner = 0; corner < 6; corner++)
                {
                    Vector2 shown = corners[corner] - up;
                    vertices[(y * Size + x) * 6 + corner] = new LotScene.TerrainVertex(shown.X, shown.Y, 0, 0, 0, 0, 0, 0, 0);
                }
            }
        }

        return new LotScene
        {
            SchemaVersion = 1,
            House = 5,
            Width = 800,
            Height = 600,
            LotWidth = Size,
            LotHeight = Size,
            ViewLevel = 1,
            Stories = 1,
            Textures = [],
            Sprites = [],
            TerrainVertices = vertices,
            Limitations = [],
        };
    }

    [Fact]
    public void PointingAtASlabPicksTheCornersOfTheSlabItself()
    {
        LotScene scene = Scene();
        LotVertexPicker picker = LotVertexPicker.Create(scene)!;
        var up = new Vector2(0f, Lift);

        Assert.Equal(new LotVertex(2, 2), picker.Vertex(Ground(2, 2) - up + new Vector2(0f, 3f)));
        Assert.Equal(new LotVertex(4, 3), picker.Vertex(Ground(4, 3) - up + new Vector2(0f, -3f)));
        Assert.Equal(new LotVertex(2, 3), picker.Vertex(Ground(2, 3) - up + new Vector2(4f, 0f)));
        Assert.Equal(new LotVertex(3, 3), picker.Vertex(Ground(3, 3) - up + new Vector2(0f, -4f)));
        Assert.Equal(new LotVertex(5, 5), picker.Vertex(Ground(5, 5) + new Vector2(0f, 3f)));
    }

    [Fact]
    public void ASlabCornerWinsOverTheGroundCornerHiddenJustBehindIt()
    {
        LotScene scene = Scene();
        LotVertexPicker picker = LotVertexPicker.Create(scene)!;
        var up = new Vector2(0f, Lift);

        Assert.Equal(new LotVertex(2, 2), picker.Vertex(Ground(2, 2) - up + new Vector2(0f, -2f)));
        Assert.Equal(new LotVertex(2, 3), picker.Vertex(Ground(2, 3) - up + new Vector2(-2f, -1f)));
        Assert.Equal(new LotVertex(1, 1), picker.Vertex(Ground(1, 1) + new Vector2(0f, -9f)));
    }

    [Fact]
    public void WallPreviewsFollowTheHigherSideOfEachSegment()
    {
        LotScene scene = Scene();
        var up = new Vector2(0f, Lift);

        Assert.Equal((Ground(2, 3) - up, Ground(3, 3) - up), WallBrushLine.Edge(new LotVertex(2, 3), new LotVertex(3, 3), scene));
        Assert.Equal((Ground(2, 2) - up, Ground(2, 3) - up), WallBrushLine.Edge(new LotVertex(2, 2), new LotVertex(2, 3), scene));
        Assert.Equal((Ground(1, 3), Ground(2, 3)), WallBrushLine.Edge(new LotVertex(1, 3), new LotVertex(2, 3), scene));
        Assert.Equal((Ground(2, 3), Ground(2, 4)), WallBrushLine.Edge(new LotVertex(2, 3), new LotVertex(2, 4), scene));
    }

    [Fact]
    public void SlabHeightsAreReadBackFromTheSceneAndShapeTheGhostBlock()
    {
        LotScene scene = Scene();
        float[] lifts = FoundationBrush.Lifts(scene)!;

        Assert.Equal(Lift, lifts[2 * Size + 2]);
        Assert.Equal(Lift, lifts[2 * Size + 3]);
        Assert.Equal(0f, lifts[0]);
        Assert.Equal(0f, lifts[3 * Size + 2]);

        var block = FoundationBrush.Block(scene, FloorBrushRectangle.Create(2, 2, 2, 3)!, 45f);
        var tops = block.Where(item => item.Face == FoundationBrush.Face.Top).Select(item => item.Point).ToArray();
        Assert.Equal(12, tops.Length);
        Assert.Contains(Ground(2, 2) - new Vector2(0f, 45f), tops);
        Assert.Contains(Ground(3, 4) - new Vector2(0f, 45f), tops);
        Assert.Equal(18, block.Count(item => item.Face != FoundationBrush.Face.Top));
    }
}
