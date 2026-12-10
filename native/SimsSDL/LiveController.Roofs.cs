using System.Text.Json;
using SimsEngine.World;

namespace SimsSDL;

internal sealed partial class LiveController
{
    private (GroundTile Start, bool Deleting)? _roofStroke;
    private GroundTile? _roofStrokeEnd;
    private int? _roofFacing;
    private string? _roofPreviewKey;
    private string? _roofPreviewRequest;
    private Dictionary<string, object?>? _queuedRoofPreview;
    private string? _roofDrawRequest;
    private int _roofLevel = 1;
    private bool _roofHoverErasing;

    private int? _levelBeforeRoofTool;

    private bool RoofToolReady =>
        BuildToolsReady
        && Ui.Build.Kind == BuildCatalogPage.CatalogKind.Roof;

    private bool RoofToolShowsRoofs =>
        Ui.BuildMode
        && Ui.Build.ObjectTool is null
        && Ui.Build.TerrainMode is null
        && Ui.Build.Kind == BuildCatalogPage.CatalogKind.Roof;

    private bool DormerChosen => Ui.Build.RoofDrawShape == (int)RoofShape.Dormer;

    private bool RoofSelectReady =>
        BuildToolsReady
        && Ui.Build.Kind == BuildCatalogPage.CatalogKind.Roof;

    private bool RoofPieceSelected => Ui.Build.SelectedRoofPiece is not null;

    private bool RoofEraseReady =>
        BuildToolsReady
        && Ui.Build.Kind == BuildCatalogPage.CatalogKind.Roof;

    private bool RoofEraseHeld => DeleteModifier || ScriptDeleteModifier;

    private void RoofModifierChanged()
    {
        if (_roofStroke is null && RoofEraseReady && Pointer is { } pointer)
        {
            UpdateRoofPreview(pointer);
        }
    }

    private bool PickRoof(CGPoint point)
    {
        if (!RoofSelectReady || OverPanelControls(point))
        {
            return false;
        }

        const float RidgeAllowance = 6f;
        const float Step = 0.25f;
        float viewFloor = (Renderer.ViewLevel - 1) * LotRenderer.StoryUnits;
        var samples = new List<int[]>();
        var altitudes = new List<float>();
        for (float altitude = Renderer.StoryCount * LotRenderer.StoryUnits + RidgeAllowance; altitude >= LotRenderer.StoryUnits - 1e-3f; altitude -= Step)
        {
            if (Renderer.TileAtAltitude(Simd(point), SimdCanvas, altitude - viewFloor) is { } tile)
            {
                samples.Add([tile.X, tile.Y]);
                altitudes.Add(altitude);
            }
        }

        PlayUISound("ui_click");
        Send("roof", new Dictionary<string, object?>(StringComparer.Ordinal)
        {
            ["pick"] = samples.Select((tile, index) => new object[] { tile[0], tile[1], MathF.Round(altitudes[index], 3) }).ToArray(),
        });
        return true;
    }

    private void EditSelectedRoof(string field, object value)
    {
        if (!RoofPieceSelected)
        {
            return;
        }

        _ = SendWithBuildSound("roof", new Dictionary<string, object?>(StringComparer.Ordinal)
        {
            ["edit"] = new Dictionary<string, object?>(StringComparer.Ordinal) { [field] = value },
        }, field == "delete" ? "ui_bld_dragtool_place" : "ui_click");
    }

    private void ClearRoofSelection(bool withSound)
    {
        if (!RoofPieceSelected)
        {
            return;
        }

        if (withSound)
        {
            PlayUISound("ui_click");
        }

        Ui.Build.SelectedRoofPiece = null;
        Send("roof", new Dictionary<string, object?>(StringComparer.Ordinal) { ["pick"] = null });
    }

    private void SyncRoofSelection(IReadOnlyDictionary<string, JsonElement>? selected)
    {
        Ui.Build.SelectedRoofPiece = selected is null
            ? null
            : ((float)(selected.JsonDouble("pitch") ?? Ui.Build.SelectedRoofPitch), selected.JsonInt("edge"));
    }

    private GroundTile? RoofTile(CGPoint point)
    {
        if (OverPanelControls(point))
        {
            return null;
        }

        if (_roofStroke is null)
        {
            _roofLevel = Math.Max(1, Renderer.ViewLevel - 1);
        }

        return Renderer.RoofBaseTileAt(
            Simd(point),
            SimdCanvas,
            Renderer.ViewLevel - _roofLevel,
            _roofStroke is { } stroke ? Renderer.FoundationLiftAt(stroke.Start) : null);
    }

    private void ChooseRoofDrawShape(int shape)
    {
        PlayUISound("ui_click");
        bool wasDormer = DormerChosen;
        Ui.Build.RoofDrawShape = shape;
        ClearRoofSelection(withSound: false);

        _roofFacing = null;
        CancelRoofStroke();
        if (wasDormer != DormerChosen)
        {
            RequestBuildCatalog(offset: 0);
        }
    }

    private void ChooseDormerWindow(uint guid)
    {
        PlayUISound("ui_click");
        Ui.Build.ChooseDormerWindow(guid);
        _roofPreviewKey = null;
        if (Pointer is { } pointer)
        {
            UpdateRoofPreview(pointer);
        }
    }

    private void ChooseAutoRoof(int style)
    {
        PlayUISound("ui_click");
        if (style == (int)AutoRoofStyle.Gable)
        {
            Ui.Build.SelectedRoofAuto = style;
            Ui.Build.SelectedRoofPiece = null;
            _ = SendWithBuildSound("roof", new Dictionary<string, object?>(StringComparer.Ordinal) { ["bake"] = true });
            return;
        }

        Ui.Build.SelectedRoofAuto = style;
        Ui.Build.SelectedRoofPiece = null;
        _ = SendWithBuildSound("roof", new Dictionary<string, object?>(StringComparer.Ordinal) { ["auto"] = style });
    }

    private void ChooseRoofTrim(int choice)
    {
        PlayUISound("ui_click");
        if (Ui.Build.SelectedRoofTrimChoice == choice)
        {
            return;
        }

        if (RoofPieceSelected)
        {
            EditSelectedRoof("edge", choice);
            return;
        }

        var trim = choice == 0 ? SimsEngine.World.RoofTrim.None : SimsEngine.World.LotRoofPlan.DefaultTrim;
        var color = choice == 2 ? SimsEngine.World.RoofTrimColor.White : SimsEngine.World.RoofTrimColor.Matching;
        Ui.Build.SelectedRoofTrim = (int)trim;
        Ui.Build.SelectedRoofTrimColor = (int)color;
        _ = SendWithBuildSound("roof", new Dictionary<string, object?>(StringComparer.Ordinal)
        {
            ["trim"] = (int)trim,
            ["trimColor"] = (int)color,
        });
    }

    private bool StartRoofStroke(CGPoint point, bool deleting)
    {
        if (!RoofToolReady && !(deleting && RoofEraseReady))
        {
            return PickRoof(point);
        }

        if (RoofTile(point) is not { } tile)
        {
            return false;
        }

        if (_buildable is { } area && !area.Contains(tile))
        {
            RefuseBuild();
            ShowBuildRefusal(OutsideLotRefusal);
            return true;
        }

        _roofStroke = (tile, deleting);
        _roofStrokeEnd = tile;
        PlayUISound("ui_bld_dragtool_mousedown");
        UpdateRoofPreview(point);
        return true;
    }

    private bool TryTurnRoof(int steps)
    {
        if (_roofStroke is null && RoofSelectReady && RoofPieceSelected)
        {
            EditSelectedRoof("turn", steps);
            return true;
        }

        if (!RoofToolReady || _roofStroke?.Deleting == true || _roofHoverErasing || DormerChosen)
        {
            return false;
        }

        var shape = (RoofShape)Ui.Build.RoofDrawShape;
        var count = DrawnRoof.FacingCount(shape);
        if (count <= 1)
        {
            return false;
        }
        var current = _roofFacing ?? (RoofRectangle() is { } rect ? DrawnRoof.DefaultFacing(shape, rect.Width, rect.Depth) : 0);
        _roofFacing = ((current + steps) % count + count) % count;
        PlayUISound("ui_object_rotate");
        if (Pointer is { } pointer)
        {
            UpdateRoofPreview(pointer);
        }

        return true;
    }

    private (int X, int Y, int Width, int Depth)? RoofRectangle()
    {
        if (_roofStrokeEnd is not { } end)
        {
            return null;
        }

        if (_roofStroke is not { } stroke)
        {
            return (end.X, end.Y, 1, 1);
        }

        if (!stroke.Deleting && DormerChosen)
        {
            return (end.X, end.Y, 1, 1);
        }

        int limit = Math.Max(2, (Renderer.Scene?.LotWidth ?? 64) - 1);
        int x0 = Math.Clamp(Math.Min(stroke.Start.X, end.X), 1, limit - 1);
        int y0 = Math.Clamp(Math.Min(stroke.Start.Y, end.Y), 1, limit - 1);
        int x1 = Math.Clamp(Math.Max(stroke.Start.X, end.X), x0, limit - 1);
        int y1 = Math.Clamp(Math.Max(stroke.Start.Y, end.Y), y0, limit - 1);
        return (x0, y0, x1 - x0 + 1, y1 - y0 + 1);
    }

    private Dictionary<string, object?>? RoofPayload()
    {
        if (RoofRectangle() is not { } rect)
        {
            return null;
        }

        var deleting = _roofStroke?.Deleting ?? _roofHoverErasing;

        var payload = new Dictionary<string, object?>(StringComparer.Ordinal)
        {
            ["x"] = rect.X,
            ["y"] = rect.Y,
            ["width"] = rect.Width,
            ["depth"] = rect.Depth,
            ["level"] = _roofLevel,
        };
        if (!deleting)
        {
            payload["shape"] = Ui.Build.RoofDrawShape;
            if (_roofFacing is { } facing)
            {
                payload["facing"] = facing;
            }
            if (DormerChosen && Ui.Build.DormerWindow is { } window)
            {
                payload["window"] = window;
            }
        }
        else
        {
            payload["erase"] = true;
        }

        if (_roofStroke is null)
        {
            payload["hover"] = true;
        }

        return payload;
    }

    private void UpdateRoofPreview(CGPoint point)
    {
        if (_roofStroke is null)
        {
            _roofHoverErasing = RoofEraseHeld && RoofEraseReady;
            if ((!RoofToolReady && !_roofHoverErasing) || RoofTile(point) is not { } hover || (_buildable is { } area && !area.Contains(hover)))
            {
                ClearRoofHover();
                return;
            }

            _roofStrokeEnd = hover;
        }
        else if (RoofTile(point) is { } tile)
        {
            _roofStrokeEnd = tile;
        }

        if (RoofPayload() is not { } payload)
        {
            return;
        }

        string key = string.Join(",", payload.OrderBy(pair => pair.Key, StringComparer.Ordinal).Select(pair => $"{pair.Key}={pair.Value}"));
        if (key == _roofPreviewKey)
        {
            return;
        }

        _roofPreviewKey = key;
        SendRoofPreview(payload);
    }

    private void SendRoofPreview(Dictionary<string, object?>? preview)
    {
        if (_roofPreviewRequest is not null)
        {
            _queuedRoofPreview = preview ?? [];
            return;
        }

        _queuedRoofPreview = null;
        _roofPreviewRequest = Send("roof", new Dictionary<string, object?>(StringComparer.Ordinal) { ["preview"] = preview });
    }

    private void RoofAnswered(string id, bool ok, IReadOnlyDictionary<string, JsonElement> evt)
    {
        if (ok && evt.JsonDict("result") is { } answer && answer.TryGetValue("roofSelected", out var selected))
        {
            SyncRoofSelection(selected.ValueKind == JsonValueKind.Object ? evt.JsonDict("result")!.JsonDict("roofSelected") : null);
        }

        if (id != _roofPreviewRequest && id != _roofDrawRequest)
        {
            return;
        }

        string? refusal = ok ? evt.JsonDict("result")?.JsonString("refusal") : null;
        if (id == _roofPreviewRequest && _roofStroke is null)
        {
            refusal = null;
        }
        if (id == _roofDrawRequest)
        {
            _roofDrawRequest = null;
            bool changed = ok && evt.JsonDict("result")?.JsonBool("changed") == true;
            PlayUISound(refusal is not null || !ok ? "ui_error" : changed ? "ui_bld_dragtool_place" : "ui_click");
        }
        else
        {
            _roofPreviewRequest = null;
            if (_queuedRoofPreview is { } queued)
            {
                _queuedRoofPreview = null;
                SendRoofPreview(queued.Count == 0 ? null : queued);
            }
        }

        ShowRoofRefusal(refusal);
    }

    private void ShowRoofRefusal(string? refusal) => ShowBuildRefusal(refusal);

    private void FinishRoofStroke(CGPoint point)
    {
        if (_roofStroke is not { } stroke)
        {
            return;
        }

        UpdateRoofPreview(point);
        if (!stroke.Deleting && !DormerChosen && _roofStrokeEnd == stroke.Start)
        {
            CancelRoofStroke();
            ShowRoofRefusal(null);
            PickRoof(point);
            return;
        }

        var payload = RoofPayload();
        _roofStroke = null;
        _roofStrokeEnd = null;
        _roofPreviewKey = null;
        PlayUISound("ui_bld_dragtool_mouseup");
        if (!stroke.Deleting)
        {
            ClearRoofSelection(withSound: false);
        }
        if (payload is null)
        {
            SendRoofPreview(null);
            return;
        }

        payload.Remove("erase");
        var request = new Dictionary<string, object?>(StringComparer.Ordinal)
        {
            [stroke.Deleting ? "erase" : "draw"] = payload,
            ["preview"] = null,
        };
        _queuedRoofPreview = null;
        _roofDrawRequest = Send("roof", request);
    }

    private void ClearRoofHover()
    {
        _roofStrokeEnd = null;
        ShowRoofRefusal(null);
        if (_roofPreviewKey is null)
        {
            return;
        }

        _roofPreviewKey = null;
        SendRoofPreview(null);
    }

    private void CancelRoofStroke()
    {
        bool hadPreview = _roofStroke is not null || _roofPreviewKey is not null;
        _roofStroke = null;
        _roofStrokeEnd = null;
        _roofPreviewKey = null;
        if (hadPreview)
        {
            SendRoofPreview(null);
        }
    }
}
