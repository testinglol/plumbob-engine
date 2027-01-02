using SimsEngine.Formats;

namespace SimsSimulation;

internal sealed partial class SimulationServer
{
    internal static bool InstallDowntownWest(string profile, string game, byte language, Action<string,string> generate)
    {
        if (ManagedProfiles.IsManaged(profile)) return false;
        var user = Neighborhoods.UserData(profile);
        var houses = Path.Combine(user, "Houses");
        var map = Path.Combine(user, "Map", "Downtown");
        var template = Path.Combine(game, "TemplateDowntown", "House23.iff");
        bool Occupied() => (Directory.Exists(map) && Directory.EnumerateFileSystemEntries(map).Any()) ||
            Directory.EnumerateFiles(houses).Any(path =>
                Path.GetFileName(path).ToLowerInvariant() is "house31.iff" or "house32.iff" or "house33.iff"
                    or "house31.iff.runtime.json" or "house32.iff.runtime.json" or "house33.iff.runtime.json");
        if (!Directory.Exists(houses) || !File.Exists(template) || !File.Exists(Path.Combine(houses, "House23.iff")) ||
            Occupied() || Neighborhoods.ImportedLayout(user) != null) return false;

        var lotLocations = NeighborhoodExport.ResolveUserFile(user, game, "LotLocations.iff");
        var stock = Path.Combine(game, "UserData", "LotLocations.iff");
        if (lotLocations == null || !File.Exists(stock)) return false;
        var local = IffFile.Open(lotLocations).Find(ResourceType.Str, 2);
        var original = IffFile.Open(stock).Find(ResourceType.Str, 2);
        if (local == null || original == null || !local.Data.Span.SequenceEqual(original.Data.Span)) return false;
        var locations = NeighborhoodExport.ReadLotLocations(user, game, 2).ToArray();
        if (locations.Length != 10 || !locations.Select(x => x.House).Order().SequenceEqual(Enumerable.Range(21, 10))) return false;

        var temp = Directory.CreateTempSubdirectory("plumbob-downtown-");
        try
        {
            var scratch = Neighborhoods.UserData(temp.FullName);
            var session = Directory.CreateDirectory(Path.Combine(temp.FullName, "session")).FullName;
            Directory.CreateDirectory(Path.Combine(scratch, "Characters"));
            Directory.CreateDirectory(Path.Combine(scratch, "Houses"));
            foreach (var name in new[] { "Neighborhood.iff", "LotLocations.iff", "LotZoning.iff", "StreetNames.iff" })
            {
                var source = Path.Combine(game, "UserData", name);
                if (File.Exists(source)) File.Copy(source, Path.Combine(scratch, name));
            }
            var site = Path.Combine(scratch, "Houses", "House23.iff");
            File.Copy(template, site);
            var server = Load(game, session, temp.FullName, 23, TextWriter.Null, language);
            server.BuildVelvetPalm(LotVenue.Create("The Velvet Palm", "rotate"));
            server.saveDirty = true;
            server.CloseLotInternal(save: true);
            if (LotVenue.Read(IffFile.Open(site))?.Name != "The Velvet Palm")
                throw new InvalidDataException("The Velvet Palm could not be saved.");
            var club = Path.Combine(houses, "House31.iff");
            var writes = new List<AtomicSaveCommitter.StagedWrite>
            {
                new(club, File.ReadAllBytes(site)),
                new(CanonicalRuntimePath(club), File.ReadAllBytes(CanonicalRuntimePath(site)))
            };
            File.Copy(template, site, true);
            NeighborhoodEdits.Bulldoze(scratch, game, 23, language, 2);
            var vacant = File.ReadAllBytes(site);
            writes.Add(new(Path.Combine(houses, "House32.iff"), vacant));
            writes.Add(new(Path.Combine(houses, "House33.iff"), vacant));
            var images = Path.Combine(temp.FullName, "maps");
            generate(game, images);
            foreach (var name in new[] { "north", "sign", "dscreen00", "dscreen01", "dscreen02", "dscreen03", "dscreen04", "DScreen" })
                writes.Add(new(Path.Combine(map, name + ".bmp"), File.ReadAllBytes(Path.Combine(images, name + ".bmp"))));
            if (Occupied()) return false;
            AtomicSaveCommitter.Commit(profile, writes);
            return true;
        }
        finally
        {
            temp.Delete(true);
        }
    }
}
