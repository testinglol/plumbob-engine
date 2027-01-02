using SimsEngine.Formats;

namespace SimsSimulation;

internal sealed partial class SimulationServer
{
    internal Action? PrepareDowntown { get; set; }

    internal static bool InstallDowntownWest(string profile, string game, Action<string, string> generate)
    {
        if (ManagedProfiles.IsManaged(profile)) return false;
        var user = Neighborhoods.UserData(profile);
        var map = Path.Combine(user, "Map", "Downtown");
        bool MapOccupied() => Directory.Exists(map) && Directory.EnumerateFileSystemEntries(map).Any();
        AtomicSaveCommitter.RecoverIfNeeded(profile, sweepStaleTemps: false);
        if (MapOccupied()) return false;

        var lotLocations = NeighborhoodExport.ResolveUserFile(user, game, "LotLocations.iff");
        var stock = Path.Combine(game, "UserData", "LotLocations.iff");
        if (lotLocations == null || !File.Exists(stock)) return false;
        var local = IffFile.Open(lotLocations).Find(ResourceType.Str, 2);
        var original = IffFile.Open(stock).Find(ResourceType.Str, 2);
        if (local == null || original == null || !local.Data.Span.SequenceEqual(original.Data.Span)) return false;
        var locations = NeighborhoodExport.ReadLotLocations(user, game, 2);
        if (!locations.Select(x => x.House).Order().SequenceEqual(Enumerable.Range(21, 10))) return false;

        var temp = Directory.CreateTempSubdirectory("plumbob-downtown-");
        try
        {
            generate(game, temp.FullName);
            var writes = new[] { "north.bmp", "sign.bmp", "dscreen00.bmp", "dscreen01.bmp", "dscreen02.bmp", "dscreen03.bmp", "dscreen04.bmp", "DScreen.bmp" }
                .Select(name => new AtomicSaveCommitter.StagedWrite(
                    Path.Combine(map, name), File.ReadAllBytes(Path.Combine(temp.FullName, name))))
                .ToArray();
            if (MapOccupied()) return false;
            AtomicSaveCommitter.Commit(profile, writes);
            return true;
        }
        finally
        {
            temp.Delete(true);
        }
    }
}
