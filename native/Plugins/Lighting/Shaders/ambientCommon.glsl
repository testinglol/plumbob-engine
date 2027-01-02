#include "simDepth.glsl"

const float PI = 3.14159265;
const int SLICES = 4;
const int STEPS = 4;
const int SHADOW_STEPS = 120;
const float MAX_CASTER_HEIGHT = 10.5;
const int LAMP_STEPS = 16;
const float LAMP_ROOM_GLOW = 0.20;
const int LAMP_MARCH_STEPS = 32;
const int CONTACT_DIRECTIONS = 8;
const int CONTACT_STEPS = 3;


// How far a surface at depth z under a screen pixel stands above the terrain, in scene pixels up the screen: its depth
// gap to the terrain behind it over the terrain's own depth slope down the screen (a vertical rise r on screen moves a
// surface a third as far toward the camera as the terrain behind it falls back, so the gap is 4/3 of the slope times r).
float riseAt(vec2 pixel, float z) {
    float ground = groundAt(pixel);
    float below = groundAt(pixel + vec2(0.0, 4.0));
    if (ground < -1.0e4 || below < -1.0e4) return 0.0;
    float slope = (below - ground) * ambient.view.z / 4.0;
    return slope > 0.1 ? max(0.0, (z - ground) / (slope * 4.0 / 3.0)) : 0.0;
}

float noise(vec2 pixel) { return fract(52.9829189 * fract(dot(pixel, vec2(0.06711056, 0.00583715)))); }

// Value noise eased to the fifth power, whose slope is smooth across the cells too, so outlines cut from it stay round.
float smoothNoise(vec2 q) {
    vec2 i = floor(q), f = fract(q);
    f = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
    return mix(mix(hash12(i), hash12(i + vec2(1, 0)), f.x), mix(hash12(i + vec2(0, 1)), hash12(i + vec2(1, 1)), f.x), f.y);
}

#ifndef LAMP_STATIC_PASS
// What the camera sees at a lot point. x: how surely the point is hidden (0 where the camera sees past it to a surface
// behind, 1 where a surface stands in front of it or it is off screen); the height map only knows the top of what
// stands over each spot, and a point the camera sees through, such as a gap between leaves, is empty. y: how surely the
// point lies inside a sprite seen in front of it, taking each sprite pixel as a shell SHELL_DEPTH deep: a tree's canopy
// reconstructs as a thin sheet, so this is what lets its silhouette, gaps and all, cast.
vec2 hiddenAtWorld(vec2 wp, float key, vec2 wSize, float shellDepth, float frontSoft) {
    if (any(lessThan(wp, vec2(1.0))) || any(greaterThanEqual(wp, wSize - 1.0))) return vec2(0.0);
    vec2 uv = wp / wSize;
    vec4 wFront = textureGather(worldDepthMap, uv);
    if (min(min(wFront.x, wFront.y), min(wFront.z, wFront.w)) >= 0.9999) return vec2(0.0);
    vec2 f = fract(wp - 0.5);
    float backSoft = max(0.13, 0.48 * shellDepth);
    vec4 vFront = step(wFront, vec4(0.9999));
    vec4 bFront = (0.62 - wFront) / 0.003 - key;
    vec4 vis = vFront * smoothstep(0.38 * shellDepth, 0.82 * shellDepth, bFront)
                      * (1.0 - smoothstep(1.85, 2.75, bFront));
    vec4 shlF = vFront * clamp((bFront + 0.55 * frontSoft) / frontSoft, 0.0, 1.0)
                       * clamp((shellDepth - bFront) / backSoft, 0.0, 1.0);
    vec4 shl = shlF;
    if (min(min(shlF.x, shlF.y), min(shlF.z, shlF.w)) < 0.99) {
        vec4 wBack = textureGather(worldBackDepthMap, uv);
        vec4 vBack = step(vec4(0.0001), wBack) * step(wBack, vec4(0.9999));
        vec4 bBack = (0.62 - wBack) / 0.003 - key;
        vec4 shlB = vBack * clamp((bBack + 0.55 * frontSoft) / frontSoft, 0.0, 1.0)
                          * clamp((shellDepth - bBack) / backSoft, 0.0, 1.0);
        shl = max(shlF, shlB);
    }
    return vec2(
        mix(mix(vis.w, vis.z, f.x), mix(vis.x, vis.y, f.x), f.y),
        mix(mix(shl.w, shl.z, f.x), mix(shl.x, shl.y, f.x), f.y));
}

vec2 hiddenAtSoft(vec3 q, float spreadPx, vec2 rayPerp, vec2 rayDirPx, float keyPerPx, float shellDepth, float frontSoft, vec2 diskJitter) {
    vec2 scene = vec2(32.0 * (q.x - q.y), 16.0 * (q.x + q.y) - 40.0 * q.z) + ambient.frame.xy;
    float key = q.x + q.y + 0.8 * q.z;
    if (ambient.shadowView.w > 0.5) {
        vec2 wSize = vec2(textureSize(worldDepthMap, 0));
        vec2 wp = ambient.shadowView.xy + scene * ambient.shadowView.z;
        float w1 = smoothstep(0.25, 1.00, spreadPx);
        float r = spreadPx * w1;
        vec2 off = rayPerp * (diskJitter.x * r) + rayDirPx * (diskJitter.y * 0.78 * r);
        float kOff = keyPerPx * (diskJitter.y * 0.78 * r);
        return hiddenAtWorld(wp + off, key + kOff, wSize, shellDepth, frontSoft);
    }
    vec2 pixel = floor(ambient.view.xy + scene * ambient.view.z) + 0.5;
    if (any(lessThan(pixel, vec2(0.0))) || pixel.x >= ambient.extent.x || pixel.y >= ambient.extent.y) return vec2(1.0, 0.0);
    float depth = texelFetch(depthMap, ivec2(pixel), 0).r;
    if (depth < 1.0) {
        float behind = (0.62 - depth) / 0.003 - key;
        float backSoft = max(0.14, 0.48 * shellDepth);
        return vec2(clamp((behind + 0.06) / 0.18, 0.0, 1.0),
                    clamp((behind + 0.55 * frontSoft) / frontSoft, 0.0, 1.0) * clamp((shellDepth - behind) / backSoft, 0.0, 1.0));
    }
    float ground = texelFetch(groundMap, ivec2(pixel), 0).r;
    if (ground >= 1.0) return vec2(0.0);
    vec3 lot = lotPoint(scene, (0.62 - ground) / 0.003 + ambient.view.w, true, ambient.frame.xy);
    return vec2(clamp((lot.x + lot.y + 0.8 * lot.z - key + 0.4) / 0.3, 0.0, 1.0), 0.0);
}
#endif

int storyRowAt(ivec2 cell, float z, float fallbackBase, float margin) {
    int stories = indoorStories();
    float base0 = floorAt(cell, 0, fallbackBase);
    return clamp(int(floor((z - base0 + margin) / STORY_HEIGHT)), 0, stories - 1);
}

// Bilinear 2x2 exact 4-view [backKey, frontKey] depth-interval sample for one slice of voxelMap.
float sampleHullSlice(vec2 op, float key, int yOffset, ivec2 sliceMax, float pad) {
    vec2 p = op - 0.5;
    ivec2 i0 = ivec2(floor(p));
    vec2 f = clamp(p - vec2(i0), 0.0, 1.0);
    ivec2 c00 = clamp(i0, ivec2(0), sliceMax);
    ivec2 c10 = clamp(i0 + ivec2(1, 0), ivec2(0), sliceMax);
    ivec2 c01 = clamp(i0 + ivec2(0, 1), ivec2(0), sliceMax);
    ivec2 c11 = clamp(i0 + ivec2(1, 1), ivec2(0), sliceMax);

    ivec4 r00 = ivec4(texelFetch(voxelMap, ivec2(c00.x, c00.y + yOffset), 0) * 255.0 + 0.5);
    ivec4 r10 = ivec4(texelFetch(voxelMap, ivec2(c10.x, c10.y + yOffset), 0) * 255.0 + 0.5);
    ivec4 r01 = ivec4(texelFetch(voxelMap, ivec2(c01.x, c01.y + yOffset), 0) * 255.0 + 0.5);
    ivec4 r11 = ivec4(texelFetch(voxelMap, ivec2(c11.x, c11.y + yOffset), 0) * 255.0 + 0.5);

    int f00 = r00.r * 256 + r00.g;
    int f10 = r10.r * 256 + r10.g;
    int f01 = r01.r * 256 + r01.g;
    int f11 = r11.r * 256 + r11.g;
    if ((f00 | f10 | f01 | f11) == 0) return 0.0;

    float v00 = f00 == 0 ? 0.0 : smoothstep(-pad, 0.04, (float(f00) / 256.0 - 16.0) - key) * smoothstep(-pad, 0.04, key - (float(r00.b * 256 + r00.a) / 256.0 - 16.0));
    float v10 = f10 == 0 ? 0.0 : smoothstep(-pad, 0.04, (float(f10) / 256.0 - 16.0) - key) * smoothstep(-pad, 0.04, key - (float(r10.b * 256 + r10.a) / 256.0 - 16.0));
    float v01 = f01 == 0 ? 0.0 : smoothstep(-pad, 0.04, (float(f01) / 256.0 - 16.0) - key) * smoothstep(-pad, 0.04, key - (float(r01.b * 256 + r01.a) / 256.0 - 16.0));
    float v11 = f11 == 0 ? 0.0 : smoothstep(-pad, 0.04, (float(f11) / 256.0 - 16.0) - key) * smoothstep(-pad, 0.04, key - (float(r11.b * 256 + r11.a) / 256.0 - 16.0));
    return mix(mix(v00, v10, f.x), mix(v01, v11, f.x), f.y);
}

#include "objectHull.glsl"
float dualViewHullAtPrecomp(vec3 q, ivec2 oSize, int halfH, float topMarginHalf, ivec2 sliceMax, vec2 lotSz, float spreadPx) {
    float pad = 0.18 + 0.02 * spreadPx;
    vec2 op0 = vec2((q.x - q.y + lotSz.x) * 16.0, (q.x + q.y) * 8.0 - q.z * 20.0 + topMarginHalf);
    if (any(lessThan(op0, vec2(0.0))) || op0.x >= float(oSize.x) || op0.y >= float(halfH)) return 0.0;
    float key0 = q.x + q.y + 0.8 * q.z;
    float in0 = sampleHullSlice(op0, key0, 0, sliceMax, pad);
    if (in0 <= 0.01) return 0.0;

    vec3 qB = vec3(lotSz.y - q.y, q.x, q.z);
    vec2 op1 = vec2((qB.x - qB.y + lotSz.x) * 16.0, (qB.x + qB.y) * 8.0 - qB.z * 20.0 + topMarginHalf);
    if (any(lessThan(op1, vec2(0.0))) || op1.x >= float(oSize.x) || op1.y >= float(halfH)) return 0.0;
    float key1 = qB.x + qB.y + 0.8 * qB.z;
    float in1 = sampleHullSlice(op1, key1, halfH, sliceMax, pad);
    return min(in0, in1);
}

float dualViewHullAt(vec3 q, ivec2 oSize, vec2 lotSz, vec2 jitter, float spreadPx) {
    int aoRows = voxelAoRows(oSize);
    int halfH = oSize.x / 2 + 128 + 256 * aoRows;
    float topMarginHalf = float(64 + 256 * aoRows);
    ivec2 sliceMax = ivec2(oSize.x - 1, halfH - 1);
    return dualViewHullAtPrecomp(q, oSize, halfH, topMarginHalf, sliceMax, lotSz, spreadPx);
}

#ifndef LAMP_STATIC_PASS
// Exact 3D front-to-back depth-interval test for dynamic 3D Sim meshes (worldDepthMap + worldBackDepthMap).
float dynamicSimOccAt(vec3 q, float pad) {
    if (ambient.shadowView.w <= 0.5) return 0.0;
    vec2 scene = vec2(32.0 * (q.x - q.y), 16.0 * (q.x + q.y) - 40.0 * q.z) + ambient.frame.xy;
    vec2 wSize = vec2(textureSize(worldDepthMap, 0));
    vec2 wp = ambient.shadowView.xy + scene * ambient.shadowView.z;
    if (any(lessThan(wp, vec2(0.5))) || any(greaterThanEqual(wp, wSize - 0.5))) return 0.0;
    vec2 uv = wp / wSize;
    vec4 wFront = textureGather(worldDepthMap, uv);
    if (min(min(wFront.x, wFront.y), min(wFront.z, wFront.w)) >= 0.9999) return 0.0;
    vec4 wBack = textureGather(worldBackDepthMap, uv);
    float key = q.x + q.y + 0.8 * q.z;
    vec4 inSim = simSpanOcc(wFront, wBack, key, key, pad, 0.04);
    vec2 f = fract(wp - 0.5);
    return mix(mix(inSim.w, inSim.z, f.x), mix(inSim.x, inSim.y, f.x), f.y);
}
#endif

float sampleHullDilated(vec2 op, float key, int yOffset, ivec2 sliceMax, float pad) {
    ivec2 center = ivec2(floor(op));
    float best = 0.0;
    for (int dy = -1; dy <= 1; dy++) {
        for (int dx = -1; dx <= 1; dx++) {
            ivec2 c = clamp(center + ivec2(dx, dy), ivec2(0), sliceMax);
            ivec4 r = ivec4(texelFetch(voxelMap, ivec2(c.x, c.y + yOffset), 0) * 255.0 + 0.5);
            int f = r.r * 256 + r.g;
            if (f == 0) continue;
            float frontKey = float(f) / 256.0 - 16.0;
            float backKey = float(r.b * 256 + r.a) / 256.0 - 16.0;
            float v = smoothstep(-pad, 0.06, frontKey - key) * smoothstep(-pad, 0.06, key - backKey);
            best = max(best, v);
        }
    }
    return best;
}

float dualViewHullSolid(vec3 q, ivec2 oSize, int halfH, float topMarginHalf, ivec2 sliceMax, vec2 lotSz, float pad) {
    vec2 op0 = vec2((q.x - q.y + lotSz.x) * 16.0, (q.x + q.y) * 8.0 - q.z * 20.0 + topMarginHalf);
    if (any(lessThan(op0, vec2(0.0))) || op0.x >= float(oSize.x) || op0.y >= float(halfH)) return 0.0;
    float in0 = sampleHullDilated(op0, q.x + q.y + 0.8 * q.z, 0, sliceMax, pad);
    if (in0 <= 0.01) return 0.0;
    vec3 qB = vec3(lotSz.y - q.y, q.x, q.z);
    vec2 op1 = vec2((qB.x - qB.y + lotSz.x) * 16.0, (qB.x + qB.y) * 8.0 - qB.z * 20.0 + topMarginHalf);
    if (any(lessThan(op1, vec2(0.0))) || op1.x >= float(oSize.x) || op1.y >= float(halfH)) return 0.0;
    float in1 = sampleHullDilated(op1, qB.x + qB.y + 0.8 * qB.z, halfH, sliceMax, pad);
    return min(in0, in1);
}

#ifndef LAMP_STATIC_PASS
float dynamicSimOccFast(vec3 q, float pad) {
    if (ambient.shadowView.w <= 0.5) return 0.0;
    vec2 scene = vec2(32.0 * (q.x - q.y), 16.0 * (q.x + q.y) - 40.0 * q.z) + ambient.frame.xy;
    vec2 wSize = vec2(textureSize(worldDepthMap, 0));
    vec2 wp = ambient.shadowView.xy + scene * ambient.shadowView.z;
    if (any(lessThan(wp, vec2(0.5))) || any(greaterThanEqual(wp, wSize - 0.5))) return 0.0;
    ivec2 c = ivec2(floor(wp));
    float wFront = texelFetch(worldDepthMap, c, 0).r;
    if (wFront >= 0.9999) return 0.0;
    float wBack = texelFetch(worldBackDepthMap, c, 0).r;
    if (wBack <= 0.0001 || wBack >= 0.9999) return 0.0;
    float key = q.x + q.y + 0.8 * q.z;
    return simSpanOcc(vec4(wFront), vec4(wBack), key, key, pad, 0.04).x;
}
#endif
