using System.Numerics;

namespace SimsSDL;

public sealed partial class LotRenderer
{
    public const float StoryUnits = 2.95f;
    private const float RoofBaseLiftPixels = StoryUnits * 40f;

    public SimsSDL.Core.GroundTile? TileAtAltitude(Vector2 point, Vector2 canvas, float unitsAboveViewFloor) =>
        Viewport(canvas) is { } viewport
            ? GroundTileAt(point + new Vector2(0f, unitsAboveViewFloor * RoofBaseLiftPixels / StoryUnits * viewport.Scale), canvas)
            : null;

    private LotScene? _foundationLiftScene;
    private float[]? _foundationLifts;

    private float[]? FoundationLifts()
    {
        if (!ReferenceEquals(_foundationLiftScene, Scene))
        {
            _foundationLiftScene = Scene;
            _foundationLifts = Scene is null ? null : FoundationBrush.Lifts(Scene);
        }

        return _foundationLifts;
    }

    public float FoundationLiftAt(SimsSDL.Core.GroundTile tile) =>
        FoundationLifts() is { } lifts && Scene?.LotWidth is { } width && tile.X >= 0 && tile.Y >= 0 && tile.X < width &&
        tile.Y * width + tile.X < lifts.Length
            ? lifts[tile.Y * width + tile.X]
            : 0f;

    public SimsSDL.Core.GroundTile? RoofBaseTileAt(Vector2 point, Vector2 canvas, int storiesBelowView = 0, float? planeLift = null)
    {
        if (Viewport(canvas) is not { } viewport)
        {
            return null;
        }

        float story = RoofBaseLiftPixels * (1 - storiesBelowView);
        if (planeLift is not { } plane || FoundationLifts() is not { } lifts)
        {
            return GroundTileAt(point + new Vector2(0f, story * viewport.Scale), canvas);
        }

        foreach (float lift in lifts.Append(0f).Distinct().OrderDescending())
        {
            if (GroundTileAt(point + new Vector2(0f, (story + plane - lift) * viewport.Scale), canvas) is { } tile &&
                MathF.Abs(FoundationLiftAt(tile) - lift) < 0.5f)
            {
                return tile;
            }
        }

        return GroundTileAt(point + new Vector2(0f, (story + plane) * viewport.Scale), canvas);
    }
}
