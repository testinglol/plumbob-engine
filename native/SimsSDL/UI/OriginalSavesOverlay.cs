using System.Diagnostics;
using System.Globalization;
using System.Numerics;
using SimsSDL.Client;

namespace SimsSDL.UI;

public sealed class OriginalSavesOverlay
{
    public abstract record Action
    {
        private protected Action() { }

        public sealed record Close : Action;
        public sealed record PlayNeighborhood(int Neighborhood) : Action;
        public sealed record RequestCreateNeighborhood : Action;
        public sealed record DuplicateNeighborhood(int SourceNeighborhood) : Action;
        public sealed record RequestRenameNeighborhood(int Neighborhood, string CurrentName) : Action;
        public sealed record RequestResetNeighborhood(int Neighborhood, string Name) : Action;
        public sealed record RequestDeleteNeighborhood(int Neighborhood, string Name) : Action;
    }

    private enum DeckButton
    {
        Cancel,
        Copy,
        Reset,
        Delete,
        Play,
    }

    private const int PanelW = 768;
    private const int PanelH = 468;

    private const int WellX = 16;
    private const int WellY = 46;
    private const int WellW = 736;
    private const int WellH = 342;

    private const int CardW = 214;
    private const int CardH = 316;
    private const double CardGap = 13.0;
    private const double CardY = 59.0;
    private const int MaxVisibleCards = 3;

    private const int MapFrameW = 190;
    private const int MapFrameH = 134;
    private const int MapBorderPx = 2;

    private const int PortraitFrameSize = 29;
    private const double PortraitGap = 3.0;
    private const int MaxCardPortraits = 6;

    private const double FontPaddingPx = 3.0;
    private static readonly (byte R, byte G, byte B) NormalTextColor = (195, 205, 205);
    private static readonly (byte R, byte G, byte B) HoverTextColor = (255, 255, 255);
    private static readonly (byte R, byte G, byte B) SelectedTextColor = (0, 255, 255);
    private static readonly (byte R, byte G, byte B) MutedTextColor = (142, 154, 192);
    private static readonly (byte R, byte G, byte B) SoftDetailColor = (172, 184, 214);
    private static readonly (byte R, byte G, byte B) DisabledTextColor = (108, 120, 152);

    private readonly GameContent _content;
    private readonly UIDevice _device;
    private readonly string _gameRoot;
    private readonly string _dataRoot;
    private readonly byte _language;
    private readonly bool _quickTips;

    private readonly SimsBitmapFont _font16;
    private readonly SimsBitmapFont _font12;
    private readonly SimsBitmapFont _font10;
    private readonly SimsBitmapFont _font09;
    private readonly SimsBitmapFont _tooltipFont;

    private readonly OriginalGameplayOverlay.Image _dimBackdrop;
    private readonly OriginalGameplayOverlay.Image _scrapLeft;
    private readonly OriginalGameplayOverlay.Image _scrapRight;
    private readonly OriginalGameplayOverlay.Image _classicPeopleTemplate;

    private OriginalGameplayOverlay.Image _panelBackground;
    private OriginalGameplayOverlay.Image _cardStrip;
    private OriginalGameplayOverlay.Image _portraitFrameStrip;
    private OriginalGameplayOverlay.Image _mapBorderNormal;
    private OriginalGameplayOverlay.Image _mapBorderHover;
    private OriginalGameplayOverlay.Image _mapBorderSelected;
    private OriginalGameplayOverlay.Image _currentBadgeBg;
    private OriginalGameplayOverlay.Image _newTownPreview;
    private OriginalGameplayOverlay.Image _screenTitle;
    private bool _builtSharp;

    private readonly Dictionary<(int W, int H, bool Highlighted), OriginalGameplayOverlay.Image> _winBtnCache = new();
    private readonly Dictionary<(string Text, byte R, byte G, byte B, int Tier), OriginalGameplayOverlay.Image> _textCache = new();
    private readonly Dictionary<string, OriginalGameplayOverlay.Image> _mapPreviewCache = new(StringComparer.Ordinal);
    private readonly Dictionary<string, IReadOnlyList<OriginalGameplayOverlay.Image>> _portraitCache = new(StringComparer.Ordinal);
    private readonly Dictionary<string, OriginalGameplayOverlay.Image> _tooltipCache = new(StringComparer.Ordinal);

    private string _profileId;
    private int _activeNeighborhood;
    private List<SaveManager.NeighborhoodSummary> _neighborhoods = [];

    private int _selectedNeighborhood;
    private int _carouselOffset;
    private int? _hoveredSlotIndex;
    private bool _hoveredTitle;
    private DeckButton? _hoveredButton;
    private DeckButton? _pressedButton;
    private int? _hoveredArrow;
    private int? _pressedArrow;

    private int? _lastClickedNeighborhood;
    private double _lastClickSeconds;

    private (string Text, CGPoint Anchor)? _activeTooltip;
    private double? _tooltipStartedAt;

    public bool EditingText => false;

    public OriginalSavesOverlay(
        GameContent content,
        UIDevice device,
        string gameRoot,
        string dataRoot,
        string activeProfileId,
        int currentNeighborhood,
        bool quickTips = true)
    {
        ArgumentNullException.ThrowIfNull(content);
        _content = content;
        _device = device;
        _gameRoot = gameRoot;
        _dataRoot = dataRoot;
        _language = (byte)content.Language.Code;
        _profileId = activeProfileId;
        _activeNeighborhood = Math.Max(1, currentNeighborhood);
        _selectedNeighborhood = _activeNeighborhood;
        _quickTips = quickTips;

        var fallback = new SimsBitmapFont(content.Read("UIGraphics/Fonts/variablesans_10.ffn"));
        _font16 = TryLoadFont(content, "UIGraphics/Fonts/variablesans_16.ffn") ?? fallback;
        _font12 = TryLoadFont(content, "UIGraphics/Fonts/variablesans_12.ffn") ?? fallback;
        _font10 = fallback;
        _font09 = TryLoadFont(content, "UIGraphics/Fonts/variablesans_09.ffn") ?? fallback;
        _tooltipFont = TryLoadFont(content, "UIGraphics/Fonts/variablesans_08.ffn") ?? _font09;

        _dimBackdrop = OriginalGameplayOverlay.CreateImage(device, 1, 1, [0, 4, 24, 138]);
        _scrapLeft = UploadBitmap(content, device, "UIGraphics/CPanel/Buttons/ScrapLeft.bmp");
        _scrapRight = UploadBitmap(content, device, "UIGraphics/CPanel/Buttons/ScrapRight.bmp");
        _classicPeopleTemplate = TryUploadBitmap(content, device, "UIGraphics/cpanel/People/PeopleTemplate.bmp")
                                 ?? TryUploadBitmap(content, device, "UIGraphics/CPanel/People/PeopleTemplate.bmp")
                                 ?? _dimBackdrop;

        _panelBackground = _dimBackdrop;
        _cardStrip = _dimBackdrop;
        _portraitFrameStrip = _dimBackdrop;
        _mapBorderNormal = _dimBackdrop;
        _mapBorderHover = _dimBackdrop;
        _mapBorderSelected = _dimBackdrop;
        _currentBadgeBg = _dimBackdrop;
        _newTownPreview = _dimBackdrop;
        _screenTitle = _dimBackdrop;

        RebuildChrome();
        Refresh(_profileId, _activeNeighborhood, focusNeighborhood: _activeNeighborhood);
    }

    public void Refresh(string profileId, int activeNeighborhood, int? focusNeighborhood = null)
    {
        _profileId = profileId;
        _activeNeighborhood = Math.Max(1, activeNeighborhood);
        _mapPreviewCache.Clear();
        _portraitCache.Clear();
        _activeTooltip = null;
        _tooltipStartedAt = null;
        _hoveredSlotIndex = null;
        _hoveredTitle = false;

        _neighborhoods = SaveManager.DiscoverNeighborhoods(
            _gameRoot,
            _dataRoot,
            _profileId,
            _activeNeighborhood,
            _language).ToList();

        int wanted = focusNeighborhood ?? _selectedNeighborhood;
        if (_neighborhoods.Any(n => n.Number == wanted))
            _selectedNeighborhood = wanted;
        else if (_neighborhoods.Any(n => n.Number == _activeNeighborhood))
            _selectedNeighborhood = _activeNeighborhood;
        else if (_neighborhoods.Count > 0)
            _selectedNeighborhood = _neighborhoods[0].Number;

        EnsureSelectedVisible();
    }

    public void ClearTextCaches()
    {
        _textCache.Clear();
        _winBtnCache.Clear();
        _tooltipCache.Clear();
        RebuildChrome();
    }

    public IReadOnlyList<(string Label, CGRect Rect)> Controls(CGSize canvas, float uiScale = 1f)
    {
        var (left, top, factor) = Transform(canvas, uiScale);
        CGRect Screen(CGRect r) => new(left + r.MinX * factor, top + r.MinY * factor, r.Width * factor, r.Height * factor);

        var list = new List<(string Label, CGRect Rect)>();
        int total = TotalItems();
        int visibleCount = VisibleCardCount();
        for (int slot = 0; slot < visibleCount; slot++)
        {
            int idx = _carouselOffset + slot;
            if (idx < 0 || idx >= total)
                continue;

            var cRect = CardRectForSlot(slot, visibleCount);
            if (idx < _neighborhoods.Count)
            {
                var ngh = _neighborhoods[idx];
                list.Add(($"Rename {ngh.Name}", Screen(TitleHitRect(cRect))));
                list.Add(($"Select {ngh.Name}", Screen(new CGRect(cRect.X, cRect.Y, cRect.Width, 148))));
            }
            else
            {
                list.Add(("New Neighborhood", Screen(cRect)));
            }
        }

        if (total > MaxVisibleCards)
        {
            if (CanScrollLeft)
                list.Add(("Previous Neighborhoods", Screen(LeftArrowRect())));
            if (CanScrollRight)
                list.Add(("Next Neighborhoods", Screen(RightArrowRect())));
        }

        foreach (var spec in ActiveDeckButtons())
        {
            list.Add((spec.Label, Screen(spec.Rect)));
        }

        return list;
    }

    public void Hover(CGPoint point, CGSize canvas, float uiScale = 1f)
    {
        var local = Logical(point, canvas, uiScale);
        _hoveredSlotIndex = null;
        _hoveredTitle = false;
        _hoveredButton = null;
        _hoveredArrow = null;

        string? tip = null;
        CGPoint tipAnchor = CGPoint.Zero;

        int total = TotalItems();
        int visibleCount = VisibleCardCount();
        for (int slot = 0; slot < visibleCount; slot++)
        {
            int idx = _carouselOffset + slot;
            if (idx < 0 || idx >= total)
                continue;
            var cRect = CardRectForSlot(slot, visibleCount);
            if (!cRect.Contains(local))
                continue;

            _hoveredSlotIndex = idx;
            if (idx < _neighborhoods.Count && TitleHitRect(cRect).Contains(local))
            {
                _hoveredTitle = true;
                tip = "Click to Rename";
                tipAnchor = new CGPoint(cRect.MidX, cRect.Y + 150);
            }
            else if (idx == _neighborhoods.Count)
            {
                tip = "Create New Neighborhood";
                tipAnchor = new CGPoint(cRect.MidX, cRect.MinY);
            }
            break;
        }

        if (total > MaxVisibleCards)
        {
            var lRect = LeftArrowRect();
            var rRect = RightArrowRect();
            if (CanScrollLeft && lRect.Contains(local))
            {
                _hoveredArrow = -1;
                tip = "Previous Neighborhoods";
                tipAnchor = new CGPoint(lRect.MidX, lRect.MinY);
            }
            else if (CanScrollRight && rRect.Contains(local))
            {
                _hoveredArrow = 1;
                tip = "Next Neighborhoods";
                tipAnchor = new CGPoint(rRect.MidX, rRect.MinY);
            }
        }

        foreach (var spec in ActiveDeckButtons())
        {
            if (spec.Rect.Contains(local))
            {
                if (spec.Enabled)
                    _hoveredButton = spec.Id;
                tip = spec.Tooltip;
                tipAnchor = new CGPoint(spec.Rect.MidX, spec.Rect.MinY);
                break;
            }
        }

        SetActiveTooltip(tip, tipAnchor);
    }

    public void ScrollWheel(double notches)
    {
        int total = TotalItems();
        if (total <= MaxVisibleCards || Math.Abs(notches) < 0.01)
            return;

        int delta = notches > 0 ? -1 : 1;
        _carouselOffset = Math.Clamp(_carouselOffset + delta, 0, Math.Max(0, total - MaxVisibleCards));
    }

    public void TextInput(string text)
    {
        _ = text;
    }

    public Action? KeyPress(bool isUp, bool isDown, bool isEnter, bool isEscape, bool isBackspace = false)
    {
        if (isEscape)
            return new Action.Close();

        if (isBackspace && SelectedItem() is { } delTarget && _neighborhoods.Count > 1)
            return new Action.RequestDeleteNeighborhood(delTarget.Number, delTarget.Name);

        if ((isUp || isDown) && _neighborhoods.Count > 0)
        {
            int cur = _neighborhoods.FindIndex(n => n.Number == _selectedNeighborhood);
            int next = cur < 0 ? 0 : Math.Clamp(cur + (isUp ? -1 : 1), 0, _neighborhoods.Count - 1);
            _selectedNeighborhood = _neighborhoods[next].Number;
            EnsureSelectedVisible();
            return null;
        }

        if (isEnter && SelectedItem() is { } chosen)
        {
            return chosen.IsActive ? new Action.Close() : new Action.PlayNeighborhood(chosen.Number);
        }

        return null;
    }

    public bool PointerDown(CGPoint point, CGSize canvas, float uiScale = 1f)
    {
        var local = Logical(point, canvas, uiScale);
        _pressedButton = null;
        _pressedArrow = null;

        if (TotalItems() > MaxVisibleCards)
        {
            if (CanScrollLeft && LeftArrowRect().Contains(local))
            {
                _pressedArrow = -1;
                return false;
            }
            if (CanScrollRight && RightArrowRect().Contains(local))
            {
                _pressedArrow = 1;
                return false;
            }
        }

        foreach (var spec in ActiveDeckButtons())
        {
            if (spec.Enabled && spec.Rect.Contains(local))
            {
                _pressedButton = spec.Id;
                break;
            }
        }

        return false;
    }

    public void PointerDragged(CGPoint point, CGSize canvas, float uiScale = 1f)
    {
        Hover(point, canvas, uiScale);
    }

    public void PointerReleased(CGPoint point, CGSize canvas, float uiScale = 1f)
    {
        _pressedButton = null;
        _pressedArrow = null;
        Hover(point, canvas, uiScale);
    }

    public Action? Click(CGPoint point, CGSize canvas, float uiScale = 1f)
    {
        _pressedButton = null;
        _pressedArrow = null;
        var local = Logical(point, canvas, uiScale);

        if (local.X < 0 || local.X > PanelW || local.Y < 0 || local.Y > PanelH)
            return new Action.Close();

        int total = TotalItems();
        if (total > MaxVisibleCards)
        {
            if (CanScrollLeft && LeftArrowRect().Contains(local))
            {
                _carouselOffset = Math.Max(0, _carouselOffset - 1);
                return null;
            }
            if (CanScrollRight && RightArrowRect().Contains(local))
            {
                _carouselOffset = Math.Min(Math.Max(0, total - MaxVisibleCards), _carouselOffset + 1);
                return null;
            }
        }

        int visibleCount = VisibleCardCount();
        for (int slot = 0; slot < visibleCount; slot++)
        {
            int idx = _carouselOffset + slot;
            if (idx < 0 || idx >= total)
                continue;
            var cRect = CardRectForSlot(slot, visibleCount);
            if (!cRect.Contains(local))
                continue;

            if (idx == _neighborhoods.Count)
                return new Action.RequestCreateNeighborhood();

            var clicked = _neighborhoods[idx];
            if (TitleHitRect(cRect).Contains(local))
            {
                _selectedNeighborhood = clicked.Number;
                return new Action.RequestRenameNeighborhood(clicked.Number, clicked.Name);
            }

            double now = MonotonicNowSeconds();
            bool isDoubleClick = _lastClickedNeighborhood == clicked.Number && (now - _lastClickSeconds) <= 0.45;
            _selectedNeighborhood = clicked.Number;
            _lastClickedNeighborhood = clicked.Number;
            _lastClickSeconds = now;

            if (isDoubleClick)
                return clicked.IsActive ? new Action.Close() : new Action.PlayNeighborhood(clicked.Number);
            return null;
        }

        foreach (var spec in ActiveDeckButtons())
        {
            if (!spec.Enabled || !spec.Rect.Contains(local))
                continue;

            var selected = SelectedItem();
            switch (spec.Id)
            {
                case DeckButton.Cancel:
                    return new Action.Close();

                case DeckButton.Copy:
                    return selected is not null && _neighborhoods.Count < SimsSimulation.Neighborhoods.Maximum
                        ? new Action.DuplicateNeighborhood(selected.Number)
                        : null;

                case DeckButton.Reset:
                    return selected is not null ? new Action.RequestResetNeighborhood(selected.Number, selected.Name) : null;

                case DeckButton.Delete:
                    return selected is not null && _neighborhoods.Count > 1
                        ? new Action.RequestDeleteNeighborhood(selected.Number, selected.Name)
                        : null;

                case DeckButton.Play:
                    if (selected is null)
                        return null;
                    return selected.IsActive ? new Action.Close() : new Action.PlayNeighborhood(selected.Number);
            }
        }

        return null;
    }

    public void ClearHover()
    {
        _hoveredSlotIndex = null;
        _hoveredTitle = false;
        _hoveredButton = null;
        _pressedButton = null;
        _hoveredArrow = null;
        _pressedArrow = null;
        _activeTooltip = null;
        _tooltipStartedAt = null;
    }

    public IReadOnlyList<OriginalNeighborhoodOverlay.DrawItem> DrawItems(CGSize canvas, float uiScale = 1f, bool suppressTooltips = false)
    {
        if (suppressTooltips)
            ClearHover();

        if (_builtSharp != SimsBitmapFont.SharpTextEnabled)
            ClearTextCaches();

        var (left, top, factor) = Transform(canvas, uiScale);
        CGRect Screen(CGRect r) => new(left + r.MinX * factor, top + r.MinY * factor, r.Width * factor, r.Height * factor);
        var whole = new Vector4(0f, 0f, 1f, 1f);

        var items = new List<OriginalNeighborhoodOverlay.DrawItem>(96)
        {
            new(_dimBackdrop, new CGRect(0.0, 0.0, canvas.Width, canvas.Height), uv: whole),
            new(_panelBackground, Screen(new CGRect(0.0, 0.0, PanelW, PanelH)), uv: whole),
            new(_screenTitle, Screen(new CGRect((PanelW - _screenTitle.Size.Width) * 0.5, 11.0 - FontPaddingPx, _screenTitle.Size.Width, _screenTitle.Size.Height)), uv: whole),
        };

        int total = TotalItems();
        if (total > MaxVisibleCards)
        {
            int leftFrame = MaxisButtonFrame(CanScrollLeft, _hoveredArrow == -1, _pressedArrow == -1);
            items.Add(new OriginalNeighborhoodOverlay.DrawItem(
                _scrapLeft,
                Screen(LeftArrowRect()),
                uv: new Vector4(leftFrame * 0.25f, 0f, 0.25f, 1f)));

            int rightFrame = MaxisButtonFrame(CanScrollRight, _hoveredArrow == 1, _pressedArrow == 1);
            items.Add(new OriginalNeighborhoodOverlay.DrawItem(
                _scrapRight,
                Screen(RightArrowRect()),
                uv: new Vector4(rightFrame * 0.25f, 0f, 0.25f, 1f)));
        }

        int visibleCount = VisibleCardCount();
        for (int slot = 0; slot < visibleCount; slot++)
        {
            int idx = _carouselOffset + slot;
            if (idx < 0 || idx >= total)
                continue;

            var cardRect = CardRectForSlot(slot, visibleCount);
            if (idx < _neighborhoods.Count)
                DrawNeighborhoodPostcard(items, _neighborhoods[idx], idx, cardRect, Screen);
            else
                DrawNewNeighborhoodPostcard(items, idx, cardRect, Screen);
        }

        foreach (var spec in ActiveDeckButtons())
        {
            bool hovered = _hoveredButton == spec.Id;
            bool pressed = _pressedButton == spec.Id;
            DrawDeckButton(items, spec.Label, spec.Rect, spec.Enabled, hovered, pressed, spec.Highlighted, Screen);
        }

        if (!suppressTooltips)
            AppendTooltipItem(canvas, left, top, factor, uiScale, items);
        return items;
    }

    private void DrawNeighborhoodPostcard(
        List<OriginalNeighborhoodOverlay.DrawItem> items,
        SaveManager.NeighborhoodSummary ngh,
        int itemIndex,
        CGRect cardRect,
        Func<CGRect, CGRect> screen)
    {
        var whole = new Vector4(0f, 0f, 1f, 1f);
        bool isSelected = ngh.Number == _selectedNeighborhood;
        bool isHovered = _hoveredSlotIndex == itemIndex;

        float cardState = isSelected ? 2f : isHovered ? 1f : 0f;
        items.Add(new OriginalNeighborhoodOverlay.DrawItem(
            _cardStrip,
            screen(cardRect),
            uv: new Vector4(0f, cardState / 3f, 1f, 1f / 3f)));

        double mapX = cardRect.X + (CardW - MapFrameW) * 0.5;
        double mapY = cardRect.Y + 11.0;
        var borderImg = isSelected ? _mapBorderSelected : isHovered ? _mapBorderHover : _mapBorderNormal;
        items.Add(new OriginalNeighborhoodOverlay.DrawItem(
            borderImg,
            screen(new CGRect(mapX, mapY, MapFrameW, MapFrameH)),
            uv: whole));

        if (GetOrBuildMapPreview(ngh) is { } previewImg)
        {
            items.Add(new OriginalNeighborhoodOverlay.DrawItem(
                previewImg,
                screen(new CGRect(mapX + MapBorderPx, mapY + MapBorderPx, MapFrameW - MapBorderPx * 2, MapFrameH - MapBorderPx * 2)),
                uv: whole));
        }

        if (ngh.IsActive)
        {
            var badgeText = GetText("CURRENT", _tooltipFont, SelectedTextColor, tier: 0);
            double bw = Math.Max(54.0, Math.Ceiling(badgeText.Size.Width) + 12.0);
            double bh = 16.0;
            double bx = mapX + MapFrameW - MapBorderPx - bw - 5.0;
            double by = mapY + MapBorderPx + 5.0;
            items.Add(new OriginalNeighborhoodOverlay.DrawItem(
                _currentBadgeBg,
                screen(new CGRect(bx, by, bw, bh)),
                uv: whole));
            items.Add(new OriginalNeighborhoodOverlay.DrawItem(
                badgeText,
                screen(new CGRect(bx + (bw - badgeText.Size.Width) * 0.5, by + (bh - badgeText.Size.Height) * 0.5 - 1.0, badgeText.Size.Width, badgeText.Size.Height)),
                uv: whole));
        }

        bool titleHot = isHovered && _hoveredTitle;
        var titleColor = titleHot ? HoverTextColor : isSelected ? SelectedTextColor : isHovered ? HoverTextColor : NormalTextColor;
        string clippedName = Ellipsize(ngh.Name, _font12, CardW - 24);
        var nameImg = GetText(clippedName, _font12, titleColor, tier: 2);
        items.Add(new OriginalNeighborhoodOverlay.DrawItem(
            nameImg,
            screen(new CGRect(cardRect.MidX - nameImg.Size.Width * 0.5, cardRect.Y + 153.0 - FontPaddingPx, nameImg.Size.Width, nameImg.Size.Height)),
            uv: whole));

        string popLine;
        if (ngh.FamilyCount == 0)
        {
            popLine = "Empty Town";
        }
        else
        {
            string famWord = ngh.FamilyCount == 1 ? "1 Family" : $"{ngh.FamilyCount.ToString(CultureInfo.InvariantCulture)} Families";
            string simWord = ngh.SimCount == 1 ? "1 Sim" : $"{ngh.SimCount.ToString(CultureInfo.InvariantCulture)} Sims";
            popLine = ngh.SimCount > 0 ? $"{famWord} · {simWord}" : famWord;
        }

        var popColor = isSelected ? HoverTextColor : ngh.FamilyCount == 0 ? MutedTextColor : NormalTextColor;
        var popImg = GetText(popLine, _font10, popColor, tier: 1);
        items.Add(new OriginalNeighborhoodOverlay.DrawItem(
            popImg,
            screen(new CGRect(cardRect.MidX - popImg.Size.Width * 0.5, cardRect.Y + 175.0 - FontPaddingPx, popImg.Size.Width, popImg.Size.Height)),
            uv: whole));

        string timeText = FormatLastPlayed(ngh.LastModifiedUtc, ngh.HasSavedLots);
        var timeColor = isSelected ? SoftDetailColor : MutedTextColor;
        var timeImg = GetText(timeText, _font09, timeColor, tier: 0);
        items.Add(new OriginalNeighborhoodOverlay.DrawItem(
            timeImg,
            screen(new CGRect(cardRect.MidX - timeImg.Size.Width * 0.5, cardRect.Y + 193.0 - FontPaddingPx, timeImg.Size.Width, timeImg.Size.Height)),
            uv: whole));

        var portraits = GetOrLoadPortraits(ngh);
        if (portraits.Count > 0)
        {
            bool hasOverflow = ngh.SimCount > MaxCardPortraits && portraits.Count >= MaxCardPortraits;
            int portraitSlots = Math.Min(MaxCardPortraits, hasOverflow ? MaxCardPortraits : portraits.Count);
            int faceCount = hasOverflow ? MaxCardPortraits - 1 : portraitSlots;

            double stripW = portraitSlots * PortraitFrameSize + Math.Max(0, portraitSlots - 1) * PortraitGap;
            double startX = Math.Round(cardRect.MidX - stripW * 0.5);
            double frameY = cardRect.Y + 215.0;
            float tplFrame = isSelected ? 1f : isHovered ? 2f : 0f;

            for (int p = 0; p < portraitSlots; p++)
            {
                var fRect = new CGRect(startX + p * (PortraitFrameSize + PortraitGap), frameY, PortraitFrameSize, PortraitFrameSize);
                items.Add(new OriginalNeighborhoodOverlay.DrawItem(
                    _portraitFrameStrip,
                    screen(fRect),
                    uv: new Vector4(tplFrame * 0.25f, 0f, 0.25f, 1f)));

                if (p < faceCount)
                {
                    var face = portraits[p];
                    double maxInner = PortraitFrameSize - 4.0;
                    double scaleFit = Math.Min(1.0, Math.Min(maxInner / Math.Max(1.0, face.Size.Width), maxInner / Math.Max(1.0, face.Size.Height)));
                    double fw = Math.Round(face.Size.Width * scaleFit);
                    double fh = Math.Round(face.Size.Height * scaleFit);
                    var faceRect = new CGRect(
                        fRect.MinX + Math.Floor((fRect.Width - fw) * 0.5),
                        fRect.MinY + Math.Floor((fRect.Height - fh) * 0.5),
                        fw,
                        fh);
                    items.Add(new OriginalNeighborhoodOverlay.DrawItem(face, screen(faceRect), uv: whole));
                }
                else
                {
                    int extra = Math.Max(1, ngh.SimCount - faceCount);
                    var plusImg = GetText($"+{extra.ToString(CultureInfo.InvariantCulture)}", _font09, isSelected ? SelectedTextColor : HoverTextColor, tier: 0);
                    items.Add(new OriginalNeighborhoodOverlay.DrawItem(
                        plusImg,
                        screen(new CGRect(fRect.MidX - plusImg.Size.Width * 0.5, fRect.MidY - plusImg.Size.Height * 0.5, plusImg.Size.Width, plusImg.Size.Height)),
                        uv: whole));
                }
            }
        }
        else
        {
            var emptyHint = GetText("Ready for new Sims", _font09, isSelected ? SoftDetailColor : MutedTextColor, tier: 0);
            items.Add(new OriginalNeighborhoodOverlay.DrawItem(
                emptyHint,
                screen(new CGRect(cardRect.MidX - emptyHint.Size.Width * 0.5, cardRect.Y + 224.0 - FontPaddingPx, emptyHint.Size.Width, emptyHint.Size.Height)),
                uv: whole));
        }

        var familyLines = FormatFamilyNameLines(ngh.FamilyNames, _font09, MapFrameW - 4);
        var famColor = isSelected ? HoverTextColor : NormalTextColor;
        for (int lineIdx = 0; lineIdx < familyLines.Count; lineIdx++)
        {
            var lineImg = GetText(familyLines[lineIdx], _font09, famColor, tier: 0);
            double ly = cardRect.Y + 256.0 + lineIdx * 16.0 - FontPaddingPx;
            items.Add(new OriginalNeighborhoodOverlay.DrawItem(
                lineImg,
                screen(new CGRect(cardRect.MidX - lineImg.Size.Width * 0.5, ly, lineImg.Size.Width, lineImg.Size.Height)),
                uv: whole));
        }
    }

    private void DrawNewNeighborhoodPostcard(
        List<OriginalNeighborhoodOverlay.DrawItem> items,
        int itemIndex,
        CGRect cardRect,
        Func<CGRect, CGRect> screen)
    {
        var whole = new Vector4(0f, 0f, 1f, 1f);
        bool isHovered = _hoveredSlotIndex == itemIndex;
        float cardState = isHovered ? 1f : 0f;

        items.Add(new OriginalNeighborhoodOverlay.DrawItem(
            _cardStrip,
            screen(cardRect),
            uv: new Vector4(0f, cardState / 3f, 1f, 1f / 3f)));

        double mapX = cardRect.X + (CardW - MapFrameW) * 0.5;
        double mapY = cardRect.Y + 11.0;
        var borderImg = isHovered ? _mapBorderHover : _mapBorderNormal;
        items.Add(new OriginalNeighborhoodOverlay.DrawItem(
            borderImg,
            screen(new CGRect(mapX, mapY, MapFrameW, MapFrameH)),
            uv: whole));

        items.Add(new OriginalNeighborhoodOverlay.DrawItem(
            _newTownPreview,
            screen(new CGRect(mapX + MapBorderPx, mapY + MapBorderPx, MapFrameW - MapBorderPx * 2, MapFrameH - MapBorderPx * 2)),
            uv: whole));

        var titleColor = isHovered ? HoverTextColor : NormalTextColor;
        var nameImg = GetText("New Neighborhood", _font12, titleColor, tier: 2);
        items.Add(new OriginalNeighborhoodOverlay.DrawItem(
            nameImg,
            screen(new CGRect(cardRect.MidX - nameImg.Size.Width * 0.5, cardRect.Y + 158.0 - FontPaddingPx, nameImg.Size.Width, nameImg.Size.Height)),
            uv: whole));

        var subImg = GetText("Create a fresh town", _font10, isHovered ? SelectedTextColor : SoftDetailColor, tier: 1);
        items.Add(new OriginalNeighborhoodOverlay.DrawItem(
            subImg,
            screen(new CGRect(cardRect.MidX - subImg.Size.Width * 0.5, cardRect.Y + 182.0 - FontPaddingPx, subImg.Size.Width, subImg.Size.Height)),
            uv: whole));

        string[] descLines = ["Start with classic families", "or build from an empty map"];
        for (int i = 0; i < descLines.Length; i++)
        {
            var descImg = GetText(descLines[i], _font09, isHovered ? NormalTextColor : MutedTextColor, tier: 0);
            items.Add(new OriginalNeighborhoodOverlay.DrawItem(
                descImg,
                screen(new CGRect(cardRect.MidX - descImg.Size.Width * 0.5, cardRect.Y + 224.0 + i * 17.0 - FontPaddingPx, descImg.Size.Width, descImg.Size.Height)),
                uv: whole));
        }
    }

    private IEnumerable<(DeckButton Id, string Label, string Tooltip, CGRect Rect, bool Highlighted, bool Enabled)> ActiveDeckButtons()
    {
        const double y = 401.0;
        const double h = 48.0;
        yield return (DeckButton.Cancel, "Cancel", "Back to Neighborhood", new CGRect(20, y, 104, h), false, true);

        if (SelectedItem() is null)
            yield break;

        bool canCopy = _neighborhoods.Count < SimsSimulation.Neighborhoods.Maximum;
        if (_neighborhoods.Count > 1)
        {
            yield return (DeckButton.Copy, "Copy", "Duplicate Selected Neighborhood", new CGRect(332, y, 96, h), false, canCopy);
            yield return (DeckButton.Reset, "Reset", "Reset Selected Neighborhood", new CGRect(436, y, 96, h), false, true);
            yield return (DeckButton.Delete, "Delete", "Delete Selected Neighborhood", new CGRect(540, y, 96, h), false, true);
            yield return (DeckButton.Play, "Play", "Load Selected Neighborhood", new CGRect(644, y, 104, h), true, true);
        }
        else
        {
            yield return (DeckButton.Copy, "Copy", "Duplicate Selected Neighborhood", new CGRect(436, y, 96, h), false, canCopy);
            yield return (DeckButton.Reset, "Reset", "Reset Selected Neighborhood", new CGRect(540, y, 96, h), false, true);
            yield return (DeckButton.Play, "Play", "Load Selected Neighborhood", new CGRect(644, y, 104, h), true, true);
        }
    }

    private void RebuildChrome()
    {
        bool sharp = SimsBitmapFont.SharpTextEnabled;
        _builtSharp = sharp;
        int s = sharp ? 3 : 1;

        int pw = PanelW * s;
        int ph = PanelH * s;

        var fullFrame = SimsVectorUiKit.RenderPanelFrame(PanelW, PanelH, s);
        byte[] rgba = new byte[pw * ph * 4];
        int padPx = 8 * s;
        for (int py = 0; py < ph; py++)
        {
            Buffer.BlockCopy(
                fullFrame.Rgba,
                ((py + padPx) * fullFrame.PixelWidth + padPx) * 4,
                rgba,
                py * pw * 4,
                pw * 4);
        }

        var well = SimsVectorUiKit.RenderRecessedWell(WellW, WellH, cornerR: 7.5f, scale: s);
        AlphaBlit(rgba, pw, ph, well.Rgba, well.PixelWidth, well.PixelHeight, WellX * s, WellY * s);
        _panelBackground = OriginalGameplayOverlay.CreateImage(_device, pw, ph, rgba, new CGSize(PanelW, PanelH));

        int uiScale = sharp ? 4 : 1;
        _cardStrip = SimsVectorUiKit.ToOverlayImage(SimsVectorUiKit.RenderListRowStrip(CardW, CardH, scale: Math.Min(3, uiScale)));
        _portraitFrameStrip = sharp
            ? SimsVectorUiKit.ToOverlayImage(SimsVectorUiKit.RenderPeopleTemplateStrip(PortraitFrameSize, scale: 4))
            : _classicPeopleTemplate;
        _mapBorderNormal = BuildRoundedMapFrame(MapFrameW, MapFrameH, uiScale, (132, 138, 170));
        _mapBorderHover = BuildRoundedMapFrame(MapFrameW, MapFrameH, uiScale, (242, 242, 245));
        _mapBorderSelected = BuildRoundedMapFrame(MapFrameW, MapFrameH, uiScale, (0, 242, 245));
        _currentBadgeBg = BuildCurrentBadgePill(uiScale);
        _newTownPreview = BuildNewTownPostcardPreview(MapFrameW - MapBorderPx * 2, MapFrameH - MapBorderPx * 2);
        _screenTitle = GetText("SELECT A NEIGHBORHOOD", _font16, NormalTextColor, tier: 3);
    }

    private OriginalGameplayOverlay.Image BuildCurrentBadgePill(int scale)
    {
        const int w1x = 64;
        const int h1x = 16;
        int pw = w1x * scale;
        int ph = h1x * scale;
        byte[] rgba = new byte[pw * ph * 4];
        float inv = 1f / scale;
        float hw = w1x * 0.5f;
        float hh = h1x * 0.5f;
        const float r = 7.5f;

        for (int py = 0; py < ph; py++)
        {
            float qy = MathF.Abs((py + 0.5f) * inv - hh) - (hh - r);
            for (int px = 0; px < pw; px++)
            {
                float qx = MathF.Abs((px + 0.5f) * inv - hw) - (hw - r);
                float d = MathF.Sqrt(MathF.Max(qx, 0f) * MathF.Max(qx, 0f) + MathF.Max(qy, 0f) * MathF.Max(qy, 0f))
                          + MathF.Min(MathF.Max(qx, qy), 0f) - r;
                float cov = Math.Clamp(0.5f - d * scale, 0f, 1f);
                if (cov <= 0.001f)
                    continue;

                float border = Math.Clamp((d + 1.25f) * scale + 0.5f, 0f, 1f);
                byte cr = (byte)Math.Clamp((int)MathF.Round(2f * (1f - border) + 0f * border), 0, 255);
                byte cg = (byte)Math.Clamp((int)MathF.Round(12f * (1f - border) + 225f * border), 0, 255);
                byte cb = (byte)Math.Clamp((int)MathF.Round(78f * (1f - border) + 235f * border), 0, 255);
                byte ca = (byte)Math.Clamp((int)MathF.Round(cov * (224f + 31f * border)), 0, 255);

                int idx = (py * pw + px) * 4;
                rgba[idx] = cr;
                rgba[idx + 1] = cg;
                rgba[idx + 2] = cb;
                rgba[idx + 3] = ca;
            }
        }

        return OriginalGameplayOverlay.CreateImage(_device, pw, ph, rgba, new CGSize(w1x, h1x));
    }

    private OriginalGameplayOverlay.Image BuildNewTownPostcardPreview(int w1x, int h1x)
    {
        int outW = w1x * 2;
        int outH = h1x * 2;
        byte[]? baseRgba = null;
        try
        {
            bool unleashed = Directory.Exists(Path.Combine(_gameRoot, "ExpansionPack5"));
            string bgRes = unleashed ? "UIGraphics/Community/NScreen_unleashed.bmp" : "UIGraphics/Nbhd/NScreen.BMP";
            var mapBmp = new SimsBitmap(_content.Read(bgRes));
            if (mapBmp.Width >= 64 && mapBmp.Height >= 64)
            {
                baseRgba = new byte[outW * outH * 4];
                int cropW = unleashed ? 420 : mapBmp.Width - 48;
                int cropH = (int)Math.Round(cropW * (h1x / (double)w1x));
                int cropX = unleashed ? Math.Clamp(592 - cropW / 2, 0, mapBmp.Width - cropW) : 24;
                int cropY = unleashed ? Math.Clamp(192 - cropH / 2, 36, mapBmp.Height - cropH) : 44;

                for (int oy = 0; oy < outH; oy++)
                {
                    int sy = Math.Clamp(cropY + oy * cropH / outH, 0, mapBmp.Height - 1);
                    for (int ox = 0; ox < outW; ox++)
                    {
                        int sx = Math.Clamp(cropX + ox * cropW / outW, 0, mapBmp.Width - 1);
                        int si = (sy * mapBmp.Width + sx) * 4;
                        int di = (oy * outW + ox) * 4;
                        baseRgba[di] = (byte)(mapBmp.Rgba[si] * 48 / 100);
                        baseRgba[di + 1] = (byte)(mapBmp.Rgba[si + 1] * 52 / 100);
                        baseRgba[di + 2] = (byte)Math.Min(255, mapBmp.Rgba[si + 2] * 60 / 100 + 28);
                        baseRgba[di + 3] = 255;
                    }
                }
            }
        }
        catch
        {
        }

        baseRgba ??= new byte[outW * outH * 4];
        float cx = outW * 0.5f;
        float cy = outH * 0.5f;
        const float ringR = 32f;
        for (int py = 0; py < outH; py++)
        {
            float dy = py + 0.5f - cy;
            for (int px = 0; px < outW; px++)
            {
                float dx = px + 0.5f - cx;
                float dist = MathF.Sqrt(dx * dx + dy * dy);
                if (dist > ringR + 2f)
                    continue;

                int di = (py * outW + px) * 4;
                float discCov = Math.Clamp(0.5f - (dist - ringR), 0f, 1f);
                float rimCov = Math.Clamp(1f - MathF.Abs(dist - (ringR - 2f)) / 1.8f, 0f, 1f);
                float fr = 4f + rimCov * 210f;
                float fg = 22f + rimCov * 215f;
                float fb = 96f + rimCov * 145f;

                float dHoriz = MathF.Max(MathF.Abs(dx) - 14f, MathF.Abs(dy) - 3.2f);
                float dVert = MathF.Max(MathF.Abs(dx) - 3.2f, MathF.Abs(dy) - 14f);
                float plusCov = Math.Clamp(0.5f - MathF.Min(dHoriz, dVert), 0f, 1f);
                if (plusCov > 0.001f)
                {
                    fr += (245f - fr) * plusCov;
                    fg += (250f - fg) * plusCov;
                    fb += (255f - fb) * plusCov;
                }

                float alpha = discCov * 0.88f;
                baseRgba[di] = (byte)Math.Clamp((int)MathF.Round(baseRgba[di] + (fr - baseRgba[di]) * alpha), 0, 255);
                baseRgba[di + 1] = (byte)Math.Clamp((int)MathF.Round(baseRgba[di + 1] + (fg - baseRgba[di + 1]) * alpha), 0, 255);
                baseRgba[di + 2] = (byte)Math.Clamp((int)MathF.Round(baseRgba[di + 2] + (fb - baseRgba[di + 2]) * alpha), 0, 255);
                baseRgba[di + 3] = 255;
            }
        }

        return OriginalGameplayOverlay.CreateImage(_device, outW, outH, baseRgba, new CGSize(w1x, h1x));
    }

    private IReadOnlyList<OriginalGameplayOverlay.Image> GetOrLoadPortraits(SaveManager.NeighborhoodSummary ngh)
    {
        if (_portraitCache.TryGetValue(ngh.UserDataDirectory, out var cached))
            return cached;

        var rawList = SaveManager.ReadNeighborhoodPortraits(ngh.UserDataDirectory, maxPortraits: MaxCardPortraits);
        if (rawList.Count == 0)
        {
            _portraitCache[ngh.UserDataDirectory] = [];
            return [];
        }

        var loaded = new List<OriginalGameplayOverlay.Image>(rawList.Count);
        foreach (byte[] raw in rawList)
        {
            try
            {
                var bmp = new SimsBitmap(raw);
                if (bmp.Width > 0 && bmp.Height > 0)
                    loaded.Add(OriginalGameplayOverlay.CreateImage(_device, bmp.Width, bmp.Height, bmp.Rgba, magenta: true));
            }
            catch
            {
            }
        }

        _portraitCache[ngh.UserDataDirectory] = loaded;
        return loaded;
    }

    private static string FormatLastPlayed(DateTime utcTime, bool hasSavedLots)
    {
        if (utcTime <= DateTime.MinValue || utcTime.Year < 1999)
            return hasSavedLots ? string.Empty : "Not played yet";

        string verb = hasSavedLots ? "Saved" : "Updated";
        DateTime local = utcTime.ToLocalTime();
        DateTime today = DateTime.Now.Date;
        string timePart = local.ToString("h:mm tt", CultureInfo.InvariantCulture);

        if (local.Date == today)
            return $"{verb} Today, {timePart}";
        if (local.Date == today.AddDays(-1))
            return $"{verb} Yesterday, {timePart}";
        if (local.Year == today.Year)
            return $"{verb} {local.ToString("MMM d", CultureInfo.InvariantCulture)}, {timePart}";
        return $"{verb} {local.ToString("MMM d, yyyy", CultureInfo.InvariantCulture)}";
    }

    private static List<string> FormatFamilyNameLines(IReadOnlyList<string> names, SimsBitmapFont font, int maxWidth)
    {
        if (names.Count == 0)
            return [];

        var lines = new List<string>(2);
        string current = string.Empty;
        int consumed = 0;

        for (int i = 0; i < names.Count; i++)
        {
            string candidate = current.Length == 0 ? names[i] : $"{current}, {names[i]}";
            if (font.TextWidth(candidate) <= maxWidth)
            {
                current = candidate;
                consumed = i + 1;
                continue;
            }

            if (lines.Count == 0)
            {
                if (current.Length == 0)
                {
                    lines.Add(Ellipsize(names[i], font, maxWidth));
                    consumed = i + 1;
                }
                else
                {
                    lines.Add(current + ",");
                    current = names[i];
                    consumed = i + 1;
                }
            }
            else
            {
                break;
            }
        }

        if (current.Length > 0 && lines.Count < 2)
        {
            int remaining = names.Count - consumed;
            if (remaining > 0)
            {
                string withMore = $"{current} +{remaining.ToString(CultureInfo.InvariantCulture)}";
                if (font.TextWidth(withMore) <= maxWidth)
                {
                    lines.Add(withMore);
                    return lines;
                }

                string trimmed = Ellipsize(current, font, Math.Max(24, maxWidth - font.TextWidth($" +{remaining.ToString(CultureInfo.InvariantCulture)}") - 4));
                lines.Add($"{trimmed} +{remaining.ToString(CultureInfo.InvariantCulture)}");
                return lines;
            }

            lines.Add(Ellipsize(current, font, maxWidth));
        }

        return lines;
    }

    private void DrawDeckButton(
        List<OriginalNeighborhoodOverlay.DrawItem> items,
        string label,
        CGRect rect,
        bool enabled,
        bool hovered,
        bool pressed,
        bool highlighted,
        Func<CGRect, CGRect> screen)
    {
        int w = (int)Math.Round(rect.Width);
        int h = (int)Math.Round(rect.Height);
        var key = (w, h, highlighted);
        if (!_winBtnCache.TryGetValue(key, out var stripImg))
        {
            int scale = _builtSharp ? 4 : 1;
            stripImg = SimsVectorUiKit.ToOverlayImage(SimsVectorUiKit.RenderSlantedButtonStrip(w, h, highlighted, scale));
            _winBtnCache[key] = stripImg;
        }

        int frame = MaxisButtonFrame(enabled, hovered, pressed);
        items.Add(new OriginalNeighborhoodOverlay.DrawItem(
            stripImg,
            screen(rect),
            uv: new Vector4(frame * 0.25f, 0f, 0.25f, 1f)));

        var color = !enabled
            ? DisabledTextColor
            : hovered || pressed
                ? HoverTextColor
                : highlighted
                    ? SelectedTextColor
                    : NormalTextColor;
        var txt = GetText(label, _font12, color, tier: 2);
        double shift = pressed ? 1.0 : 0.0;
        var labelRect = new CGRect(
            rect.MidX - txt.Size.Width * 0.5 + shift,
            rect.MidY - txt.Size.Height * 0.5 + shift,
            txt.Size.Width,
            txt.Size.Height);
        items.Add(new OriginalNeighborhoodOverlay.DrawItem(txt, screen(labelRect), uv: new Vector4(0f, 0f, 1f, 1f)));
    }

    private OriginalGameplayOverlay.Image? GetOrBuildMapPreview(SaveManager.NeighborhoodSummary ngh)
    {
        if (_mapPreviewCache.TryGetValue(ngh.UserDataDirectory, out var cached))
            return cached;

        const int innerW = MapFrameW - MapBorderPx * 2;
        const int innerH = MapFrameH - MapBorderPx * 2;
        if (SaveManager.RenderNeighborhoodPreview(_content, _gameRoot, ngh.UserDataDirectory, innerW * 2, innerH * 2) is { } rendered)
        {
            var img = OriginalGameplayOverlay.CreateImage(_device, rendered.Width, rendered.Height, rendered.Rgba, new CGSize(innerW, innerH));
            _mapPreviewCache[ngh.UserDataDirectory] = img;
            return img;
        }

        return null;
    }

    private OriginalGameplayOverlay.Image BuildRoundedMapFrame(int w1x, int h1x, int scale, (byte R, byte G, byte B) rim)
    {
        int pw = w1x * scale;
        int ph = h1x * scale;
        byte[] rgba = new byte[pw * ph * 4];
        float inv = 1f / scale;
        float hw = w1x * 0.5f;
        float hh = h1x * 0.5f;
        const float cornerR = 4.5f;

        for (int py = 0; py < ph; py++)
        {
            float qy = MathF.Abs((py + 0.5f) * inv - hh) - (hh - cornerR);
            for (int px = 0; px < pw; px++)
            {
                float qx = MathF.Abs((px + 0.5f) * inv - hw) - (hw - cornerR);
                float d = MathF.Sqrt(MathF.Max(qx, 0f) * MathF.Max(qx, 0f) + MathF.Max(qy, 0f) * MathF.Max(qy, 0f))
                          + MathF.Min(MathF.Max(qx, qy), 0f) - cornerR;
                float cov = Math.Clamp(0.5f - d * scale, 0f, 1f);
                if (cov <= 0.001f)
                    continue;

                float innerM = Math.Clamp((-d - MapBorderPx) * scale + 0.5f, 0f, 1f);
                byte r = (byte)Math.Clamp((int)MathF.Round(rim.R * (1f - innerM)), 0, 255);
                byte g = (byte)Math.Clamp((int)MathF.Round(rim.G * (1f - innerM)), 0, 255);
                byte b = (byte)Math.Clamp((int)MathF.Round(rim.B + (36f - rim.B) * innerM), 0, 255);

                int idx = (py * pw + px) * 4;
                rgba[idx] = r;
                rgba[idx + 1] = g;
                rgba[idx + 2] = b;
                rgba[idx + 3] = (byte)Math.Clamp((int)MathF.Round(cov * 255f), 0, 255);
            }
        }

        return OriginalGameplayOverlay.CreateImage(_device, pw, ph, rgba, new CGSize(w1x, h1x));
    }

    private static void AlphaBlit(byte[] dst, int dw, int dh, byte[] src, int sw, int sh, int ox, int oy)
    {
        for (int sy = 0; sy < sh; sy++)
        {
            int dy = oy + sy;
            if ((uint)dy >= (uint)dh)
                continue;
            int sRow = sy * sw;
            int dRow = dy * dw;
            for (int sx = 0; sx < sw; sx++)
            {
                int dx = ox + sx;
                if ((uint)dx >= (uint)dw)
                    continue;
                int si = (sRow + sx) * 4;
                int sa = src[si + 3];
                if (sa == 0)
                    continue;
                int di = (dRow + dx) * 4;
                int invA = 255 - sa;
                dst[di] = (byte)((src[si] * sa + dst[di] * invA + 127) / 255);
                dst[di + 1] = (byte)((src[si + 1] * sa + dst[di + 1] * invA + 127) / 255);
                dst[di + 2] = (byte)((src[si + 2] * sa + dst[di + 2] * invA + 127) / 255);
                dst[di + 3] = 255;
            }
        }
    }

    private OriginalGameplayOverlay.Image GetText(string value, SimsBitmapFont font, (byte R, byte G, byte B) color, int tier)
    {
        var key = (value, color.R, color.G, color.B, tier);
        if (_textCache.TryGetValue(key, out var cached))
            return cached;
        var created = OriginalGameplayOverlay.CreateImage(_device, font.RasterizeHiDpi(value, color));
        _textCache[key] = created;
        return created;
    }

    private void SetActiveTooltip(string? text, CGPoint anchor)
    {
        if (string.IsNullOrEmpty(text))
        {
            _activeTooltip = null;
            _tooltipStartedAt = null;
            return;
        }

        if (_activeTooltip is not { } cur || !string.Equals(cur.Text, text, StringComparison.Ordinal))
        {
            _activeTooltip = (text, anchor);
            _tooltipStartedAt = null;
        }
    }

    private void AppendTooltipItem(
        CGSize canvas,
        double left,
        double top,
        double factor,
        float uiScale,
        List<OriginalNeighborhoodOverlay.DrawItem> outItems)
    {
        if (_activeTooltip is not { } tip || PlacementTooltip.Progress(ref _tooltipStartedAt, _quickTips) is not { } progress)
            return;

        if (!_tooltipCache.TryGetValue(tip.Text, out var image))
        {
            try
            {
                image = OriginalGameplayOverlay.CreateImage(_device, PlacementTooltip.RasterizeHiDpi(tip.Text, _tooltipFont));
                _tooltipCache[tip.Text] = image;
            }
            catch
            {
                return;
            }
        }

        double tipScale = uiScale > 0f ? Math.Min(factor, Math.Max(0.25, uiScale)) : factor;
        double w = image.Size.Width * tipScale * progress;
        double h = image.Size.Height * tipScale * progress;
        double ax = left + tip.Anchor.X * factor;
        double ay = top + tip.Anchor.Y * factor;
        double x = Math.Clamp(ax - w * 0.5, left + 4.0, left + PanelW * factor - w - 4.0);
        double y = Math.Max(top + 4.0, ay - h - 6.0 * factor);
        outItems.Add(new OriginalNeighborhoodOverlay.DrawItem(image, new CGRect(x, y, w, h)));
    }

    private int TotalItems() => _neighborhoods.Count + 1;

    private bool CanScrollLeft => _carouselOffset > 0;
    private bool CanScrollRight => _carouselOffset + MaxVisibleCards < TotalItems();

    private SaveManager.NeighborhoodSummary? SelectedItem() =>
        _neighborhoods.FirstOrDefault(n => n.Number == _selectedNeighborhood);

    private int VisibleCardCount() => Math.Min(MaxVisibleCards, TotalItems());

    private void EnsureSelectedVisible()
    {
        int idx = _neighborhoods.FindIndex(n => n.Number == _selectedNeighborhood);
        int maxOffset = Math.Max(0, TotalItems() - MaxVisibleCards);
        if (idx >= 0)
        {
            if (idx < _carouselOffset)
                _carouselOffset = idx;
            else if (idx >= _carouselOffset + MaxVisibleCards)
                _carouselOffset = idx - MaxVisibleCards + 1;
        }
        _carouselOffset = Math.Clamp(_carouselOffset, 0, maxOffset);
    }

    private static CGRect CardRectForSlot(int slot, int visibleCount)
    {
        double totalW = visibleCount * CardW + Math.Max(0, visibleCount - 1) * CardGap;
        double startX = Math.Round((PanelW - totalW) * 0.5);
        return new CGRect(startX + slot * (CardW + CardGap), CardY, CardW, CardH);
    }

    private static CGRect TitleHitRect(CGRect cardRect) =>
        new(cardRect.X + 12.0, cardRect.Y + 148.0, cardRect.Width - 24.0, 24.0);

    private static CGRect LeftArrowRect() => new(19.0, WellY + Math.Round((WellH - 47.0) * 0.5), 29.0, 47.0);
    private static CGRect RightArrowRect() => new(PanelW - 19.0 - 28.0, WellY + Math.Round((WellH - 46.0) * 0.5), 28.0, 46.0);

    private static int MaxisButtonFrame(bool enabled, bool hovered, bool pressed)
    {
        if (!enabled)
            return 3;
        if (pressed)
            return 1;
        if (hovered)
            return 2;
        return 0;
    }

    private static (double Left, double Top, double Factor) Transform(CGSize canvas, float uiScale = 1f)
    {
        double fit = Math.Min((canvas.Width - 32.0) / PanelW, (canvas.Height - 32.0) / PanelH);
        double factor = Math.Max(0.5, Math.Min(uiScale > 0f ? uiScale : 1.0, fit));
        double left = Math.Round((canvas.Width - PanelW * factor) * 0.5);
        double top = Math.Round((canvas.Height - PanelH * factor) * 0.5);
        return (left, top, factor);
    }

    private static CGPoint Logical(CGPoint point, CGSize canvas, float uiScale = 1f)
    {
        var (left, top, factor) = Transform(canvas, uiScale);
        return new CGPoint((point.X - left) / factor, (point.Y - top) / factor);
    }

    private static string Ellipsize(string value, SimsBitmapFont font, int maxPixels)
    {
        if (string.IsNullOrEmpty(value) || font.TextWidth(value) <= maxPixels)
            return value;

        const string dots = "...";
        int budget = Math.Max(8, maxPixels - font.TextWidth(dots));
        int len = value.Length;
        while (len > 1 && font.TextWidth(value[..len]) > budget)
            len--;
        return value[..len].TrimEnd() + dots;
    }

    private static OriginalGameplayOverlay.Image UploadBitmap(GameContent content, UIDevice device, string path)
    {
        var bmp = new SimsBitmap(content.Read(path));
        return OriginalGameplayOverlay.CreateImage(device, bmp.Width, bmp.Height, bmp.Rgba, magenta: true);
    }

    private static OriginalGameplayOverlay.Image? TryUploadBitmap(GameContent content, UIDevice device, string path)
    {
        try
        {
            return UploadBitmap(content, device, path);
        }
        catch
        {
            return null;
        }
    }

    private static SimsBitmapFont? TryLoadFont(GameContent content, string path)
    {
        try
        {
            return new SimsBitmapFont(content.Read(path));
        }
        catch
        {
            return null;
        }
    }

    private static double MonotonicNowSeconds() =>
        Stopwatch.GetTimestamp() / (double)Stopwatch.Frequency;
}
