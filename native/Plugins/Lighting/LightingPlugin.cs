using System.Text.Json;
using SimsNative.Plugins;

namespace Local.Lighting;

public sealed class LightingPlugin : ISimsPlugin
{
    private const string PanelId = "lighting-settings";

    private const string LightingKey = "enabled";
    private const string ShadowsKey = "shadows";
    private const string AoKey = "ao";
    private const string AtmosphereKey = "atmosphere";
    private const string GrassKey = "grass3d";
    private const string CycleKey = "cycle";
    private const string DetailKey = "light-detail";
    private const string ChoicePrefix = "optIn.";

    private IPluginContext _context = null!;
    private string? _publishedPanelSignature;
    private string? _publishedClientSignature;

    public void Initialize(IPluginContext context)
    {
        _context = context;
        PublishPanel();
    }

    public byte[] SaveState() => [];

    public void LoadState(int savedStateVersion, byte[] data)
    {
        _publishedPanelSignature = null;
        _publishedClientSignature = null;
    }

    public void OnWorldLoaded() => SyncState();

    public void OnTick(long update) => SyncState();

    private bool Flag(string key) =>
        (!_context.NeighborhoodValues.TryGetValue(ChoicePrefix + key, out var choice)
            && !_context.NeighborhoodValues.TryGetValue(key, out choice))
        || !string.Equals(choice, "off", StringComparison.OrdinalIgnoreCase);

    private void Toggle(string key) =>
        _context.NeighborhoodValues[ChoicePrefix + key] = Flag(key) ? "off" : "on";

    // Screen pixels per light sample, or 0 to choose automatically.
    private int LightDetail
    {
        get => _context.NeighborhoodValues.TryGetValue(DetailKey, out var value) && int.TryParse(value, out int detail)
            ? Math.Clamp(detail, 0, 6)
            : 0;
        set => _context.NeighborhoodValues[DetailKey] = value.ToString();
    }

    private static bool TryParseDetail(string value, out int detail)
    {
        detail = 0;
        return value.Equals("auto", StringComparison.OrdinalIgnoreCase)
            || int.TryParse(value, out detail) && detail is >= 1 and <= 6;
    }

    public void OnPanelAction(string panelId, string action)
    {
        if (panelId != PanelId) return;
        switch (action)
        {
            case "toggle-enabled": Toggle(LightingKey); break;
            case "toggle-shadows": Toggle(ShadowsKey); break;
            case "toggle-ao": Toggle(AoKey); break;
            case "toggle-atmosphere": Toggle(AtmosphereKey); break;
            case "toggle-grass3d": Toggle(GrassKey); break;
            case "toggle-cycle": Toggle(CycleKey); break;
            default:
                if (!action.StartsWith("detail-", StringComparison.Ordinal) || !TryParseDetail(action["detail-".Length..], out int detail))
                    return;
                LightDetail = detail;
                break;
        }

        _publishedPanelSignature = null;
        _publishedClientSignature = null;
        SyncState();
    }

    public IReadOnlyList<string> CheatCommands => ["light_detail"];

    public string? OnCheat(string command, string[] args)
    {
        if (!string.Equals(command, "light_detail", StringComparison.OrdinalIgnoreCase))
            return null;
        if (args.Length != 1 || !TryParseDetail(args[0], out int detail))
            throw new ArgumentException("Usage: light_detail <1-6|auto>");
        LightDetail = detail;
        SyncState();
        bool thai = _context.LanguageCode == 19;
        return detail == 0
            ? thai ? "รายละเอียดแสง: อัตโนมัติ" : "Light detail: auto"
            : thai ? $"รายละเอียดแสง: {detail}" : $"Light detail: {detail}";
    }

    private void SyncState()
    {
        PublishPanel();
        PublishClientState();
    }

    private void PublishPanel()
    {
        var enabled = Flag(LightingKey);
        var shadows = Flag(ShadowsKey);
        var ao = Flag(AoKey);
        var cycle = Flag(CycleKey);
        var atmosphere = Flag(AtmosphereKey);
        var grass3d = Flag(GrassKey);
        var sig = $"{enabled}|{shadows}|{ao}|{cycle}|{atmosphere}|{grass3d}|{LightDetail}";
        if (_publishedPanelSignature == sig) return;
        _publishedPanelSignature = sig;
        _context.SetPanelValue(PanelId, "enabled", enabled ? "on" : "off");
        _context.SetPanelValue(PanelId, "shadows", shadows ? "on" : "off");
        _context.SetPanelValue(PanelId, "ao", ao ? "on" : "off");
        _context.SetPanelValue(PanelId, AtmosphereKey, atmosphere ? "on" : "off");
        _context.SetPanelValue(PanelId, GrassKey, grass3d ? "on" : "off");
        _context.SetPanelValue(PanelId, DetailKey, LightDetail == 0 ? "auto" : LightDetail.ToString());
        _context.SetPanelValue(PanelId, "cycle", cycle ? "on" : "off");
    }

    private void PublishClientState()
    {
        int house = 0;
        int minutes = 720;
        try
        {
            var sim = _context.Simulation;
            house = sim.House;
            minutes = sim.Hours * 60 + sim.Minutes;
        }
        catch
        {
        }

        bool enabled = Flag(LightingKey);
        bool shadows = Flag(ShadowsKey);
        bool ao = Flag(AoKey);
        bool cycle = Flag(CycleKey);
        var atmosphere = Flag(AtmosphereKey);
        var grass3d = Flag(GrassKey);
        int lightDetail = LightDetail;
        string sig = $"{house}|{minutes}|{enabled}|{shadows}|{ao}|{cycle}|{atmosphere}|{grass3d}|{lightDetail}";
        if (string.Equals(_publishedClientSignature, sig, StringComparison.Ordinal))
            return;
        _publishedClientSignature = sig;

        byte[] payload = JsonSerializer.SerializeToUtf8Bytes(new
        {
            house,
            minutes,
            enabled,
            shadows,
            ao,
            cycle,
            atmosphere,
            grass3d,
            lightDetail,
        });
        _context.PublishClientState(payload);
    }
}
