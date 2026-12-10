using System.Numerics;

namespace SimsSDL.Core;

public static class WallpaperBrush
{
    public readonly record struct Anchor(float X, float Y, float WallX, float WallY);

    private const float Near = 0.2f;
    private const float Far = 1f - Near;

    public static Anchor? OnWall(int edge, int side) => edge switch
    {
        1 => new Anchor(Near, 0.5f, 0f, 0.5f),
        2 => new Anchor(0.5f, Near, 0.5f, 0f),
        4 => new Anchor(Far, 0.5f, 1f, 0.5f),
        8 => new Anchor(0.5f, Far, 0.5f, 1f),
        0x10 => side == 2 ? new Anchor(0.3f, 0.3f, 0.5f, 0.5f) : new Anchor(0.7f, 0.7f, 0.5f, 0.5f),
        0x20 => side == 1 ? new Anchor(0.3f, 0.7f, 0.5f, 0.5f) : new Anchor(0.7f, 0.3f, 0.5f, 0.5f),
        _ => null,
    };

    public static Anchor? OnFoundationSide(int side) => (side & 3) switch
    {
        0 => new Anchor(-Near, 0.5f, 0f, 0.5f),
        1 => new Anchor(0.5f, -Near, 0.5f, 0f),
        2 => new Anchor(1f + Near, 0.5f, 1f, 0.5f),
        _ => new Anchor(0.5f, 1f + Near, 0.5f, 1f),
    };

    public static bool? LeansLeft(Anchor anchor, int tileX, int tileY, LotScene scene)
    {
        if (WallBrushLine.Point(new LotVertex(tileX, tileY), scene) is not { } origin
            || WallBrushLine.Point(new LotVertex(tileX + 1, tileY), scene) is not { } alongX
            || WallBrushLine.Point(new LotVertex(tileX, tileY + 1), scene) is not { } alongY)
        {
            return null;
        }

        float towardWall = (anchor.WallX - anchor.X) * (alongX.X - origin.X)
            + (anchor.WallY - anchor.Y) * (alongY.X - origin.X);
        return towardWall < 0f;
    }

    public static (int X, int Y) ViewerSideTile(int tileX, int tileY, int edge, LotScene scene)
    {
        ((int X, int Y) first, (int X, int Y) second)? pair = edge switch
        {
            1 => ((tileX - 1, tileY), (tileX, tileY)),
            2 => ((tileX, tileY - 1), (tileX, tileY)),
            4 => ((tileX, tileY), (tileX + 1, tileY)),
            8 => ((tileX, tileY), (tileX, tileY + 1)),
            _ => null,
        };
        if (pair is not { } tiles
            || WallBrushLine.Point(new LotVertex(tiles.first.X, tiles.first.Y), scene) is not { } firstCorner
            || WallBrushLine.Point(new LotVertex(tiles.second.X + 1, tiles.second.Y + 1), scene) is not { } secondCorner)
        {
            return (tileX, tileY);
        }

        return secondCorner.Y > firstCorner.Y ? tiles.second : tiles.first;
    }

    public static int Direction(bool leansLeft, int cameraOrientation) =>
        leansLeft ^ ((cameraOrientation & 1) != 0) ? 4 : 1;
}
