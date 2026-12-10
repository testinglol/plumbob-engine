namespace SimsSimulation;

internal static class SceneDepth
{
    private const float HalfStep = 1f / 97.97959f;

    // Tile art depth maps resolve 8 depth8 steps behind the tile edge they stand on; depth-tested floors sit equally far back, so they neither cover that base nor expose the art one story down.
    public const float FloorBias = 0.0005f;

    public static float Project(float x, float y, float height) =>
        Math.Clamp(0.62f - (x + y + height * 0.81649658f) * 0.003f, 0.001f, 0.999f);

    public static (float Near, float Far) Sprite(float x, float y, float height) =>
        (Project(x + 0.5f + 200.5f * HalfStep, y + 0.5f + 200.5f * HalfStep, height),
         Project(x + 0.5f - 53.5f * HalfStep, y + 0.5f - 53.5f * HalfStep, height));
}
