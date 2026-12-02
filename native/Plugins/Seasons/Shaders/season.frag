#version 450
#extension GL_GOOGLE_include_directive : require
#include "lot.glsl"

layout(set = 2, binding = 0) uniform sampler2D depthMap;
layout(set = 2, binding = 1) uniform sampler2D groundMap;
layout(set = 2, binding = 2) uniform sampler2D indoorMap;
layout(set = 2, binding = 3) uniform sampler2D source;
layout(set = 2, binding = 4) uniform sampler2D overheadMap;
layout(set = 2, binding = 5) uniform sampler2D simMap;
#include "ambientUniforms.glsl"
layout(location = 0) out vec4 color;
#include "lotSurface.glsl"
#include "architecture.glsl"
#define HAS_INDOOR_EXPOSURE
#include "seasonCommon.glsl"

void main() {
    ivec2 ip = ivec2(floor(gl_FragCoord.xy));
    vec4 orig = texelFetch(source, ip, 0);
    vec2 pixel = vec2(ip) + 0.5;
    if (pixel.x >= ambient.extent.x || pixel.y >= ambient.extent.y) {
        color = orig;
        return;
    }
    vec4 centre = positionAt(pixel);
    if (centre.w > 0.75) {
        color = orig;
        return;
    }
    vec3 src = unlitOutdoor(orig.rgb);
    bool ground = centre.w > 0.25;
    bool mapped = ambient.sunLot.w > 0.0;
    float key = ground ? (0.62 - texelFetch(groundMap, ip, 0).r) / 0.003 + ambient.view.w
                       : (0.62 - texelFetch(depthMap, ip, 0).r) / 0.003;
    vec3 here = lotPoint(centre.xy, key, ground, ambient.frame.xy);
    float outdoor = mapped ? 1.0 - indoors(here) : 1.0;
    if (mapped && !ground) outdoor = min(outdoor, 1.0 - indoors(here - vec3(0.0, 0.0, 0.25)));
    if (outdoor <= 0.0) {
        color = orig;
        return;
    }
    float skyExposed = mapped ? surfaceSkyExposure(ground ? here : here + vec3(0.0, 0.0, 0.45)) : 1.0;
    if (skyExposed <= 0.001) {
        color = orig;
        return;
    }
    vec2 lot = lotSource(here.xy);
    float springBloom = clamp(ambient.seasonExtra.y, 0.0, 1.0);
    float frost = clamp(ambient.seasonExtra2.y, 0.0, 1.0);
    float lum = dot(src, LUMA);
    float srcPondBlue = ground ? pondWaterOf(src) : 0.0;
    float green = smoothstep(0.06, 0.22, (src.g - max(src.r, src.b)) / max(src.g, 0.04)) * (1.0 - srcPondBlue);
    vec3 result = src;
    bool sim = textureSize(simMap, 0).x > 1 && texelFetch(simMap, ip, 0).r > 0.5;

    if (springBloom > 0.01 && ground && green > 0.05) {
        result = mix(src, recolor(src, srgbToLinear(vec3(0.34, 0.45, 0.18))), green * skyExposed * springBloom * 0.18);
    }
    if (frost > 0.02 && !sim && green > 0.05) {
        float rime = smoothstep(0.35, 0.82, valueNoise(lot * 6.0) * 0.55 + valueNoise(lot * 19.0 + 7.1) * 0.45);
        vec3 frostTint = srgbToLinear(vec3(0.78, 0.86, 0.95)) * clamp(lum / 0.12, 0.35, 1.25);
        result = mix(result, frostTint, frost * rime * green * skyExposed * (ground ? 0.34 : 0.22));
    }
    if (ambient.params.y < 0.01) {
        float overcastDim = 1.0 - 0.24 * clamp(ambient.clouds.x, 0.0, 1.0) - 0.12 * clamp(ambient.weather.x, 0.0, 1.0);
        float wetDark = 1.0 - 0.22 * clamp(ambient.weather.y, 0.0, 1.0) * (ground ? 1.0 : 0.55);
        result *= mix(1.0, overcastDim * wetDark, skyExposed);
    }
    if (all(lessThan(abs(result - src), vec3(1e-4)))) {
        color = orig;
        return;
    }
    color = vec4(litOutdoor(result), 1.0);
}
