using SimsEngine.Formats;
using SimsEngine.Simulation;
using SimsEngine.World;

namespace SimsEngine.Tests;

public sealed class FoundationToolTests
{
    private sealed class Budget(int funds) : IFamilyBudget
    {
        public int Funds { get; private set; } = funds;
        public int ReadFamilyBudget() => Funds;
        public void AlterFamilyBudget(int expenseType, int amount) => Funds -= amount;
    }

    private static IffFile CreateLot()
    {
        byte[] BuildArry(int elementSize, byte[] rawData) => new ChunkBuilder()
            .S16(0).S16(0).S32(64).S32(64).S32(elementSize).S32(0).Raw(rawData).ToArray();

        return new IffFile(ChunkBuilder.File(
            ("Arry", 0, BuildArry(4, new byte[64 * 64 * 4])),
            ("Arry", 2, BuildArry(8, new byte[64 * 64 * 8])),
            ("Arry", 8, BuildArry(1, Enumerable.Repeat((byte)1, 64 * 64).ToArray())),
            ("Arry", 11, BuildArry(2, new byte[64 * 64 * 2]))
        ), "lot.iff");
    }

    private static (FoundationTool Tool, LotFoundation Foundation, LotFloors Floors, LotWalls Walls, Budget Budget) CreateTool(IffFile lot, int funds = 5000)
    {
        var foundation = LotFoundation.Read(lot);
        var floors = LotFloors.Read(lot, 1);
        var walls = LotWalls.Read(lot, 1);
        var budget = new Budget(funds);
        var tool = new FoundationTool(new SimulationWorld(), foundation, LotTiles.Read(lot), LotTerrain.Read(lot),
            walls, LotPool.Read(lot), LotWater.Read(lot), budget);
        return (tool, foundation, floors, walls, budget);
    }

    [Fact]
    public void RectangleRaisesClearGroundChargesPerTileAndSurvivesSaving()
    {
        var lot = CreateLot();
        var (tool, foundation, _, _, budget) = CreateTool(lot);

        var result = tool.Rectangle(10, 10, 12, 11, erase: false);

        Assert.True(result.Applied);
        Assert.Equal(6, result.Changed);
        Assert.Equal(6 * FoundationTool.TilePrice, result.Charge);
        Assert.Equal(5000 - 6 * FoundationTool.TilePrice, budget.Funds);
        var reloaded = LotFoundation.Read(foundation.WriteTo(lot));
        Assert.True(reloaded.IsFoundation(12, 11));
        Assert.False(reloaded.IsFoundation(13, 11));
        Assert.Equal(LotFoundation.Height, reloaded.PointLift(11.5f, 10.2f));
        Assert.Equal(0f, reloaded.PointLift(9.9f, 10.5f));
    }

    [Fact]
    public void HeightAndSideStyleAreKeptPerTileAndCanBeChangedInPlace()
    {
        var lot = CreateLot();
        var (tool, foundation, _, _, _) = CreateTool(lot);

        Assert.True(tool.Rectangle(10, 10, 11, 10, erase: false, height: 6, pattern: 7).Applied);
        Assert.True(tool.Rectangle(12, 10, 12, 10, erase: false, height: 2, pattern: 21).Applied);
        Assert.True(foundation.EdgeBlocked(11, 10, 12, 10));
        Assert.Equal("already-foundation", tool.Rectangle(10, 10, 11, 10, erase: false, height: 6, pattern: 7).Refused);

        var restyled = tool.Rectangle(11, 10, 11, 10, erase: false, height: 6, pattern: 9);
        Assert.True(restyled.Applied);
        Assert.Equal(1, restyled.Changed);

        var reloaded = LotFoundation.Read(foundation.WriteTo(lot));
        Assert.Equal(6 * LotFoundation.UnitHeight, reloaded.PointLift(10.5f, 10.5f));
        Assert.Equal(2 * LotFoundation.UnitHeight, reloaded.PointLift(12.5f, 10.5f));
        Assert.Equal((ushort)7, reloaded.Pattern(10, 10));
        Assert.Equal((ushort)9, reloaded.Pattern(11, 10));
        Assert.Equal(5, LotFoundation.StepCount(6));
        Assert.Equal(1f / 5f, LotFoundation.StepFraction(0f, 6), 5);
        Assert.Equal(1f, LotFoundation.StepFraction(0.99f, 6), 5);
        Assert.Equal(0.5f, LotFoundation.StepFraction(0f, 1), 5);
    }

    [Fact]
    public void UpperFloorsBesideARaisedHouseTakeItsHeightAndCarryItThroughBuiltTiles()
    {
        var foundation = LotFoundation.Empty();
        foundation.SetFoundation(10, 10, true, 4, 7);
        foundation.SetFoundation(20, 20, true, 2, 7);
        foundation.SetSteps(10, 11, 1);

        var ring = foundation.WithOverhangs(null);
        Assert.Equal(4 * LotFoundation.UnitHeight, ring.TileTopLift(11, 10));
        Assert.Equal(4 * LotFoundation.UnitHeight, ring.TileTopLift(10, 11));
        Assert.Equal(4 * LotFoundation.UnitHeight, ring.TileTopLift(9, 9));
        Assert.Equal(0f, ring.TileTopLift(12, 10));
        Assert.Equal(2 * LotFoundation.UnitHeight, ring.TileTopLift(21, 20));
        Assert.Equal(0f, foundation.TileTopLift(11, 10));
        Assert.True(foundation.IsSteps(10, 11));

        var balcony = foundation.WithOverhangs(null, (x, y) => (x, y) == (11, 10));
        Assert.Equal(4 * LotFoundation.UnitHeight, balcony.TileTopLift(12, 10));
        Assert.Equal(0f, balcony.TileTopLift(13, 10));
        var bare = LotFoundation.Empty();
        Assert.Same(bare, bare.WithOverhangs(null));
    }

    [Fact]
    public void SlopedGroundIsLevelledToTheStartingCornerAndBlockedWhereItCannotBe()
    {
        var lot = CreateLot();
        var foundation = LotFoundation.Read(lot);
        var terrain = LotTerrain.Read(lot);
        var lotTiles = LotTiles.Read(lot);
        var budget = new Budget(5000);
        terrain.SetHeight(12, 11, 3);
        var leveller = new TerrainTool(new SimulationWorld(), terrain, budget, 1, lotTiles);
        var tool = new FoundationTool(new SimulationWorld(), foundation, lotTiles, terrain,
            LotWalls.Read(lot, 1), LotPool.Read(lot), LotWater.Read(lot), budget, leveller);

        var result = tool.Rectangle(10, 10, 11, 10, erase: false);

        Assert.True(result.Applied);
        Assert.Equal(0, terrain.Height(12, 11));
        Assert.True(result.Charge > 2 * FoundationTool.TilePrice);
        Assert.Equal(5000 - result.Charge, budget.Funds);

        var flatTool = CreateTool(CreateLot()).Tool;
        var slopedLot = CreateLot();
        var slopedTerrain = LotTerrain.Read(slopedLot);
        slopedTerrain.SetHeight(12, 11, 3);
        var (_, slopedFoundation, _, _, _) = CreateTool(slopedLot);
        var strict = new FoundationTool(new SimulationWorld(), slopedFoundation, LotTiles.Read(slopedLot), slopedTerrain,
            LotWalls.Read(slopedLot, 1), LotPool.Read(slopedLot), LotWater.Read(slopedLot), new Budget(5000));
        Assert.Equal("uneven", strict.Rectangle(10, 10, 11, 10, erase: false).Refused);
        Assert.True(flatTool.Rectangle(10, 10, 11, 10, erase: false).Applied);
    }

    [Fact]
    public void ErasingAndRebuildingGiveBackFourFifthsOfThePrice()
    {
        var lot = CreateLot();
        var (tool, _, _, _, budget) = CreateTool(lot);

        Assert.True(tool.Rectangle(10, 10, 12, 12, erase: false).Applied);
        Assert.True(tool.Steps(13, 11, 13, 11, erase: false).Applied);
        var built = budget.Funds;

        var restyled = tool.Rectangle(10, 10, 10, 10, erase: false, pattern: 7);
        Assert.Equal(FoundationTool.TilePrice - FoundationTool.TileRefund, restyled.Charge);

        var erased = tool.Rectangle(10, 10, 12, 12, erase: true);
        Assert.Equal(-(9 * FoundationTool.TileRefund + FoundationTool.StepsRefund), erased.Charge);
        Assert.Equal(built - restyled.Charge + 9 * 16 + 48, budget.Funds);
    }

    [Fact]
    public void WallpaperPaintsStepsFromAnyOfTheirFaces()
    {
        var lot = CreateLot();
        var (tool, foundation, _, _, _) = CreateTool(lot);
        Assert.True(tool.Rectangle(10, 10, 12, 10, erase: false).Applied);
        Assert.True(tool.Steps(10, 11, 11, 11, erase: false).Applied);
        Assert.True(foundation.IsSteps(10, 11) && foundation.IsSteps(11, 11));

        var one = tool.PaintSide(10, 11, LotFoundation.StepsSide + 2, 7, wholeFoundation: false, sidePrice: 2);
        Assert.True(one.Applied);
        Assert.Equal(1, one.Changed);
        Assert.Equal((ushort)7, foundation.Pattern(10, 11));
        Assert.Equal(LotFoundation.DefaultPattern, foundation.Pattern(11, 11));
        Assert.Equal(LotFoundation.DefaultPattern, foundation.SidePattern(10, 10, 3));

        var flight = tool.PaintSide(11, 11, LotFoundation.StepsSide, 9, wholeFoundation: true, sidePrice: 2);
        Assert.Equal(2, flight.Changed);
        Assert.Equal((ushort)9, LotFoundation.Read(foundation.WriteTo(lot)).Pattern(10, 11));
        Assert.Equal(LotFoundation.DefaultPattern, foundation.SidePattern(10, 10, 3));

        Assert.Equal("not-foundation", tool.PaintSide(10, 10, LotFoundation.StepsSide, 9, wholeFoundation: false, sidePrice: 2).Refused);
        Assert.Equal("not-foundation", tool.PaintSide(20, 20, 0, 9, wholeFoundation: false, sidePrice: 2).Refused);
    }

    [Fact]
    public void WallpaperPaintsOneSideOrEveryExposedSideOfTheFoundation()
    {
        var lot = CreateLot();
        var (tool, foundation, _, _, budget) = CreateTool(lot);
        Assert.True(tool.Rectangle(10, 10, 11, 10, erase: false).Applied);

        var one = tool.PaintSide(10, 10, 3, 7, wholeFoundation: false, sidePrice: 2);
        Assert.True(one.Applied);
        Assert.Equal(2, one.Charge);
        Assert.Equal((ushort)7, foundation.SidePattern(10, 10, 3));
        Assert.Equal(LotFoundation.DefaultPattern, foundation.SidePattern(10, 10, 0));

        var whole = tool.PaintSide(11, 10, 2, 9, wholeFoundation: true, sidePrice: 2);
        Assert.Equal(6, whole.Changed);
        Assert.Equal(LotFoundation.DefaultPattern, foundation.SidePattern(10, 10, 2));
        Assert.Equal((ushort)9, foundation.SidePattern(10, 10, 3));

        var reloaded = LotFoundation.Read(foundation.WriteTo(lot));
        Assert.Equal((ushort)9, reloaded.SidePattern(11, 10, 1));
        Assert.Equal(LotFoundation.DefaultPattern, reloaded.SidePattern(11, 10, 0));
        Assert.Equal("already-painted", tool.PaintSide(11, 10, 2, 9, wholeFoundation: true, sidePrice: 2).Refused);
        Assert.Equal(5000 - 2 * FoundationTool.TilePrice - 2 - 12, budget.Funds);
    }

    [Fact]
    public void RectangleGoesUnderBuiltRoomsButRefusesPoolsAndShortFunds()
    {
        var lot = CreateLot();
        var (tool, foundation, floors, walls, _) = CreateTool(lot);
        floors[20, 20] = 5;
        walls[21, 20][0] = 1;

        Assert.True(tool.Rectangle(19, 19, 21, 21, erase: false).Applied);
        Assert.True(foundation.IsFoundation(20, 20));
        Assert.True(foundation.IsFoundation(21, 20));

        var (poorTool, _, _, _, _) = CreateTool(lot, funds: 10);
        var poor = poorTool.Rectangle(5, 5, 6, 6, erase: false);
        Assert.True(poor.InsufficientFunds);
        Assert.False(poor.Applied);
        Assert.Equal("already-foundation", tool.Rectangle(20, 20, 20, 20, erase: false).Refused);
    }

    [Fact]
    public void StepsFaceTheFoundationTurnOnRepeatClicksAndGoWithTheFoundation()
    {
        var lot = CreateLot();
        var (tool, foundation, _, _, _) = CreateTool(lot);
        Assert.True(tool.Rectangle(10, 10, 12, 12, erase: false).Applied);

        Assert.Equal("no-foundation-edge", tool.Steps(20, 20, 20, 20, erase: false).Refused);

        var steps = tool.Steps(13, 11, 13, 11, erase: false);
        Assert.True(steps.Applied);
        Assert.Equal(FoundationTool.StepsPrice, steps.Charge);
        Assert.Equal(0, foundation.StepsDirection(13, 11));

        Assert.True(tool.Steps(9, 9, 9, 9, erase: false) is { Applied: false });

        Assert.True(tool.Rectangle(10, 10, 12, 12, erase: true).Applied);
        Assert.False(foundation.IsSteps(13, 11));
        Assert.False(foundation.Any);
    }

    [Fact]
    public void EdgesOnlyOpenWhereStepsLeadUp()
    {
        var foundation = LotFoundation.Empty();
        foundation.SetFoundation(10, 10, true);
        foundation.SetFoundation(11, 10, true);
        foundation.SetSteps(12, 10, 0);

        Assert.False(foundation.EdgeBlocked(10, 10, 11, 10));
        Assert.False(foundation.EdgeBlocked(11, 10, 12, 10));
        Assert.True(foundation.EdgeBlocked(10, 10, 10, 11));
        Assert.True(foundation.EdgeBlocked(12, 10, 12, 11));
        Assert.False(foundation.EdgeBlocked(12, 10, 13, 10));
        Assert.False(foundation.EdgeBlocked(20, 20, 21, 20));
    }

    [Fact]
    public void StepsClimbInEvenTreadsTowardTheFoundation()
    {
        var foundation = LotFoundation.Empty();
        foundation.SetFoundation(10, 10, true);
        foundation.SetSteps(11, 10, 0);

        Assert.Equal(LotFoundation.Height / 3f, foundation.PointLift(11.9f, 10.5f), 4);
        Assert.Equal(LotFoundation.Height * 2f / 3f, foundation.PointLift(11.5f, 10.5f), 4);
        Assert.Equal(LotFoundation.Height, foundation.PointLift(11.1f, 10.5f), 4);
        Assert.Equal(LotFoundation.Height, foundation.PointLift(10.5f, 10.5f));
    }
}
