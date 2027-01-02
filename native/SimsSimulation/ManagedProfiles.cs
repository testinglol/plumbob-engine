using System.Collections.Concurrent;
using System.Text.Json;
using SimsNative.Plugins;

namespace SimsSimulation;

/// <summary>Profiles that belong to a pack. Their contents must only change through play and the pack itself.</summary>
internal static class ManagedProfiles
{
    /// <summary>A file in the profile folder that names its pack. It counts even while the pack isn't running.</summary>
    internal const string MarkerName = "managed-profile.json";

    private static readonly ConcurrentDictionary<string, PluginProfileRules> Rules = new(StringComparer.Ordinal);

    internal static void SetRules(string profile, PluginProfileRules rules) => Rules[Key(profile)] = rules;

    /// <summary>What the player may do in a managed profile, or null when the profile is the player's own.</summary>
    internal static PluginProfileRules? RulesFor(string profile) => Rules.GetValueOrDefault(Key(profile));

    internal static bool IsManaged(string profile) => File.Exists(Path.Combine(profile, MarkerName));

    /// <summary>True when <paramref name="userData"/> is a neighborhood inside a managed profile.</summary>
    internal static bool IsManagedFolder(string userData) =>
        Path.GetDirectoryName(Path.TrimEndingDirectorySeparator(Path.GetFullPath(userData))) is { } profile && IsManaged(profile);

    internal static void Mark(string profile, string packId)
    {
        var path = Path.Combine(profile, MarkerName);
        if (!File.Exists(path)) File.WriteAllBytes(path, JsonSerializer.SerializeToUtf8Bytes(new { packId }));
    }

    private static string Key(string profile) => Path.TrimEndingDirectorySeparator(Path.GetFullPath(profile));

    /// <summary>Explains why a command is refused under these rules, or returns null when it's fine.</summary>
    internal static string? Refuse(this PluginProfileRules rules, string op, JsonElement request)
    {
        switch (op)
        {
            case "createHousehold" or "moveInFamily":
                return rules.EditsRefused;
            case "load" or "restoreBackup":
                return rules.LoadingRefused;
            case "editCharacter" or "setMotive" when !rules.AllowCheats:
                return rules.CheatsRefused;
            case "cheat" when !rules.AllowCheats && !IsHelp(request):
                return rules.CheatsRefused;
            case "neighborhood" when request.TryGetProperty("edit", out var edit) && edit.ValueKind == JsonValueKind.String && edit.GetString() is { Length: > 0 }:
                return rules.EditsRefused;
            case "neighborhood" when request.TryGetProperty("neighborhood", out var number) && number.ValueKind == JsonValueKind.Number && number.GetInt32() != 1:
                return "Leave this neighborhood before opening one of your own.";
            case "openLot" when request.TryGetProperty("moveInFamily", out var family) && family.ValueKind != JsonValueKind.Null:
                return rules.EditsRefused;
            case "openLot" when !request.TryGetProperty("house", out var house) || !house.TryGetInt16(out var requested) || requested != rules.OpenHouse:
                return rules.HouseRefused;
            default:
                return null;
        }
    }

    private static bool IsHelp(JsonElement request) =>
        request.TryGetProperty("code", out var code) && code.ValueKind == JsonValueKind.String &&
        code.GetString()?.Trim() is { } text && !text.Contains(';') &&
        (text.Equals("help", StringComparison.OrdinalIgnoreCase) || text.StartsWith("help ", StringComparison.OrdinalIgnoreCase));
}
