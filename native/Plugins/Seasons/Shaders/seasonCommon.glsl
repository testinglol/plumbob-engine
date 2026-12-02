const vec3 WORLD_UP = vec3(0.0, -0.8660254, 0.5);
const vec3 SNOW = vec3(0.76, 0.83, 0.94);
const vec3 SNOW_SHADE = vec3(0.46, 0.55, 0.72);
const vec3 DIRT_LIGHT = vec3(0.337, 0.178, 0.053);
const vec3 DIRT_DARK = vec3(0.082, 0.045, 0.006);
const float SNOW_FIELD_TEXELS = 24.0;
const float SNOW_FIELD_MARGIN = 14.0;

vec3 recolor(vec3 like, vec3 hue) {
    return hue * (dot(like, LUMA) / max(dot(hue, LUMA), 1e-3));
}

vec3 srgbToLinear(vec3 c) {
    return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c));
}

vec3 mixPerceptual(vec3 a, vec3 b, float t) {
    vec3 m = mix(sqrt(max(a, vec3(0.0))), sqrt(max(b, vec3(0.0))), clamp(t, 0.0, 1.0));
    return m * m;
}

float greenOf(vec3 c) {
    return smoothstep(0.06, 0.22, (c.g - max(c.r, c.b)) / max(c.g, 0.04));
}

float foliageOf(vec3 c) {
    float g = greenOf(c);
    float olive = smoothstep(1.30, 1.80, c.g / max(c.b, 0.008))
                * smoothstep(1.10, 0.96, c.r / max(c.g, 0.008))
                * smoothstep(0.015, 0.045, c.g);
    return max(g, 0.85 * olive);
}

float pondWaterOf(vec3 c) {
    return smoothstep(1.18, 1.65, c.b / max(c.r, 0.0008))
         * smoothstep(0.92, 1.22, c.b / max(c.g, 0.0008))
         * smoothstep(0.003, 0.010, c.b);
}

vec3 unlitOutdoor(vec3 c) {
    return c / max(ambient.outdoorTint.rgb, vec3(0.02));
}

vec3 litOutdoor(vec3 c) {
    return c * clamp(ambient.outdoorTint.rgb, vec3(0.0), vec3(1.0));
}

vec3 maxUnlitOutdoor() {
    return vec3(1.0) / max(ambient.outdoorTint.rgb, vec3(0.20));
}

#ifdef HAS_INDOOR_EXPOSURE
float surfaceSkyExposure(vec3 point) {
    float exp0 = architecturalExposure(point);
    if (exp0 > 0.5) return 1.0;
    ivec2 mSize = textureSize(indoorMap, 0);
    if (mSize.x <= 1) return exp0;
    int bandH = indoorBandH(mSize);
    int stories = max(1, mSize.y / max(1, 5 * bandH));
    ivec2 iAt = ivec2(floor(point.xy + ambient.frame.w));
    int baseCode = maskCatFast(iAt, 1, 0, mSize, bandH, stories);
    if (baseCode == 0) return exp0;
    float ground = ambient.contact.w + float(baseCode - 1) / 8.0;
    int row = clamp(int(floor((point.z - ground + 0.0999) / STORY_HEIGHT)), 0, stories - 1);
    if (maskCatFast(iAt, 0, row, mSize, bandH, stories) < 2) return exp0;
    int part = maskCatFast(iAt, 2, row, mSize, bandH, stories) & 7;
    if (part == 0) return exp0;
    vec2 toward = part == 1 ? vec2(1.0, -1.0) : part == 2 ? vec2(-1.0, 1.0) : part == 3 ? vec2(-1.0) : vec2(1.0);
    float d = dot(point.xy + ambient.frame.w - vec2(iAt) - 0.5, toward);
    if (d >= 0.06) return 0.0;
    vec2 outStep = -normalize(toward) * 0.78;
    float nbrExp = architecturalExposure(vec3(point.xy + outStep, point.z));
    return nbrExp * (1.0 - smoothstep(-0.06, 0.06, d));
}
#endif
