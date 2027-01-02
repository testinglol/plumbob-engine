using System.Globalization;
using System.Text.Json;
using System.Text.Json.Serialization;

namespace SimsSimulation;

internal static class AtomicSaveCommitter
{
    /// <summary>Raised after a save is safely on disk, with the profile root and the full paths it wrote and deleted.</summary>
    internal static event Action<string, IReadOnlyCollection<string>, IReadOnlyCollection<string>>? Committed;

    internal readonly record struct StagedWrite(string TargetPath, ReadOnlyMemory<byte> Bytes);

    private sealed record JournalEntry(
        [property: JsonPropertyName("index")] int Index,
        [property: JsonPropertyName("targetPath")] string TargetPath,
        [property: JsonPropertyName("hadOriginal")] bool HadOriginal);

    private sealed record JournalManifest(
        [property: JsonPropertyName("schemaVersion")] int SchemaVersion,
        [property: JsonPropertyName("txId")] string TxId,
        [property: JsonPropertyName("entries")] JournalEntry[] Entries);

    private static readonly JsonSerializerOptions JsonOptions = new()
    {
        WriteIndented = false,
    };

    private static string JournalDirectory(string profileRoot) =>
        Path.Combine(Path.GetFullPath(profileRoot), ".save-journal");

    public static void Commit(
        string profileRoot,
        IReadOnlyList<StagedWrite> writes,
        IReadOnlyList<string>? deletes = null)
    {
        ArgumentException.ThrowIfNullOrWhiteSpace(profileRoot);
        var fullProfileRoot = Path.GetFullPath(profileRoot);
        Directory.CreateDirectory(fullProfileRoot);
        RecoverIfNeeded(fullProfileRoot, sweepStaleTemps: false);

        var cmp = OperatingSystem.IsWindows() ? StringComparison.OrdinalIgnoreCase : StringComparison.Ordinal;
        var comparer = OperatingSystem.IsWindows() ? StringComparer.OrdinalIgnoreCase : StringComparer.Ordinal;

        var writeMap = new Dictionary<string, ReadOnlyMemory<byte>>(comparer);
        var orderedPaths = new List<string>();
        foreach (var write in writes)
        {
            var full = Path.GetFullPath(write.TargetPath);
            if (!writeMap.ContainsKey(full))
                orderedPaths.Add(full);
            writeMap[full] = write.Bytes;
        }

        var deleteSet = new HashSet<string>(comparer);
        if (deletes is not null)
        {
            foreach (var del in deletes)
            {
                var full = Path.GetFullPath(del);
                if (writeMap.ContainsKey(full))
                    continue;
                if (deleteSet.Add(full))
                    orderedPaths.Add(full);
            }
        }

        if (orderedPaths.Count == 0)
            return;

        var txId = Guid.NewGuid().ToString("N");
        var stagedTemps = new List<(string TargetPath, string TempPath)>(writeMap.Count);
        var journalDir = JournalDirectory(fullProfileRoot);
        var manifestPath = Path.Combine(journalDir, "manifest.json");
        var journalSealed = false;

        try
        {
            foreach (var path in orderedPaths)
            {
                if (!writeMap.TryGetValue(path, out var data))
                    continue;

                var dir = Path.GetDirectoryName(path)!;
                Directory.CreateDirectory(dir);
                var tempPath = $"{path}.save-tmp-{txId}";
                WriteFlushedFile(tempPath, data.Span);
                stagedTemps.Add((path, tempPath));
            }

            DeleteDirectorySafely(journalDir);
            Directory.CreateDirectory(journalDir);

            var entries = new List<JournalEntry>(orderedPaths.Count);
            for (int i = 0; i < orderedPaths.Count; i++)
            {
                var target = orderedPaths[i];
                bool exists = File.Exists(target);
                if (exists)
                {
                    var backupFile = Path.Combine(journalDir, $"orig-{i.ToString(CultureInfo.InvariantCulture)}.bin");
                    File.Copy(target, backupFile, overwrite: true);
                    ClearReadOnly(backupFile);
                }
                entries.Add(new JournalEntry(i, target, exists));
            }

            var manifestBytes = JsonSerializer.SerializeToUtf8Bytes(new JournalManifest(1, txId, entries.ToArray()), JsonOptions);
            var manifestTmp = manifestPath + ".tmp";
            WriteFlushedFile(manifestTmp, manifestBytes);
            File.Move(manifestTmp, manifestPath, overwrite: true);
            journalSealed = true;

            try
            {
                foreach (var (targetPath, tempPath) in stagedTemps)
                {
                    if (File.Exists(targetPath))
                        ClearReadOnly(targetPath);
                    File.Move(tempPath, targetPath, overwrite: true);
                }

                foreach (var deletePath in orderedPaths)
                {
                    if (!deleteSet.Contains(deletePath))
                        continue;
                    if (File.Exists(deletePath))
                    {
                        ClearReadOnly(deletePath);
                        File.Delete(deletePath);
                    }
                }
            }
            catch
            {
                RollbackFromManifest(journalDir, manifestPath);
                journalSealed = false;
                throw;
            }

            if (File.Exists(manifestPath))
                File.Delete(manifestPath);
            journalSealed = false;
            DeleteDirectorySafely(journalDir);
        }
        finally
        {
            foreach (var (_, tempPath) in stagedTemps)
            {
                if (File.Exists(tempPath))
                {
                    try
                    {
                        ClearReadOnly(tempPath);
                        File.Delete(tempPath);
                    }
                    catch
                    {
                    }
                }
            }

            if (!journalSealed && Directory.Exists(journalDir))
                DeleteDirectorySafely(journalDir);
        }
        _ = cmp;
        Committed?.Invoke(fullProfileRoot, writeMap.Keys, deleteSet);
    }

    public static bool RecoverIfNeeded(string profileRoot, bool sweepStaleTemps = true)
    {
        if (string.IsNullOrWhiteSpace(profileRoot) || !Directory.Exists(profileRoot))
            return false;

        var fullRoot = Path.GetFullPath(profileRoot);
        var journalDir = JournalDirectory(fullRoot);
        var manifestPath = Path.Combine(journalDir, "manifest.json");
        bool recovered = false;

        if (File.Exists(manifestPath))
        {
            RollbackFromManifest(journalDir, manifestPath);
            recovered = true;
        }

        if (Directory.Exists(journalDir))
            DeleteDirectorySafely(journalDir);

        if (recovered || sweepStaleTemps)
            SweepStaleTempFiles(fullRoot);
        return recovered;
    }

    private static void RollbackFromManifest(string journalDir, string manifestPath)
    {
        JournalManifest? manifest = null;
        try
        {
            manifest = JsonSerializer.Deserialize<JournalManifest>(File.ReadAllBytes(manifestPath), JsonOptions);
        }
        catch
        {
        }

        if (manifest?.Entries is not null)
        {
            foreach (var entry in manifest.Entries)
            {
                try
                {
                    if (entry.HadOriginal)
                    {
                        var backupFile = Path.Combine(journalDir, $"orig-{entry.Index.ToString(CultureInfo.InvariantCulture)}.bin");
                        if (!File.Exists(backupFile))
                            continue;
                        Directory.CreateDirectory(Path.GetDirectoryName(entry.TargetPath)!);
                        if (File.Exists(entry.TargetPath))
                            ClearReadOnly(entry.TargetPath);
                        File.Copy(backupFile, entry.TargetPath, overwrite: true);
                        ClearReadOnly(entry.TargetPath);
                    }
                    else if (File.Exists(entry.TargetPath))
                    {
                        ClearReadOnly(entry.TargetPath);
                        File.Delete(entry.TargetPath);
                    }
                }
                catch
                {
                }
            }
        }

        try
        {
            if (File.Exists(manifestPath))
                File.Delete(manifestPath);
        }
        catch
        {
        }
        DeleteDirectorySafely(journalDir);
    }

    private static void SweepStaleTempFiles(string profileRoot)
    {
        try
        {
            foreach (var file in Directory.EnumerateFiles(profileRoot, "*.save-tmp-*", SearchOption.AllDirectories))
            {
                try
                {
                    ClearReadOnly(file);
                    File.Delete(file);
                }
                catch
                {
                }
            }
        }
        catch
        {
        }
    }

    private static void WriteFlushedFile(string path, ReadOnlySpan<byte> bytes)
    {
        using var stream = new FileStream(path, FileMode.Create, FileAccess.Write, FileShare.None);
        stream.Write(bytes);
        try
        {
            stream.Flush(flushToDisk: true);
        }
        catch
        {
            stream.Flush();
        }
    }

    private static void ClearReadOnly(string path)
    {
        try
        {
            var attrs = File.GetAttributes(path);
            if ((attrs & FileAttributes.ReadOnly) != 0)
            {
                var next = attrs & ~FileAttributes.ReadOnly;
                File.SetAttributes(path, next == 0 ? FileAttributes.Normal : next);
            }
        }
        catch
        {
        }
    }

    private static void DeleteDirectorySafely(string directory)
    {
        if (!Directory.Exists(directory))
            return;
        try
        {
            Directory.Delete(directory, recursive: true);
        }
        catch
        {
            try
            {
                foreach (var f in Directory.EnumerateFiles(directory, "*", SearchOption.AllDirectories))
                    ClearReadOnly(f);
                Directory.Delete(directory, recursive: true);
            }
            catch
            {
            }
        }
    }
}
