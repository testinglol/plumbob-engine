#version 450
layout(set = 2, binding = 0) uniform sampler2D lightMap;
layout(set = 2, binding = 1) uniform sampler2D indoorCells;
layout(location = 0) in vec4 inColor;
layout(location = 1) in vec4 inProfile;
layout(location = 2) flat in vec2 inRoot;
layout(location = 3) in vec2 inGround;
layout(location = 4) flat in float inRoomRows;
layout(location = 0) out vec4 color;

bool coversIndoorGround() {
    ivec2 at = ivec2(floor(inGround));
    int columns = textureSize(indoorCells, 0).x;
    if (columns <= 1 || at.x < 0 || at.x >= columns || at.y < 0 || at.y >= int(inRoomRows)) return false;
    // Match PackIndoorCells and the camera-space floor halves used by lotSurface.glsl.
    ivec3 cell = ivec3(texelFetch(indoorCells, at, 0).rgb * 255.0 + 0.5);
    if (cell.r < 2) return false;
    int halfTile = cell.b & 7;
    vec2 uv = fract(inGround);
    return halfTile == 0 || (halfTile == 1 && uv.x >= uv.y) || (halfTile == 2 && uv.x <= uv.y) ||
        (halfTile == 3 && uv.x + uv.y <= 1.0) || (halfTile == 4 && uv.x + uv.y >= 1.0);
}

void main() {
    float t = inProfile.y;
    if (t >= 1.0) discard;
    float x = abs(inProfile.x + inProfile.z * t * (1.0 - t));
    float scale = abs(inProfile.w);
    float aa = max(0.48 / scale, 0.07);
    float width = inProfile.w > 0.0 ? mix(0.34, 0.10, t * t) : 0.25;
    width *= inColor.a;
    float coverage = 1.0 - smoothstep(width - aa, width + aa, x);
    coverage *= clamp((1.0 - t) * 32.0, 0.0, 1.0);
    if (coverage <= 0.005 || coversIndoorGround()) discard;
    vec3 light = vec3(1.0);
    ivec2 size = textureSize(lightMap, 0);
    if (size.x > 1) {
        // ambientBlur stores the surface class in alpha. Only terrain (1) can light a blade.
        ivec2 root = clamp(ivec2(inRoot * vec2(size)), ivec2(0), size - 1);
        vec4 sampleLight = texelFetch(lightMap, root, 0);
        if (sampleLight.a != 1.0) {
            sampleLight = texelFetch(lightMap, ivec2(gl_FragCoord.xy), 0);
            if (sampleLight.a != 1.0) discard;
        }
        light = 2.0 * sampleLight.rgb;
    }
    color = vec4(inColor.rgb * light, 1.0) * coverage;
}
