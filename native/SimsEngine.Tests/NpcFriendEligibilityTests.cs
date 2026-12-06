using SimsEngine.Content;
using SimsEngine.Formats;
using SimsEngine.Simulation;

namespace SimsEngine.Tests;

public sealed class NpcFriendEligibilityTests
{
    [Fact]
    public void SpawnedNpcFromAnObjectFileIsNotAFriendEligibleCharacter()
    {
        const uint clownGuid = 0x1234_5678;
        const uint townieGuid = 0x2345_6789;
        var registry = new ObjectRegistry();
        registry.RegisterFile(PersonFile(clownGuid, "TragicClown.iff"), "TragicClown.iff", ObjectScan.Objects);
        registry.RegisterFile(PersonFile(townieGuid, "User00001.iff"), "User00001.iff", ObjectScan.People);
        var world = new SimulationWorld { ObjectRegistry = registry };
        var clown = world.Add(new XPerson(1, PrimitiveTestWorld.Definition(XPerson.PersonType)) { TypeRecord = new TypeRecord(unchecked((int)clownGuid)) });
        var townie = world.Add(new XPerson(2, PrimitiveTestWorld.Definition(XPerson.PersonType)) { TypeRecord = new TypeRecord(unchecked((int)townieGuid)) });

        var clownNeighbor = world.BindPersonToNeighborRecord(clown);
        var townieNeighbor = world.BindPersonToNeighborRecord(townie);

        Assert.NotNull(clownNeighbor);
        Assert.NotNull(townieNeighbor);
        Assert.False(SimulationWorld.IsCharacter(clownNeighbor));
        Assert.True(SimulationWorld.IsCharacter(townieNeighbor));
    }

    private static IffFile PersonFile(uint guid, string name)
    {
        var fields = new ushort[81];
        fields[(int)ObjdField.Type] = (ushort)XPerson.PersonType;
        fields[(int)ObjdField.Guid1] = unchecked((ushort)guid);
        fields[(int)ObjdField.Guid2] = unchecked((ushort)(guid >> 16));
        var definition = new ChunkBuilder();
        foreach (var field in fields) definition.U16(field);
        return new IffFile(ChunkBuilder.File(("OBJD", 128, definition.ToArray())), name);
    }
}
