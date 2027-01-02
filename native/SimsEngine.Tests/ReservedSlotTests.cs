using SimsEngine.Formats;
using SimsEngine.Simulation;

namespace SimsEngine.Tests;

public class ReservedSlotTests
{
    private static IffFile Neighborhood() => new(ChunkBuilder.File(("STR#", 9, StringTable.CreateLanguageValues(["Town"], 1))), "Neighborhood.iff");

    [Fact]
    public void RoundTripsThroughANeighborhoodFile()
    {
        var file = Neighborhood().WithAddedChunk(ReservedSlots.ChunkType, ReservedSlots.ChunkId, new ReservedSlots(500, 64, [600, 601, 605]).Write());
        var read = ReservedSlots.Find(new IffFile(file.Bytes, "again"))!;
        Assert.Equal((500, 64), (read.CatalogFirst, read.CatalogCount));
        Assert.Equal([600, 601, 605], read.Free);
        Assert.Null(ReservedSlots.Find(Neighborhood()));
    }

    [Fact]
    public void NewSimsOnlyTakeReservedSlots()
    {
        var world = new SimulationWorld { ReservedSlots = new ReservedSlots(20, 10, [30, 32]) };
        Assert.Equal(30, Take(world));
        Assert.Equal(32, Take(world));
        Assert.Equal(-1, world.AllocateNeighborSlot());

        static int Take(SimulationWorld world)
        {
            var slot = world.AllocateNeighborSlot();
            var id = (short)(slot + 1);
            world.Neighbors[id] = new NeighborState(id, []);
            world.NeighborWalkOrder[slot] = world.Neighbors[id];
            return slot;
        }
    }

    [Fact]
    public void CatalogSlotsDontDependOnWhoSavedFirst()
    {
        var slots = new ReservedSlots(100, 8, []);
        uint[] people = [3, 11, 19, 4, 12];
        Dictionary<uint, int> Assign(IReadOnlyDictionary<uint, int> saved)
        {
            var result = new Dictionary<uint, int>(saved);
            foreach (var guid in people.Order())
                if (!result.ContainsKey(guid)) result[guid] = slots.CatalogSlot(guid, result.ContainsValue);
            return result;
        }
        var fresh = Assign(new Dictionary<uint, int>());
        Assert.Equal(people.Length, fresh.Values.Distinct().Count());
        for (var subset = 0; subset < 1 << people.Length; subset++)
        {
            var saved = people.Where((_, index) => (subset >> index & 1) != 0).ToDictionary(guid => guid, guid => fresh[guid]);
            Assert.Equal(fresh.OrderBy(pair => pair.Key), Assign(saved).OrderBy(pair => pair.Key));
        }
    }

    [Fact]
    public void SimsBeingPlayedElsewhereAreSkippedAsVisitors()
    {
        var world = new SimulationWorld();
        foreach (short id in new short[] { 1, 2, 3 })
        {
            var sim = new NeighborState(id, []);
            sim.PersonData[(int)PersonData.FamilyNumber] = id;
            world.Neighbors[id] = sim;
            world.NeighborWalkOrder.Add(sim);
        }
        Assert.False(world.IsInUseElsewhere(world.Neighbors[2]));
        world.FamilyInUseElsewhere = family => family == 2;
        Assert.True(world.IsInUseElsewhere(world.Neighbors[2]));
        Assert.False(world.IsInUseElsewhere(world.Neighbors[3]));
    }
}
