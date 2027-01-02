using System.Text.Json;
using System.Text.RegularExpressions;
using SimsNative.Plugins;

namespace Local.CcBrowser;

public sealed class CcBrowserPlugin : ISimsPlugin, IPluginBuyCatalogProvider
{
    private sealed record Configuration(
        string TabLabel = "Folders",
        string Hotkey = "f",
        bool HideFromStandardCatalog = false);

    private Configuration _config = new();
    private IPluginContext context = null!;
    private bool Thai => context?.LanguageCode == 19;

    public void Initialize(IPluginContext context)
    {
        this.context = context;
        try
        {
            var raw = context.ReadPluginData("cc-browser.json");
            var parsed = JsonSerializer.Deserialize<Configuration>(raw, new JsonSerializerOptions
            {
                PropertyNameCaseInsensitive = true,
            });
            if (parsed is not null)
                _config = parsed;
        }
        catch
        {
            _config = new Configuration();
        }
    }

    public PluginBuyCatalogView? GetBuyCatalogView(IReadOnlyList<PluginCatalogObject> objects)
    {
        var byFolder = new Dictionary<string, List<uint>>(StringComparer.OrdinalIgnoreCase);

        foreach (var obj in objects)
        {
            if (!obj.IsCustomContent)
                continue;

            var folder = ExtractFolderLabel(obj.SourcePath);
            if (!byFolder.TryGetValue(folder, out var list))
            {
                list = [];
                byFolder[folder] = list;
            }
            list.Add(obj.Guid);
        }

        var collections = byFolder
            .OrderBy(static kv => kv.Key, StringComparer.OrdinalIgnoreCase)
            .Select(kv => Collection(kv.Key.ToLowerInvariant(), FriendlyName(kv.Key), [.. kv.Value]))
            .ToList();
        if (collections.Count > 1)
            collections.Insert(0, Collection("*", Thai ? "คอนเทนต์กำหนดเองทั้งหมด" : "All custom content", [.. collections.SelectMany(static c => c.Guids)]));

        var tabLabel = string.IsNullOrWhiteSpace(_config.TabLabel) ? "Folders" : _config.TabLabel;
        if (Thai && tabLabel == "Folders") tabLabel = "โฟลเดอร์";
        return new PluginBuyCatalogView(
            TabId: "cc-folders",
            TabLabel: tabLabel,
            Hotkey: string.IsNullOrWhiteSpace(_config.Hotkey) ? "f" : _config.Hotkey,
            HideMatchedFromStandardCatalog: _config.HideFromStandardCatalog,
            Collections: [.. collections]);
    }

    private PluginBuyCollection Collection(string id, string label, uint[] guids) =>
        new(id, label, Thai ? $"{label} ({guids.Length} รายการ)" : $"{label} ({guids.Length} item{(guids.Length == 1 ? "" : "s")})", guids);

    private static string FriendlyName(string folder) =>
        string.Join(" / ", folder.Split('/', StringSplitOptions.RemoveEmptyEntries).Select(static part =>
            Regex.Replace(PackFolderName(part).Replace('_', ' '), @"(?<=[a-z])(?=[A-Z])|(?<=[A-Z])(?=[A-Z][a-z]{2,})|\s{2,}", " ").Trim()));

    private static string PackFolderName(string part) =>
        part.StartsWith("local.", StringComparison.OrdinalIgnoreCase) && part.Length > 6
            ? char.ToUpperInvariant(part[6]) + part[7..].Replace('-', ' ')
            : part;

    internal static string ExtractFolderLabel(string sourcePath)
    {
        if (string.IsNullOrWhiteSpace(sourcePath))
            return "Downloads";

        var normalized = sourcePath.Replace('\\', '/').TrimStart('/');
        var lastSlash = normalized.LastIndexOf('/');
        if (lastSlash <= 0)
            return "Downloads";

        var dir = normalized[..lastSlash];

        const string downloadsPrefix = "Downloads/";
        const string userObjectsPrefix = "GameData/UserObjects/";
        if (dir.StartsWith(downloadsPrefix, StringComparison.OrdinalIgnoreCase))
        {
            var sub = dir[downloadsPrefix.Length..].Trim('/');
            return string.IsNullOrEmpty(sub) ? "Downloads" : sub;
        }
        if (dir.StartsWith(userObjectsPrefix, StringComparison.OrdinalIgnoreCase))
        {
            var sub = dir[userObjectsPrefix.Length..].Trim('/');
            return string.IsNullOrEmpty(sub) ? "UserObjects" : sub;
        }
        if (dir.Equals("Downloads", StringComparison.OrdinalIgnoreCase))
            return "Downloads";
        if (dir.Equals("GameData/UserObjects", StringComparison.OrdinalIgnoreCase)
            || dir.Equals("UserObjects", StringComparison.OrdinalIgnoreCase))
            return "UserObjects";

        var idx = dir.IndexOf("/Downloads/", StringComparison.OrdinalIgnoreCase);
        if (idx >= 0)
        {
            var sub = dir[(idx + "/Downloads/".Length)..].Trim('/');
            return string.IsNullOrEmpty(sub) ? "Downloads" : sub;
        }

        return Path.GetFileName(dir);
    }
}
