using System.Security.Cryptography;
using SimsEngine.Formats;
using SimsNative.Plugins;
using SimsSimulation;

namespace SimsSDL.Client;

/// <summary>A pack's own neighborhood, in a profile next to the player's.</summary>
internal sealed class PluginProfile : IPluginProfile
{
    [ThreadStatic] private static bool committing;
    private readonly byte language;

    public string Name { get; }
    internal string Id { get; }
    public string Folder { get; }
    public string UserData { get; }

    private PluginProfile(string name, string id, string folder, byte language)
    {
        (Name, Id, Folder, this.language) = (name, id, folder, language);
        UserData = Path.Combine(folder, "UserData");
    }

    /// <summary>True on a thread that is writing files for a pack rather than saving the game.</summary>
    internal static bool IsCommitting => committing;

    // Two packs must never end up with the same folder, and a pack id can be longer than a profile id may be.
    private static string Prefix(string packId) =>
        "pack-" + Convert.ToHexStringLower(SHA256.HashData(Encoding.UTF8.GetBytes(packId)))[..12] + "-";

    internal static PluginProfile Open(string dataRoot, string packId, string name, byte language)
    {
        if (name.Length is 0 or > 32 || !name.All(c => char.IsAsciiLetterOrDigit(c) || c == '-'))
            throw new ArgumentException("A profile name has up to 32 letters, digits and hyphens.", nameof(name));
        var id = Prefix(packId) + name;
        var profile = new PluginProfile(name, id, SimulationHost.ProfileDirectory(dataRoot, id), language);
        lock (SimulationHost.SimulationStateLock)
        {
            Directory.CreateDirectory(profile.UserData);
            ManagedProfiles.Mark(profile.Folder, packId);
            AtomicSaveCommitter.RecoverIfNeeded(profile.Folder);
            if (ManagedProfiles.RulesFor(profile.Folder) is null) profile.Rules = new PluginProfileRules();
        }
        return profile;
    }

    internal static IReadOnlyList<IPluginProfile> All(string dataRoot, string packId, byte language)
    {
        var profiles = SimulationHost.ProfilesDirectory(dataRoot);
        var prefix = Prefix(packId);
        return !Directory.Exists(profiles) ? [] : Directory.EnumerateDirectories(profiles, prefix + "*").Where(ManagedProfiles.IsManaged)
            .Select(folder => new PluginProfile(Path.GetFileName(folder)[prefix.Length..], Path.GetFileName(folder), folder, language)).ToArray();
    }

    public PluginProfileRules Rules
    {
        get => ManagedProfiles.RulesFor(Folder) ?? new PluginProfileRules();
        set => ManagedProfiles.SetRules(Folder, value ?? throw new ArgumentNullException(nameof(value)));
    }

    public bool SaveInProgress => Directory.Exists(Path.Combine(Folder, ".save-journal"));

    public void Commit(IReadOnlyDictionary<string, byte[]> writes, IReadOnlyCollection<string> deletes)
    {
        var stagedWrites = writes.Select(file => new AtomicSaveCommitter.StagedWrite(Inside(file.Key), file.Value)).ToList();
        var stagedDeletes = deletes.Select(Inside).ToArray();
        lock (SimulationHost.SimulationStateLock)
        {
            committing = true;
            try { AtomicSaveCommitter.Commit(Folder, stagedWrites, stagedDeletes); }
            finally { committing = false; }
        }
    }

    private string Inside(string path)
    {
        var root = Path.GetFullPath(Folder) + Path.DirectorySeparatorChar;
        var full = Path.GetFullPath(Path.Combine(root, path.Replace('/', Path.DirectorySeparatorChar)));
        return full.StartsWith(root, StringComparison.Ordinal) ? full : throw new ArgumentException($"{path} is outside the profile.");
    }

    public IReadOnlyList<PluginHousehold> Households()
    {
        try
        {
            var path = Path.Combine(UserData, "Neighborhood.iff");
            if (!File.Exists(path)) return [];
            var file = new IffFile(File.ReadAllBytes(path), path);
            var names = SimsSimulation.NeighborhoodExport.ReadFamilyStrings(file, language);
            return file.OfType(ResourceType.Parse("FAMI")).Where(chunk => chunk.Id != 0).Select(chunk => (chunk.Id, Family: Family.Read(file, chunk)))
                .Where(family => family.Family is { HouseNumber: > 0, Members.Count: > 0 })
                .Select(family => new PluginHousehold(family.Id, family.Family.HouseNumber, family.Family.Field0x13C, names.GetValueOrDefault(family.Id) ?? "")).ToArray();
        }
        catch (Exception error) when (error is IOException or InvalidDataException or ResourceFormatException) { return []; }
    }
}
