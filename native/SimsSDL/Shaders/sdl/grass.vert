#version 450

struct TerrainVertex { vec2 position; vec2 grass; vec4 color; vec4 dark; };
layout(std430, set = 0, binding = 0) readonly buffer Vertices { TerrainVertex vertices[]; };
layout(std140, set = 1, binding = 0) uniform Lawn {
    vec4 rect;
    vec4 canvas;
    vec4 wind;
    vec4 sun;
    vec4 tint;
    vec4 season;
    vec4 phase;
    vec4 outerGrid;
    vec4 rooms;
    uvec4 patches[128];
} lawn;
layout(location = 0) out vec4 outColor;
layout(location = 1) out vec4 outProfile;
layout(location = 2) flat out vec2 outRoot;
layout(location = 3) out vec2 outGround;
layout(location = 4) flat out float outRoomRows;

uint hash(ivec2 point, uint salt) {
    uint value = uint(point.x) * 0x8da6b343u ^ uint(point.y) * 0xd8163841u ^ salt * 0xcb1ab31fu;
    value ^= value >> 16; value *= 0x7feb352du;
    value ^= value >> 15; value *= 0x846ca68bu;
    return value ^ (value >> 16);
}

float rand01(ivec2 point, uint salt) {
    return float(hash(point, salt) & 0x00ffffffu) * (1.0 / 16777216.0);
}

// Each pair of columns contains as many samples as one row. Traverse the same roots back to front in every view.
ivec2 diamond(uint index, int size) {
    uint total = uint(size * size);
    bool front = index >= total / 2u;
    int n = int(front ? total - 1u - index : index);
    int y = int(sqrt(float(n) * 0.5));
    int x = n - 2 * y * (y + 1) - 1;
    vec2 right = lawn.canvas.zw;
    ivec2 cell = ivec2(x, y);
    if (right.x * right.y > 0.0) {
        cell = x < -1 ? ivec2(2 * y - size, size / 2 + x + y + 1)
                      : ivec2(2 * y + 1 - size, size / 2 + x - y);
    }
    return front != (right.y > 0.0) ? ivec2(-1, size - 1) - cell : cell;
}

vec3 toLinear(vec3 c) {
    return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c));
}

vec2 grassWind(vec2 p) {
    if (lawn.wind.w == 0.0) return vec2(0.0);
    vec2 forward = lawn.wind.xy;
    vec2 across = vec2(-forward.y, forward.x);
    vec2 field = vec2(dot(p, forward), dot(p, across));
    // Keep the front in sync with LotWind.FoliageSlope at the same lot coordinates.
    float clock = lawn.wind.z / 3600.0;
    const float tau = 6.28318530718;
    float travel = field.x * 0.125 - lawn.phase.x;
    float curl = sin(field.y * 0.78 - lawn.phase.y);
    float swell = sin(field.x * 0.33 + field.y * 0.49 - lawn.phase.z);
    float phase = travel + 0.085 * curl + 0.07 * swell;
    float d = fract(phase + 0.65) - 0.65;
    float crest = smoothstep(-0.36, 0.0, d) * (1.0 - smoothstep(0.0, 0.18, d));
    float rebound = 1.0 - smoothstep(0.0, 0.14, abs(d + 0.38));
    float ripple = sin(tau * (4.0 * phase + 113.0 * clock) + field.y * 1.7);
    float pressure = crest * (0.88 + 0.18 * swell) - 0.12 * rebound;
    float sway = lawn.wind.w * (0.09 + pressure + 0.04 * ripple);
    float turn = lawn.phase.w + 0.23 * curl;
    vec2 wind = (forward + turn * across) * sway;
    vec2 right = lawn.canvas.zw;
    return vec2(dot(wind, right), dot(wind, vec2(-right.y, right.x)));
}

void main() {
    uint tile = lawn.patches[gl_InstanceIndex >> 2][gl_InstanceIndex & 3];
    uint pitch = uint(lawn.outerGrid.x);
    uint first = pitch > 0u ? tile : (tile & 65535u) * 6u;
    uint blade = uint(gl_VertexIndex) / 3u;
    uint corner = uint(gl_VertexIndex) % 3u;
    bool seasonal = lawn.tint.a > 0.0;
    bool dense = lawn.sun.w > 1.5;
    bool paired = seasonal && dense;
    uint salt = paired ? (blade & 1u) * 37u : 0u;
    int size = int(lawn.season.z);
    float cells = float(size * size);
    ivec2 cell = ivec2((tile >> 16) & 255u, tile >> 24);
    if (pitch > 0u) cell = ivec2(tile % pitch, tile / pitch) - int(lawn.outerGrid.y);
    uint index = paired ? blade >> 1 : blade;
    float lod = lawn.rect.w;
    float growthScale = 1.0;
    if (lod > 0.0) {
        // Keep one root per pair at Far and one of those two survivors per quartet at Farthest.
        uint stride = uint(lawn.season.w);
        index *= stride;
        uint pick = hash(cell, index >> 2);
        index |= pick & (stride - 1u);
        if (stride < 4u && ((index ^ pick) & stride) != 0u)
            growthScale = 1.0 - smoothstep(0.0, 0.8, lod - float(stride - 1u));
    }
    ivec2 rc = diamond(index, size);
    ivec2 origin = ivec2((cell.x - cell.y) * 32 + 34, (cell.x + cell.y) * 16 + 158);
    ivec2 pixel = rc + origin * (size / 32);
    float chance = rand01(pixel, 1u + salt);
    float maxCount = dense ? 1200.0 : 800.0;
    float limit = seasonal ? maxCount / 1024.0 * (paired ? (salt == 0u ? 0.7 : 0.3) : 1.0)
                           : 1.0 - exp(-maxCount / cells);
    gl_Position = vec4(0.0, 0.0, -1.0, 1.0);
    outProfile = vec4(0.0);
    outColor = vec4(0.0);
    outRoot = vec2(0.0);
    outGround = vec2(0.0);
    outRoomRows = 0.0;
    if (chance >= limit) return;

    vec2 samplePoint = vec2(rc) + vec2(rand01(pixel, 71u + salt), rand01(pixel, 72u + salt));
    vec2 uv = (samplePoint.y + vec2(0.5, -0.5) * samplePoint.x) / float(size);
    TerrainVertex a = vertices[first];
    int halfTile = int(a.color.a) - 1;
    if ((halfTile == 1 && uv.x < uv.y) || (halfTile == 2 && uv.x >= uv.y) ||
        (halfTile == 3 && uv.x + uv.y > 1.0) || (halfTile == 4 && uv.x + uv.y <= 1.0)) return;
    bool xFirst = uv.x > uv.y;
    TerrainVertex b = vertices[first + (xFirst ? 1u : (pitch > 0u ? pitch : 4u))];
    TerrainVertex c = vertices[first + (pitch > 0u ? pitch + 1u : 2u)];
    vec3 w = vec3(1.0 - max(uv.x, uv.y), abs(uv.x - uv.y), min(uv.x, uv.y));
    float wear = dot(vec3(a.grass.x, b.grass.x, c.grass.x), w) * 255.0;
    float growth = clamp((200.0 - (seasonal ? wear : floor(wear + 0.5))) / 158.0, 0.0, 1.0);
    float count = mix(dense ? 500.0 : 300.0, maxCount, growth);
    float density = count / 1024.0;
    float second = paired ? density * 0.30 * growth : 0.0;
    float threshold = seasonal ? (salt == 0u ? density - second : second) : 1.0 - exp(-floor(count) / cells);
    if (chance >= threshold) return;

    vec2 root = a.position * w.x + b.position * w.y + c.position * w.z;
    vec4 dark = a.dark * w.x + b.dark * w.y + c.dark * w.z;
    vec3 light = a.color.rgb * w.x + b.color.rgb * w.y + c.color.rgb * w.z;
    vec2 p = vec2(cell) + uv;
    vec2 bend = grassWind(p);
    float wet = lawn.sun.z;
    float height, shade, lean;
    float t = corner == 2u ? 1.65 : 0.0;
    if (seasonal) {
        float green = smoothstep(0.005, 0.032, light.g - light.r) * smoothstep(0.08, 0.18, light.g - light.b) * growth;
        light = clamp(mix(light, light * vec3(0.95, 1.04, 0.96) + vec3(0.0, 0.010, 0.002), 0.60 * green), 0.0, 1.0);
        dark.rgb = mix(dark.rgb, dark.rgb * vec3(0.93, 1.03, 0.96), 0.60 * green);
        float flow = 0.13 * sin(root.x * 0.085 + 0.75 * sin(root.y * 0.105));
        lean = (rand01(pixel, 5u + salt) - 0.5) * 0.36 + flow;
        height = mix(1.5, 2.0, rand01(pixel, 4u + salt)) * mix(0.72, 1.0, smoothstep(0.0, 0.45, growth));
        shade = mix(0.06, 0.43, rand01(pixel, 6u + salt)) + 0.14 - 0.26 * t;
    } else {
        uint random = hash(pixel, 2u);
        float spread = float((random >> 8) % 31u);
        float base = 30.0 + ((random & 65536u) != 0u ? -spread : spread);
        shade = mix(min(base + 12.0, 60.0), max(base - 8.0, 0.0), t) / 128.0;
        height = (wear >= 200.0 ? 1.5 : 2.0) - 0.5 * float(random & 1u);
        lean = (rand01(pixel, 5u) - 0.5) * 0.36;
    }
    uint shape = hash(pixel, 81u + salt);
    float lengthScale = float(shape & 255u) / 255.0;
    bend *= 0.86 + 0.24 * lengthScale;
    float widthScale = 0.80 + 0.40 * (float((shape >> 8) & 255u) / 255.0);
    widthScale *= 1.0 + 0.5 * lod;
    float tuft = sin(dot(p, vec2(6.7, -4.1)) + 1.6 * sin(dot(p, vec2(2.4, 8.3))));
    height *= (1.20 + 1.65 * lengthScale + 0.32 * tuft) * growthScale;
    height *= (1.0 - 0.14 * wet) * inversesqrt(1.0 + dot(bend, bend));
    lean += 0.16 * tuft + 0.32 * (float(shape >> 24) / 255.0 - 0.5);
    float offset = lean + bend.x * height;
    float rise = height * t;
    float extent = (seasonal ? 0.53 : 0.66) * widthScale + 0.40 * abs(offset) + 0.65 / lawn.rect.z;
    float side = corner == 0u ? -extent : corner == 1u ? extent : 0.0;
    vec2 local = (root + vec2(side + offset * t, (bend.y * 0.5 - 1.0) * rise)) * lawn.rect.z;
    // Keep subpixel rounding independent of the camera offset.
    vec2 screen = lawn.rect.xy + roundEven(local * 256.0) / 256.0;
    float depth = dark.a + 0.00018 - rise * (0.003 * 0.81649658 / 40.0 + bend.y * 0.003 / 32.0);
    gl_Position = vec4((screen / lawn.canvas.xy * 2.0 - 1.0) * vec2(1.0, -1.0), depth, 1.0);
    outProfile = vec4(side, t, offset, seasonal ? lawn.rect.z : -lawn.rect.z);
    outRoot = (lawn.rect.xy + (root + vec2(0.0, 0.35)) * lawn.rect.z) / lawn.canvas.xy;
    vec2 ab = b.position - a.position;
    vec2 bc = c.position - b.position;
    // Project the whole blade back onto the terrain triangle, including tips that cross a tile edge.
    mat2 groundProjection = xFirst ? mat2(ab, bc) : mat2(bc, ab);
    if (abs(determinant(groundProjection)) > 1.0) {
        vec2 ground = p + inverse(groundProjection) * ((screen - lawn.rect.xy) / lawn.rect.z - root);
        int orientation = int(lawn.rooms.z);
        vec2 size = lawn.rooms.xy;
        if (orientation == 1) ground = vec2(size.y - ground.y, ground.x);
        if (orientation == 2) ground = size - ground;
        if (orientation == 3) ground = vec2(ground.y, size.x - ground.x);
        outGround = ground + lawn.rooms.w;
        outRoomRows = ((orientation & 1) == 0 ? size.y : size.x) + 2.0 * lawn.rooms.w;
    }
    float tilt = smoothstep(0.005, 0.17, dot(bend, bend));
    shade -= (tilt - 0.10) * (0.045 + 0.10 * t);
    shade += wet * 0.035 - t * dot(bend, lawn.sun.xy) * (0.08 + 0.04 * wet);
    vec3 rgb = clamp(mix(light, dark.rgb, shade), 0.0, 1.0);
    if (!seasonal) rgb = floor(rgb * 255.0 + 0.5) / 255.0;
    vec3 color = toLinear(rgb);
    if (lawn.season.x > 0.0 || lawn.season.y > 0.0) {
        const vec3 luma = vec3(0.2126, 0.7152, 0.0722);
        float lum = dot(color, luma);
        float green = smoothstep(0.06, 0.22, (color.g - max(color.r, color.b)) / max(color.g, 0.04));
        vec3 hue = lawn.season.x > 0.0
            ? mix(toLinear(vec3(0.408, 0.235, 0.125)), toLinear(vec3(0.565, 0.478, 0.220)), smoothstep(0.025, 0.13, lum))
            : toLinear(vec3(0.34, 0.45, 0.18));
        float amount = min(0.78, 0.72 * lawn.season.x + 0.18 * lawn.season.y);
        color = mix(color, hue * (lum / dot(hue, luma)), green * amount);
    }
    outColor = vec4(color * lawn.tint.rgb, widthScale);
}
