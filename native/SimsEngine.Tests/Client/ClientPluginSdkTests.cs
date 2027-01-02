using System.Numerics;
using System.Runtime.InteropServices;
using System.Text.Json;
using SimsNative.Plugins;
using SimsSDL;
using SimsSDL.Client;
using SimsSDL.Core;
using SimsSDL.UI;
using Xunit;

namespace SimsEngine.Tests.Client;

public sealed class ClientPluginSdkTests
{
    private static string RepoRoot =>
        Path.GetFullPath(Path.Combine(AppContext.BaseDirectory, "..", "..", "..", "..", ".."));

    private sealed class WeatherAudio : IPluginAudioContext
    {
        public readonly List<string> Events = [];
        public bool Paused => false;
        public void SetEnvironmentMuffle(float gain, float cutoffHz) { }
        public void SetAmbientLoop(string cue, string packResource, float gain) { }
        public void PlayEvent(string name) => Events.Add(name);
    }

    [Fact]
    public void WeatherVolumeAdjustsRunningRainAndMuteStopsIt()
    {
        var assembly = System.Reflection.Assembly.LoadFrom(Path.Combine(RepoRoot, "packs", "seasons", "plugin", "LocalSeasons.dll"));
        using var plugin = (ISimsClientPlugin)Activator.CreateInstance(assembly.GetType("Local.Seasons.SeasonsClientPlugin", true)!)!;
        var audio = new WeatherAudio();
        foreach (float weatherGain in new[] { 1f, 0.5f, 0f })
        {
            plugin.OnServerState(JsonSerializer.SerializeToUtf8Bytes(new
            {
                house = 5, externalSounds = true, precipitation = 0.5f, snowfall = -1f, weatherGain
            }));
            plugin.UpdateAudio(audio);
        }
        Assert.Equal(["seasons_rain_light", "seasons_rain_light_vol14", "seasons_rain_light_vol7", "seasons_rain_light_stop"], audio.Events);
    }

    internal static string CreateMinimalGameRoot(string parentDir)
    {
        string gameRoot = Path.Combine(parentDir, "game");
        Directory.CreateDirectory(Path.Combine(gameRoot, "UIGraphics"));
        File.WriteAllBytes(
            Path.Combine(gameRoot, "UIGraphics", "UIGraphics.far"),
            [.. System.Text.Encoding.ASCII.GetBytes("FAR!byAZ"), 1, 0, 0, 0, 16, 0, 0, 0, 0, 0, 0, 0]);
        return gameRoot;
    }

    [Fact]
    public void LightingPackDeclaresOptionsPagesWithoutHostHardcoding()
    {
        string temp = Path.Combine(Path.GetTempPath(), "plumbob-options-pages-" + Guid.NewGuid().ToString("N"));
        try
        {
            string gameRoot = CreateMinimalGameRoot(temp);
            string lightingPack = Path.Combine(RepoRoot, "packs", "lighting");
            var content = new GameContent(gameRoot, [lightingPack]);

            var pack = Assert.Single(content.Packs.Ordered);
            Assert.NotNull(pack.Manifest.OptionsPages);
            Assert.Equal(["Enhanced Graphics", "Light Detail"], pack.Manifest.OptionsPages!.Select(it => it.Title));
            Assert.All(pack.Manifest.OptionsPages!, it => Assert.Equal("graphics", it.Category));
            Assert.All(pack.Manifest.OptionsPages!, it => Assert.Equal("lighting-settings", it.PanelId));
            var detail = Assert.Single(pack.Manifest.OptionsPages![1].Items);
            Assert.Equal("auto", detail.DefaultValue);
            Assert.Equal(["auto", "1", "2", "3", "4", "5", "6"], detail.Choices!.Select(it => it.Value));
            var page = pack.Manifest.OptionsPages![0];
            Assert.Equal(6, page.Items.Count);
            var grass = Assert.Single(page.Items, item => item.Key == "grass3d");
            Assert.Equal("enabled", grass.EnabledWhen);
            Assert.Equal("lighting", grass.HostEnabledWhen);
            Assert.All(page.Items, item => Assert.Equal("on", item.DefaultValue));
            Assert.Equal("enabled", page.Items[0].Key);
            Assert.Null(page.Items[0].EnabledWhen);
            Assert.Null(page.Items[0].HostEnabledWhen);
            Assert.True(page.Items[0].EnablesLighting);
            Assert.All(page.Items.Skip(1), item => Assert.False(item.EnablesLighting));
            Assert.Equal("enabled", page.Items[1].EnabledWhen);
            Assert.Equal("shadows", page.Items[1].HostEnabledWhen);
        }
        finally
        {
            if (Directory.Exists(temp))
                Directory.Delete(temp, recursive: true);
        }
    }

    [Fact]
    public void RunningFanSeasonsReplacesTheLockedBuiltInPage()
    {
        string temp = Path.Combine(Path.GetTempPath(), "plumbob-running-fan-seasons-" + Guid.NewGuid().ToString("N"));
        try
        {
            var content = new GameContent(CreateMinimalGameRoot(temp), [Path.Combine(RepoRoot, "packs", "seasons")]);

            var builtIn = Assert.Single(FanSeasonsSettings.Subpages(content, running: false));
            Assert.Equal("season-settings", builtIn.Page.PanelId);

            var fan = Assert.Single(FanSeasonsSettings.Subpages(content, running: true));
            Assert.Equal(FanSeasonsSettings.BuiltInPackId, fan.PackId);
            Assert.Equal(FanSeasonsSettings.PanelId, fan.Page.PanelId);

            var alone = new GameContent(Path.Combine(temp, "game"), []);
            Assert.Empty(FanSeasonsSettings.Subpages(alone, running: false));
            Assert.Equal(FanSeasonsSettings.PanelId, Assert.Single(FanSeasonsSettings.Subpages(alone, running: true)).Page.PanelId);
        }
        finally
        {
            if (Directory.Exists(temp))
                Directory.Delete(temp, recursive: true);
        }
    }

    [Fact]
    public void AllPackAndBuiltinOptionsSubpagesFitCleanlyWithoutOverlapAndDispatchSteppers()
    {
        string temp = Path.Combine(Path.GetTempPath(), "plumbob-all-options-pages-" + Guid.NewGuid().ToString("N"));
        try
        {
            string gameRoot = CreateMinimalGameRoot(temp);
            string[] packs =
            [
                Path.Combine(RepoRoot, "packs", "lighting"),
                Path.Combine(RepoRoot, "packs", "seasons"),
                Path.Combine(RepoRoot, "packs", "smart-free-will"),
            ];
            var content = new GameContent(gameRoot, packs);
            Assert.Equal(3, content.Packs.Ordered.Count);

            var seasonsPage = Assert.Single(content.Packs.Ordered.Single(p => p.Manifest.Id == "local.seasons").Manifest.OptionsPages!);
            Assert.Equal("play", seasonsPage.Category);
            Assert.Equal(["seasons", "weather", "holidays", "autumnLeaves", "daysPerSeason", "climate"],
                seasonsPage.Items.Select(it => it.Key));
            Assert.Equal(FanSeasonsSettings.Page.Items.Single(it => it.Key == "seasonLength").Choices!.Select(it => it.Value),
                seasonsPage.Items.Single(it => it.Key == "daysPerSeason").Choices!.Select(it => it.Value));

            var sfwPage = Assert.Single(content.Packs.Ordered.Single(p => p.Manifest.Id == "local.smart-free-will").Manifest.OptionsPages!);
            Assert.Equal("play", sfwPage.Category);
            Assert.Equal(3, sfwPage.Items.Count);

            if (TestGameLocator.Locate() is not { } realGame)
                return;

            var fullContent = new GameContent(realGame, packs);
            var font = new SimsBitmapFont(fullContent.Read("UIGraphics/Fonts/variablesans_10.ffn"));
            var strings = new OriginalUIStrings(fullContent);
            var panel = new OriginalOptionsPanelOverlay(fullContent, new UIDevice(), strings, font);
            var canvas = new CGSize(800, 600);

            Assert.Equal(5, panel.TotalSubpages(OriginalOptionsPanelOverlay.Page.Graphics));
            int firstPlayPlugin = DiscordPresence.Available ? 4 : 3;
            Assert.Equal(firstPlayPlugin + 2, panel.TotalSubpages(OriginalOptionsPanelOverlay.Page.Play));

            static bool Intersects(CGRect a, CGRect b) =>
                a.MinX < b.MaxX && b.MinX < a.MaxX && a.MinY < b.MaxY && b.MinY < a.MaxY;

            foreach (var category in new[] { OriginalOptionsPanelOverlay.Page.Graphics, OriginalOptionsPanelOverlay.Page.Play })
            {
                int count = panel.TotalSubpages(category);
                for (int sp = 0; sp < count; sp++)
                {
                    panel.SelectSubpage(category, sp);
                    Assert.Equal(sp, panel.ActiveSubpage);
                    Assert.False(string.IsNullOrWhiteSpace(panel.CurrentSubpageTitle));

                    var controls = panel.Controls(canvas);
                    Assert.NotEmpty(controls);
                    for (int i = 0; i < controls.Count; i++)
                    {
                        var r = controls[i].Rect;
                        Assert.True(r.MinX >= 220 && r.MaxX <= 800, $"{category}[{sp}] '{controls[i].Label}' X out of bounds: {r}");
                        Assert.True(r.MinY >= 500 && r.MaxY <= 600, $"{category}[{sp}] '{controls[i].Label}' Y out of bounds: {r}");
                        for (int j = i + 1; j < controls.Count; j++)
                        {
                            Assert.False(
                                Intersects(r, controls[j].Rect),
                                $"{category}[{sp}] '{controls[i].Label}' ({r}) overlapped '{controls[j].Label}' ({controls[j].Rect})");
                        }
                    }
                }
            }

            if (DiscordPresence.Available)
            {
                panel.SelectSubpage(OriginalOptionsPanelOverlay.Page.Play, 3);
                Assert.Equal("Discord", panel.CurrentSubpageTitle);
            }
            panel.SelectSubpage(OriginalOptionsPanelOverlay.Page.Play, firstPlayPlugin);
            Assert.Equal("Seasons", panel.CurrentSubpageTitle);
            var nextSeasonLen = Assert.Single(panel.Controls(canvas), c => c.Label == "Next Season Length");
            var hit = panel.PluginOptionAt(new CGPoint(nextSeasonLen.Rect.MidX, nextSeasonLen.Rect.MidY), canvas);
            Assert.NotNull(hit);
            Assert.Equal("local.seasons", hit!.PackId);
            Assert.Equal("long", hit.Action);
            panel.UpdatePluginPageValues(hit.PackId, hit.PanelId, new Dictionary<string, string> { ["seasons"] = "off" });
            Assert.Equal("long", panel.PluginOptionAt(new CGPoint(nextSeasonLen.Rect.MidX, nextSeasonLen.Rect.MidY), canvas)?.Action);
            panel.UpdatePluginPageValues(hit.PackId, hit.PanelId, new Dictionary<string, string> { ["seasons"] = "on" });
            var shorter = Assert.Single(panel.Controls(canvas), c => c.Label == "Previous Season Length");
            Assert.Equal("short", panel.PluginOptionAt(new CGPoint(shorter.Rect.MidX, shorter.Rect.MidY), canvas)?.Action);
            Assert.Contains(panel.Controls(canvas), c => c.Label == "Autumn Leaves, on");
            Assert.False(string.IsNullOrWhiteSpace(panel.AboutText(new CGPoint(nextSeasonLen.Rect.MidX, nextSeasonLen.Rect.MidY), canvas)));

            panel.SelectSubpage(OriginalOptionsPanelOverlay.Page.Graphics, 3);
            var lighting = Assert.Single(panel.Controls(canvas), c => c.Label == "Enhanced Lighting, on");
            var checkbox = new CGPoint(lighting.Rect.MinX + 8, lighting.Rect.MidY);
            Assert.True(panel.PluginOptionAt(checkbox, canvas) is { Action: "toggle-enabled", EnableLighting: false });
            Assert.Contains(panel.Controls(canvas), c => c.Label == "Dynamic Shadows, on");
            var air = Assert.Single(panel.Controls(canvas), c => c.Label == "Atmospheric Effects, on");
            Assert.Equal("toggle-atmosphere", panel.PluginOptionAt(new CGPoint(air.Rect.MidX, air.Rect.MidY), canvas)?.Action);
            var grass = Assert.Single(panel.Controls(canvas), c => c.Label == "3D Grass, on");
            var grassPoint = new CGPoint(grass.Rect.MidX, grass.Rect.MidY);
            Assert.Equal("toggle-grass3d", panel.PluginOptionAt(grassPoint, canvas)?.Action);
            Assert.False(string.IsNullOrWhiteSpace(panel.AboutText(grassPoint, canvas)));
            panel.PlayOptions = panel.PlayOptions with { Lighting = false, FreeWill = false };
            Assert.Null(panel.PluginOptionAt(grassPoint, canvas));
            Assert.Contains(panel.Controls(canvas), c => c.Label == "Enhanced Lighting, off");
            Assert.True(panel.PluginOptionAt(checkbox, canvas) is { Action: null, EnableLighting: true });
            Assert.Null(panel.PluginOptionAt(new CGPoint(air.Rect.MidX, air.Rect.MidY), canvas));
            panel.UpdatePluginPageValues("local.lighting", "lighting-settings", new Dictionary<string, string> { ["enabled"] = "off" });
            Assert.True(panel.PluginOptionAt(checkbox, canvas) is { Action: "toggle-enabled", EnableLighting: true });
            panel.PlayOptions = panel.PlayOptions with { Lighting = true };
            Assert.Null(panel.PluginOptionAt(grassPoint, canvas));
            Assert.Contains(panel.Controls(canvas), c => c.Label == "Enhanced Lighting, off");
            Assert.True(panel.PluginOptionAt(checkbox, canvas) is { Action: "toggle-enabled", EnableLighting: false });
            Assert.Null(panel.PluginOptionAt(new CGPoint(air.Rect.MidX, air.Rect.MidY), canvas));
            panel.SelectSubpage(OriginalOptionsPanelOverlay.Page.Play, firstPlayPlugin + 1);
            Assert.DoesNotContain(panel.Controls(canvas), c => c.Label.StartsWith("Autonomy Style", StringComparison.Ordinal));
        }
        finally
        {
            if (Directory.Exists(temp))
                Directory.Delete(temp, recursive: true);
        }
    }

    [Fact]
    public void SeasonsClientPluginRendersHudWidgetToastAndDispatchesForecastClick()
    {
        string temp = Path.Combine(Path.GetTempPath(), "plumbob-client-plugin-" + Guid.NewGuid().ToString("N"));
        try
        {
            string gameRoot = CreateMinimalGameRoot(temp);
            string dataRoot = Path.Combine(temp, "data");
            Directory.CreateDirectory(dataRoot);

            string seasonsPack = Path.Combine(RepoRoot, "packs", "seasons");
            var content = new GameContent(gameRoot, [seasonsPack]);
            ModManager.TrustAllPlugins(content, dataRoot);

            var sentCommands = new List<(string PackId, string Command, string? Payload)>();
            using var host = new ClientPluginHost(
                content,
                dataRoot,
                (packId, cmd, payload) => sentCommands.Add((packId, cmd, payload)));
            Assert.True(host.HasClientPlugins);

            var uiDevice = new UIDevice();
            byte[] summerState = JsonSerializer.SerializeToUtf8Bytes(new
            {
                active = true,
                house = 1,
                season = 1,
                cycleTooltip = "Summer — day 1 of 7",
                weatherTooltip = "Sunny, 78°F",
            });
            using (var doc = JsonDocument.Parse(JsonSerializer.SerializeToUtf8Bytes(new
            {
                states = new[] { new { packId = "local.seasons", data = Convert.ToBase64String(summerState) } },
                blackboard = new Dictionary<string, float> { ["sky.cloudCover"] = 0.25f },
            })))
            {
                host.ApplyServerStates(doc.RootElement);
            }

            var firstHud = host.BuildHud(uiDevice, inLiveMode: true, controlPanelMinimized: false);
            Assert.Null(firstHud.PendingToast);
            var widget = Assert.Single(firstHud.Widgets);
            Assert.Equal("local.seasons", widget.PackId);
            Assert.Equal("season-indicator", widget.WidgetId);
            Assert.Equal(PluginHudAnchor.ControlPanel, widget.Anchor);
            Assert.Equal(149, widget.Rect.MinX);
            Assert.Equal(88, widget.Rect.MinY);
            Assert.Equal(10, widget.Rect.Width);
            Assert.Equal(10, widget.Rect.Height);
            Assert.Equal("Summer — day 1 of 7 · Sunny, 78°F", widget.Tooltip);

            byte[] autumnState = JsonSerializer.SerializeToUtf8Bytes(new
            {
                active = true,
                house = 1,
                season = 2,
                cycleTooltip = "Autumn — day 1 of 7",
                weatherTooltip = "Partly cloudy, 58°F",
            });
            using (var doc = JsonDocument.Parse(JsonSerializer.SerializeToUtf8Bytes(new
            {
                states = new[] { new { packId = "local.seasons", data = Convert.ToBase64String(autumnState) } },
                blackboard = new Dictionary<string, float>(),
            })))
            {
                host.ApplyServerStates(doc.RootElement);
            }

            var secondHud = host.BuildHud(uiDevice, inLiveMode: true, controlPanelMinimized: false);
            Assert.NotNull(secondHud.PendingToast);
            Assert.Equal("Autumn has arrived", secondHud.PendingToast!.Value.Text);

            Assert.True(host.DispatchHudClick("local.seasons", "season-indicator"));
            var sent = Assert.Single(sentCommands);
            Assert.Equal("local.seasons", sent.PackId);
            Assert.Equal("show-forecast", sent.Command);
        }
        finally
        {
            if (Directory.Exists(temp))
                Directory.Delete(temp, recursive: true);
        }
    }

    [Fact]
    public void LightingAndSeasonsClientPluginsComposeStagesTerrainAndRoomLighting()
    {
        string temp = Path.Combine(Path.GetTempPath(), "plumbob-render-sdk-" + Guid.NewGuid().ToString("N"));
        try
        {
            string gameRoot = CreateMinimalGameRoot(temp);
            string dataRoot = Path.Combine(temp, "data");
            Directory.CreateDirectory(dataRoot);

            string lightingPack = Path.Combine(RepoRoot, "packs", "lighting");
            string seasonsPack = Path.Combine(RepoRoot, "packs", "seasons");
            var content = new GameContent(gameRoot, [lightingPack, seasonsPack]);
            ModManager.TrustAllPlugins(content, dataRoot);

            using var host = new ClientPluginHost(content, dataRoot);
            Assert.True(host.SuppressVanillaRoomLighting);
            Assert.True(host.HasActiveRenderPasses);
            Assert.Null(host.ActiveTerrainShaderPath);

            byte[] disabledLighting = JsonSerializer.SerializeToUtf8Bytes(new { enabled = false });
            byte[] winterSeasons = JsonSerializer.SerializeToUtf8Bytes(new
            {
                active = true,
                house = 2,
                season = 3,
                surfaceMode = 2,
                surfaceAmount = 0.85f,
                atmosphere = true,
                seasonalTerrain = true,
                cloudCover = 0.7f,
                audioGain = 0.72f,
                audioCutoff = 0.35f,
            });
            using (var doc = JsonDocument.Parse(JsonSerializer.SerializeToUtf8Bytes(new
            {
                states = new[]
                {
                    new { packId = "local.lighting", data = Convert.ToBase64String(disabledLighting) },
                    new { packId = "local.seasons", data = Convert.ToBase64String(winterSeasons) },
                },
                blackboard = new Dictionary<string, float> { ["sky.cloudCover"] = 0.7f },
            })))
            {
                host.ApplyServerStates(doc.RootElement);
            }

            Assert.False(host.SuppressVanillaRoomLighting);
            Assert.True(host.HasActiveRenderPasses);
            Assert.NotNull(host.ActiveTerrainShaderPath);
            Assert.Contains("local.seasons", host.ActiveTerrainShaderPath, StringComparison.OrdinalIgnoreCase);
            Assert.EndsWith("terrain.frag", host.ActiveTerrainShaderPath, StringComparison.OrdinalIgnoreCase);

            var seasonsManifest = content.Packs.Ordered.Single(p => p.Manifest.Id == "local.seasons").Manifest;
            Assert.NotNull(seasonsManifest.Cheats);
            Assert.Equal(2, seasonsManifest.Cheats!.Count);
            Assert.Contains(seasonsManifest.Cheats, c => c.Usage.StartsWith("weather ", StringComparison.Ordinal));
            Assert.Contains(seasonsManifest.Cheats, c => c.Usage.StartsWith("season ", StringComparison.Ordinal));
        }
        finally
        {
            if (Directory.Exists(temp))
                Directory.Delete(temp, recursive: true);
        }
    }

    private sealed class SimlessTestSimulation : IPluginSimulation
    {
        public PluginExternalSeasons? ExternalSeasons { get; set; }
        public short House { get; set; } = 1;
        public int Hours { get; set; } = 12;
        public int Minutes { get; set; } = 0;
        public bool Paused { get; set; }
        public bool SimlessBuildMode { get; set; }
        public bool FreeWill => true;
        public bool AwayLot => false;
        public int HouseholdFunds => 2000;
        public IReadOnlyList<PluginSim> HouseholdSims { get; set; } = [];
        public IReadOnlyList<PluginSimProfile> AllSims => [];
        public IReadOnlyList<PluginObject> Objects => [];
        public short GetMotive(short objectId, int motive) => 0;
        public bool TryCharge(int amount) => false;
        public bool TryPay(int amount) => false;
    }

    [Fact]
    public void SeasonsLeavesOtherPacksCheatsAloneWhenItsCalendarIsUnavailable()
    {
        var temp = Directory.CreateTempSubdirectory("plumbob-season-cheats-");
        try
        {
            var game = CreateMinimalGameRoot(temp.FullName);
            var data = Directory.CreateDirectory(Path.Combine(temp.FullName, "data")).FullName;
            var userData = Directory.CreateDirectory(Path.Combine(temp.FullName, "UserData")).FullName;
            var content = new GameContent(game, [Path.Combine(RepoRoot, "packs", "seasons")]);
            ModManager.TrustAllPlugins(content, data);
            var sim = new SimlessTestSimulation();
            using var host = PluginHost.Create(game, data, _ => { }, () => sim.House, _ => sim,
                userData: userData, packOverlay: content.BuildDirectPackOverlay());

            host.PanelAction("local.seasons", "season-settings", "toggle-seasons");
            Assert.True(host.TryHandleCheat("season", ["winter"], out var disabled));
            Assert.Contains("Turn on Seasons", disabled);
            Assert.False(host.TryHandleCheat("age", ["toddler"], out _));

            sim.ExternalSeasons = new PluginExternalSeasons(1, 1, 1, 0, 0, true);
            Assert.True(host.TryHandleCheat("weather", ["rain"], out var external));
            Assert.Contains("Seasons Controller", external);
            Assert.False(host.TryHandleCheat("age", ["-7"], out _));
        }
        finally
        {
            temp.Delete(recursive: true);
        }
    }

    [Fact]
    public void SeasonsResetsToNormalSeasonWithoutWeatherWhenEditingLotOutsideHousehold()
    {
        string temp = Path.Combine(Path.GetTempPath(), "plumbob-seasons-simless-" + Guid.NewGuid().ToString("N"));
        try
        {
            string gameRoot = CreateMinimalGameRoot(temp);
            string dataRoot = Path.Combine(temp, "data");
            string userData = Path.Combine(temp, "UserData");
            Directory.CreateDirectory(dataRoot);
            Directory.CreateDirectory(userData);

            string seasonsPack = Path.Combine(RepoRoot, "packs", "seasons");
            var content = new GameContent(gameRoot, [seasonsPack]);
            ModManager.TrustAllPlugins(content, dataRoot);

            var sim = new SimlessTestSimulation { House = 1, SimlessBuildMode = false };
            var json = new JsonSerializerOptions { PropertyNamingPolicy = JsonNamingPolicy.CamelCase };
            using var clientHost = new ClientPluginHost(content, dataRoot);
            var uiDevice = new UIDevice();

            void SyncClient(PluginHost server)
            {
                using var doc = JsonDocument.Parse(JsonSerializer.SerializeToUtf8Bytes(server.ClientStateSnapshot(), json));
                clientHost.ApplyServerStates(doc.RootElement);
            }

            using var serverHost = PluginHost.Create(
                gameRoot,
                dataRoot,
                _ => { },
                () => sim.House,
                _ => sim,
                userData: userData,
                packOverlay: content.BuildDirectPackOverlay());

            Assert.Equal("loaded", Assert.Single(serverHost.Statuses).State);

            Assert.True(serverHost.TryHandleCheat("season", ["autumn", "4"], out _));
            Assert.True(serverHost.TryHandleCheat("weather", ["rain"], out _));
            SyncClient(serverHost);
            Assert.NotNull(clientHost.ActiveTerrainShaderPath);
            Assert.True(clientHost.HasActiveRenderPasses);
            Assert.True(serverHost.CurrentSpriteVariant > 0);
            Assert.Single(clientHost.BuildHud(uiDevice, inLiveMode: true, controlPanelMinimized: false).Widgets);

            serverHost.CommitNeighborhood();

            sim.House = 0;
            sim.SimlessBuildMode = false;
            serverHost.NotifyWorldLoaded();
            SyncClient(serverHost);
            Assert.Null(clientHost.ActiveTerrainShaderPath);
            Assert.False(clientHost.HasActiveRenderPasses);

            sim.House = 2;
            sim.SimlessBuildMode = true;
            serverHost.NotifyWorldLoaded();
            SyncClient(serverHost);

            Assert.Null(clientHost.ActiveTerrainShaderPath);
            Assert.False(clientHost.HasActiveRenderPasses);
            Assert.Equal(0, serverHost.CurrentSpriteVariant);
            Assert.Empty(clientHost.BuildHud(uiDevice, inLiveMode: false, controlPanelMinimized: false).Widgets);
            Assert.Equal(0f, clientHost.Blackboard["sky.cloudCover"]);
            Assert.Equal(0f, clientHost.Blackboard["sky.precipitation"]);
            Assert.Equal(0f, clientHost.Blackboard["sky.wetness"]);
            Assert.Equal(0f, clientHost.Blackboard["sky.snowPack"]);
            Assert.Equal(0f, clientHost.Blackboard["sky.snowfall"]);
            Assert.Equal(0f, clientHost.Blackboard["sky.thunder"]);
            Assert.Equal(1f, clientHost.Blackboard["sky.tintScale"]);
            Assert.Equal(-1f, clientHost.Blackboard["sky.season"]);

            sim.House = 40;
            sim.SimlessBuildMode = true;
            serverHost.NotifyWorldLoaded();
            SyncClient(serverHost);
            Assert.Null(clientHost.ActiveTerrainShaderPath);
            Assert.False(clientHost.HasActiveRenderPasses);
            Assert.Equal(0, serverHost.CurrentSpriteVariant);
            Assert.Equal(0f, clientHost.Blackboard["sky.precipitation"]);
            Assert.Equal(0f, clientHost.Blackboard["sky.snowPack"]);

            sim.House = 3;
            sim.SimlessBuildMode = false;
            serverHost.NotifyWorldLoaded();
            SyncClient(serverHost);
            Assert.NotNull(clientHost.ActiveTerrainShaderPath);
            Assert.True(serverHost.CurrentSpriteVariant > 0);
            var householdHud = clientHost.BuildHud(uiDevice, inLiveMode: true, controlPanelMinimized: false);
            Assert.Null(householdHud.PendingToast);
            var widget = Assert.Single(householdHud.Widgets);
            Assert.StartsWith("Autumn —", widget.Tooltip, StringComparison.Ordinal);

            Assert.True(serverHost.TryHandleCheat("season", ["winter", "2"], out _));
            SyncClient(serverHost);
            Assert.StartsWith("Winter —", Assert.Single(clientHost.BuildHud(uiDevice, inLiveMode: true, controlPanelMinimized: false).Widgets).Tooltip, StringComparison.Ordinal);

            sim.House = 0;
            serverHost.ReloadNeighborhood(userData);
            serverHost.NotifyWorldLoaded();

            sim.House = 3;
            sim.SimlessBuildMode = false;
            serverHost.NotifyWorldLoaded();
            SyncClient(serverHost);
            Assert.StartsWith("Autumn —", Assert.Single(clientHost.BuildHud(uiDevice, inLiveMode: true, controlPanelMinimized: false).Widgets).Tooltip, StringComparison.Ordinal);
        }
        finally
        {
            if (Directory.Exists(temp))
                Directory.Delete(temp, recursive: true);
        }
    }

    [Fact]
    public void PluginApiKeepsStableOnePointZeroAssemblyVersionAndBundledOptionsActionsToggleState()
    {
        var apiVersion = typeof(ISimsPlugin).Assembly.GetName().Version;
        Assert.NotNull(apiVersion);
        Assert.True(apiVersion >= new Version(1, 0, 0, 0), $"Expected SimsPluginApi >= 1.0.0.0, got {apiVersion}");

        string temp = Path.Combine(Path.GetTempPath(), "plumbob-bundled-actions-" + Guid.NewGuid().ToString("N"));
        try
        {
            string gameRoot = CreateMinimalGameRoot(temp);
            string dataRoot = Path.Combine(temp, "data");
            string userData = Path.Combine(temp, "UserData");
            Directory.CreateDirectory(dataRoot);
            Directory.CreateDirectory(userData);

            string[] packs =
            [
                Path.Combine(RepoRoot, "packs", "lighting"),
                Path.Combine(RepoRoot, "packs", "seasons"),
                Path.Combine(RepoRoot, "packs", "smart-free-will"),
                Path.Combine(RepoRoot, "packs", "cc-browser"),
            ];
            var content = new GameContent(gameRoot, packs);
            ModManager.TrustAllPlugins(content, dataRoot);
            var overlay = content.BuildDirectPackOverlay();

            using var clientHost = new ClientPluginHost(content, dataRoot);
            Assert.True(clientHost.HasClientPlugins);
            Assert.True(clientHost.SuppressVanillaRoomLighting);

            var sim = new SimlessTestSimulation { House = 7, Hours = 9, Minutes = 0 };
            var events = new List<string>();
            using var serverHost = SimsSimulation.PluginHost.Create(
                gameRoot,
                dataRoot,
                evt => events.Add(JsonSerializer.Serialize(evt)),
                () => sim.House,
                _ => sim,
                userData: userData,
                packOverlay: overlay);

            Assert.Equal(4, serverHost.Statuses.Count);
            Assert.All(serverHost.Statuses, s => Assert.Equal("loaded", s.State));

            void CheckLighting(bool enabled, bool atmosphere = true, bool grass = true)
            {
                serverHost.NotifyWorldLoaded();
                var panel = JsonSerializer.SerializeToElement(serverHost.PanelState()).EnumerateArray()
                    .Single(p => p.GetProperty("panelId").GetString() == "lighting-settings");
                var values = panel.GetProperty("values");
                Assert.Equal(enabled ? "on" : "off", values.GetProperty("enabled").GetString());
                Assert.Equal(atmosphere ? "on" : "off", values.GetProperty("atmosphere").GetString());
                Assert.Equal(grass ? "on" : "off", values.GetProperty("grass3d").GetString());
                foreach (string key in new[] { "shadows", "ao", "cycle" })
                    Assert.Equal("on", values.GetProperty(key).GetString());
                clientHost.ApplyServerStates(JsonSerializer.SerializeToElement(serverHost.ClientStateSnapshot()));
                Assert.Equal(enabled, clientHost.SuppressVanillaRoomLighting);
                Assert.Equal(enabled && atmosphere ? 1f : 0f, clientHost.Blackboard["lighting.atmosphere"]);
                Assert.Equal(enabled && grass ? 1f : 0f, clientHost.Blackboard["lighting.grass3d"]);
            }

            CheckLighting(true);
            var stateDir = Directory.CreateDirectory(Path.Combine(userData, "PluginState"));
            File.WriteAllText(Path.Combine(stateDir.FullName, "local.lighting.json"), """
                {"packVersion":"1.0.0","stateVersion":1,"values":{"enabled":"off"}}
                """);
            serverHost.ReloadNeighborhood(userData);
            CheckLighting(false);
            serverHost.PanelAction("local.lighting", "lighting-settings", "toggle-enabled");
            CheckLighting(true);
            serverHost.PanelAction("local.lighting", "lighting-settings", "toggle-atmosphere");
            CheckLighting(true, false);
            serverHost.PanelAction("local.lighting", "lighting-settings", "toggle-grass3d");
            CheckLighting(true, false, false);
            string DetailShown() => JsonSerializer.SerializeToElement(serverHost.PanelState()).EnumerateArray()
                .Single(p => p.GetProperty("panelId").GetString() == "lighting-settings")
                .GetProperty("values").GetProperty("light-detail").GetString()!;
            Assert.Equal("auto", DetailShown());
            serverHost.PanelAction("local.lighting", "lighting-settings", "detail-7");
            Assert.Equal("auto", DetailShown());
            serverHost.PanelAction("local.lighting", "lighting-settings", "detail-4");
            Assert.Equal("4", DetailShown());
            serverHost.CommitNeighborhood();
            serverHost.PanelAction("local.lighting", "lighting-settings", "detail-auto");
            Assert.Equal("auto", DetailShown());
            serverHost.PanelAction("local.lighting", "lighting-settings", "toggle-grass3d");
            serverHost.PanelAction("local.lighting", "lighting-settings", "toggle-atmosphere");
            serverHost.PanelAction("local.lighting", "lighting-settings", "toggle-enabled");
            CheckLighting(false);
            serverHost.ReloadNeighborhood(userData);
            CheckLighting(true, false, false);
            Assert.Equal("4", DetailShown());
        }
        finally
        {
            if (Directory.Exists(temp))
                Directory.Delete(temp, recursive: true);
        }
    }

    private sealed class RecordingPluginRenderContext(
        PluginRenderStage stage,
        PluginLotRenderState scene,
        Dictionary<string, PluginTextureHandle> targets,
        RefInt nextId) : IPluginRenderContext
    {
        private readonly Dictionary<string, PluginTextureHandle> _shared = new(StringComparer.Ordinal);

        private readonly int _bufW = Math.Max(64, (int)MathF.Round(scene.CanvasSize.X));
        private readonly int _bufH = Math.Max(64, (int)MathF.Round(scene.CanvasSize.Y));

        public PluginRenderStage Stage => stage;
        public PluginLotRenderState Scene => scene;
        public Vector4[] CasterBounds { get; init; } = [];
        public ReadOnlySpan<Vector4> WorldShadowCasterBounds => CasterBounds;
        public bool HasVoxels { get; init; } = true;
        public HashSet<SceneBufferKind> RequestedBuffers { get; } = [];
        public List<(string Shader, Vector4[] Uniforms)> Passes { get; } = [];
        public PluginTextureHandle AppliedSunMap { get; private set; }
        public PluginTextureHandle LampInput { get; private set; }
        public List<(string Shader, PluginPixelRect[] Scissors, bool LoadTarget)> PassScissors { get; } = [];
        public List<PluginPixelRect[]> DepthSpriteColorScissors { get; } = [];

        public PluginTextureHandle AcquireSceneBuffer(SceneBufferKind kind)
        {
            RequestedBuffers.Add(kind);
            return kind is SceneBufferKind.EmptyTransparent or SceneBufferKind.EmptyFloat16 or SceneBufferKind.EmptyIndoorMask
                || (kind == SceneBufferKind.VoxelMap && !HasVoxels)
                ? new(nextId.Next(), 1, 1)
                : new(nextId.Next(), _bufW, _bufH);
        }

        public PluginTextureHandle AcquireDepthSpriteColor(ReadOnlySpan<PluginPixelRect> scissors = default)
        {
            DepthSpriteColorScissors.Add(scissors.ToArray());
            return new(nextId.Next(), _bufW, _bufH);
        }

        public PluginTextureHandle GetOrCreateTarget(string key, int width, int height, PluginTextureFormat format, out bool wasCreated)
        {
            if (targets.TryGetValue(key, out var existing) && existing.Width == width && existing.Height == height)
            {
                wasCreated = false;
                return existing;
            }
            if (existing.Width > 0)
                targets[$"{key}@{existing.Width}x{existing.Height}"] = existing;
            if (targets.TryGetValue($"{key}@{width}x{height}", out var older))
            {
                wasCreated = false;
                targets[key] = older;
                return older;
            }
            wasCreated = true;
            var created = new PluginTextureHandle(nextId.Next(), width, height);
            targets[key] = created;
            return created;
        }

        public PluginTextureHandle UploadTexture(string key, int width, int height, ReadOnlySpan<byte> rgba) =>
            new(nextId.Next(), width, height);

        public void ShareTexture(string globalKey, PluginTextureHandle texture) => _shared[globalKey] = texture;

        public bool TryGetSharedTexture(string globalKey, out PluginTextureHandle texture) =>
            _shared.TryGetValue(globalKey, out texture);

        public List<(PluginTextureHandle Source, PluginTextureHandle Destination, PluginPixelRect[] Regions)> TextureCopies { get; } = [];
        public void CopyTexture(PluginTextureHandle source, PluginTextureHandle destination, ReadOnlySpan<PluginPixelRect> regions = default)
            => TextureCopies.Add((source, destination, regions.ToArray()));

        public List<(PluginTextureHandle Source, PluginTextureHandle Destination, int Dx, int Dy)> Copies { get; } = [];
        public void CopyTextureShifted(PluginTextureHandle source, PluginTextureHandle destination, int deltaX, int deltaY)
            => Copies.Add((source, destination, deltaX, deltaY));

        public void StampDepthSprites(PluginTextureHandle depthTarget, float alphaCutoff, ReadOnlySpan<PluginPixelRect> scissors = default) { }

        public void DrawFullscreenPass(
            string fragmentShaderResource,
            PluginTextureHandle target,
            PluginBlendMode blendMode,
            bool loadTarget,
            ReadOnlySpan<PluginTextureHandle> sampledTextures,
            ReadOnlySpan<byte> uniformBytes,
            PluginTextureHandle? secondaryTarget = null,
            uint linearSamplerMask = 0,
            ReadOnlySpan<PluginPixelRect> scissors = default)
        {
            Assert.DoesNotContain(target, sampledTextures.ToArray());
            if (fragmentShaderResource.EndsWith("/ambientApply.frag", StringComparison.Ordinal))
                AppliedSunMap = sampledTextures[3];
            if (fragmentShaderResource.EndsWith("/lampAtlas.frag", StringComparison.Ordinal))
                LampInput = sampledTextures[4];
            Passes.Add((fragmentShaderResource, MemoryMarshal.Cast<byte, Vector4>(uniformBytes).ToArray()));
            PassScissors.Add((fragmentShaderResource, scissors.ToArray(), loadTarget));
        }
    }

    private sealed class RefInt
    {
        private int _value = 1;
        public int Next() => _value++;
    }

    [Fact]
    public void SeasonsWinterPassesApplyVanillaNightTintAndInvalidateCacheWhenEnhancedLightingIsOff()
    {
        string temp = Path.Combine(Path.GetTempPath(), "plumbob-winter-vanilla-night-" + Guid.NewGuid().ToString("N"));
        try
        {
            string gameRoot = CreateMinimalGameRoot(temp);
            string dataRoot = Path.Combine(temp, "data");
            Directory.CreateDirectory(dataRoot);

            string lightingPack = Path.Combine(RepoRoot, "packs", "lighting");
            string seasonsPack = Path.Combine(RepoRoot, "packs", "seasons");
            var content = new GameContent(gameRoot, [lightingPack, seasonsPack]);
            ModManager.TrustAllPlugins(content, dataRoot);

            using var host = new ClientPluginHost(content, dataRoot);
            byte[] disabledLighting = JsonSerializer.SerializeToUtf8Bytes(new { enabled = false });
            byte[] winterNight = JsonSerializer.SerializeToUtf8Bytes(new
            {
                active = true,
                house = 7,
                season = 3,
                surfaceMode = 2,
                surfaceAmount = 1.16f,
                precipitation = 0.55f,
                snowfall = 1f,
                atmosphere = true,
                displacedSurface = true,
                seasonalTerrain = true,
                nightGlow = 1f,
                sunUp = -0.28f,
                sunToward = -0.60f,
                sunRight = -0.74f,
            });
            using (var doc = JsonDocument.Parse(JsonSerializer.SerializeToUtf8Bytes(new
            {
                states = new[]
                {
                    new { packId = "local.lighting", data = Convert.ToBase64String(disabledLighting) },
                    new { packId = "local.seasons", data = Convert.ToBase64String(winterNight) },
                },
                blackboard = new Dictionary<string, float>(),
            })))
            {
                host.ApplyServerStates(doc.RootElement);
            }

            Assert.False(host.SuppressVanillaRoomLighting);

            var nightTint = new Vector3(0.21586f, 0.21586f, 0.21586f);
            PluginLotRenderState MakeScene(bool suppressVanilla, Vector3 outdoorTint, ulong hostSig) =>
                new(
                    House: 7,
                    SceneRevision: 1,
                    CameraOrientation: 0,
                    ViewLevel: 1,
                    RoofsVisible: true,
                    LotWidth: 64,
                    LotHeight: 64,
                    ViewportOrigin: Vector2.Zero,
                    ViewportScale: 1f,
                    CanvasSize: new Vector2(64, 64),
                    LotHeightFrame: new Vector4(0f, 0f, 8f, 4f),
                    IndoorBaseAltitude: 0f,
                    WorldShadowViewport: null,
                    Speed: 0,
                    DeltaSeconds: 0.0,
                    DebugViewMode: 0,
                    ShadowsEnabled: true,
                    SunDirectionOverride: null,
                    TimeOverrideSeconds: 1f,
                    Lights: [])
                {
                    HostRenderSignature = hostSig,
                    VanillaLightingSuppressed = suppressVanilla,
                    OutdoorLightTint = outdoorTint,
                };

            var persistentTargets = new Dictionary<string, PluginTextureHandle>(StringComparer.Ordinal);
            var ids = new RefInt();

            var nightCtx = new RecordingPluginRenderContext(PluginRenderStage.PreLighting, MakeScene(false, nightTint, 101UL), persistentTargets, ids);
            host.RenderStage(PluginRenderStage.PreLighting, _ => nightCtx);
            Assert.Contains(SceneBufferKind.IndoorArchitectureCells, nightCtx.RequestedBuffers);
            Assert.DoesNotContain(SceneBufferKind.IndoorArchitectureMask, nightCtx.RequestedBuffers);
            var winterPass = Assert.Single(nightCtx.Passes, p => p.Shader.EndsWith("seasonWinter.frag", StringComparison.Ordinal));
            Assert.True(nightCtx.TryGetSharedTexture("surface.highlightColor", out var surfaceColor));
            Assert.True(nightCtx.TryGetSharedTexture("surface.highlightMask", out var surfaceMask));
            Assert.Equal(persistentTargets["preLitCache0"], surfaceColor);
            Assert.Equal(persistentTargets["seasonStageLift0"], surfaceMask);
            const int lampSlots = 64, printSlots = 16;
            Assert.Equal(18 + lampSlots + printSlots, winterPass.Uniforms.Length);
            Assert.Equal(0f, winterPass.Uniforms[1].Y);
            Assert.True(winterPass.Uniforms[7].Z > 0.5f);
            Assert.InRange(winterPass.Uniforms[10].W, 0.95f, 1.0f);
            Assert.Equal(nightTint.X, winterPass.Uniforms[^1].X, 4);
            Assert.Equal(nightTint.Y, winterPass.Uniforms[^1].Y, 4);
            Assert.Equal(nightTint.Z, winterPass.Uniforms[^1].Z, 4);

            var cachedNightCtx = new RecordingPluginRenderContext(PluginRenderStage.PreLighting, MakeScene(false, nightTint, 101UL), persistentTargets, ids);
            host.RenderStage(PluginRenderStage.PreLighting, _ => cachedNightCtx);
            Assert.DoesNotContain(cachedNightCtx.Passes, p => p.Shader.EndsWith("seasonWinter.frag", StringComparison.Ordinal));

            Assert.True(cachedNightCtx.TryGetSharedTexture("surface.highlightColor", out var cachedColor));
            Assert.True(cachedNightCtx.TryGetSharedTexture("surface.highlightMask", out var cachedMask));
            Assert.Equal(surfaceColor, cachedColor);
            Assert.Equal(surfaceMask, cachedMask);

            var weather = new RecordingPluginRenderContext(PluginRenderStage.Atmosphere, MakeScene(false, nightTint, 101UL), persistentTargets, ids);
            host.RenderStage(PluginRenderStage.Atmosphere, _ => weather);
            Assert.Contains(weather.Passes, p => p.Shader.EndsWith("atmosphere.frag", StringComparison.Ordinal));
            Assert.Contains(SceneBufferKind.IndoorArchitectureCells, weather.RequestedBuffers);
            Assert.DoesNotContain(SceneBufferKind.IndoorArchitectureMask, weather.RequestedBuffers);

            var dayCtx = new RecordingPluginRenderContext(PluginRenderStage.PreLighting, MakeScene(false, Vector3.One, 102UL), persistentTargets, ids);
            host.RenderStage(PluginRenderStage.PreLighting, _ => dayCtx);
            var dayPass = Assert.Single(dayCtx.Passes, p => p.Shader.EndsWith("seasonWinter.frag", StringComparison.Ordinal));
            Assert.Equal(0f, dayPass.Uniforms[10].W, 4);
            Assert.Equal(1f, dayPass.Uniforms[^1].X, 4);

            var enhancedNightCtx = new RecordingPluginRenderContext(PluginRenderStage.PreLighting, MakeScene(true, Vector3.One, 103UL), persistentTargets, ids);
            host.RenderStage(PluginRenderStage.PreLighting, _ => enhancedNightCtx);
            var enhancedPass = Assert.Single(enhancedNightCtx.Passes, p => p.Shader.EndsWith("seasonWinter.frag", StringComparison.Ordinal));
            Assert.Equal(1f, enhancedPass.Uniforms[1].Y, 4);
            Assert.Equal(1f, enhancedPass.Uniforms[^1].X, 4);

            var atmosNightCtx = new RecordingPluginRenderContext(PluginRenderStage.Atmosphere, MakeScene(false, nightTint, 101UL), persistentTargets, ids);
            host.RenderStage(PluginRenderStage.Atmosphere, _ => atmosNightCtx);
            var atmosPass = Assert.Single(atmosNightCtx.Passes, p => p.Shader.EndsWith("atmosphere.frag", StringComparison.Ordinal));
            Assert.Equal(0f, atmosPass.Uniforms[1].Y, 4);
            Assert.InRange(atmosPass.Uniforms[10].W, 0.95f, 1.0f);
            Assert.Equal(nightTint.X, atmosPass.Uniforms[^1].X, 4);
        }
        finally
        {
            if (Directory.Exists(temp))
                Directory.Delete(temp, recursive: true);
        }
    }

    [Fact]
    public void RainAdvancesOncePerFrameAtRealSpeedAndHonorsPauseAndOverrides()
    {
        var temp = Directory.CreateTempSubdirectory();
        try
        {
            var content = new GameContent(CreateMinimalGameRoot(temp.FullName), [Path.Combine(RepoRoot, "packs", "seasons")]);
            ModManager.TrustAllPlugins(content, temp.FullName);
            using var host = new ClientPluginHost(content, temp.FullName);
            var rain = JsonSerializer.SerializeToUtf8Bytes(new { active = true, house = 5, precipitation = 0.6f, wetness = 1f, atmosphere = true });
            host.ApplyServerStates(JsonSerializer.SerializeToElement(new
            {
                states = new[] { new { packId = "local.seasons", data = Convert.ToBase64String(rain) } }
            }));
            var targets = new Dictionary<string, PluginTextureHandle>(StringComparer.Ordinal);
            var ids = new RefInt();
            Vector4[] Draw(int speed, double delta, float? time = null, bool roofsVisible = false)
            {
                var scene = new PluginLotRenderState(
                    House: 5, SceneRevision: 1, CameraOrientation: 0, ViewLevel: 1, RoofsVisible: roofsVisible,
                    LotWidth: 64, LotHeight: 64, ViewportOrigin: Vector2.Zero, ViewportScale: 1f,
                    CanvasSize: new(64, 64), LotHeightFrame: new(0, 0, 8, 4), IndoorBaseAltitude: 0,
                    WorldShadowViewport: null, Speed: speed, DeltaSeconds: delta, DebugViewMode: 0,
                    ShadowsEnabled: true, SunDirectionOverride: null, TimeOverrideSeconds: time, Lights: []);
                var pre = new RecordingPluginRenderContext(PluginRenderStage.PreLighting, scene, targets, ids);
                var air = new RecordingPluginRenderContext(PluginRenderStage.Atmosphere, scene, targets, ids);
                host.RenderStage(pre.Stage, _ => pre);
                host.RenderStage(air.Stage, _ => air);
                return Assert.Single(air.Passes, p => p.Shader.EndsWith("atmosphere.frag", StringComparison.Ordinal)).Uniforms;
            }

            Assert.Equal(0.01f, Draw(1, 0.01)[11].X, 5);
            Assert.Equal(0.02f, Draw(3, 0.03)[11].X, 5);
            var fast = Draw(10, 0.10);
            Assert.Equal(0.03f, fast[11].X, 5);
            Assert.Equal(0f, fast[1].Z);
            Assert.Equal(1f, Draw(0, 0, roofsVisible: true)[1].Z);
            Assert.Equal(0.14f, fast[10].Z, 5);
            Assert.Equal(0.03f, Draw(0, 0)[11].X, 5);
            Assert.Equal(0.03f + 1f / 30f, Draw(1, 0.5)[11].X, 5);
            Assert.Equal(8f, Draw(0, 0, 8f)[11].X);
        }
        finally
        {
            temp.Delete(recursive: true);
        }
    }

    [Fact]
    public void CameraLightingTracksReducedResolutionPansAndLimitsReprojectionToSmoothZoom()
    {
        var temp = Directory.CreateTempSubdirectory();
        try
        {
            var content = new GameContent(CreateMinimalGameRoot(temp.FullName), [Path.Combine(RepoRoot, "packs", "lighting")]);
            ModManager.TrustAllPlugins(content, temp.FullName);
            using var host = new ClientPluginHost(content, temp.FullName);
            Assert.True(host.HasActiveRenderPasses);
            var lighting = JsonSerializer.SerializeToUtf8Bytes(new { enabled = true, shadows = true, ao = true, cycle = true });
            host.ApplyServerStates(JsonSerializer.SerializeToElement(new
            {
                states = new[] { new { packId = "local.lighting", data = Convert.ToBase64String(lighting) } }
            }));
            var targets = new Dictionary<string, PluginTextureHandle>(StringComparer.Ordinal);
            var ids = new RefInt();
            var scene = new PluginLotRenderState(
                House: 5, SceneRevision: 1, CameraOrientation: 0, ViewLevel: 1, RoofsVisible: false,
                LotWidth: 64, LotHeight: 64, ViewportOrigin: Vector2.Zero, ViewportScale: 2.5f,
                CanvasSize: new(3456, 1930), LotHeightFrame: new(0, 0, 8, 4), IndoorBaseAltitude: 0,
                WorldShadowViewport: new(0, 0, 1, 1), Speed: 0, DeltaSeconds: 0, DebugViewMode: 0,
                ShadowsEnabled: true, SunDirectionOverride: null, TimeOverrideSeconds: 0, Lights: []);

            for (int i = 0; i < 16; i++)
            {
                int x = -5 + i;
                int y = -3 + i / 2;
                var view = scene with { ViewportOrigin = new(x, y), SceneRevision = i < 12 ? 1 : 2 };
                var context = new RecordingPluginRenderContext(PluginRenderStage.Lighting, view, targets, ids);
                host.RenderStage(PluginRenderStage.Lighting, _ => context);
                bool fullUpdate = i is 0 or 12;
                Assert.Equal(fullUpdate ? 0 : 7, context.Copies.Count);
                foreach (var copy in context.Copies)
                {
                    Assert.NotEqual(copy.Source.Id, copy.Destination.Id);
                    int dy = i % 2 == 0 ? 1 : 0;
                    var expected = copy.Source.Width == 3456 ? (1, dy) : (Moved(x, 1), Moved(y, dy));
                    Assert.Equal(expected, (copy.Dx, copy.Dy));
                }
                foreach (string shader in new[] { "ambient.frag", "objectAoFilter.frag", "sunFilter.frag", "ambientBlur.frag" })
                {
                    var pass = Assert.Single(context.PassScissors, p => p.Shader.EndsWith("/" + shader, StringComparison.Ordinal));
                    if (!fullUpdate)
                    {
                        Assert.True(pass.LoadTarget);
                        Assert.NotEmpty(pass.Scissors);
                        int area = shader == "ambientBlur.frag" ? 3456 * 1930 : 864 * 483;
                        Assert.True(pass.Scissors.Sum(r => r.Width * r.Height) < area / 2);
                    }
                    else
                    {
                        Assert.Empty(pass.Scissors);
                    }
                }
            }

            static int Moved(int to, int by) => (int)MathF.Floor(to / 4f) - (int)MathF.Floor((to - by) / 4f);

            Vector4 ZoomHistory(float scale, bool interpolating, long revision)
            {
                var view = scene with
                {
                    ViewportScale = scale, ViewportOrigin = new(-5.25f, 4.5f),
                    IsZoomInterpolating = interpolating, SceneRevision = revision,
                    HostRenderSignature = interpolating ? 1UL : 0UL
                };
                var context = new RecordingPluginRenderContext(PluginRenderStage.Lighting, view, targets, ids);
                host.RenderStage(PluginRenderStage.Lighting, _ => context);
                var pass = Assert.Single(context.Passes, p => p.Shader.EndsWith("/ambientBlur.frag", StringComparison.Ordinal));
                foreach (string key in new[] { "sunRaw0", "objAoRaw0" })
                    Assert.Equal((864, 483), (targets[key].Width, targets[key].Height));
                Assert.Contains(context.Passes, p => p.Shader.EndsWith("/objectAo.frag", StringComparison.Ordinal));
                Assert.True(context.TryGetSharedTexture("lighting.resolved", out var light));
                Assert.Equal((3456, 1930), (light.Width, light.Height));
                return pass.Uniforms[^1];
            }

            Assert.Equal(new Vector4(10f, 4f, 2.5f, 0), ZoomHistory(3.2f, true, 2));
            Assert.Equal(new Vector4(-5.25f, 4.5f, 3.2f, 0), ZoomHistory(3f, true, 2));
            Assert.Equal(new Vector4(-5.25f, 4.5f, 3f, 0), ZoomHistory(2.4f, true, 2));
            Assert.Equal(new Vector4(-5.25f, 4.5f, 2.4f, 0), ZoomHistory(2.1f, true, 2));
            Assert.Equal(Vector4.Zero, ZoomHistory(1.9f, true, 3));
            Assert.Equal(new Vector4(-5.25f, 4.5f, 1.9f, 0), ZoomHistory(0.825f, true, 3));
            Assert.Equal(Vector4.Zero, ZoomHistory(1.25f, false, 3));

            host.RenderStage(PluginRenderStage.Lighting, _ => new RecordingPluginRenderContext(
                PluginRenderStage.Lighting, scene with { CanvasSize = new(1280, 900), ViewportScale = 1f }, targets, ids));

            foreach (var (size, debug) in new[] { (new Vector2(1280, 900), 0), (scene.CanvasSize, 1) })
            {
                var view = scene with { CanvasSize = size, DebugViewMode = debug, IsZoomInterpolating = true };
                var context = new RecordingPluginRenderContext(PluginRenderStage.Lighting, view, targets, ids);
                host.RenderStage(PluginRenderStage.Lighting, _ => context);
                var ao = Assert.Single(context.Passes, p => p.Shader.EndsWith("/objectAo.frag", StringComparison.Ordinal));
                float cell = debug == 0 ? 4f : 1f;
                Assert.Equal(cell, ao.Uniforms[3].W);
                Assert.Equal(size / cell, new Vector2(targets["objAoRaw0"].Width, targets["objAoRaw0"].Height));
            }
        }
        finally
        {
            temp.Delete(true);
        }
    }

    [Fact]
    public void ThePackSuppliesItsVoiceAndCreationAgeThroughTheHost()
    {
        var temp = Path.Combine(Path.GetTempPath(), "plumbob-client-voice-" + Guid.NewGuid().ToString("N"));
        try
        {
            var gameRoot = CreateMinimalGameRoot(temp);
            var dataRoot = Path.Combine(temp, "data");
            Directory.CreateDirectory(dataRoot);
            var content = new GameContent(gameRoot, [Path.Combine(RepoRoot, "packs", "generations")]);
            using (var untrusted = new ClientPluginHost(content, dataRoot))
            {
                Assert.Null(untrusted.CreateVoiceEffect("local.generations/elder"));
                Assert.Null(untrusted.CreationAgeButton(1));
            }
            ModManager.TrustAllPlugins(content, dataRoot);
            using var host = new ClientPluginHost(content, dataRoot);
            var voice = host.CreateVoiceEffect("local.generations/elder");
            Assert.NotNull(voice);
            Assert.NotSame(voice, host.CreateVoiceEffect("local.generations/elder"));
            Assert.Null(host.CreateVoiceEffect("local.generations/unknown"));
            Assert.Null(host.CreateVoiceEffect("local.other/elder"));
            Assert.Null(host.CreateVoiceEffect("elder"));
            Assert.Equal(("elder", "Elder"), host.CreationAgeButton(1) is { } button ? (button.Key, button.Label) : default);
        }
        finally
        {
            if (Directory.Exists(temp)) Directory.Delete(temp, true);
        }
    }

    [Fact]
    public void BuildLightingReusesUnchangedViewsAndUpdatesBothPlacementFootprints()
    {
        var temp = Directory.CreateTempSubdirectory();
        try
        {
            var content = new GameContent(CreateMinimalGameRoot(temp.FullName), [Path.Combine(RepoRoot, "packs", "lighting")]);
            ModManager.TrustAllPlugins(content, temp.FullName);
            using var host = new ClientPluginHost(content, temp.FullName);
            var targets = new Dictionary<string, PluginTextureHandle>(StringComparer.Ordinal);
            var ids = new RefInt();
            var live = new PluginLotRenderState(
                House: 5, SceneRevision: 1, CameraOrientation: 0, ViewLevel: 1, RoofsVisible: false,
                LotWidth: 64, LotHeight: 64, ViewportOrigin: Vector2.Zero, ViewportScale: 2f,
                CanvasSize: new(2560, 1916), LotHeightFrame: new(0, 0, 8, 4), IndoorBaseAltitude: 0,
                WorldShadowViewport: new(0, 0, 1, 1), Speed: 0, DeltaSeconds: 0, DebugViewMode: 0,
                ShadowsEnabled: true, SunDirectionOverride: null, TimeOverrideSeconds: 0, Lights: []);
            var grid = live with { HasBuildOverlay = true, CanCacheBuildLighting = true, HostRenderSignature = 1 };
            var preview = grid with { CanCacheBuildLighting = false };

            RecordingPluginRenderContext Render(PluginLotRenderState view)
            {
                var context = new RecordingPluginRenderContext(PluginRenderStage.Lighting, view, targets, ids);
                host.RenderStage(context.Stage, _ => context);
                Assert.Empty(context.Copies);
                Assert.True(context.AppliedSunMap.Width > 1);
                return context;
            }

            PluginTextureHandle Draw(PluginLotRenderState view, bool cached = false)
            {
                var context = Render(view);
                if (cached)
                    Assert.EndsWith("/ambientApply.frag", Assert.Single(context.Passes).Shader);
                else
                    foreach (string shader in new[] { "sunShadow.frag", "objectAoFilter.frag", "ambient.frag", "ambientBlur.frag" })
                        Assert.Empty(Assert.Single(context.PassScissors, p => p.Shader.EndsWith(shader, StringComparison.Ordinal)).Scissors);
                return context.AppliedSunMap;
            }

            void CheckPlacement(PluginLotRenderState view, params int[] centers)
            {
                var context = Render(view);
                Assert.DoesNotContain(context.Passes, p => p.Shader.EndsWith("/sunShadow.frag", StringComparison.Ordinal));
                Assert.DoesNotContain(context.Passes, p => p.Shader.EndsWith("/objectAoDepth.frag", StringComparison.Ordinal));
                foreach (string shader in new[] { "objectAoFilter.frag", "ambient.frag", "ambientBlur.frag" })
                {
                    var pass = Assert.Single(context.PassScissors, p => p.Shader.EndsWith(shader, StringComparison.Ordinal));
                    Assert.True(pass.LoadTarget);
                    int cell = shader == "ambientBlur.frag" ? 1 : 4;
                    if (shader == "objectAoFilter.frag")
                        Assert.Equal(centers.Length, pass.Scissors.Length);
                    else
                        Assert.InRange(pass.Scissors.Length, 1, centers.Length + 1);
                    foreach (int x in centers)
                        Assert.Contains(pass.Scissors, r => r.X * cell <= (x - 20) * 2 && (r.X + r.Width) * cell >= (x + 20) * 2
                            && r.Y * cell <= 280 * 2 && (r.Y + r.Height) * cell >= 320 * 2 && r.Width * cell < 2560);
                }
                for (int i = 0; ; i++)
                {
                    var follow = Render(view);
                    if (!follow.Passes.Any(p => p.Shader.EndsWith("/ambient.frag", StringComparison.Ordinal)))
                        break;
                    Assert.DoesNotContain(follow.Passes, p => p.Shader.EndsWith("/objectAoFilter.frag", StringComparison.Ordinal));
                    Assert.InRange(i, 0, 5);
                }
            }

            Draw(live);
            var sun = Draw(grid);
            Assert.Equal(sun, Draw(grid, cached: true));
            var left = preview with { PlacementOverlay = new PluginPlacementOverlay(1, new(180, 280, 220, 320)) };
            var right = preview with { PlacementOverlay = new PluginPlacementOverlay(2, new(980, 280, 1020, 320)) };
            CheckPlacement(left, 200);
            Assert.Equal(sun, Draw(left, cached: true));
            CheckPlacement(right, 200, 1000);
            CheckPlacement(right with { PlacementOverlay = new PluginPlacementOverlay(3, new(980, 280, 1020, 320)) }, 1000);
            CheckPlacement(grid, 1000);
            Draw(grid, cached: true);
            targets.Remove(Assert.Single(targets, t => t.Value == sun).Key);
            Assert.NotEqual(sun, Draw(grid));
            Draw(preview);
            Draw(preview);
            Draw(grid);
            Draw(grid, cached: true);
            Draw(grid with { HostRenderSignature = 2 });
            Draw(grid);
            Draw(grid with { ViewportOrigin = new(8, 4) });
            Draw(grid);
            Draw(grid with { SceneRevision = 2 });
            Draw(grid with { SceneRevision = 2, AnimationSequence = 1 });
            var fire = grid with { Lights = [new PluginPointLight(10, 10, 0, -1)] };
            Draw(fire);
            Draw(fire);
            var zoom = grid with { IsZoomInterpolating = true };
            Draw(zoom);
            Draw(zoom);
            Draw(grid);
            Draw(live);
            Draw(live, cached: true);
        }
        finally
        {
            temp.Delete(recursive: true);
        }
    }

    [Fact]
    public void VehicleLightsFollowCameraBrakesAndSeasonalTwilight()
    {
        var temp = Directory.CreateTempSubdirectory();
        try
        {
            var content = new GameContent(CreateMinimalGameRoot(temp.FullName), [Path.Combine(RepoRoot, "packs", "lighting")]);
            ModManager.TrustAllPlugins(content, temp.FullName);
            using var host = new ClientPluginHost(content, temp.FullName);
            var ids = new RefInt();
            var targets = new Dictionary<string, PluginTextureHandle>();
            var taxi = new PluginVehiclePose(0x7A9022BE, 10, 10, 0, 1, PluginVehicleMotion.Stopped, 0);
            var scene = new PluginLotRenderState(
                House: 5, SceneRevision: 1, CameraOrientation: 0, ViewLevel: 1, RoofsVisible: false,
                LotWidth: 64, LotHeight: 64, ViewportOrigin: new(500, 60), ViewportScale: 1f,
                CanvasSize: new(1280, 900), LotHeightFrame: new(0, 0, 8, 4), IndoorBaseAltitude: 0,
                WorldShadowViewport: new(0, 0, 1, 1), Speed: 0, DeltaSeconds: 0, DebugViewMode: 0,
                ShadowsEnabled: true, SunDirectionOverride: null, TimeOverrideSeconds: 0, Lights: [])
                { Vehicles = [taxi], SceneColorSignature = 42 };

            Vector4[][] Draw(PluginLotRenderState view, int minutes, bool cycle = true)
            {
                var lighting = JsonSerializer.SerializeToUtf8Bytes(new { enabled = true, cycle, minutes });
                host.ApplyServerStates(JsonSerializer.SerializeToElement(new
                {
                    states = new[] { new { packId = "local.lighting", data = Convert.ToBase64String(lighting) } },
                    blackboard = new Dictionary<string, float> { ["sky.sunrise"] = 7, ["sky.sunset"] = 17 }
                }));
                var context = new RecordingPluginRenderContext(PluginRenderStage.Lighting, view, targets, ids);
                host.RenderStage(context.Stage, _ => context);
                var lights = context.Passes.Where(p => p.Shader.EndsWith("/vehicleLights.frag", StringComparison.Ordinal))
                    .Select(p => p.Uniforms).ToArray();
                Assert.Equal(lights.Length, context.Passes.Count(p => p.Shader.EndsWith("/vehicleGround.frag", StringComparison.Ordinal)));
                Assert.True(context.TryGetSharedTexture("lighting.resolved", out var resolved));
                if (lights.Length > 0)
                {
                    var spriteRects = Assert.Single(context.DepthSpriteColorScissors);
                    if (view.Vehicles.Count == 1)
                    {
                        var pass = Assert.Single(context.PassScissors, p => p.Shader.EndsWith("/vehicleLights.frag", StringComparison.Ordinal));
                        Assert.Equal(pass.Scissors, spriteRects);
                    }
                    else
                        Assert.Empty(spriteRects);
                    Assert.Equal(targets["vehicleLighting"], resolved);
                    Assert.Single(context.TextureCopies, copy => copy.Destination == resolved);
                }
                else if (targets.TryGetValue("vehicleLighting", out var previous))
                    Assert.NotEqual(previous, resolved);
                return lights;
            }

            Assert.Empty(Draw(scene, 720));
            Assert.Empty(Draw(scene, 0, cycle: false));
            Assert.InRange(Assert.Single(Draw(scene, 17 * 60))[3].Z, 0.1f, 0.99f);
            Assert.InRange(Assert.Single(Draw(scene, 7 * 60))[3].Z, 0.1f, 0.99f);
            var headings = new[] { -Vector2.UnitY, Vector2.UnitX, Vector2.UnitY, -Vector2.UnitX };
            for (int facing = 0; facing < 4; facing++)
            {
                var vehicle = taxi with { Facing = facing, Motion = PluginVehicleMotion.Arriving, Brake = 1 };
                var pass = Assert.Single(Draw(scene with { Vehicles = [vehicle] }, 0));
                Assert.Equal(new Vector4(headings[facing], 1, facing is 1 or 2 ? 1 : -2), pass[3]);
            }
            var moving = taxi with { X = 10.5f, Motion = PluginVehicleMotion.Departing };
            var pair = Draw(scene with { Vehicles = [taxi, moving] }, 0);
            Assert.Equal(2, pair.Length);
            Assert.Equal(0.5f, pair[1][2].X - pair[0][2].X);
            Assert.Equal(16f, pair[1][4].X - pair[0][4].X);
            var queue = Draw(scene with { Vehicles = [taxi, taxi with { X = 17, Y = 10.5f }] }, 0);
            Assert.Equal(1f, queue[0][5].W);
            Assert.InRange(queue[0][7].X, 5f, 5.1f);
            Assert.InRange(queue[0][8].X, 1.9f, 2.1f);
            Assert.Equal(0.5f, queue[0][8].Y);
            Assert.Equal(queue[1][7].Y, queue[0][8].Z);
            Assert.Equal(7f, queue[1][8].X);
            Assert.Equal(0f, Assert.Single(Draw(scene with { ShadowsEnabled = false }, 0))[5].W);
            Assert.Empty(Draw(scene with { Vehicles = [] }, 0));
            Assert.Empty(Draw(scene with { Vehicles = [taxi with { Guid = 0 }] }, 0));
            Assert.Empty(Draw(scene with { ViewportOrigin = new(-2000, -2000) }, 0));
        }
        finally
        {
            temp.Delete(recursive: true);
        }
    }

    [Fact]
    public void PausedLightingRestoresOnlyExactCompositesAndCopiesBothMovingFootprints()
    {
        var temp = Directory.CreateTempSubdirectory();
        try
        {
            var content = new GameContent(CreateMinimalGameRoot(temp.FullName), [Path.Combine(RepoRoot, "packs", "lighting")]);
            ModManager.TrustAllPlugins(content, temp.FullName);
            using var host = new ClientPluginHost(content, temp.FullName);
            var targets = new Dictionary<string, PluginTextureHandle>(StringComparer.Ordinal);
            var ids = new RefInt();
            var scene = new PluginLotRenderState(
                House: 5, SceneRevision: 1, CameraOrientation: 0, ViewLevel: 1, RoofsVisible: false,
                LotWidth: 64, LotHeight: 64, ViewportOrigin: Vector2.Zero, ViewportScale: 2f,
                CanvasSize: new(2560, 1916), LotHeightFrame: new(0, 0, 8, 4), IndoorBaseAltitude: 0,
                WorldShadowViewport: new(0, 0, 1, 1), Speed: 0, DeltaSeconds: 0, DebugViewMode: 0,
                ShadowsEnabled: true, SunDirectionOverride: null, TimeOverrideSeconds: 0, Lights: [])
            {
                SceneColorSignature = 42,
                HasBuildOverlay = true,
                PlacementOverlay = new PluginPlacementOverlay(1, new(180, 280, 220, 320))
            };

            void Draw(PluginLotRenderState view, bool restore = false, bool partial = false)
            {
                var context = new RecordingPluginRenderContext(PluginRenderStage.Lighting, view, targets, ids);
                host.RenderStage(context.Stage, _ => context);
                var copy = Assert.Single(context.TextureCopies);
                if (restore)
                {
                    Assert.Empty(context.Passes);
                    Assert.Equal(targets["sceneColorCopy"], copy.Source);
                }
                else
                {
                    Assert.EndsWith("/ambientApply.frag", context.Passes.Last().Shader);
                    Assert.Equal(targets["sceneColorCopy"], copy.Destination);
                }
                if (partial)
                {
                    Assert.Equal(2, copy.Regions.Length);
                    foreach (int x in new[] { 400, 2000 })
                        Assert.Contains(copy.Regions, r => r.X <= x - 40 && r.X + r.Width >= x + 40
                            && r.Y <= 560 && r.Y + r.Height >= 640 && r.Width < 200 && r.Height < 200);
                }
                else
                    Assert.Empty(copy.Regions);
            }

            Draw(scene);
            Draw(scene);
            Draw(scene, restore: true);
            Draw(scene, restore: true);
            var moved = scene with { PlacementOverlay = new PluginPlacementOverlay(2, new(980, 280, 1020, 320)) };
            Draw(moved);
            Draw(scene, partial: true);
            Draw(moved, partial: true);
            for (int i = 0; i < 6; i++)
            {
                var follow = new RecordingPluginRenderContext(PluginRenderStage.Lighting, moved, targets, ids);
                host.RenderStage(follow.Stage, _ => follow);
            }
            Draw(moved, restore: true);
            targets.Remove("sceneColorCopy");
            Draw(moved);
            Draw(moved);
            Draw(moved, restore: true);
            Draw(moved with { SceneColorSignature = 43 });
            Draw(moved with { TimeOverrideSeconds = 1, SceneColorSignature = 43 });
            Draw(moved with { SceneColorSignature = null });
            Draw(moved with { SceneColorSignature = null });
            var live = scene with { HasBuildOverlay = false, PlacementOverlay = null, HostRenderSignature = 2 };
            Draw(live);
            Draw(live);
            Draw(live, restore: true);
            for (int i = 0; i < 3; i++)
                Draw(live with { Speed = 1, DeltaSeconds = 1.0 / 60 });
        }
        finally
        {
            temp.Delete(recursive: true);
        }
    }

    [Theory]
    [InlineData(-12, 0)]
    [InlineData(12, 0)]
    [InlineData(0, 12)]
    [InlineData(1, 0)]
    [InlineData(12, 12)]
    public void PanningPastManyMovingSimsRelightsEachOfThem(int panX, int panY)
    {
        var temp = Directory.CreateTempSubdirectory();
        try
        {
            var content = new GameContent(CreateMinimalGameRoot(temp.FullName), [Path.Combine(RepoRoot, "packs", "lighting")]);
            ModManager.TrustAllPlugins(content, temp.FullName);
            using var host = new ClientPluginHost(content, temp.FullName);
            var lighting = JsonSerializer.SerializeToUtf8Bytes(new { enabled = true, shadows = true, ao = true, cycle = true });
            host.ApplyServerStates(JsonSerializer.SerializeToElement(new
            {
                states = new[] { new { packId = "local.lighting", data = Convert.ToBase64String(lighting) } }
            }));
            var ids = new RefInt();
            var targets = new Dictionary<string, PluginTextureHandle>(StringComparer.Ordinal);
            var scene = new PluginLotRenderState(
                House: 5, SceneRevision: 1, CameraOrientation: 0, ViewLevel: 1, RoofsVisible: false,
                LotWidth: 64, LotHeight: 64, ViewportOrigin: Vector2.Zero, ViewportScale: 2f,
                CanvasSize: new(2560, 1916), LotHeightFrame: new(0, 0, 8, 4), IndoorBaseAltitude: 0,
                WorldShadowViewport: new(0, 0, 1, 1), Speed: 1, DeltaSeconds: 0, DebugViewMode: 0,
                ShadowsEnabled: true, SunDirectionOverride: null, TimeOverrideSeconds: 0,
                Lights: [.. Enumerable.Range(0, 6).Select(i => new PluginPointLight(400 + 20 * i, 400, 0, 1))]);
            Vector4[] sims = [.. Enumerable.Range(0, 8).Select(i => new Vector4(150 + 280 * (i % 4), 250 + 400 * (i / 4), 180 + 280 * (i % 4), 310 + 400 * (i / 4)))];

            RecordingPluginRenderContext Draw(PluginLotRenderState view)
            {
                var context = new RecordingPluginRenderContext(PluginRenderStage.Lighting, view, targets, ids);
                host.RenderStage(PluginRenderStage.Lighting, _ => context);
                return context;
            }

            Draw(scene);
            var panned = Draw(scene with
            {
                ViewportOrigin = new(panX, panY),
                AnimationSequence = 1,
                PreviousAnimationSequence = 0,
                AnimationDirtySceneBoxes = sims,
            });

            Assert.Contains(panned.Passes, p => p.Shader.EndsWith("ambientApply.frag", StringComparison.Ordinal));
            var lamps = Assert.Single(panned.PassScissors, p => p.Shader.EndsWith("lampStatic.frag", StringComparison.Ordinal)).Scissors;
            Assert.InRange(lamps.Length, 1, 8);
            Assert.All(sims, sim =>
            {
                var at = (new Vector2(sim.X + sim.Z, sim.Y + sim.W) + new Vector2(panX, panY)) / 4f;
                Assert.Contains(lamps, r => at.X >= r.X && at.X < r.X + r.Width && at.Y >= r.Y && at.Y < r.Y + r.Height);
            });
        }
        finally
        {
            temp.Delete(recursive: true);
        }
    }

    [Fact]
    public void LampShadowsFollowVisibleSourcesAndStaticGeometryAcrossAnimation()
    {
        var temp = Directory.CreateTempSubdirectory();
        try
        {
            var content = new GameContent(CreateMinimalGameRoot(temp.FullName), [Path.Combine(RepoRoot, "packs", "lighting")]);
            ModManager.TrustAllPlugins(content, temp.FullName);
            using var host = new ClientPluginHost(content, temp.FullName);
            var targets = new Dictionary<string, PluginTextureHandle>(StringComparer.Ordinal);
            var ids = new RefInt();
            var lights = Enumerable.Range(0, 64).Select(i =>
                new PluginPointLight(50 + i % 8 * 80, 50 + i / 8 * 35, 4, i < 10 ? -1 : 1)).ToArray();
            var scene = new PluginLotRenderState(
                House: 5, SceneRevision: 1, CameraOrientation: 0, ViewLevel: 1, RoofsVisible: false,
                LotWidth: 64, LotHeight: 64, ViewportOrigin: Vector2.Zero, ViewportScale: 2f,
                CanvasSize: new(1280, 640), LotHeightFrame: new(0, 0, 8, 4), IndoorBaseAltitude: 0,
                WorldShadowViewport: new(0, 0, 1, 1), Speed: 1, DeltaSeconds: 0, DebugViewMode: 0,
                ShadowsEnabled: true, SunDirectionOverride: null, TimeOverrideSeconds: 0, Lights: lights);

            RecordingPluginRenderContext Draw(int tiles)
            {
                var ctx = new RecordingPluginRenderContext(PluginRenderStage.Lighting, scene, targets, ids);
                host.RenderStage(ctx.Stage, _ => ctx);
                Assert.Single(ctx.Passes, p => p.Shader.EndsWith("/ambient.frag"));
                Assert.Equal(targets["lampDepth0"], ctx.LampInput);
                var draws = ctx.PassScissors.Where(p => p.Shader.EndsWith("/lampDepth.frag")).ToArray();
                if (tiles == 0) Assert.Empty(draws);
                else
                {
                    var pass = Assert.Single(draws);
                    int size = (int)Assert.Single(ctx.Passes, p => p.Shader.EndsWith("/lampDepth.frag")).Uniforms[^1].X;
                    Assert.True(size > 0);
                    Assert.Equal(tiles * size * size, pass.Scissors.Sum(r => r.Width * r.Height));
                    Assert.Equal(tiles == 1, pass.LoadTarget);
                }
                return ctx;
            }

            var first = Draw(64);
            var direct = first.Passes.Single(p => p.Shader.EndsWith("/lampAtlas.frag")).Uniforms;
            var flicker = MemoryMarshal.Cast<Vector4, float>(direct.AsSpan()[^16..]);
            Assert.InRange(flicker[0], 0.01f, 0.99f);
            Assert.NotEqual(flicker[0], flicker[1]);
            Assert.Equal(0f, flicker[10]);
            scene = scene with { ViewportOrigin = new(-5, 5), AnimationSequence = 1,
                AnimationDirtySceneBoxes = [new(60, 35, 100, 105)] };
            Draw(0);
            Array.Reverse(lights);
            lights[0] = lights[0] with { SignedIntensity = 0.6f };
            var reordered = Draw(0);
            var data = reordered.Passes.Single(p => p.Shader.EndsWith("/lampAtlas.frag")).Uniforms;
            var slots = MemoryMarshal.Cast<Vector4, int>(data.AsSpan()[^32..^16]);
            for (int i = 0; i < 10; i++) Assert.Equal(9 - i, slots[i]);
            for (int i = 10; i < 64; i++) Assert.Equal(73 - i, slots[i]);
            lights[0] = lights[0] with { X = 320 };
            Draw(1);
            lights[0] = lights[0] with { SignedIntensity = -1 };
            Draw(1);
            lights[0] = lights[0] with { X = -1000 };
            Draw(0);
            lights[0] = lights[0] with { X = 200 };
            Draw(1);
            scene = scene with { SceneRevision = 2 };
            Draw(64);
            scene = scene with { CameraOrientation = 1 };
            Draw(64);
        }
        finally
        {
            temp.Delete(true);
        }
    }

    [Fact]
    public void InsetViewKeepsMainViewLightingCached()
    {
        var temp = Directory.CreateTempSubdirectory();
        try
        {
            var content = new GameContent(CreateMinimalGameRoot(temp.FullName), [Path.Combine(RepoRoot, "packs", "lighting")]);
            ModManager.TrustAllPlugins(content, temp.FullName);
            using var host = new ClientPluginHost(content, temp.FullName);
            var lighting = JsonSerializer.SerializeToUtf8Bytes(new { enabled = true, shadows = true, ao = true, cycle = true });
            host.ApplyServerStates(JsonSerializer.SerializeToElement(new
            {
                states = new[] { new { packId = "local.lighting", data = Convert.ToBase64String(lighting) } }
            }));
            var ids = new RefInt();
            var mainTargets = new Dictionary<string, PluginTextureHandle>(StringComparer.Ordinal);
            var insetTargets = new Dictionary<string, PluginTextureHandle>(StringComparer.Ordinal);
            var main = new PluginLotRenderState(
                House: 5, SceneRevision: 1, CameraOrientation: 0, ViewLevel: 1, RoofsVisible: false,
                LotWidth: 64, LotHeight: 64, ViewportOrigin: Vector2.Zero, ViewportScale: 2f,
                CanvasSize: new(2560, 1916), LotHeightFrame: new(0, 0, 8, 4), IndoorBaseAltitude: 0,
                WorldShadowViewport: new(0, 0, 1, 1), Speed: 1, DeltaSeconds: 0, DebugViewMode: 0,
                ShadowsEnabled: true, SunDirectionOverride: null, TimeOverrideSeconds: 0, Lights: [.. Enumerable.Range(0, 6).Select(i => new PluginPointLight(400 + 20 * i, 400, 0, 1))]);
            var inset = main with { CanvasSize = new(560, 420), ViewportOrigin = new(-300, -200) };

            RecordingPluginRenderContext Draw(PluginLotRenderState view, Dictionary<string, PluginTextureHandle> targets)
            {
                var context = new RecordingPluginRenderContext(PluginRenderStage.Lighting, view, targets, ids);
                host.RenderStage(PluginRenderStage.Lighting, _ => context);
                return context;
            }

            Draw(main, mainTargets);
            Draw(inset, insetTargets);
            Assert.DoesNotContain(Draw(main, mainTargets).Passes, p => !p.Shader.EndsWith("ambientApply.frag", StringComparison.Ordinal));

            for (int sequence = 1; sequence < 6; sequence++)
            {
                PluginLotRenderState Animated(PluginLotRenderState view, long previous) => view with
                {
                    AnimationSequence = sequence,
                    PreviousAnimationSequence = previous,
                    AnimationDirtySceneBoxes = previous == sequence ? null : [new Vector4(400, 400, 440, 480)],
                };
                Draw(Animated(inset, sequence - 1), insetTargets);
                var passes = Draw(Animated(main, sequence), mainTargets).PassScissors;
                foreach (string shader in new[] { "objectAoFilter.frag", "sunFilter.frag", "ambient.frag", "ambientBlur.frag" })
                    Assert.NotEmpty(Assert.Single(passes, p => p.Shader.EndsWith(shader, StringComparison.Ordinal)).Scissors);
                int Area(string shader) => Assert.Single(passes, p => p.Shader.EndsWith(shader, StringComparison.Ordinal)).Scissors.Sum(r => r.Width * r.Height);
                Assert.InRange(Area("sunShadow.frag"), 1, Area("sunSims.frag") / 2);
                Assert.InRange(Area("lampStatic.frag"), 1, Area("lampLight.frag") / 2);
                Assert.Equal(Area("lampStatic.frag"), Area("lampRest.frag"));
            }
        }
        finally
        {
            temp.Delete(recursive: true);
        }
    }

    [Fact]
    public void ZoomingRelightsEveryFrameAndSwitchedLampsSpreadTheirRedraws()
    {
        var temp = Directory.CreateTempSubdirectory();
        try
        {
            var content = new GameContent(CreateMinimalGameRoot(temp.FullName), [Path.Combine(RepoRoot, "packs", "lighting")]);
            ModManager.TrustAllPlugins(content, temp.FullName);
            using var host = new ClientPluginHost(content, temp.FullName);
            var lighting = JsonSerializer.SerializeToUtf8Bytes(new { enabled = true, shadows = true, ao = true, cycle = true });
            host.ApplyServerStates(JsonSerializer.SerializeToElement(new
            {
                states = new[] { new { packId = "local.lighting", data = Convert.ToBase64String(lighting) } }
            }));
            var ids = new RefInt();
            var targets = new Dictionary<string, PluginTextureHandle>(StringComparer.Ordinal);
            var scene = new PluginLotRenderState(
                House: 5, SceneRevision: 1, CameraOrientation: 0, ViewLevel: 1, RoofsVisible: false,
                LotWidth: 64, LotHeight: 64, ViewportOrigin: Vector2.Zero, ViewportScale: 2.5f,
                CanvasSize: new(2560, 1916), LotHeightFrame: new(0, 0, 8, 4), IndoorBaseAltitude: 0,
                WorldShadowViewport: new(0, 0, 1, 1), Speed: 1, DeltaSeconds: 0, DebugViewMode: 0,
                ShadowsEnabled: true, SunDirectionOverride: null, TimeOverrideSeconds: 0, Lights: [.. Enumerable.Range(0, 6).Select(i => new PluginPointLight(400 + 20 * i, 400, 0, 1))]);
            const int full = 640 * 479;

            Dictionary<string, int> Draw(PluginLotRenderState view)
            {
                var context = new RecordingPluginRenderContext(PluginRenderStage.Lighting, view, targets, ids);
                host.RenderStage(PluginRenderStage.Lighting, _ => context);
                return context.PassScissors
                    .GroupBy(p => Path.GetFileName(p.Shader))
                    .ToDictionary(g => g.Key, g => g.Sum(p => p.Scissors.Length == 0 ? full : p.Scissors.Sum(r => r.Width * r.Height)));
            }

            void ExpectBandsThenLight(PluginLotRenderState view)
            {
                int built = 0;
                for (int i = 0; i < 4; i++)
                {
                    var areas = Draw(view);
                    Assert.DoesNotContain("ambient.frag", areas.Keys);
                    Assert.InRange(areas["lampStatic.frag"], 1, full / 3);
                    Assert.Equal(areas["lampStatic.frag"], areas["lampRest.frag"]);
                    built += areas["lampStatic.frag"];
                }
                Assert.Equal(full, built);
                var last = Draw(view);
                Assert.Equal(full, last["ambient.frag"]);
                Assert.DoesNotContain("lampStatic.frag", last.Keys);
                Assert.DoesNotContain("ambient.frag", Draw(view).Keys);
            }

            Assert.Equal(full, Draw(scene)["lampStatic.frag"]);
            foreach (float scale in new[] { 2.5f, 2.6f, 2.7f, 2.8f })
            {
                var areas = Draw(scene with { ViewportScale = scale, IsZoomInterpolating = true, HostRenderSignature = 1 });
                Assert.All(["ambient.frag", "lampLightLive.frag", "objectAoFilter.frag"], pass => Assert.Equal(full, areas[pass]));
                Assert.DoesNotContain("zoomLight.frag", areas.Keys);
            }

            var landed = scene with { ViewportScale = 2.9f };
            ExpectBandsThenLight(landed);
            ExpectBandsThenLight(landed with { Lights = [.. scene.Lights.Skip(1)] });
        }
        finally
        {
            temp.Delete(recursive: true);
        }
    }

    [Fact]
    public void PlacingFurnitureRelightsAroundItAndLeavesTheRestAlone()
    {
        var temp = Directory.CreateTempSubdirectory();
        try
        {
            var content = new GameContent(CreateMinimalGameRoot(temp.FullName), [Path.Combine(RepoRoot, "packs", "lighting")]);
            ModManager.TrustAllPlugins(content, temp.FullName);
            using var host = new ClientPluginHost(content, temp.FullName);
            var lighting = JsonSerializer.SerializeToUtf8Bytes(new { enabled = true, shadows = true, ao = true, cycle = true });
            host.ApplyServerStates(JsonSerializer.SerializeToElement(new
            {
                states = new[] { new { packId = "local.lighting", data = Convert.ToBase64String(lighting) } }
            }));
            var ids = new RefInt();
            var targets = new Dictionary<string, PluginTextureHandle>(StringComparer.Ordinal);
            var before = new PluginLotRenderState(
                House: 5, SceneRevision: 1, CameraOrientation: 0, ViewLevel: 1, RoofsVisible: false,
                LotWidth: 64, LotHeight: 64, ViewportOrigin: Vector2.Zero, ViewportScale: 1f,
                CanvasSize: new(2560, 1916), LotHeightFrame: new(1280, 0, 8, 4), IndoorBaseAltitude: 0,
                WorldShadowViewport: new(0, 0, 1, 1), Speed: 0, DeltaSeconds: 0, DebugViewMode: 0,
                ShadowsEnabled: true, SunDirectionOverride: null, TimeOverrideSeconds: 0,
                Lights: [new PluginPointLight(1300, 900, 0, 1), new PluginPointLight(100, 1800, 0, 1)])
            {
                HasBuildOverlay = true,
                CanCacheBuildLighting = true,
                HostRenderSignature = 1,
                PlacementOverlay = new PluginPlacementOverlay(1, new(1240, 900, 1320, 990)),
            };
            const int full = 1280 * 958;

            Dictionary<string, int> Draw(PluginLotRenderState view)
            {
                var context = new RecordingPluginRenderContext(PluginRenderStage.Lighting, view, targets, ids);
                host.RenderStage(PluginRenderStage.Lighting, _ => context);
                return context.PassScissors
                    .GroupBy(p => Path.GetFileName(p.Shader))
                    .ToDictionary(g => g.Key, g => g.Sum(p => p.Scissors.Length == 0 ? full : p.Scissors.Sum(r => r.Width * r.Height)));
            }

            Draw(before);
            Assert.DoesNotContain("ambient.frag", Draw(before).Keys);

            var placed = before with
            {
                SceneRevision = 2,
                FurnitureChange = new PluginFurnitureChange(
                    1,
                    [new Vector4(1250, 900, 1310, 980)],
                    [new PluginCasterChange(new(29, 29, 0), new(30, 30, 1), new(28, 28, 31, 31))],
                    0f),
            };
            var first = Draw(placed);
            foreach (string pass in new[] { "lampStatic.frag", "ambient.frag", "objectAoFilter.frag" })
                Assert.InRange(first[pass], 1, full / 2);

            var settled = placed with { FurnitureChange = null };
            int late = 0;
            while (Draw(settled) is var areas && areas.TryGetValue("ambient.frag", out int area))
            {
                Assert.InRange(area, 1, full * 3 / 10);
                Assert.DoesNotContain("objectAoFilter.frag", areas.Keys);
                Assert.InRange(++late, 1, 6);
            }
            Assert.NotEqual(0, late);

            Assert.Equal(full, Draw(settled with { SceneRevision = 3 })["ambient.frag"]);
        }
        finally
        {
            temp.Delete(recursive: true);
        }
    }

    [Fact]
    public void FurnitureChangesFindOnlyTheColumnsThatChanged()
    {
        const int width = 256;
        const int size = width / 4;
        const int planStart = width + 256 + 512;
        LotScene.OverheadMapData Map(bool item, bool distance)
        {
            var pixels = new byte[width * (planStart + size) * 4];
            void Alpha(int slice, int x, int y, byte value) =>
                pixels[((planStart + y) * width + slice * size + x) * 4 + 3] = value;
            if (distance)
                Alpha(1, 60, 60, 9);
            for (int y = 16; item && y < 24; y++)
            {
                for (int x = 32; x < 40; x++)
                {
                    Alpha(0, x, y, 41);
                    Alpha(1, x, y, 33);
                }
            }
            return new LotScene.OverheadMapData(width, planStart + size, 8, pixels);
        }

        Assert.Empty(FurnitureChanges.Casters(Map(true, false), Map(true, false))!);
        var change = Assert.Single(FurnitureChanges.Casters(Map(false, false), Map(true, true))!);
        Assert.Equal(new Vector3(4, 2, 0), change.Min);
        Assert.Equal(new Vector3(5, 3, 1), change.Max);
        Assert.Null(FurnitureChanges.Casters(Map(false, false), null));
    }

    [Fact]
    public void WinterNearZoomScissoredUpdatesScissorSpriteLayerAndTightenAoAndSunRegions()
    {
        string temp = Path.Combine(Path.GetTempPath(), "plumbob-winter-near-scissors-" + Guid.NewGuid().ToString("N"));
        try
        {
            string gameRoot = CreateMinimalGameRoot(temp);
            string dataRoot = Path.Combine(temp, "data");
            Directory.CreateDirectory(dataRoot);

            string lightingPack = Path.Combine(RepoRoot, "packs", "lighting");
            string seasonsPack = Path.Combine(RepoRoot, "packs", "seasons");
            var content = new GameContent(gameRoot, [lightingPack, seasonsPack]);
            ModManager.TrustAllPlugins(content, dataRoot);

            using var host = new ClientPluginHost(content, dataRoot);
            byte[] enabledLighting = JsonSerializer.SerializeToUtf8Bytes(new
            {
                enabled = true,
                shadows = true,
                ao = true,
                cycle = true,
                minutes = 720,
            });
            byte[] winterDay = JsonSerializer.SerializeToUtf8Bytes(new
            {
                active = true,
                house = 5,
                season = 3,
                surfaceMode = 2,
                surfaceAmount = 1.15f,
                precipitation = 0.35f,
                cloudCover = 0.45f,
                snowfall = 1f,
                atmosphere = true,
                displacedSurface = true,
                seasonalTerrain = true,
                nightGlow = 0f,
                sunUp = 0.32f,
                sunToward = 0.68f,
                sunRight = 0.66f,
            });
            using (var doc = JsonDocument.Parse(JsonSerializer.SerializeToUtf8Bytes(new
            {
                states = new[]
                {
                    new { packId = "local.lighting", data = Convert.ToBase64String(enabledLighting) },
                    new { packId = "local.seasons", data = Convert.ToBase64String(winterDay) },
                },
                blackboard = new Dictionary<string, float>
                {
                    ["sky.sunrise"] = 7f,
                    ["sky.sunset"] = 17f,
                    ["sky.cloudCover"] = 0.45f,
                    ["sky.precipitation"] = 0.35f,
                    ["sky.snowPack"] = 1f,
                    ["sky.snowfall"] = 1f,
                    ["sky.elevationScale"] = 0.55f,
                },
            })))
            {
                host.ApplyServerStates(doc.RootElement);
            }

            const int w = 3456;
            const int h = 2160;
            const float scale = 4.64f;
            var origin = new Vector2(1200f, 800f);
            PluginLotRenderState MakeScene(long animSeq, long prevAnimSeq, IReadOnlyList<Vector4>? dirtyBoxes) =>
                new(
                    House: 5,
                    SceneRevision: 1,
                    CameraOrientation: 0,
                    ViewLevel: 1,
                    RoofsVisible: false,
                    LotWidth: 64,
                    LotHeight: 64,
                    ViewportOrigin: origin,
                    ViewportScale: scale,
                    CanvasSize: new Vector2(w, h),
                    LotHeightFrame: new Vector4(0f, 0f, 8f, 4f),
                    IndoorBaseAltitude: 0f,
                    WorldShadowViewport: new Vector4(0f, 0f, 1f, 1f),
                    Speed: 2,
                    DeltaSeconds: 1.0 / 60.0,
                    DebugViewMode: 0,
                    ShadowsEnabled: true,
                    SunDirectionOverride: null,
                    TimeOverrideSeconds: null,
                    Lights: [])
                {
                    HostRenderSignature = 77UL,
                    VanillaLightingSuppressed = true,
                    OutdoorLightTint = Vector3.One,
                    AnimationSequence = animSeq,
                    PreviousAnimationSequence = prevAnimSeq,
                    DynamicSpriteSequence = animSeq,
                    PreviousDynamicSpriteSequence = prevAnimSeq,
                    AnimationDirtySceneBoxes = dirtyBoxes,
                };

            var targets = new Dictionary<string, PluginTextureHandle>(StringComparer.Ordinal);
            var ids = new RefInt();

            void RenderBothStages(PluginLotRenderState s, out RecordingPluginRenderContext preCtx, out RecordingPluginRenderContext litCtx)
            {
                RecordingPluginRenderContext? capturedPre = null;
                RecordingPluginRenderContext? capturedLit = null;
                var shared = new Dictionary<string, PluginTextureHandle>(StringComparer.Ordinal);
                host.RenderStage(PluginRenderStage.PreLighting, _ =>
                {
                    capturedPre = new RecordingPluginRenderContext(PluginRenderStage.PreLighting, s, targets, ids);
                    return capturedPre;
                });
                if (capturedPre is not null && capturedPre.TryGetSharedTexture("surface.lift", out var lift))
                {
                    host.RenderStage(PluginRenderStage.Lighting, _ =>
                    {
                        capturedLit = new RecordingPluginRenderContext(PluginRenderStage.Lighting, s, targets, ids);
                        capturedLit.ShareTexture("surface.lift", lift);
                        return capturedLit;
                    });
                }
                else
                {
                    host.RenderStage(PluginRenderStage.Lighting, _ =>
                    {
                        capturedLit = new RecordingPluginRenderContext(PluginRenderStage.Lighting, s, targets, ids);
                        return capturedLit;
                    });
                }
                preCtx = capturedPre!;
                litCtx = capturedLit!;
            }

            RenderBothStages(MakeScene(1, 1, null), out _, out _);
            RenderBothStages(MakeScene(1, 1, null), out _, out _);

            Vector4[] threeSims =
            [
                new(-140f, -80f, -72f, 48f),
                new(20f, -40f, 88f, 88f),
                new(160f, 10f, 228f, 138f),
            ];
            RenderBothStages(MakeScene(2, 1, threeSims), out var animPre, out var animLit);

            var spriteScissors = Assert.Single(animPre.DepthSpriteColorScissors);
            Assert.NotEmpty(spriteScissors);

            var winterPass = Assert.Single(animPre.PassScissors, p => p.Shader.EndsWith("seasonWinter.frag", StringComparison.Ordinal));
            Assert.NotEmpty(winterPass.Scissors);
            long winterArea = winterPass.Scissors.Sum(r => (long)r.Width * r.Height);
            Assert.True(winterArea < (long)w * h * 30 / 100, $"Expected compact winter scissor area, got {winterArea} of {(long)w * h}");

            var aoFilterPass = Assert.Single(animLit.PassScissors, p => p.Shader.EndsWith("objectAoFilter.frag", StringComparison.Ordinal));
            var ambPass = Assert.Single(animLit.PassScissors, p => p.Shader.EndsWith("ambient.frag", StringComparison.Ordinal));
            Assert.NotEmpty(aoFilterPass.Scissors);
            Assert.True(aoFilterPass.LoadTarget);
            long aoArea = aoFilterPass.Scissors.Sum(r => (long)r.Width * r.Height);
            long ambArea = ambPass.Scissors.Sum(r => (long)r.Width * r.Height);
            Assert.True(aoArea * 4 < ambArea * 3, $"Expected objectAo scissor area ({aoArea}) to stay well inside shadow-expanded ambient area ({ambArea})");

            var aoDepthPass = Assert.Single(animLit.PassScissors, p => p.Shader.EndsWith("objectAoDepth.frag", StringComparison.Ordinal));
            Assert.NotEmpty(aoDepthPass.Scissors);
            Assert.True(aoDepthPass.LoadTarget);
            long aoDepthArea = aoDepthPass.Scissors.Sum(r => (long)r.Width * r.Height);
            Assert.True(aoDepthArea * 4 < (long)w * h, $"Expected only changed heights to redraw, got {aoDepthArea} of {(long)w * h}");
        }
        finally
        {
            if (Directory.Exists(temp))
                Directory.Delete(temp, recursive: true);
        }
    }
}
