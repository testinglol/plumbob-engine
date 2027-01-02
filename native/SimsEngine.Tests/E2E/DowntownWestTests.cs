using System.Text.Json;
using SimsSDL.Client;
using SimsSDL.Core;

namespace SimsEngine.Tests.E2E;

[Collection("Neighborhoods")]
[Trait("Suite", "E2E")]
public sealed class DowntownWestTests
{
    [Theory]
    [InlineData(2, false)]
    [InlineData(9, true)]
    public async Task RunningDaemonExportsExpandedDowntown(int neighborhood, bool disableFixtures)
    {
        var game = E2EHarness.RequireGameDir(23);
        Assert.True(File.Exists(Path.Combine(game, "UserData2", "Neighborhood.iff")));
        var startingNeighborhood = disableFixtures ? neighborhood : 1;
        using var scope = E2EHarness.CreateIsolatedProfile(game, copyCharacters: true, neighborhood: startingNeighborhood,
            houses: [23]);
        var bridge = new SimulationBridge(scope.TempRoot, profileId: "test", neighborhood: startingNeighborhood);
        var previousDisabled = Environment.GetEnvironmentVariable("SIMS_DISABLED_DOWNLOADS");
        var response = new TaskCompletionSource<JsonElement>(TaskCreationOptions.RunContinuationsAsynchronously);
        string? downtownRequest = null;
        bridge.OnEvent = ev =>
        {
            if (ev.TryGetValue("id", out var id) && id.GetString() == downtownRequest && ev.TryGetValue("ok", out var ok))
                response.TrySetResult(ok);
        };
        MainThreadDispatcher.InitializeMainThread();
        try
        {
            await bridge.StartDaemonAsync(new GameContent(game, disabledDownloadFolders: disableFixtures ? ["WallLite"] : []),
                nativeEngine: true);
            if (startingNeighborhood != neighborhood)
                bridge.Send("neighborhood", new Dictionary<string, object?> { ["neighborhood"] = neighborhood, ["mode"] = 1 });
            downtownRequest = bridge.Send("neighborhood", new Dictionary<string, object?> { ["neighborhood"] = neighborhood, ["mode"] = 2 });
            using var timeout = new CancellationTokenSource(TimeSpan.FromSeconds(30));
            while (!response.Task.IsCompleted)
            {
                MainThreadDispatcher.Drain();
                await Task.Delay(25, timeout.Token);
            }
            Assert.True((await response.Task).GetBoolean());
            using var manifest = JsonDocument.Parse(File.ReadAllText(Path.Combine(bridge.Session, "neighborhood.json")));
            var map = manifest.RootElement;
            Assert.Equal(neighborhood, map.GetProperty("neighborhood").GetInt32());
            Assert.Equal(2, map.GetProperty("mode").GetInt32());
            Assert.Equal("neighborhood/DScreen.bmp", map.GetProperty("backgroundImagePath").GetString());
            var houses = map.GetProperty("entries").EnumerateArray().Select(entry => entry.GetProperty("house").GetInt32()).Order();
            Assert.Equal(Enumerable.Range(21, 10), houses);
        }
        finally
        {
            try { await bridge.CloseAsync(save: false, timeout: TimeSpan.FromSeconds(5)); }
            finally { Environment.SetEnvironmentVariable("SIMS_DISABLED_DOWNLOADS", previousDisabled); }
        }
    }

    [Fact]
    public void InstallsMapOnceAndKeepsSavedLots()
    {
        var game = E2EHarness.RequireGameDir(23);
        using var scope = E2EHarness.CreateIsolatedProfile(game, 23);
        var user = Neighborhoods.UserData(scope.Profile);
        string House(int n) => Path.Combine(user, "Houses", $"House{n}.iff");
        bool Install() => SimulationServer.InstallDowntownWest(scope.Profile, game, DowntownMap.Generate);
        var stock = File.ReadAllBytes(House(23));
        var neighbors = File.ReadAllBytes(Path.Combine(user, "Neighborhood.iff"));
        ManagedProfiles.Mark(scope.Profile, "test.pack");
        Assert.False(Install());
        Assert.False(Directory.Exists(Path.Combine(user, "Map", "Downtown")));
        File.Delete(Path.Combine(scope.Profile, ManagedProfiles.MarkerName));
        File.Copy(House(23), House(31));
        Assert.True(Install());
        Assert.Equal(stock, File.ReadAllBytes(House(23)));
        Assert.Equal(stock, File.ReadAllBytes(House(31)));
        Assert.Equal(neighbors, File.ReadAllBytes(Path.Combine(user, "Neighborhood.iff")));
        Assert.False(File.Exists(House(32)));
        Assert.False(File.Exists(House(33)));
        var sites = SimsSimulation.NeighborhoodExport.ReadLotLocations(user, game, 2).ToArray();
        Assert.Equal(11, sites.Length);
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
        Assert.False(Install());
    }
}
