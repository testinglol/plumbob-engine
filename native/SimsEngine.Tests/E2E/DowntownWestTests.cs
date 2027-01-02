using SimsEngine.Formats;
using SimsEngine.Simulation;
using SimsSDL.Client;
using SimsSDL.Core;

namespace SimsEngine.Tests.E2E;

[Collection("Neighborhoods")]
[Trait("Suite", "E2E")]
public sealed class DowntownWestTests
{
    [Fact]
    public void AddsThreeLotsOnceWithoutReplacingExistingFiles()
    {
        var game = E2EHarness.RequireGameDir(5, 23);
        using var scope = E2EHarness.CreateIsolatedProfile(game, 5, 23);
        var user = Neighborhoods.UserData(scope.Profile);
        string House(int n) => Path.Combine(user, "Houses", $"House{n}.iff");
        bool Install() => SimulationServer.InstallDowntownWest(scope.Profile, game, 1, DowntownMap.Generate);
        var stock = File.ReadAllBytes(House(23));
        var neighbors = File.ReadAllBytes(Path.Combine(user, "Neighborhood.iff"));
        File.WriteAllText(House(32), "reserved");
        Assert.False(Install());
        Assert.Equal("reserved", File.ReadAllText(House(32)));
        File.Delete(House(32));
        ManagedProfiles.Mark(scope.Profile, "test.pack");
        Assert.False(Install());
        Assert.False(File.Exists(House(31)));
        File.Delete(Path.Combine(scope.Profile, ManagedProfiles.MarkerName));
        Assert.True(Install());
        Assert.Equal(stock, File.ReadAllBytes(House(23)));
        Assert.Equal(neighbors, File.ReadAllBytes(Path.Combine(user, "Neighborhood.iff")));
        Assert.Equal("The Velvet Palm", LotVenue.Read(IffFile.Open(House(31)))?.Name);
        Assert.Null(LotVenue.Read(IffFile.Open(House(32))));
        Assert.Equal(File.ReadAllBytes(House(32)), File.ReadAllBytes(House(33)));
        var sites = SimsSimulation.NeighborhoodExport.ReadLotLocations(user, game, 2).ToArray();
        Assert.Equal(13, sites.Length);
        Assert.Contains(sites, x => x.House == 31 && x.X == 350 && x.Y == 138);
        var folder = Path.Combine(user, "Map", "Downtown");
        foreach (var file in Directory.GetFiles(folder, "*.bmp"))
        {
            var image = new SimsBitmap(File.ReadAllBytes(file));
            var name = Path.GetFileNameWithoutExtension(file);
            Assert.Equal(name == "sign" ? 40 : 1296, image.Width);
            Assert.Equal(name switch { "sign" => 48, "north" => 1024, _ => 1600 }, image.Height);
        }
        Assert.False(File.ReadAllBytes(Path.Combine(folder, "dscreen00.bmp")).AsSpan()
            .SequenceEqual(File.ReadAllBytes(Path.Combine(folder, "dscreen01.bmp"))));
        using var server = E2EHarness.StartServer(scope, house: 5);
        var host = server.World!.WalkOrder.OfType<XPerson>().Single(p => p[PersonData.NeighborId] == 34);
        NightclubE2ETests.Run(server, "selectSim", new { objectID = host.Id });
        server.World.Clock.Restore(21, 0, 0);
        NightclubE2ETests.Run(server, "nightOut",
            new { house = 5, actor = host.Id, destination = 31, guests = Array.Empty<int>(), action = "go" });
        Assert.Equal(31, server.World!.ActiveLotNumber);
        NightclubE2ETests.CheckNight(server.World);
        server.BatchRun(360);
        var actor = server.State().GetProperty("selectedSim").GetInt16();
        Assert.True(server.World.WalkOrder.Count() > 100);
        NightclubE2ETests.Run(server, "nightOut", new { house = 31, actor, action = "home" });
        Assert.Equal(5, server.World!.ActiveLotNumber);
        File.WriteAllText(House(33), "edited");
        Assert.False(Install());
        Assert.Equal("edited", File.ReadAllText(House(33)));
    }
}
