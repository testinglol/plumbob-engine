using SimsNative.Plugins;
using Image = SimsSDL.UI.OriginalGameplayOverlay.Image;
using Key = SimsSDL.LiveController.Key;
using Part = SimsSDL.UI.OriginalGameplayOverlay.Part;

namespace SimsSDL.Client;

/// <summary>Draws what sessions ask for. Text and colors are kept between frames, so redrawing the same thing is cheap.</summary>
internal sealed class PluginCanvas(SimsBitmapFont font, UIDevice device) : IPluginCanvas
{
    private readonly ClassicUi _ui = new(device, font);
    private readonly LruCache<PluginColor, Image?> _fills = new(64);
    private readonly LruCache<(string, int), string[]> _wrapped = new(256);
    private (string Text, Image Image)? _tooltip;
    private List<Part> _parts = [];
    private Func<int, CGRect?>? _houseRect;
    private CGSize _size;

    public double Width => _size.Width;
    public double Height => _size.Height;
    public bool OnLot { get; private set; }
    public PluginUiRect Free { get; private set; }
    public int LineHeight => font.LineHeight;

    /// <param name="top">Where the map's top bar ends. Ignored on a lot.</param>
    internal void Begin(CGSize size, bool onLot, double top, Func<int, CGRect?>? houseRect)
    {
        _parts = new List<Part>(64);
        _size = size;
        _houseRect = houseRect;
        OnLot = onLot;
        top = onLot ? OriginalGameplayLayout.Action(0).MaxY : Math.Ceiling(top);
        var bottom = onLot ? size.Height - OriginalSpeedControl.PanelHeight : size.Height;
        Free = new(0, top, size.Width, Math.Max(0, bottom - top));
    }

    internal IReadOnlyList<Part> End() => _parts;

    internal static CGRect Rect(PluginUiRect rect) => new(rect.X, rect.Y, rect.Width, rect.Height);
    private static (byte, byte, byte) Rgb(PluginColor color) => (color.R, color.G, color.B);

    public double TextWidth(string text) => font.TextWidth(text);

    public IReadOnlyList<string> Wrap(string text, double width)
    {
        var limit = Math.Max(1, (int)width);
        if (_wrapped.TryGetValue((text, limit), out var known) && known is not null) return known;
        var result = new List<string>();
        foreach (var line in font.WrappedLines(text, limit))
        {
            // The game's own wrapping leaves a long word on one line. Links would run off the edge.
            var rest = line;
            while (font.TextWidth(rest) > limit && rest.Length > 1)
            {
                var fits = 1;
                while (fits < rest.Length && font.TextWidth(rest[..(fits + 1)]) <= limit) fits++;
                if (char.IsHighSurrogate(rest[fits - 1]) && fits > 1) fits--;
                result.Add(rest[..fits]);
                rest = rest[fits..];
            }
            result.Add(rest);
        }
        return _wrapped[(text, limit)] = result.Count == 0 ? [""] : [.. result];
    }

    public void DrawText(string text, PluginUiRect area, PluginColor color, PluginTextAlign align, float opacity)
    {
        if (text.Length == 0) return;
        var part = _ui.Label(text, Rect(area), Rgb(color), right: align == PluginTextAlign.Right);
        if (align == PluginTextAlign.Center) part = new Part(part.Image, part.Rect with { X = Math.Floor(area.X + (area.Width - part.Rect.Width) / 2) });
        part.Opacity = opacity * color.A / 255f;
        _parts.Add(part);
    }

    public void Fill(PluginUiRect area, PluginColor color, float opacity)
    {
        if (!_fills.TryGetValue(color, out var fill) || fill is null)
        {
            byte Premultiplied(byte channel) => (byte)(channel * color.A / 255);
            _fills[color] = fill = new Image(new UITexture(1, 1, [Premultiplied(color.R), Premultiplied(color.G), Premultiplied(color.B), color.A]), new(1, 1));
        }
        _parts.Add(new Part(fill.Value, Rect(area)) { Opacity = opacity });
    }

    public void DrawPanel(PluginUiRect area) => _parts.Add(ClassicUi.Panel(Rect(area)));

    public void DrawButton(PluginUiRect area, string label, bool hovered, bool pressed, bool disabled)
    {
        var rect = Rect(area);
        pressed &= hovered;
        ClassicUi.DrawDialogButton(rect, ClassicUi.ButtonState(hovered, pressed, disabled), null, _parts.Add);
        var color = disabled ? SimsVectorUiKit.TextDialogDisabled : hovered ? SimsVectorUiKit.TextHover : SimsVectorUiKit.TextNormal;
        DrawText(label, pressed ? area with { X = area.X + 1, Y = area.Y + 1 } : area, new(color.R, color.G, color.B), PluginTextAlign.Center, 1);
    }

    public void DrawTextField(IPluginTextField field, PluginUiRect area, bool focused, string placeholder)
    {
        var rect = Rect(area);
        _parts.Add(new(ClassicUi.Well((int)rect.Width, (int)rect.Height), rect));
        if (field.Text.Length == 0 && !focused) _parts.Add(_ui.Label(placeholder, PluginTextField.TextArea(area), SimsVectorUiKit.TextMuted));
        else if (field is PluginTextField own) own.Editor.Draw(PluginTextField.TextArea(area), _parts.Add, focused);
    }

    public void DrawTooltip(string text, double x, double y)
    {
        if (_tooltip?.Text != text) _tooltip = (text, OriginalGameplayOverlay.CreateImage(device, PlacementTooltip.RasterizeHiDpi(text, font)));
        var image = _tooltip!.Value.Image;
        _parts.Add(new(image, PlacementTooltip.Rect(image.Size, new(x, y), _size)));
    }

    public PluginUiRect? HouseRect(int house) => _houseRect?.Invoke(house) is { } rect ? new(rect.X, rect.Y, rect.Width, rect.Height) : null;
}

internal sealed class PluginTextField(SimsBitmapFont font, UIDevice device, int maxLength) : IPluginTextField
{
    internal SingleLineEditor Editor { get; } = new(font, device, maxLength);

    internal static CGRect TextArea(PluginUiRect area) => PluginCanvas.Rect(area).InsetBy(7, 0);

    public string Text { get => Editor.Text; set => Editor.Reset(value); }
    public bool Dragging => Editor.Dragging;
    public void Insert(string text) => Editor.Insert(text);

    public bool Press(PluginKeyPress key)
    {
        if (PluginKeys.ToGame(key) is not { } pressed) return false;
        Editor.Handle(pressed, key.Shift, key.Shortcut);
        return true;
    }

    public void PointerDown(PluginUiPoint at, PluginUiRect area, bool extend) => Editor.Press(at.X, TextArea(area), extend);
    public void PointerMoved(PluginUiPoint at, PluginUiRect area) => Editor.Drag(at.X, TextArea(area), release: false);
    public void PointerUp(PluginUiPoint at, PluginUiRect area) => Editor.Drag(at.X, TextArea(area), release: true);
}

internal static class PluginKeys
{
    internal static PluginKeyPress FromGame(Key key, bool shift, bool shortcut, bool alt)
    {
        var (named, text) = key switch
        {
            Key.Escape => (PluginKey.Escape, ""),
            Key.Enter => (PluginKey.Enter, ""),
            Key.Backspace => (PluginKey.Backspace, ""),
            Key.Delete => (PluginKey.Delete, ""),
            Key.Tab => (PluginKey.Tab, ""),
            Key.Left => (PluginKey.Left, ""),
            Key.Right => (PluginKey.Right, ""),
            Key.Up => (PluginKey.Up, ""),
            Key.Down => (PluginKey.Down, ""),
            Key.PageUp => (PluginKey.PageUp, ""),
            Key.PageDown => (PluginKey.PageDown, ""),
            Key.Home => (PluginKey.Home, ""),
            Key.End => (PluginKey.End, ""),
            Key.Function function => (PluginKey.Function, function.Value.ToString(CultureInfo.InvariantCulture)),
            Key.Character character => (PluginKey.Character, character.Value),
            _ => (PluginKey.Character, ""),
        };
        return new(named, text, shift, shortcut, alt);
    }

    internal static Key? ToGame(PluginKeyPress key) => key.Key switch
    {
        PluginKey.Backspace => new Key.Backspace(),
        PluginKey.Delete => new Key.Delete(),
        PluginKey.Left => new Key.Left(),
        PluginKey.Right => new Key.Right(),
        PluginKey.Home => new Key.Home(),
        PluginKey.End => new Key.End(),
        PluginKey.Character when key.Shortcut => new Key.Character(key.Text),
        _ => null,
    };
}
