namespace SimsEngine.Simulation;

public static class FanSeasonsLocations
{
    public const byte OutdoorFloor = 7;
    public const byte OutdoorOffRoad = 8;
    public const byte OutdoorGround = 9;
    public const byte OutdoorGroundSmall = 10;
    public const byte OnRoad = 11;

    private const int Level = 1;

    private static readonly (int Side, int Back)[] AdultFootprint = [(0, 0), (-1, 1), (0, 1), (1, 1), (-1, 2), (0, 2), (1, 2)];
    private static readonly (int Side, int Back)[] ChildFootprint = [(0, 0), (-1, 1), (0, 1), (1, 1), (0, 2)];
    private static readonly int[] DirectionX = [0, 1, 1, 1, 0, -1, -1, -1];
    private static readonly int[] DirectionY = [-1, -1, 0, 1, 1, 1, 0, -1];

    public static bool Handles(byte mode) => mode is >= OutdoorFloor and <= OnRoad;

    public static bool Find(SimulationWorld world, XObject item, byte mode, XObject? near, TreeStack? stack)
    {
        if (!world.LotRoomMaps.TryGetValue(Level, out var map)) return false;
        if (mode == OnRoad)
        {
            var x = item.Position.X >> 4;
            var y = item.Position.Y >> 4;
            return item.Position.Height == Level && x >= 0 && y >= 0 && x < map.Width && y < map.Height && IsRoad(world, map, x, y);
        }
        var footprint = mode switch
        {
            OutdoorGround => AdultFootprint,
            OutdoorGroundSmall => ChildFootprint,
            _ => [],
        };
        return Find(world, map, item, mode == OutdoorFloor, mode == OutdoorFloor ? null : near, footprint, stack);
    }

    private static bool Find(SimulationWorld world, SimsEngine.World.RoomMap map, XObject item, bool floorOnly, XObject? near,
        (int Side, int Back)[] footprint, TreeStack? stack)
    {
        var direction = item[ObjectData.Direction] & 7;
        var candidates = new List<(int X, int Y)>();
        for (var x = 1; x < map.Width - 1; x++)
        for (var y = 1; y < map.Height - 1; y++)
        {
            if (floorOnly && Floor(map, x, y) == 0) continue;
            var bare = true;
            foreach (var cell in footprint)
            {
                var (cx, cy) = CellTile(x, y, direction, cell);
                if (!IsBareOutdoorGround(world, map, cx, cy)) { bare = false; break; }
            }
            if (!bare || IsRoad(world, map, x, y) || !IsOutdoor(map, x, y)) continue;
            candidates.Add((x, y));
        }
        if (candidates.Count == 0) return false;
        var start = 0;
        if (near is not null)
        {
            var nx = near.Position.X >> 4;
            var ny = near.Position.Y >> 4;
            candidates = candidates.OrderBy(c => (c.X - nx) * (c.X - nx) + (c.Y - ny) * (c.Y - ny)).ToList();
        }
        else
        {
            start = (int)(world.NextRandom() % (uint)candidates.Count);
        }
        for (var i = 0; i < candidates.Count; i++)
        {
            var (x, y) = candidates[(start + i) % candidates.Count];
            if (!FootprintFits(world, map, item, x, y, direction, footprint, stack)) continue;
            var at = new ObjectPosition((x << 4) | 8, (y << 4) | 8, Level);
            if (!world.CanPlaceObject(item, at, stack)) continue;
            world.PlaceObject(item, at, stack);
            return true;
        }
        return false;
    }

    private static bool FootprintFits(SimulationWorld world, SimsEngine.World.RoomMap map, XObject item, int x, int y, int direction,
        (int Side, int Back)[] footprint, TreeStack? stack)
    {
        for (var k = 0; k < footprint.Length; k++)
        {
            var (cx, cy) = CellTile(x, y, direction, footprint[k]);
            foreach (var other in footprint)
            {
                var (mx, my) = CellTile(x, y, direction, other);
                if (Math.Abs(mx - cx) + Math.Abs(my - cy) == 1 && WallBetween(map, cx, cy, mx, my)) return false;
            }
            if (UnderOtherImprint(world, item, cx, cy)) return false;
            if (k > 0 && !world.CanPlaceObject(item, new ObjectPosition((cx << 4) | 8, (cy << 4) | 8, Level), stack)) return false;
        }
        return true;
    }

    private static (int X, int Y) CellTile(int x, int y, int direction, (int Side, int Back) cell)
    {
        var back = (direction + 4) & 7;
        var side = (direction + 2) & 7;
        return (x + cell.Back * DirectionX[back] + cell.Side * DirectionX[side],
            y + cell.Back * DirectionY[back] + cell.Side * DirectionY[side]);
    }

    private static bool UnderOtherImprint(SimulationWorld world, XObject item, int cx, int cy)
    {
        var guid = item.TypeRecord?.Key;
        if (guid is null) return false;
        foreach (var other in world.Objects.Values)
        {
            if (other == item || other.TypeRecord?.Key != guid || other.Position.Height != Level) continue;
            var ox = other.Position.X >> 4;
            var oy = other.Position.Y >> 4;
            if (Math.Abs(ox - cx) > 2 || Math.Abs(oy - cy) > 2) continue;
            foreach (var cell in AdultFootprint)
                if (CellTile(ox, oy, other[ObjectData.Direction] & 7, cell) == (cx, cy)) return true;
        }
        return false;
    }

    private static bool WallBetween(SimsEngine.World.RoomMap map, int x, int y, int nx, int ny)
    {
        var own = Segments(map, x, y);
        if ((own & 0x30) != 0) return true;
        var other = Segments(map, nx, ny);
        return (nx - x, ny - y) switch
        {
            (-1, 0) => (own & 1) != 0 || (other & 4) != 0,
            (1, 0) => (own & 4) != 0 || (other & 1) != 0,
            (0, -1) => (own & 2) != 0 || (other & 8) != 0,
            (0, 1) => (own & 8) != 0 || (other & 2) != 0,
            _ => false,
        };
    }

    private static int Segments(SimsEngine.World.RoomMap map, int x, int y) =>
        x < 0 || y < 0 || x >= map.Width || y >= map.Height ? 0 : map.RuntimeWallAt(x, y)?.Segments ?? 0;

    private static ushort Floor(SimsEngine.World.RoomMap map, int x, int y)
    {
        var floor = map.FloorGridWordOrZeroAt(x, y);
        return floor >= 65534 ? (ushort)0 : floor;
    }

    private static bool IsRoad(SimulationWorld world, SimsEngine.World.RoomMap map, int x, int y)
    {
        var floor = Floor(map, x, y);
        if (floor is >= 9 and <= 11) return true;
        var locked = world.LotTileFlags?.InsideLot(x, y) == false;
        return locked && floor != 0 && floor != 12;
    }

    private static bool IsOutdoor(SimsEngine.World.RoomMap map, int x, int y)
    {
        var room = map.RoomAt(x, y);
        return room == SimsEngine.World.RoomMap.NoRoom || map.IsOutside(room);
    }

    private static bool IsBareOutdoorGround(SimulationWorld world, SimsEngine.World.RoomMap map, int x, int y) =>
        x >= 1 && y >= 1 && x < map.Width - 1 && y < map.Height - 1 && Floor(map, x, y) == 0 && !IsRoad(world, map, x, y)
        && IsOutdoor(map, x, y);
}
