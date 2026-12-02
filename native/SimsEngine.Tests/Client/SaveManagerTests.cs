using System.Buffers.Binary;
using System.Text;
using System.Text.Json;
using SimsSDL.Client;
using SimsSDL.UI;
using Xunit;

namespace SimsEngine.Tests.Client;

public sealed class SaveManagerTests
{
    private static byte[] MinimalStrIff(ushort chunkId, string label)
    {
        using var ms = new MemoryStream();
        byte[] header = new byte[64];
        byte[] sig = Encoding.ASCII.GetBytes("IFF FILE 2.5:TYPE FOLLOWED BY SIZE JAMIE DOORNBOS & MAXIS 1");
        sig.AsSpan(0, Math.Min(60, sig.Length)).CopyTo(header);
        ms.Write(header);

        byte[] labelBytes = Encoding.ASCII.GetBytes(label);
        byte[] payload = new byte[4 + labelBytes.Length + 1];
        payload[0] = 0xFD;
        payload[1] = 0xFF;
        payload[2] = 0x01;
        payload[3] = 0x00;
        labelBytes.CopyTo(payload, 4);

        byte[] chunk = new byte[76 + payload.Length];
        Encoding.ASCII.GetBytes("STR#").CopyTo(chunk, 0);
        BinaryPrimitives.WriteUInt32BigEndian(chunk.AsSpan(4, 4), (uint)chunk.Length);
        BinaryPrimitives.WriteUInt16BigEndian(chunk.AsSpan(8, 2), chunkId);
        BinaryPrimitives.WriteUInt16BigEndian(chunk.AsSpan(10, 2), 0x10);
        Encoding.ASCII.GetBytes(label[..Math.Min(label.Length, 60)]).CopyTo(chunk, 12);
        payload.CopyTo(chunk, 76);
        ms.Write(chunk);
        return ms.ToArray();
    }

    private static void WriteFile(string path, byte[] data)
    {
        Directory.CreateDirectory(Path.GetDirectoryName(path)!);
        File.WriteAllBytes(path, data);
    }

    private static void SeedMinimalGameInstall(string game)
    {
        WriteFile(Path.Combine(game, "GameData", "LotLocations.iff"), MinimalStrIff(1, "base_layout"));
        WriteFile(Path.Combine(game, "UserData", "Neighborhood.iff"), MinimalStrIff(1, "modified_game_userdata"));
        WriteFile(Path.Combine(game, "UserData", "LotLocations.iff"), MinimalStrIff(1, "base_layout"));
        WriteFile(Path.Combine(game, "UserData", "StreetNames.iff"), MinimalStrIff(2001, "short"));
        WriteFile(Path.Combine(game, "UserData", "Houses", "House01.iff"), MinimalStrIff(1, "house01_userdata"));

        WriteFile(Path.Combine(game, "UserData2", "Neighborhood.iff"), MinimalStrIff(1, "userdata2_nbhd"));
        WriteFile(Path.Combine(game, "UserData2", "LotLocations.iff"), MinimalStrIff(1, "base_layout"));
        WriteFile(Path.Combine(game, "UserData2", "StreetNames.iff"), MinimalStrIff(2001, "short"));
        WriteFile(Path.Combine(game, "UserData2", "Houses", "House01.iff"), MinimalStrIff(1, "house01_n2"));
        WriteFile(Path.Combine(game, "UserData2", "Characters", "User00000.iff"), MinimalStrIff(1, "mashuga_char"));

        WriteFile(Path.Combine(game, "TemplateUserData", "Neighborhood.iff"), MinimalStrIff(1, "pristine_empty_template"));
        WriteFile(Path.Combine(game, "TemplateUserData", "LotLocations.iff"), MinimalStrIff(1, "base_layout"));
        WriteFile(Path.Combine(game, "TemplateUserData", "StreetNames.iff"), MinimalStrIff(2001, "short"));
        WriteFile(Path.Combine(game, "TemplateUserData", "Houses", "House01.iff"), MinimalStrIff(1, "pristine_empty_house01"));

        WriteFile(Path.Combine(game, "TemplateUserData", "UserData", "Neighborhood.iff"), MinimalStrIff(1, "pristine_factory_nbhd1"));
        WriteFile(Path.Combine(game, "TemplateUserData", "UserData", "LotLocations.iff"), MinimalStrIff(1, "base_layout"));
        WriteFile(Path.Combine(game, "TemplateUserData", "UserData", "StreetNames.iff"), MinimalStrIff(2001, "short"));
        WriteFile(Path.Combine(game, "TemplateUserData", "UserData", "Houses", "House01.iff"), MinimalStrIff(1, "pristine_factory_house01"));
        WriteFile(Path.Combine(game, "TemplateUserData", "UserData", "Web Templates", "bloat.html"), "<html></html>"u8.ToArray());
        WriteFile(Path.Combine(game, "TemplateUserData", "UserData", "Other Web Templates", "bloat2.html"), "<html></html>"u8.ToArray());
        WriteFile(Path.Combine(game, "TemplateUserData", "UserData", "UserData", "Houses", "NestedHouse.iff"), MinimalStrIff(1, "nested_duplicate"));
    }

    [Fact]
    public void NeighborhoodChooser_CreateDuplicateRenameAndDelete_LifecyclesCleanly()
    {
        string temp = Path.Combine(Path.GetTempPath(), "sims-nghchooser-" + Guid.NewGuid().ToString("N"));
        string game = Path.Combine(temp, "game");
        string dataRoot = Path.Combine(temp, "data");
        try
        {
            SeedMinimalGameInstall(game);
            var initial = SaveManager.DiscoverNeighborhoods(game, dataRoot, "player", activeNeighborhood: 1);
            Assert.Equal([1, 2], initial.Select(static n => n.Number).ToArray());
            Assert.Equal("Neighborhood 1", initial[0].Name);
            Assert.True(initial[0].IsActive);
            Assert.Equal("Neighborhood 2", initial[1].Name);
            Assert.False(initial[1].IsActive);
            Assert.Equal(DateTime.MinValue, initial[1].LastModifiedUtc);

            var createdFamilies = SaveManager.CreateNeighborhood(game, dataRoot, "player", activeNeighborhood: 1, includeStartingFamilies: true);
            Assert.Equal(3, createdFamilies.Number);
            Assert.Equal("Neighborhood 3", createdFamilies.Name);
            string n3FamiliesText = Encoding.ASCII.GetString(File.ReadAllBytes(Path.Combine(createdFamilies.UserDataDirectory, "Houses", "House01.iff")));
            Assert.Contains("pristine_factory_house01", n3FamiliesText);
            Assert.False(Directory.Exists(Path.Combine(createdFamilies.UserDataDirectory, "Web Templates")));
            Assert.False(Directory.Exists(Path.Combine(createdFamilies.UserDataDirectory, "Other Web Templates")));
            Assert.False(Directory.Exists(Path.Combine(createdFamilies.UserDataDirectory, "UserData")));
            Assert.False(SimsSimulation.ProfileBootstrap.EnsureNeighborhoodImported(game, SaveManager.ProfileDirectory(dataRoot, "player"), 3));

            var createdEmpty = SaveManager.CreateNeighborhood(game, dataRoot, "player", activeNeighborhood: 1, includeStartingFamilies: false);
            Assert.Equal(4, createdEmpty.Number);
            string n4EmptyText = Encoding.ASCII.GetString(File.ReadAllBytes(Path.Combine(createdEmpty.UserDataDirectory, "Houses", "House01.iff")));
            Assert.Contains("pristine_empty_house01", n4EmptyText);

            string renamedUnimported = SaveManager.RenameNeighborhood(game, dataRoot, "player", 2, "Livin Large");
            Assert.Equal("Livin Large", renamedUnimported);
            Assert.False(File.Exists(Path.Combine(game, "UserData2", "Town.json")));
            string profileN2Dir = Path.Combine(SaveManager.ProfileDirectory(dataRoot, "player"), "UserData2");
            Assert.True(File.Exists(Path.Combine(profileN2Dir, "Town.json")));

            WriteFile(Path.Combine(createdFamilies.UserDataDirectory, "Town.json"), "{\"music\":\"station_unleashed\"}"u8.ToArray());
            string renamed = SaveManager.RenameNeighborhood(game, dataRoot, "player", 3, "Pleasantview");
            Assert.Equal("Pleasantview", renamed);
            using (var doc = JsonDocument.Parse(File.ReadAllBytes(Path.Combine(createdFamilies.UserDataDirectory, "Town.json"))))
            {
                Assert.Equal("Pleasantview", doc.RootElement.GetProperty("name").GetString());
                Assert.Equal("station_unleashed", doc.RootElement.GetProperty("music").GetString());
            }

            var copy = SaveManager.DuplicateNeighborhood(game, dataRoot, "player", sourceNeighborhood: 3, activeNeighborhood: 1);
            Assert.Equal(5, copy.Number);
            Assert.Equal("Pleasantview Copy", copy.Name);

            int nextAfterDeletingActive = SaveManager.DeleteNeighborhood(game, dataRoot, "player", neighborhood: 1, activeNeighborhood: 1);
            Assert.Equal(2, nextAfterDeletingActive);
            Assert.Equal(2, SaveManager.ResolveStoredNeighborhood(dataRoot, "player", fallbackNeighborhood: 1, gameRoot: game));

            var remaining = SaveManager.DiscoverNeighborhoods(game, dataRoot, "player", activeNeighborhood: nextAfterDeletingActive);
            Assert.Equal([2, 3, 4, 5], remaining.Select(static r => r.Number).ToArray());
            Assert.True(remaining.First(r => r.Number == 2).IsActive);

            SaveManager.DeleteNeighborhood(game, dataRoot, "player", neighborhood: 3, activeNeighborhood: 2);
            SaveManager.DeleteNeighborhood(game, dataRoot, "player", neighborhood: 4, activeNeighborhood: 2);
            SaveManager.DeleteNeighborhood(game, dataRoot, "player", neighborhood: 5, activeNeighborhood: 2);
            Assert.Throws<InvalidOperationException>(() =>
                SaveManager.DeleteNeighborhood(game, dataRoot, "player", neighborhood: 2, activeNeighborhood: 2));

            var reusedSlot = SaveManager.CreateNeighborhood(game, dataRoot, "player", activeNeighborhood: 2, includeStartingFamilies: false);
            Assert.Equal(1, reusedSlot.Number);
        }
        finally
        {
            if (Directory.Exists(temp))
                Directory.Delete(temp, recursive: true);
        }
    }

    [Fact]
    public void NeighborhoodChooser_ResetNeighborhood_SupportsStartingFamiliesAndEmptyAndPreservesCustomName()
    {
        string temp = Path.Combine(Path.GetTempPath(), "sims-nghreset-" + Guid.NewGuid().ToString("N"));
        string game = Path.Combine(temp, "game");
        string dataRoot = Path.Combine(temp, "data");
        try
        {
            SeedMinimalGameInstall(game);
            string profileDir = SaveManager.ProfileDirectory(dataRoot, "player");
            SimsSimulation.ProfileBootstrap.EnsureNeighborhoodImported(game, profileDir, 1);
            SimsSimulation.ProfileBootstrap.EnsureNeighborhoodImported(game, profileDir, 2);

            SaveManager.RenameNeighborhood(dataRoot, "player", 1, "My Simsville");
            File.WriteAllBytes(Path.Combine(profileDir, "UserData", "Houses", "House01.iff"), MinimalStrIff(77, "bulldozed_lot"));
            WriteFile(Path.Combine(profileDir, "Saves", "manual.json"), "{}"u8.ToArray());
            WriteFile(Path.Combine(profileDir, "native-saves", "manual.iff"), [1, 2, 3]);
            WriteFile(Path.Combine(profileDir, "Saves", "neighborhood2-manual.json"), "{}"u8.ToArray());

            SaveManager.ResetNeighborhood(game, dataRoot, "player", neighborhood: 1, includeStartingFamilies: false);
            string emptyText = Encoding.ASCII.GetString(File.ReadAllBytes(Path.Combine(profileDir, "UserData", "Houses", "House01.iff")));
            Assert.Contains("pristine_empty_house01", emptyText);
            Assert.False(File.Exists(Path.Combine(profileDir, "Saves", "manual.json")));
            Assert.False(File.Exists(Path.Combine(profileDir, "native-saves", "manual.iff")));
            Assert.True(File.Exists(Path.Combine(profileDir, "Saves", "neighborhood2-manual.json")));

            var afterEmptyReset = SaveManager.DiscoverNeighborhoods(game, dataRoot, "player", activeNeighborhood: 1);
            Assert.Equal("My Simsville", afterEmptyReset.First(n => n.Number == 1).Name);

            for (int i = 0; i < SaveManager.MaxAutomaticBackups + 3; i++)
                SaveManager.ResetNeighborhood(game, dataRoot, "player", neighborhood: 1, includeStartingFamilies: true);

            string familiesText = Encoding.ASCII.GetString(File.ReadAllBytes(Path.Combine(profileDir, "UserData", "Houses", "House01.iff")));
            Assert.Contains("pristine_factory_house01", familiesText);
            Assert.False(Directory.Exists(Path.Combine(profileDir, "UserData", "Web Templates")));
            Assert.False(Directory.Exists(Path.Combine(profileDir, "UserData", "Other Web Templates")));
            Assert.False(Directory.Exists(Path.Combine(profileDir, "UserData", "UserData")));

            File.WriteAllBytes(Path.Combine(profileDir, "UserData2", "Houses", "House01.iff"), MinimalStrIff(88, "edited_n2_lot"));
            SaveManager.ResetNeighborhood(game, dataRoot, "player", neighborhood: 2, includeStartingFamilies: true);
            string n2ResetWithSims = Encoding.ASCII.GetString(File.ReadAllBytes(Path.Combine(profileDir, "UserData2", "Houses", "House01.iff")));
            Assert.Contains("house01_n2", n2ResetWithSims);

            string backupsRoot = SaveManager.BackupsRoot(dataRoot, "player");
            Assert.True(Directory.Exists(backupsRoot));
            int snapshotCount = Directory.GetDirectories(backupsRoot).Length;
            Assert.Equal(SaveManager.MaxAutomaticBackups, snapshotCount);
        }
        finally
        {
            if (Directory.Exists(temp))
                Directory.Delete(temp, recursive: true);
        }
    }

    [Fact]
    public void BannerActionNeighborhoods_HasEmbeddedSvgAndMode1Placement()
    {
        Assert.Contains(BannerAction.Neighborhoods, BannerActionExtensions.ActionsForMapMode(1));
        Assert.DoesNotContain(BannerAction.Neighborhoods, BannerActionExtensions.ActionsForMapMode(2));
        Assert.Equal(VectorBannerRenderer.ButtonKind.Medallion53, BannerAction.Neighborhoods.VectorButtonKind());
        Assert.True(BannerAction.Neighborhoods.HasLowerCollarBulge());
        Assert.Equal(150, BannerAction.Neighborhoods.Position(1).X);
        Assert.True(VectorBannerRenderer.HasEmbeddedSvg("neighborhoods"));

        var raster = VectorBannerRenderer.RenderButtonStrip(
            "neighborhoods",
            BannerAction.Neighborhoods.VectorButtonKind(),
            BannerAction.Neighborhoods.RingCenterX1x(),
            scale: 4);
        Assert.Equal(53 * 4 * 4, raster.PixelWidth);
        Assert.Equal(52 * 4, raster.PixelHeight);
    }

    [Fact]
    public void PlayOptions_DefaultsExportHtmlOff_AndMigratesLegacyOptionsJsonOnce()
    {
        var fresh = new OriginalOptionsPanelOverlay.PlayOptionsState();
        Assert.False(fresh.ExportHTML);
        Assert.Equal(OriginalOptionsPanelOverlay.PlayOptionsState.CurrentSchemaVersion, fresh.SchemaVersion);

        var legacy = new OriginalOptionsPanelOverlay.PlayOptionsState { SchemaVersion = 0, ExportHTML = true };
        var migrated = OriginalOptionsPanelOverlay.PlayOptionsState.NormalizeLoaded(legacy, hadExplicitSchemaVersion: false);
        Assert.False(migrated.ExportHTML);
        Assert.Equal(OriginalOptionsPanelOverlay.PlayOptionsState.CurrentSchemaVersion, migrated.SchemaVersion);

        var explicitOptIn = new OriginalOptionsPanelOverlay.PlayOptionsState
        {
            SchemaVersion = OriginalOptionsPanelOverlay.PlayOptionsState.CurrentSchemaVersion,
            ExportHTML = true,
        };
        var preserved = OriginalOptionsPanelOverlay.PlayOptionsState.NormalizeLoaded(explicitOptIn, hadExplicitSchemaVersion: true);
        Assert.True(preserved.ExportHTML);
    }

    [Fact]
    public void ReadWebExportManifest_ExtractsFamiliesAndSceneRequestsWithoutGpuOverlay()
    {
        string temp = Path.Combine(Path.GetTempPath(), "sims-webmanifest-" + Guid.NewGuid().ToString("N"));
        try
        {
            Directory.CreateDirectory(Path.Combine(temp, "scenes"));
            File.WriteAllText(Path.Combine(temp, "scenes", "thumb.json"), "{}");
            File.WriteAllText(Path.Combine(temp, "scenes", "ext.json"), "{}");
            File.WriteAllText(Path.Combine(temp, "scenes", "f1.json"), "{}");

            string manifestPath = Path.Combine(temp, "neighborhood.json");
            File.WriteAllText(
                manifestPath,
                """
                {
                  "schemaVersion": 2,
                  "mode": 1,
                  "backgroundResource": "UIGraphics/Nbhd/NScreen.BMP",
                  "canvasWidth": 800,
                  "canvasHeight": 600,
                  "scale": 1.0,
                  "pulsate": true,
                  "frameDuration": 10,
                  "entries": [
                    {
                      "house": 5,
                      "x": 100,
                      "y": 100,
                      "closedImagePath": "neighborhood/house05-closed.bmp",
                      "openImagePath": "neighborhood/house05-open.bmp",
                      "closedImageWidth": 32,
                      "closedImageHeight": 32,
                      "openImageWidth": 32,
                      "openImageHeight": 32,
                      "occupied": true,
                      "residential": true,
                      "familyName": "Goth",
                      "renderScenes": {
                        "thumbnail": "scenes/thumb.json",
                        "exterior": "scenes/ext.json",
                        "floor1": "scenes/f1.json"
                      }
                    }
                  ],
                  "families": [
                    {
                      "id": 2,
                      "name": "Newbie",
                      "netWorth": 20000,
                      "friends": 0,
                      "members": ["Bob", "Betty"]
                    }
                  ]
                }
                """);

            var parsed = OriginalNeighborhoodOverlay.ReadWebExportManifest(manifestPath, temp);
            Assert.Single(parsed.WebHouseRenderRequests);
            Assert.Equal(5, parsed.WebHouseRenderRequests[0].House);
            var families = parsed.WebFamilies();
            Assert.Equal(2, families.Count);
            Assert.Equal("Goth", families[0].Name);
            Assert.Equal("Newbie", families[1].Name);
        }
        finally
        {
            if (Directory.Exists(temp))
                Directory.Delete(temp, recursive: true);
        }
    }
}
