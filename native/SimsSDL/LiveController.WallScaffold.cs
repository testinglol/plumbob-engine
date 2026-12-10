using System.Text.Json;

namespace SimsSDL;

internal sealed partial class LiveController
{
    private string? _wallScaffoldKey;
    private string? _wallScaffoldRequest;
    private Dictionary<string, object?>? _queuedWallScaffold;

    private void UpdateWallScaffold(WallBrushSelection? line)
    {
        if (_wallStroke is not { } stroke)
        {
            return;
        }

        var segments = stroke.Completed
            .Where(segment => !segment.Selection.Deleting)
            .Select(segment => WallScaffoldSegment(segment.Selection, segment.Style, segment.Pattern))
            .ToList();
        if (line is { Deleting: false })
        {
            segments.Add(WallScaffoldSegment(line, stroke.Style, stroke.Pattern));
        }

        Dictionary<string, object?>? preview = segments.Count == 0
            ? null
            : new Dictionary<string, object?>(StringComparer.Ordinal)
            {
                ["level"] = Renderer.ViewLevel,
                ["segments"] = segments,
            };
        string key = preview is null ? "" : JsonSerializer.Serialize(preview);
        if (key == (_wallScaffoldKey ?? ""))
        {
            return;
        }

        _wallScaffoldKey = preview is null ? null : key;
        SendWallScaffold(preview);
    }

    private static Dictionary<string, object?> WallScaffoldSegment(WallBrushSelection selection, ushort style, ushort pattern)
    {
        var arguments = selection.Arguments;
        return new Dictionary<string, object?>(StringComparer.Ordinal)
        {
            ["command"] = selection.Command,
            ["x"] = arguments.X,
            ["y"] = arguments.Y,
            ["x2"] = arguments.X2,
            ["y2"] = arguments.Y2,
            ["style"] = (int)style,
            ["pattern"] = (int)pattern,
        };
    }

    private void SendWallScaffold(Dictionary<string, object?>? preview)
    {
        if (_wallScaffoldRequest is not null)
        {
            _queuedWallScaffold = preview ?? [];
            return;
        }

        _queuedWallScaffold = null;
        _wallScaffoldRequest = Send("wallPreview", new Dictionary<string, object?>(StringComparer.Ordinal) { ["preview"] = preview });
    }

    private void WallScaffoldAnswered(string id, bool ok, IReadOnlyDictionary<string, JsonElement> evt)
    {
        if (id != _wallScaffoldRequest)
        {
            return;
        }

        _wallScaffoldRequest = null;
        if (_wallStroke is not null)
        {
            ShowBuildRefusal(ok && evt.JsonDict("result")?.JsonInt("error") == SimsEngine.World.WallTool.CrossesFoundationEdge
                ? "Walls can't cross the edge of a foundation."
                : null);
        }

        if (_queuedWallScaffold is { } queued)
        {
            _queuedWallScaffold = null;
            SendWallScaffold(queued.Count == 0 ? null : queued);
        }
    }

    private void FinishWallScaffold(bool committing)
    {
        bool hadPreview = _wallScaffoldKey is not null || _queuedWallScaffold is { Count: > 0 };
        _wallScaffoldKey = null;
        _queuedWallScaffold = null;
        if (hadPreview && !committing)
        {
            SendWallScaffold(null);
        }
    }
}
