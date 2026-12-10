using SimsEngine.Formats;

namespace SimsSimulation;

internal static class SimCareerCatalog
{
    public static CareerCatalog? Load(string gameRoot)
    {
        var catalog = LoadMaxis(gameRoot);
        if (catalog is null) return null;
        foreach (var name in SimsEngine.Content.ObjectRegistry.FanExpansionFolders(gameRoot))
        {
            var folder = Path.Combine(gameRoot, name);
            var extra = Directory.Exists(folder)
                ? Directory.EnumerateFiles(folder).FirstOrDefault(file =>
                    string.Equals(Path.GetFileName(file), "SeasonsCareers.iff", StringComparison.OrdinalIgnoreCase))
                : null;
            if (extra is not null) catalog = catalog.WithExtraCareers(new IffFile(File.ReadAllBytes(extra), extra));
        }
        return catalog;
    }

    private static CareerCatalog? LoadMaxis(string gameRoot)
    {
        var candidates = new[]
        {
            Path.Combine(gameRoot, "ExpansionShared", "ExpansionShared.far"),
            Path.Combine(gameRoot, "GameData", "ExpansionShared", "ExpansionShared.far"),
            Path.Combine(gameRoot, "ExpansionShared.far"),
        };
        foreach (var path in candidates.Distinct(StringComparer.OrdinalIgnoreCase))
        {
            if (!File.Exists(path)) continue;
            var loose = Directory.EnumerateFiles(Path.GetDirectoryName(path)!)
                .FirstOrDefault(file => string.Equals(Path.GetFileName(file), "work.iff", StringComparison.OrdinalIgnoreCase));
            if (loose is not null)
                return CareerCatalog.Read(new IffFile(File.ReadAllBytes(loose), loose));
            var archive = FarArchive.Open(path);
            var entry = archive.Find("work.iff");
            if (entry is null) continue;
            var iff = new IffFile(archive.Read(entry), path + "::" + entry.Name);
            return CareerCatalog.Read(iff);
        }
        return null;
    }
}
