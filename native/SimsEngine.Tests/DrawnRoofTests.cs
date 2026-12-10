using SimsEngine.Formats;
using SimsEngine.World;
using Xunit;

namespace SimsEngine.Tests;

public class DrawnRoofTests
{
    private static IffFile EmptyLot() => new(ChunkBuilder.File(), "roof_plan.iff");

    [Fact]
    public void PlanRoundTripsThroughTheLotAndDisappearsWhenDefault()
    {
        var lot = EmptyLot();
        var plan = LotRoofPlan.Read(lot);
        Assert.True(plan.IsDefault);
        Assert.True(plan.SetAuto(AutoRoofStyle.Gable));
        Assert.True(plan.Add(new DrawnRoof(2, 10, 12, 6, 4, RoofShape.Shed, 3)));
        Assert.True(plan.Add(new DrawnRoof(2, 11, 12, 1, 2, RoofShape.Dormer, 1, 1f)));
        Assert.False(plan.Add(new DrawnRoof(2, 10, 12, 6, 4, RoofShape.Shed, 3)));
        var written = plan.WriteTo(lot);

        var read = LotRoofPlan.Read(written);
        Assert.Equal(AutoRoofStyle.Gable, read.Auto);
        Assert.Equal([new DrawnRoof(2, 10, 12, 6, 4, RoofShape.Shed, 3), new DrawnRoof(2, 11, 12, 1, 2, RoofShape.Dormer, 1, 1f)], read.Roofs);

        Assert.Equal(2, read.Erase(2, 11, 13, 3, 3));
        read.SetAuto(AutoRoofStyle.Classic);
        Assert.Null(read.WriteTo(written).Find(LotRoofPlan.ChunkType, LotRoofPlan.ChunkId));
    }

    [Fact]
    public void DormerWindowAndHeightSurviveTheLotAndOlderPlansStillRead()
    {
        var lot = EmptyLot();
        var plan = LotRoofPlan.Read(lot);
        var dormer = new DrawnRoof(1, 8, 9, 1, 3, RoofShape.Dormer, 1, 0.6f, 0x2a8dc448, 1.8f);
        Assert.True(plan.Add(dormer));
        Assert.Equal([dormer], LotRoofPlan.Read(plan.WriteTo(lot)).Roofs);

        byte[] older = [1, (byte)AutoRoofStyle.None, 1, 0, 2, 10, 12, 6, 4, (byte)RoofShape.Gable, 1, 0];
        var legacy = LotRoofPlan.Read(lot.WithAddedOrReplacedChunk(LotRoofPlan.ChunkType, LotRoofPlan.ChunkId, older));
        Assert.Equal(AutoRoofStyle.None, legacy.Auto);
        Assert.Equal([new DrawnRoof(2, 10, 12, 6, 4, RoofShape.Gable, 1)], legacy.Roofs);
    }

    [Fact]
    public void RoofTrimIsSavedWithThePlanAndOlderPlansGetTheDefault()
    {
        var lot = EmptyLot();
        var plan = LotRoofPlan.Read(lot);
        Assert.Equal(LotRoofPlan.DefaultTrim, plan.Trim);
        Assert.True(plan.SetTrim(RoofTrim.Thick));
        Assert.True(plan.SetTrimColor(RoofTrimColor.White));
        Assert.True(plan.Add(new DrawnRoof(1, 3, 4, 2, 2, RoofShape.Hip, 0)));
        Assert.False(plan.IsDefault);
        var written = plan.WriteTo(lot);
        var read = LotRoofPlan.Read(written);
        Assert.Equal(RoofTrim.Thick, read.Trim);
        Assert.Equal(RoofTrimColor.White, read.TrimColor);
        Assert.Equal([new DrawnRoof(1, 3, 4, 2, 2, RoofShape.Hip, 0)], read.Roofs);

        byte[] older = [2, (byte)AutoRoofStyle.Gable, 0, 0];
        var legacy = LotRoofPlan.Read(lot.WithAddedOrReplacedChunk(LotRoofPlan.ChunkType, LotRoofPlan.ChunkId, older));
        Assert.Equal(AutoRoofStyle.Gable, legacy.Auto);
        Assert.Equal(LotRoofPlan.DefaultTrim, legacy.Trim);
        Assert.Equal(RoofTrimColor.Matching, legacy.TrimColor);

        var back = LotRoofPlan.Read(written);
        back.SetTrim(LotRoofPlan.DefaultTrim);
        back.SetTrimColor(RoofTrimColor.Matching);
        back.Erase(1, 0, 0, 64, 64);
        Assert.Null(back.WriteTo(written).Find(LotRoofPlan.ChunkType, LotRoofPlan.ChunkId));
    }

    [Theory]
    [InlineData(RoofShape.Gable, 0)]
    [InlineData(RoofShape.Gable, 1)]
    [InlineData(RoofShape.Hip, 0)]
    [InlineData(RoofShape.Shed, 2)]
    [InlineData(RoofShape.Shed, 3)]
    public void TrimHangsBelowEveryRoofEdgeAndFacesOut(RoofShape shape, int facing)
    {
        var roof = new DrawnRoof(1, 4, 6, 5, 3, shape, facing);
        Assert.Empty(RoofShapeMesh.Build(roof, 0.6f).Trim);
        var geometry = RoofShapeMesh.Build(roof, 0.6f, 0, RoofTrim.Medium.Depth());
        AssertTrim(geometry.Trim, roof, RoofTrim.Medium.Depth());
        var outline = geometry.Surface.Select(vertex => (vertex.X, vertex.Y)).ToArray();
        Assert.Equal(outline.Min(point => point.X), geometry.Trim.Min(vertex => vertex.X), 4);
        Assert.Equal(outline.Max(point => point.Y), geometry.Trim.Max(vertex => vertex.Y), 4);
    }

    [Fact]
    public void ClassicRoofsGetTrimOnlyAlongTheirEaves()
    {
        var roof = new DrawnRoof(1, 4, 6, 5, 3, RoofShape.Hip, 0);
        var surface = RoofShapeMesh.Build(roof, 0.6f).Surface;
        var trim = RoofShapeMesh.EaveTrim(surface, 0.15f);
        Assert.Equal(4 * 12, trim.Length);
        AssertTrim(trim, roof, 0.15f);
        Assert.Equal(-0.15f, trim.Min(vertex => vertex.Height), 4);
        Assert.Equal(0f, trim.Max(vertex => vertex.Height), 4);
    }

    private static void AssertTrim(RoofMeshVertex[] trim, DrawnRoof roof, float depth)
    {
        Assert.NotEmpty(trim);
        Assert.Equal(0, trim.Length % 6);
        var (cx, cy) = (roof.X + roof.Width / 2f, roof.Y + roof.Depth / 2f);
        for (var i = 0; i < trim.Length; i += 3)
        {
            var (a, b, c) = (trim[i], trim[i + 1], trim[i + 2]);
            var e1 = (X: b.X - a.X, H: b.Height - a.Height, Y: b.Y - a.Y);
            var e2 = (X: c.X - a.X, H: c.Height - a.Height, Y: c.Y - a.Y);
            var nx = e1.H * e2.Y - e1.Y * e2.H;
            var ny = e1.X * e2.H - e1.H * e2.X;
            var mx = (a.X + b.X + c.X) / 3 - cx;
            var my = (a.Y + b.Y + c.Y) / 3 - cy;
            Assert.True(nx * mx + ny * my > 0);
        }
        foreach (var top in trim.Where(vertex => vertex.V == 0f))
        {
            Assert.Contains(trim, bottom => bottom.V == 1f && bottom.X == top.X && bottom.Y == top.Y &&
                MathF.Abs(top.Height - bottom.Height - depth) < 1e-4f);
            Assert.Contains(trim, split => split.V == RoofShapeMesh.TrimShingleShare && split.X == top.X && split.Y == top.Y &&
                MathF.Abs(top.Height - split.Height - depth * RoofShapeMesh.TrimShingleShare) < 1e-4f);
        }
    }

    [Fact]
    public void DormersGrowToFitTheirWindowButRefuseWindowsWiderThanAWall()
    {
        Assert.Null(RoofShapeMesh.DormerRiseForWindow(120, 100, 0.6f));
        Assert.Equal(RoofShapeMesh.DormerRise, RoofShapeMesh.DormerRiseForWindow(60, 60, 0.6f));
        var rise = RoofShapeMesh.DormerRiseForWindow(60, 180, 0.6f)!.Value;
        Assert.True(rise > RoofShapeMesh.DormerRise);
        var windowTop = RoofShapeMesh.WindowSill + 180 / RoofShapeMesh.WallPixelsPerUnit;
        var cornerOffset = 60 / (2f * RoofShapeMesh.WallPixelsPerTile);
        Assert.True(rise + 0.6f * (RoofShapeMesh.Rake + 0.5f - cornerOffset) > windowTop);

        var geometry = RoofShapeMesh.Build(new DrawnRoof(1, 4, 4, 1, 3, RoofShape.Dormer, 1, Rise: rise), 0.6f);
        Assert.Equal(rise, geometry.Surface.Min(vertex => vertex.Height), 4);
    }

    [Theory]
    [InlineData(RoofShape.Gable, 0)]
    [InlineData(RoofShape.Gable, 1)]
    [InlineData(RoofShape.Hip, 0)]
    [InlineData(RoofShape.Shed, 0)]
    [InlineData(RoofShape.Shed, 1)]
    [InlineData(RoofShape.Shed, 2)]
    [InlineData(RoofShape.Shed, 3)]
    [InlineData(RoofShape.Dormer, 0)]
    [InlineData(RoofShape.Dormer, 1)]
    public void SurfacesFaceUpAndWallsFaceOutOfTheFootprint(RoofShape shape, int facing)
    {
        var roof = new DrawnRoof(1, 4, 6, 5, 3, shape, facing);
        var geometry = RoofShapeMesh.Build(roof, 0.6f);
        Assert.NotEmpty(geometry.Surface);
        Assert.Equal(0, geometry.Surface.Length % 3);
        for (var i = 0; i < geometry.Surface.Length; i += 3)
        {
            var (a, b, c) = (geometry.Surface[i], geometry.Surface[i + 1], geometry.Surface[i + 2]);
            var normalY = (b.Y - a.Y) * (c.X - a.X) - (b.X - a.X) * (c.Y - a.Y);
            Assert.True(normalY > 0, "roof triangle faces down");
        }
        Assert.Equal(shape switch { RoofShape.Hip => 0, RoofShape.Gable => 2, RoofShape.Shed => 3, _ => 4 }, geometry.Walls.Length);
        foreach (var wall in geometry.Walls)
        {
            Assert.All(wall.Vertices, vertex => Assert.Equal(wall.Line, wall.OutwardX != 0 ? vertex.X : vertex.Y, 3));
            Assert.InRange(wall.Line, roof.X, Math.Max(roof.Right, roof.Bottom));
        }
    }

    [Fact]
    public void ARoofDrawnAtItsOwnPitchIgnoresTheLotPitch()
    {
        var own = RoofShapeMesh.Build(new DrawnRoof(1, 0, 0, 6, 2, RoofShape.Hip, 0, 0f), 1f);
        Assert.All(own.Surface, vertex => Assert.Equal(0f, vertex.Height));
    }

    [Fact]
    public void DormerStandsOnRaisedWallsAboveTheHostRoof()
    {
        var geometry = RoofShapeMesh.Build(new DrawnRoof(1, 4, 4, 2, 3, RoofShape.Dormer, 1), 1f);
        Assert.Equal(RoofShapeMesh.DormerRise, geometry.Surface.Min(vertex => vertex.Height), 4);
        Assert.Equal(2, geometry.Walls.Count(wall => wall.Vertices.All(vertex => vertex.Height <= RoofShapeMesh.DormerRise + RoofShapeMesh.Rake + 1e-4f)));
    }

    [Fact]
    public void DrawnRoofsCoverTheirFootprintAndEavesForShelter()
    {
        var plan = LotRoofPlan.Read(EmptyLot());
        plan.SetAuto(AutoRoofStyle.None);
        plan.Add(new DrawnRoof(1, 10, 12, 3, 2, RoofShape.Shed, 2));
        var coverage = LotRoofCoverage.Build(plan.WriteTo(EmptyLot()), 1, [])[1];

        Assert.Null(coverage.Classic);
        Assert.True(coverage.HasShaped(24, 20));
        Assert.True(coverage.HasShaped(23, 19));
        Assert.True(coverage.HasShaped(28, 26));
        Assert.False(coverage.HasShaped(29, 26));
        Assert.False(coverage.HasShaped(24, 18));
    }

    [Fact]
    public void HipRidgeRisesByPitchOverHalfTheEaveSpan()
    {
        var geometry = RoofShapeMesh.Build(new DrawnRoof(1, 0, 0, 6, 2, RoofShape.Hip, 0), 1f);
        Assert.Equal((2 + RoofShapeMesh.Eave * 2) / 2, geometry.Surface.Max(vertex => vertex.Height), 4);
    }

    [Fact]
    public void LShapedFootprintRunsTheWingRidgeIntoTheMainRoof()
    {
        const int size = 16;
        var mask = new bool[size * size];
        for (var y = 2; y < 6; y++)
        for (var x = 2; x < 12; x++) mask[y * size + x] = true;
        for (var y = 6; y < 12; y++)
        for (var x = 2; x < 6; x++) mask[y * size + x] = true;

        var cover = RoofFootprint.Cover(mask, size);

        Assert.Equal(2, cover.Count);
        Assert.Equal((2, 2, 10, 4, 0), cover[0]);
        Assert.Equal((2, 4, 4, 8, 1), cover[1]);
    }

    [Fact]
    public void NarrowSideStripGetsAParallelGableThatStaysBelowTheMainRidge()
    {
        const int size = 16;
        var mask = new bool[size * size];
        for (var y = 2; y < 11; y++)
        for (var x = 3; x < 6; x++) mask[y * size + x] = true;
        for (var y = 2; y < 6; y++) mask[y * size + 2] = true;

        var cover = RoofFootprint.Cover(mask, size);

        Assert.Equal(2, cover.Count);
        Assert.Equal((3, 2, 3, 9, 1), cover[0]);
        Assert.Equal((2, 2, 1, 4, 1), cover[1]);
    }

    [Fact]
    public void WideFrontBayCrossesIntoMainRoofAndUpperFloorNotchDoesNotSpawnAStub()
    {
        const int size = 16;
        var mask = new bool[size * size];
        var blocked = new bool[size * size];
        for (var y = 8; y < 13; y++)
        for (var x = 2; x < 9; x++) mask[y * size + x] = true;
        for (var y = 6; y < 8; y++)
        for (var x = 5; x < 9; x++) mask[y * size + x] = true;
        for (var y = 2; y < 5; y++)
        for (var x = 7; x < 12; x++) mask[y * size + x] = true;
        mask[5 * size + 7] = true;
        for (var x = 8; x < 12; x++) blocked[5 * size + x] = true;

        var cover = RoofFootprint.Cover(mask, size, blocked);

        Assert.Equal(3, cover.Count);
        Assert.Contains((2, 8, 7, 5, 0), cover);
        Assert.Contains((7, 2, 5, 4, 0), cover);
        Assert.Contains((5, 6, 4, 4, 1), cover);
    }

    [Fact]
    public void LowerRoofIsHiddenUnderTheFloorAbove()
    {
        var roof = new DrawnRoof(1, 0, 0, 4, 4, RoofShape.Gable, 0);
        var geometry = RoofShapeMesh.Build(roof, 1f, 0, 0.15f);

        var clipped = RoofShapeMesh.Without(geometry, (x, y) => x >= 2);

        foreach (var vertices in new[] { clipped.Surface, clipped.Trim }.Concat(clipped.Walls.Select(face => face.Vertices)))
        for (var i = 0; i + 2 < vertices.Length; i += 3)
            Assert.True((vertices[i].X + vertices[i + 1].X + vertices[i + 2].X) / 3 <= 2 + 1e-3f);
        Assert.Contains(clipped.Surface, vertex => vertex.X <= 0);
        Assert.DoesNotContain(clipped.Walls, face => face.Vertices.Any(vertex => vertex.X > 2 + 1e-3f));
    }

    [Fact]
    public void EachRoofKeepsItsOwnPitchAndTrim()
    {
        var lot = EmptyLot();
        var plan = LotRoofPlan.Read(lot);
        var roof = new DrawnRoof(1, 3, 4, 4, 2, RoofShape.Gable, 0, Pitch: 0.4f, Edge: RoofEdge.White);
        Assert.True(plan.Add(roof));
        var read = LotRoofPlan.Read(plan.WriteTo(lot));
        Assert.Equal([roof], read.Roofs);
        Assert.Equal(roof, read.Find(roof with { Pitch = null, Edge = null }));
        Assert.True(read.Remove(roof));
        Assert.Empty(read.Roofs);
    }

    [Fact]
    public void BakingReplacesOverlappingRoofsButKeepsDormersAndOthers()
    {
        var plan = LotRoofPlan.Read(EmptyLot());
        var covered = new DrawnRoof(1, 3, 3, 2, 2, RoofShape.Hip, 0);
        var apart = new DrawnRoof(1, 20, 20, 2, 2, RoofShape.Hip, 0);
        var dormer = new DrawnRoof(1, 4, 4, 1, 1, RoofShape.Dormer, 0);
        plan.Add(covered);
        plan.Add(apart);
        plan.Add(dormer);
        plan.SetAuto(AutoRoofStyle.Gable);

        var pieces = new[] { new DrawnRoof(1, 2, 2, 6, 4, RoofShape.Gable, 0), new DrawnRoof(1, 2, 6, 3, 3, RoofShape.Gable, 1) };
        Assert.Equal(3, plan.Bake(pieces));

        Assert.Equal([apart, dormer, .. pieces.Select(piece => piece with { Baked = true })], plan.Roofs);
    }

    [Fact]
    public void ChoosingNoAutomaticRoofClearsTheBakedPiecesButKeepsDrawnOnes()
    {
        var lot = EmptyLot();
        var plan = LotRoofPlan.Read(lot);
        var drawn = new DrawnRoof(1, 20, 20, 2, 2, RoofShape.Hip, 0);
        plan.Add(drawn);
        plan.SetAuto(AutoRoofStyle.None);
        plan.Bake([new DrawnRoof(1, 2, 2, 6, 4, RoofShape.Gable, 0, 1f)]);
        var read = LotRoofPlan.Read(plan.WriteTo(lot));
        Assert.Equal(AutoRoofStyle.None, read.Auto);
        Assert.Equal(AutoRoofStyle.Gable, read.Shown);
        Assert.True(read.Roofs[1].Baked);

        Assert.True(read.SetAuto(AutoRoofStyle.None));
        Assert.Equal([drawn], read.Roofs);
        Assert.Equal(AutoRoofStyle.None, read.Shown);
        Assert.False(read.SetAuto(AutoRoofStyle.None));
    }

    [Fact]
    public void DiagonalCornerTurnsTheGableIntoAHipThatStopsAtTheDiagonalEave()
    {
        var root = MathF.Sqrt(0.5f);
        var cut = new RoofCut(root, root, -root);
        var roof = new DrawnRoof(1, 0, 0, 4, 4, RoofShape.Gable, 0, 1f);
        var plain = RoofShapeMesh.Build(roof, 1f, trimDepth: 0.15f);
        var hipped = RoofShapeMesh.Build(roof, 1f, trimDepth: 0.15f, cuts: [cut]);

        Assert.NotEmpty(hipped.Surface);
        Assert.All(hipped.Surface, v => Assert.True(cut.Inward(v.X, v.Y) >= -RoofShapeMesh.Eave - 1e-3f));
        Assert.All(hipped.Surface, v => Assert.True(v.Height <= RoofShapeMesh.Eave + cut.Inward(v.X, v.Y) + 1e-3f));
        Assert.Contains(plain.Surface, v => cut.Inward(v.X, v.Y) < -RoofShapeMesh.Eave - 0.1f);
        Assert.All(hipped.Walls.SelectMany(face => face.Vertices), v => Assert.True(cut.Inward(v.X, v.Y) >= -1e-2f));
        Assert.Contains(hipped.Trim, v => MathF.Abs(cut.Inward(v.X, v.Y) + RoofShapeMesh.Eave) < 2e-3f);
        Assert.All(hipped.Surface, v => Assert.InRange(v.X, roof.X - RoofShapeMesh.Eave * root - 1e-3f, roof.Right + RoofShapeMesh.Rake + 1e-3f));
        Assert.All(hipped.Surface.Where(v => v.X < roof.X - RoofShapeMesh.Rake - 1e-3f), v => Assert.True(cut.Inward(v.X, v.Y) <= 1e-3f));
        Assert.Contains(hipped.Trim, v => MathF.Abs(v.X - (roof.X - RoofShapeMesh.Rake)) < 2e-3f && v.Height > 0.1f);
        Assert.Equal(RoofShapeMesh.HeightAt(plain.Surface, 3f, 3f)!.Value, RoofShapeMesh.HeightAt(hipped.Surface, 3f, 3f)!.Value, 4);
    }

    [Fact]
    public void GableWallStaysIntactWhenOnlyOutsideTileIsUnderUpperFloor()
    {
        var roof = new DrawnRoof(1, 2, 2, 4, 4, RoofShape.Gable, 0);
        var geometry = RoofShapeMesh.Build(roof, 1f, 0, 0.15f);

        var clipped = RoofShapeMesh.Without(geometry, (x, y) => x < 2);

        var leftWall = Assert.Single(clipped.Walls, face => face.Line == 2 && face.OutwardX == -1);
        Assert.NotEmpty(leftWall.Vertices);
        Assert.Contains(leftWall.Vertices, v => v.Height > 1.5f);
    }

    [Fact]
    public void GableEndPadDoesNotSurviveWhenAdjacentGableTileIsHiddenUnderUpperFloor()
    {
        var roof = new DrawnRoof(1, 21, 20, 5, 4, RoofShape.Gable, 1);
        var geometry = RoofShapeMesh.Build(roof, 1f, 0, 0.15f);
        bool SolidUpper(int x, int y) => x >= 22 && x <= 25 && y >= 23;
        bool Hidden(int x, int y) => SolidUpper(x, y) || (!roof.Covers(x, y) && SolidUpper(Math.Clamp(x, roof.X, roof.Right - 1), Math.Clamp(y, roof.Y, roof.Bottom - 1)));

        var clipped = RoofShapeMesh.Without(geometry, Hidden, SolidUpper);

        var southWall = Assert.Single(clipped.Walls, face => face.Line == 24 && face.OutwardY == 1);
        Assert.DoesNotContain(southWall.Vertices, v => v.X > 22f + 1e-3f);
    }

    [Fact]
    public void EaveOverADiagonalWallReachesTheCornerOfTheGableEnd()
    {
        var root = MathF.Sqrt(0.5f);
        var cut = new RoofCut(-root, -root, 7f * root);
        var roof = new DrawnRoof(1, 0, 0, 4, 4, RoofShape.Gable, 0, 1f);
        var surface = RoofShapeMesh.Build(roof, 1f, cuts: [cut]).Surface;

        Assert.NotNull(RoofShapeMesh.HeightAt(surface, 4.3f, 3.35f));
        Assert.Null(RoofShapeMesh.HeightAt(surface, 4.3f, 3.2f));
        Assert.Null(RoofShapeMesh.HeightAt(surface, -0.3f, 2f));
        Assert.DoesNotContain(surface, v => cut.Inward(v.X, v.Y) < -RoofShapeMesh.Eave - 1e-3f);
    }

    [Fact]
    public void DiagonalTrimClipsPerTileInsteadOfDisappearing()
    {
        var root = MathF.Sqrt(0.5f);
        var cut = new RoofCut(root, root, -3f * root);
        var roof = new DrawnRoof(1, 0, 0, 4, 4, RoofShape.Hip, 0, 1f);
        var geometry = RoofShapeMesh.Build(roof, 1f, trimDepth: 0.15f, cuts: [cut]);

        var clipped = RoofShapeMesh.Without(geometry, (x, y) => x >= 2 && y >= 2);

        Assert.Contains(clipped.Trim, v => MathF.Abs(cut.Inward(v.X, v.Y) + RoofShapeMesh.Eave) < 2e-3f);
    }

    [Fact]
    public void ExposedOverhangCutEndGetsTrimWhileWallFlushCutDoesNot()
    {
        var roof = new DrawnRoof(1, 0, 1, 4, 4, RoofShape.Gable, 0);
        var geometry = RoofShapeMesh.Build(roof, 1f, 0, 0.15f);
        bool SolidUpper(int x, int y) => x >= 2 && y >= 1;
        bool Hidden(int x, int y) => SolidUpper(x, y) || (!roof.Covers(x, y) && SolidUpper(Math.Clamp(x, roof.X, roof.Right - 1), Math.Clamp(y, roof.Y, roof.Bottom - 1)));
        var clipped = RoofShapeMesh.Without(geometry, Hidden, SolidUpper);

        var cutTrim = RoofShapeMesh.ExposedCutTrim(clipped.Surface, Hidden, SolidUpper, 0.15f);

        Assert.NotEmpty(cutTrim);
        Assert.All(cutTrim, v => Assert.Equal(2f, v.X, 3));
        Assert.All(cutTrim, v => Assert.True(v.Y <= 1f + 1e-3f));
    }

    [Fact]
    public void RoofShadeDarkensWhereARoofRunsIntoSomethingTallerAndNowhereElse()
    {
        RoofMeshVertex At(float x, float y) => new(x, 3f, y, 0, 0);
        RoofMeshVertex[] flat = [At(0, 0), At(6, 0), At(6, 6), At(0, 0), At(6, 6), At(0, 6)];
        var shade = new RoofShade(8);
        shade.AddSurface(flat);
        shade.AddBlock(3, 3, 6f);

        var film = shade.Film(flat);
        Assert.NotEmpty(film);
        Assert.Contains(film, v => MathF.Abs(v.X - 3f) < 0.01f && MathF.Abs(v.Y - 3.5f) < 0.3f && v.V > 0.3f);
        Assert.DoesNotContain(film, v => v.X < 1.5f && v.Y < 1.5f && v.V > 0.01f);
    }

    [Fact]
    public void SelectionMarkerTravelsWithTheLotButNotTheSavedPlan()
    {
        var lot = EmptyLot();
        var roof = new DrawnRoof(2, 5, 6, 3, 4, RoofShape.Shed, 3, Pitch: 0.6f);
        Assert.Null(LotRoofPlan.Selection(lot));
        var marked = LotRoofPlan.WithSelection(lot, roof);
        Assert.True(LotRoofPlan.Selection(marked) is { } selected && selected.SamePlace(roof));
        Assert.Null(LotRoofPlan.Selection(LotRoofPlan.Read(lot).WriteTo(lot)));
    }
}
