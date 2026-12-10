using System.Globalization;
using System.IO.Compression;
using System.Text.Json;
using System.Text.RegularExpressions;
using SimsSDL.Core;

namespace SimsSDL;

internal static partial class GameFolderModImport
{
    private sealed record Entry(string Path, Func<Stream> Open);

    private static readonly HashSet<string> GameRoots = new(StringComparer.Ordinal)
    {
        "gamedata", "uigraphics", "downloads", "sounddata", "music", "expansionshared"
    };

    [GeneratedRegex(@"^(?<name>.+?)\s+v?(?<version>\d+(?:\.\d+)+(?:-[0-9A-Za-z.]+)?)\b")]
    private static partial Regex TitleWithVersion();

    public static bool Recognizes(string droppedPath)
    {
        try
        {
            using var source = Load(droppedPath);
            return source is not null && FindRoot(source.Entries) is { Root: not null, Error: null };
        }
        catch
        {
            return false;
        }
    }

    public static ModManager.DroppedImportResult Import(string dataRoot, string droppedPath)
    {
        string packsDir = ModManager.UserPacksDirectory(dataRoot);
        string? staging = null;
        try
        {
            using var source = Load(droppedPath) ?? throw new InvalidDataException("This is not a mod for The Sims.");
            var (root, expansion, error) = FindRoot(source.Entries);
            if (error is not null) return new ModManager.DroppedImportResult(false, error);

            var (name, version) = Identity(source.Entries, root!, expansion!, droppedPath);
            string id = "fan." + expansion!.ToLowerInvariant();

            Directory.CreateDirectory(packsDir);
            staging = Path.Combine(packsDir, ".staging-" + Guid.NewGuid().ToString("N"));
            string files = Path.Combine(staging, "files");
            var installed = new List<string>();
            foreach (var entry in source.Entries)
            {
                if (!entry.Path.StartsWith(root!, StringComparison.Ordinal)) continue;
                string relative = entry.Path[root!.Length..];
                if (relative.Split('/', '\\').Any(static part => part is "." or ".."))
                    throw new InvalidDataException("it contains an unsafe file path.");
                int slash = relative.IndexOf('/');
                if (slash <= 0) continue;
                string top = relative[..slash].ToLowerInvariant();
                if (!GameRoots.Contains(top) && !ContentPack.IsExpansionRoot(top)) continue;
                if (!ContentPack.IsSupportedExtension(Path.GetExtension(relative))) continue;

                string output = Path.Combine(files, relative.Replace('/', Path.DirectorySeparatorChar));
                Directory.CreateDirectory(Path.GetDirectoryName(output)!);
                using (var input = entry.Open())
                using (var stream = File.Create(output))
                    input.CopyTo(stream);
                installed.Add(relative);
            }

            var manifest = new PackManifest
            {
                SchemaVersion = 1,
                Id = id,
                Name = name,
                Version = version,
                BaseGameVersion = "1.90",
                Dependencies = [],
                Overrides = installed.Order(StringComparer.Ordinal).ToArray(),
                Features = [PackManifest.GameFolderFeature],
                Description = "A fan-made expansion pack for The Sims. To update it, drop a newer release onto this window.",
            };
            File.WriteAllBytes(Path.Combine(staging, "pack.json"), JsonSerializer.SerializeToUtf8Bytes(manifest, new JsonSerializerOptions { WriteIndented = true }));
            _ = new ContentPack(staging);

            string target = Path.Combine(packsDir, id);
            string? previousVersion = null;
            if (Directory.Exists(target))
            {
                try { previousVersion = new ContentPack(target).Manifest.Version; } catch { }
                string retired = Path.Combine(packsDir, ".replaced", Guid.NewGuid().ToString("N"));
                Directory.CreateDirectory(Path.GetDirectoryName(retired)!);
                Directory.Move(target, retired);
            }
            Directory.Move(staging, target);
            staging = null;
            RemoveRetired(packsDir);

            string summary = previousVersion is null
                ? $"Installed {name} {version}."
                : previousVersion == version ? $"Reinstalled {name} {version}." : $"Updated {name} from {previousVersion} to {version}.";
            return new ModManager.DroppedImportResult(true, summary, "pack:" + PackContentPaths.ResolveSymlinksInPath(target));
        }
        catch (Exception error) when (error is IOException or InvalidDataException or UnauthorizedAccessException or ContentError)
        {
            return new ModManager.DroppedImportResult(false, $"Could not install this mod: {error.Message}");
        }
        finally
        {
            if (staging is not null && Directory.Exists(staging))
            {
                try { Directory.Delete(staging, recursive: true); } catch { }
            }
        }
    }

    private static void RemoveRetired(string packsDir)
    {
        string retired = Path.Combine(packsDir, ".replaced");
        if (!Directory.Exists(retired)) return;
        foreach (var folder in Directory.EnumerateDirectories(retired))
        {
            try { Directory.Delete(folder, recursive: true); } catch { }
        }
    }

    private static (string? Root, string? Expansion, string? Error) FindRoot(IReadOnlyList<Entry> entries)
    {
        var roots = new Dictionary<string, string>(StringComparer.Ordinal);
        foreach (var entry in entries)
        {
            var parts = entry.Path.Split('/');
            for (int i = 0; i < parts.Length - 1; i++)
            {
                if (!IsFanExpansionFolder(parts[i])) continue;
                string prefix = i == 0 ? string.Empty : string.Join('/', parts[..i]) + "/";
                roots.TryAdd(prefix, parts[i]);
                break;
            }
        }
        return roots.Count switch
        {
            0 => (null, null, null),
            1 => (roots.Keys.Single(), roots.Values.Single(), null),
            _ => (null, null, "This download holds more than one expansion pack. Drop them one at a time."),
        };
    }

    private static bool IsFanExpansionFolder(string name) =>
        name.Length > "ExpansionPack".Length &&
        name.StartsWith("ExpansionPack", StringComparison.OrdinalIgnoreCase) &&
        int.TryParse(name.AsSpan("ExpansionPack".Length), NumberStyles.None, CultureInfo.InvariantCulture, out var number) &&
        number >= 8;

    private static (string Name, string Version) Identity(IReadOnlyList<Entry> entries, string root, string expansion, string droppedPath)
    {
        string trimmed = root.TrimEnd('/');
        string parent = trimmed[..(trimmed.LastIndexOf('/') + 1)];
        foreach (var candidate in new[] { parent + "README.txt", root + "README.txt", root + "INSTALL.txt", parent + "INSTALL.txt" })
        {
            var entry = entries.FirstOrDefault(e => string.Equals(e.Path, candidate, StringComparison.OrdinalIgnoreCase));
            if (entry is null) continue;
            string? title;
            using (var reader = new StreamReader(entry.Open()))
                title = reader.ReadLine()?.Trim();
            if (string.IsNullOrEmpty(title)) continue;
            if (TitleWithVersion().Match(title) is { Success: true } match)
                return (match.Groups["name"].Value.Trim(), match.Groups["version"].Value);
            int dash = title.IndexOf(" - ", StringComparison.Ordinal);
            if (dash > 0) return (title[..dash].Trim(), "1.0");
        }
        string stem = Path.GetFileNameWithoutExtension(droppedPath.TrimEnd('/', '\\'));
        return (string.IsNullOrWhiteSpace(stem) ? expansion : stem, "1.0");
    }

    private sealed class Source(IReadOnlyList<Entry> entries, IDisposable? owner) : IDisposable
    {
        public IReadOnlyList<Entry> Entries { get; } = entries;
        public void Dispose() => owner?.Dispose();
    }

    private static Source? Load(string droppedPath)
    {
        if (Directory.Exists(droppedPath))
        {
            string baseDir = Path.GetFullPath(droppedPath).TrimEnd(Path.DirectorySeparatorChar) + Path.DirectorySeparatorChar;
            var entries = Directory.EnumerateFiles(baseDir, "*", SearchOption.AllDirectories)
                .Select(path => new Entry(path[baseDir.Length..].Replace(Path.DirectorySeparatorChar, '/'), () => File.OpenRead(path)))
                .ToList();
            var nested = entries.Count == 0 ? null : WrapFolder(entries, droppedPath);
            return new Source(nested ?? entries, null);
        }

        if (!File.Exists(droppedPath) || !droppedPath.EndsWith(".zip", StringComparison.OrdinalIgnoreCase))
            return null;

        var archive = ZipFile.OpenRead(droppedPath);
        var zipEntries = archive.Entries
            .Where(static e => e.FullName.Length > 0 && !e.FullName.EndsWith('/'))
            .Select(e => new Entry(e.FullName.Replace('\\', '/'), e.Open))
            .ToList();
        return new Source(zipEntries, archive);
    }

    private static List<Entry>? WrapFolder(List<Entry> entries, string droppedPath)
    {
        string name = Path.GetFileName(droppedPath.TrimEnd('/', '\\'));
        if (!IsFanExpansionFolder(name)) return null;
        return entries.Select(e => e with { Path = name + "/" + e.Path }).ToList();
    }
}
