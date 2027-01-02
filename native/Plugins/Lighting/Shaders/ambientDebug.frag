#version 450
#extension GL_GOOGLE_include_directive : require
#include "lot.glsl"

// Depth-sprite ambient occlusion and sun shadows. The lot camera is an orthographic 30° projection, so the depth buffer
// gives each pixel's exact position: scene pixels across and down, and the distance toward the camera from the depth
// key (depth = 0.9 - 0.003 (x + y + 0.8 altitude), one x + y step being 32 cos 30° scene pixels along the view axis).
// Level-1 floors and terrain draw without depth, so where the lot's depth is clear the terrain's own depth (drawn to a
// second target) is used, and where both are clear lies the backdrop around the lot. From those positions the pass
// takes a horizon-based occlusion over a few screen slices (GTAO with a constant view vector) and contact shadows on the
// ground. Sun shadows are cast in the lot itself: each pixel's point on the lot (lot.glsl) marches toward the sun across
// the lot's height map, which heightScatter.vert fills from the same depth. The product is multiplied into the lot's
// colour. Lit lamps add warm light pools, each with its own soft shadow, so the term runs from 0 to 2 and is written at
// half scale for the blur pass's double-modulate blend.
layout(set = 2, binding = 0) uniform sampler2D depthMap;
layout(set = 2, binding = 1) uniform sampler2D groundMap;
layout(set = 2, binding = 2) uniform sampler2D heightMap;
layout(set = 2, binding = 3) uniform sampler2D indoorMap;
layout(set = 2, binding = 4) uniform sampler2D contactMap;
layout(set = 2, binding = 6) uniform sampler2D overheadMap;
layout(set = 2, binding = 5) uniform sampler2D seasonalSurface;
layout(set = 2, binding = 7) uniform sampler2D worldDepthMap;
layout(set = 2, binding = 8) uniform sampler2D worldBackDepthMap;
layout(set = 2, binding = 9) uniform sampler2D voxelMap;
layout(set = 2, binding = 10) uniform sampler2D simMaskMap;
layout(set = 2, binding = 11) uniform sampler2D sceneColorMap;
layout(set = 2, binding = 12) uniform sampler2D bounceMap;
layout(set = 2, binding = 13) uniform sampler2D sunShadowMap;
layout(set = 2, binding = 14) uniform sampler2D objectAoMap;
layout(set = 2, binding = 15) uniform sampler2D builtSurfaceMap;
#define AMBIENT_PASS
#include "ambientUniforms.glsl"
layout(location = 0) out vec4 color;
#include "lotSurface.glsl"
#include "architecture.glsl"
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

#define AMBIENT_DEBUG
#include "lampShadow.glsl"
#include "windowLight.glsl"

// Planar roof classifier for rain darkening & sheen: matches continuous pitched or flat roof slopes
// above Story 1 while strictly rejecting indoor-poking roof geometry, walls, windows, and covered fixtures.
bool isRainRoofPixel(vec2 pixel, vec3 p0, vec3 here, vec3 nSurf) {
    float roofBase = terrainBaseAt(here.xy, here.z);
    if (here.z - roofBase <= STORY_HEIGHT + 0.05) return false;
    const vec3 ROOF_UP = vec3(0.0, -0.8660254, 0.5);
    float surfFacing = dot(nSurf, ROOF_UP);
    if (surfFacing <= 0.24) return false;
    if (architecturalExposure(here + vec3(0.0, 0.0, 0.45)) <= 0.5) return false;

    vec2 maxPx = ambient.extent.xy - 0.5;
    float rP = max(2.0, 6.5 * ambient.view.z);
    float wP = max(0.8, 1.5 * ambient.view.z);
    for (int i = 0; i < 12; i++) {
        vec2 dir;
        if (i < 8) {
            float a = float(i) * 0.7853982;
            dir = vec2(cos(a), sin(a));
        } else {
            float sx = (i == 8 || i == 9) ? 0.8944272 : -0.8944272;
            float sy = (i == 8 || i == 10) ? 0.4472136 : -0.4472136;
            dir = vec2(sx, sy);
        }
        vec2 perp = vec2(-dir.y, dir.x);
        vec2 pML = clamp(pixel + dir * (0.5 * rP) + perp * (0.5 * wP), vec2(0.5), maxPx);
        vec2 pMR = clamp(pixel + dir * (0.5 * rP) - perp * (0.5 * wP), vec2(0.5), maxPx);
        vec2 pT  = clamp(pixel + dir * rP,                             vec2(0.5), maxPx);
        vec2 pL  = clamp(pixel + dir * rP + perp * wP,                 vec2(0.5), maxPx);
        vec2 pR  = clamp(pixel + dir * rP - perp * wP,                 vec2(0.5), maxPx);
        if (length(pT - pixel) < 0.70 * rP || length(pL - pR) < 0.75 * wP) continue;
        vec4 qML = positionAt(pML);
        vec4 qMR = positionAt(pMR);
        vec4 qT  = positionAt(pT);
        vec4 qL  = positionAt(pL);
        vec4 qR  = positionAt(pR);
        if (qML.w < 0.25 && abs(qML.z - p0.z) < 14.0 &&
            qMR.w < 0.25 && abs(qMR.z - p0.z) < 14.0 &&
            qT.w  < 0.25 && abs(qT.z  - p0.z) < 22.0 &&
            qL.w  < 0.25 && abs(qL.z  - p0.z) < 22.0 &&
            qR.w  < 0.25 && abs(qR.z  - p0.z) < 22.0 &&
            abs(qL.z - qR.z) < 7.5) {
            vec3 cr = cross(qL.xyz - p0, qR.xyz - p0);
            float crLen = length(cr);
            if (crLen > 1.0) {
                vec3 nW = cr / crLen;
                if (nW.z < 0.0) nW = -nW;
                float wFacing = dot(nW, ROOF_UP);
                if (wFacing > 0.32 && wFacing < 0.90 && nW.z > 0.35 && abs(nW.x) > 0.15) {
                    float errML = abs(dot(qML.xyz - p0, nW)) / nW.z;
                    float errMR = abs(dot(qMR.xyz - p0, nW)) / nW.z;
                    float errT  = abs(dot(qT.xyz  - p0, nW)) / nW.z;
                    if (errML < 0.55 && errMR < 0.55 && errT < 0.55) return true;
                }
            }
        }
    }
    if (surfFacing >= 0.91) {
        float rF = max(6.0, 22.0 * ambient.view.z);
        float wF = max(3.0, 10.0 * ambient.view.z);
        for (int i = 0; i < 8; i++) {
            float a = float(i) * 0.7853982;
            vec2 dir = vec2(cos(a), sin(a));
            vec2 perp = vec2(-dir.y, dir.x);
            vec2 pML = pixel + dir * (0.5 * rF) + perp * (0.5 * wF);
            vec2 pMR = pixel + dir * (0.5 * rF) - perp * (0.5 * wF);
            vec2 pT  = pixel + dir * rF;
            vec2 pL  = pixel + dir * rF + perp * wF;
            vec2 pR  = pixel + dir * rF - perp * wF;
            if (any(lessThan(pML, vec2(0.5))) || any(greaterThan(pML, maxPx)) ||
                any(lessThan(pMR, vec2(0.5))) || any(greaterThan(pMR, maxPx)) ||
                any(lessThan(pT,  vec2(0.5))) || any(greaterThan(pT,  maxPx)) ||
                any(lessThan(pL,  vec2(0.5))) || any(greaterThan(pL,  maxPx)) ||
                any(lessThan(pR,  vec2(0.5))) || any(greaterThan(pR,  maxPx))) continue;
            vec4 qML = positionAt(pML);
            vec4 qMR = positionAt(pMR);
            vec4 qT  = positionAt(pT);
            vec4 qL  = positionAt(pL);
            vec4 qR  = positionAt(pR);
            if (qML.w < 0.25 && abs(qML.z - p0.z) < 28.0 &&
                qMR.w < 0.25 && abs(qMR.z - p0.z) < 28.0 &&
                qT.w  < 0.25 && abs(qT.z  - p0.z) < 48.0 &&
                qL.w  < 0.25 && abs(qL.z  - p0.z) < 48.0 &&
                qR.w  < 0.25 && abs(qR.z  - p0.z) < 48.0 &&
                abs(qL.z - qR.z) < 20.0) {
                vec3 cr = cross(qL.xyz - p0, qR.xyz - p0);
                float crLen = length(cr);
                if (crLen > 1.0) {
                    vec3 nW = cr / crLen;
                    if (nW.z < 0.0) nW = -nW;
                    float wFacing = dot(nW, ROOF_UP);
                    if (wFacing >= 0.92 && nW.z > 0.35) {
                        float errML = abs(dot(qML.xyz - p0, nW)) / nW.z;
                        float errMR = abs(dot(qMR.xyz - p0, nW)) / nW.z;
                        float errT  = abs(dot(qT.xyz  - p0, nW)) / nW.z;
                        if (errML < 0.80 && errMR < 0.80 && errT < 0.80) return true;
                    }
                }
            }
        }
    }
    return false;
}

void dayPalette(float p, out vec3 sunCol, out vec3 shadeCol, out vec3 winCol) {
    float t1 = smoothstep(0.08, 0.26, p);
    float t2 = smoothstep(0.28, 0.48, p);
    float t3 = smoothstep(0.54, 0.76, p);
    float t4 = smoothstep(0.76, 0.93, p);

    sunCol = mix(vec3(1.26, 0.93, 0.74), vec3(0.94, 1.01, 1.08), t1);
    sunCol = mix(sunCol, vec3(1.02, 1.01, 0.96), t2);
    sunCol = mix(sunCol, vec3(1.14, 1.00, 0.81), t3);
    sunCol = mix(sunCol, vec3(1.30, 0.89, 0.56), t4);

    shadeCol = mix(vec3(0.75, 0.85, 1.25), vec3(0.80, 0.94, 1.22), t1);
    shadeCol = mix(shadeCol, vec3(0.84, 0.94, 1.18), t2);
    shadeCol = mix(shadeCol, vec3(0.79, 0.89, 1.21), t3);
    shadeCol = mix(shadeCol, vec3(0.72, 0.80, 1.26), t4);

    winCol = mix(vec3(1.18, 0.82, 0.58), vec3(0.96, 0.99, 1.04), t1);
    winCol = mix(winCol, vec3(1.02, 0.97, 0.88), t2);
    winCol = mix(winCol, vec3(1.10, 0.88, 0.60), t3);
    winCol = mix(winCol, vec3(1.20, 0.70, 0.36), t4);
}

#include "ambientOcclusion.glsl"

void main() {
    float ambScale = ambient.extent.w > 0.5 ? ambient.extent.w : 1.0;
    vec2 rawPx = termPixel(floor(gl_FragCoord.xy), ambScale);
    if (rawPx.x >= ambient.extent.x + ambScale || rawPx.y >= ambient.extent.y + ambScale) { color = vec4(0.5, 0.5, 0.5, 1.0); return; }
    ivec2 limitPx = max(ivec2(ambient.extent.xy) - 1, ivec2(0));
    ivec2 fullPx = clamp(ivec2(floor(rawPx)), ivec2(0), limitPx);
    vec2 pixel = vec2(fullPx) + 0.5;
    vec4 centre = positionAt(pixel);
    if (centre.w > 0.75) { color = vec4(0.5, 0.5, 0.5, 1.0); return; }
    float scale = ambient.view.z;
    vec4 lift = ambient.drift.y <= 0.0 && textureSize(seasonalSurface, 0).x > 1
        ? texelFetch(seasonalSurface, fullPx, 0) : vec4(0.0);
    bool onSnow = lift.z > 0.5;
    vec4 built = texelFetch(builtSurfaceMap, fullPx, 0);
    int kind = int(built.a * 4.0 + 0.5);
    float closedCentreDepth = receiverDepth(fullPx, limitPx, kind, onSnow, centre);
    int builtKind = centre.w < 0.25 && !onSnow ? kind : 0;
    vec3 p = centre.xyz;

    vec3 normal;
    vec3 nSurf;
    vec3 pSmooth = p;
    float gradJump;
    bool hasVertGrad = true;
    if (builtKind == 1) {
        nSurf = WORLD_UP;
        normal = wrappedNormal(nSurf);
        gradJump = 0.0;
    } else {
        bool isSprite = centre.w < 0.25;
        float step = isSprite
            ? clamp(2.6 * scale, max(2.6, ambScale * 1.35), max(5.5, 2.6 * scale))
            : clamp(1.75 * scale, max(1.75, ambScale), max(4.0, 1.75 * scale));
        float maxCont = max(3.5, 1.35 * step / max(scale, 0.25));
        vec4 leftP = positionAt(pixel - vec2(step, 0)), rightP = positionAt(pixel + vec2(step, 0));
        vec4 upP = positionAt(pixel - vec2(0, step)), downP = positionAt(pixel + vec2(0, step));
        vec3 left = leftP.xyz, right = rightP.xyz, up = upP.xyz, down = downP.xyz;
        bool lOk = leftP.w < 0.75 && ((leftP.w < 0.25) == isSprite) && abs(p.z - left.z) < maxCont;
        bool rOk = rightP.w < 0.75 && ((rightP.w < 0.25) == isSprite) && abs(right.z - p.z) < maxCont;
        bool uOk = upP.w < 0.75 && ((upP.w < 0.25) == isSprite) && abs(p.z - up.z) < maxCont;
        bool dOk = downP.w < 0.75 && ((downP.w < 0.25) == isSprite) && abs(down.z - p.z) < maxCont;
        float creaseTol = max(2.2, 0.55 * step / max(scale, 0.25));
        float dLx = p.z - left.z, dRx = right.z - p.z;
        float dUy = p.z - up.z, dDy = down.z - p.z;
        bool xSmooth = lOk && rOk && abs(dRx - dLx) < creaseTol && (dRx * dLx >= -0.05);
        bool ySmooth = uOk && dOk && abs(dDy - dUy) < creaseTol && (dDy * dUy >= -0.05);
        float dxSpan = step;
        float dySpan = step;
        vec3 dx = xSmooth ? 0.5 * (right - left)
                : (lOk ? (p - left)
                : (rOk ? (right - p) : vec3(step / max(scale, 0.25), 0.0, 0.0)));
        vec3 dy = ySmooth ? 0.5 * (down - up)
                : (uOk ? (p - up)
                : (dOk ? (down - p) : vec3(0.0, step / max(scale, 0.25), 0.0)));
        float fineStep = max(1.0, ambScale);
        if (!lOk && !rOk && step > fineStep + 0.5) {
            float fineMaxCont = max(1.8, 1.35 * fineStep / max(scale, 0.25));
            vec4 lfP = positionAt(pixel - vec2(fineStep, 0.0)), rfP = positionAt(pixel + vec2(fineStep, 0.0));
            bool lfOk = lfP.w < 0.75 && ((lfP.w < 0.25) == isSprite) && abs(p.z - lfP.z) < fineMaxCont;
            bool rfOk = rfP.w < 0.75 && ((rfP.w < 0.25) == isSprite) && abs(rfP.z - p.z) < fineMaxCont;
            if (lfOk || rfOk) {
                dxSpan = fineStep;
                dx = (lfOk && rfOk) ? 0.5 * (rfP.xyz - lfP.xyz) : (lfOk ? (p - lfP.xyz) : (rfP.xyz - p));
            }
        }
        hasVertGrad = uOk || dOk;
        if (!uOk && !dOk && step > fineStep + 0.5) {
            float fineMaxCont = max(1.8, 1.35 * fineStep / max(scale, 0.25));
            vec4 ufP = positionAt(pixel - vec2(0.0, fineStep)), dfP = positionAt(pixel + vec2(0.0, fineStep));
            bool ufOk = ufP.w < 0.75 && ((ufP.w < 0.25) == isSprite) && abs(p.z - ufP.z) < fineMaxCont;
            bool dfOk = dfP.w < 0.75 && ((dfP.w < 0.25) == isSprite) && abs(dfP.z - p.z) < fineMaxCont;
            hasVertGrad = ufOk || dfOk;
            if (hasVertGrad) {
                dySpan = fineStep;
                dy = (ufOk && dfOk) ? 0.5 * (dfP.xyz - ufP.xyz) : (ufOk ? (p - ufP.xyz) : (dfP.xyz - p));
            }
        }
        if (isSprite) {
            float step2 = step * 2.0;
            float maxCont2 = max(6.0, 1.55 * step2 / max(scale, 0.25));
            vec4 l2P = positionAt(pixel - vec2(step2, 0)), r2P = positionAt(pixel + vec2(step2, 0));
            vec4 u2P = positionAt(pixel - vec2(0, step2)), d2P = positionAt(pixel + vec2(0, step2));
            vec3 l2 = l2P.xyz, r2 = r2P.xyz, u2 = u2P.xyz, d2 = d2P.xyz;
            bool l2Ok = lOk && l2P.w < 0.25 && abs(left.z - l2.z) < maxCont && abs(p.z - l2.z) < maxCont2 && abs((p.z - left.z) - (left.z - l2.z)) < creaseTol;
            bool r2Ok = rOk && r2P.w < 0.25 && abs(r2.z - right.z) < maxCont && abs(r2.z - p.z) < maxCont2 && abs((r2.z - right.z) - (right.z - p.z)) < creaseTol;
            bool u2Ok = uOk && u2P.w < 0.25 && abs(up.z - u2.z) < maxCont && abs(p.z - u2.z) < maxCont2 && abs((p.z - up.z) - (up.z - u2.z)) < creaseTol;
            bool d2Ok = dOk && d2P.w < 0.25 && abs(d2.z - down.z) < maxCont && abs(d2.z - p.z) < maxCont2 && abs((d2.z - down.z) - (down.z - p.z)) < creaseTol;
            if (xSmooth && l2Ok && r2Ok) dx = 0.25 * (r2 - l2);
            else if (!xSmooth && lOk && rOk) {
                float errL = l2Ok ? abs((p.z - left.z) - (left.z - l2.z)) : 1e4;
                float errR = r2Ok ? abs((r2.z - right.z) - (right.z - p.z)) : 1e4;
                dx = errR < errL ? (r2Ok ? 0.5 * (r2 - p) : (right - p)) : (l2Ok ? 0.5 * (p - l2) : (p - left));
            }
            if (ySmooth && u2Ok && d2Ok) dy = 0.25 * (d2 - u2);
            else if (!ySmooth && uOk && dOk) {
                float errU = u2Ok ? abs((p.z - up.z) - (up.z - u2.z)) : 1e4;
                float errD = d2Ok ? abs((d2.z - down.z) - (down.z - p.z)) : 1e4;
                dy = errD < errU ? (d2Ok ? 0.5 * (d2 - p) : (down - p)) : (u2Ok ? 0.5 * (p - u2) : (p - up));
            }
            float zSum = p.z * 2.0, zW = 2.0;
            const float Q_TOL = 2.2;
            if (lOk && (xSmooth || !rOk) && abs(left.z - p.z) < Q_TOL) { zSum += left.z; zW += 1.0; }
            if (rOk && (xSmooth || !lOk) && abs(right.z - p.z) < Q_TOL) { zSum += right.z; zW += 1.0; }
            if (uOk && (ySmooth || !dOk) && abs(up.z - p.z) < Q_TOL) { zSum += up.z; zW += 1.0; }
            if (dOk && (ySmooth || !uOk) && abs(down.z - p.z) < Q_TOL) { zSum += down.z; zW += 1.0; }
            if (xSmooth && l2Ok && abs(l2.z - p.z) < Q_TOL * 1.4) { zSum += l2.z * 0.5; zW += 0.5; }
            if (xSmooth && r2Ok && abs(r2.z - p.z) < Q_TOL * 1.4) { zSum += r2.z * 0.5; zW += 0.5; }
            if (ySmooth && u2Ok && abs(u2.z - p.z) < Q_TOL * 1.4) { zSum += u2.z * 0.5; zW += 0.5; }
            if (ySmooth && d2Ok && abs(d2.z - p.z) < Q_TOL * 1.4) { zSum += d2.z * 0.5; zW += 0.5; }
            pSmooth.z = zSum / zW;
        }
        vec3 rawCross = cross(dy, dx);
        float rawLen = length(rawCross);
        vec3 n = rawLen > 1e-5 ? rawCross / rawLen : vec3(0.0, 0.0, 1.0);
        if (n.z < 0.0) n = -n;
        nSurf = n;
        gradJump = max(abs(dx.z) / max(dxSpan / scale, 0.5), abs(dy.z) / max(dySpan / scale, 0.5));
        normal = centre.w > 0.25 ? n : wrappedNormal(n);
    }

    ivec2 vSize = textureSize(voxelMap, 0);
    bool hasVoxels = vSize.x > 1;
    int vAoRows = hasVoxels ? voxelAoRows(vSize) : 1;
    int vHalfH = vSize.x / 2 + 128 + 256 * vAoRows;
    float vTopMarginHalf = float(64 + 256 * vAoRows);
    ivec2 vSliceMax = ivec2(vSize.x - 1, vHalfH - 1);
    vec2 lotSz = max(ambient.drift.zw, vec2(1.0));

    float simMaskVal = (centre.w < 0.25 && textureSize(simMaskMap, 0).x > 1)
        ? textureLod(simMaskMap, pixel / ambient.extent.xy, 0.0).r
        : 0.0;
    float onAvatarMask = smoothstep(0.10, 0.45, simMaskVal);

    float radius = ambient.params.x;
    float thickness = ambient.params.w;
    float visibility = 1.0;
    vec3 bentNormal = normal;
    bool hasObjectGTAO = false;
    bool worldSpaceAO = ambient.sunLot.w > 0.0;
    bool runScreenGTAO = !worldSpaceAO && ambient.params.y > 0.001 && onAvatarMask < 0.5;
    if (runScreenGTAO) {
        visibility = 0.0;
        vec3 bentAccum = vec3(0.0);
        vec3 pAO = centre.w < 0.25 ? pSmooth + normal * 0.95 : p;
        float aoDistLimit = centre.w > 0.25 ? radius * 1.85 : radius;
        for (int slice = 0; slice < SLICES; slice++) {
            float phi = (float(slice) + 0.5) * PI / float(SLICES);
            vec2 direction = vec2(cos(phi), sin(phi));
            vec3 axis = vec3(direction.y, -direction.x, 0.0);
            vec3 projected = normal - axis * dot(normal, axis);
            float projectedLength = max(length(projected), 1e-4);
            float cosN = clamp(projected.z / projectedLength, -1.0, 1.0);
            float n = sign(dot(projected.xy, direction)) * acos(cosN);
            float sliceRadialShift = (float(slice) + 0.5) / float(SLICES);
            vec2 horizons = vec2(0.0);
            for (int side = 0; side < 2; side++) {
                vec2 sideDirection = side == 0 ? direction : -direction;
                float best = -1.0;
                for (int i = 0; i < STEPS; i++) {
                    float t = (float(i) + sliceRadialShift) / float(STEPS);
                    vec2 offset = sideDirection * (radius * t * t + 1.5) * scale;
                    vec2 samplePixel = pixel + offset;
                    if (any(lessThan(samplePixel, vec2(0))) || samplePixel.x >= ambient.extent.x || samplePixel.y >= ambient.extent.y) break;
                    vec4 samplePos = positionAt(samplePixel);
                    if (samplePos.w > 0.75 || (centre.w < 0.25 && samplePos.w > 0.25)) continue;
                    vec3 delta = samplePos.xyz - pAO;
                    float distance = length(delta);
                    float distW = smoothstep(1.0, 0.0, distance / max(aoDistLimit, 1.0));
                    float falloff = distW * distW * clamp((thickness - delta.z) / (0.5 * thickness), 0.0, 1.0);
                    float cosine = mix(-1.0, delta.z / max(distance, 1e-4), falloff);
                    best = max(best, cosine);
                }
                if (side == 0) horizons.x = acos(clamp(best, -1.0, 1.0));
                else horizons.y = -acos(clamp(best, -1.0, 1.0));
            }
            float h1 = n + min(horizons.x - n, PI / 2.0);
            float h0 = n + max(horizons.y - n, -PI / 2.0);
            float sinN = sin(n);
            float sliceVis = projectedLength * 0.25 * ((-cos(2.0 * h0 - n) + cosN + 2.0 * h0 * sinN) + (-cos(2.0 * h1 - n) + cosN + 2.0 * h1 * sinN));
            visibility += sliceVis;
            float bentAng = 0.5 * (h0 + h1);
            vec3 sliceBent = vec3(direction * sin(bentAng), cos(bentAng));
            bentAccum += sliceBent * max(sliceVis, 0.02);
        }
        visibility = clamp(visibility / float(SLICES), 0.0, 1.0);
        float bentLen = length(bentAccum);
        if (bentLen > 1e-4) {
            bentNormal = normalize(mix(normal, bentAccum / bentLen, clamp(ambient.params.y, 0.0, 1.0)));
        }
    }
    const float aoAlbedo = 0.22;
    float mbA = 2.0404 * aoAlbedo - 0.3324;
    float mbB = -4.7951 * aoAlbedo + 0.6417;
    float mbC = 2.7552 * aoAlbedo + 0.6903;
    float multiBounceVis = pow(clamp(visibility * (visibility * (mbA * visibility + mbB) + mbC), 0.0, 1.0), 1.30);
    float occlusion = clamp(mix(1.0, multiBounceVis, ambient.params.y), 0.20, 1.0);


    float key = centre.w < 0.25 ? (0.62 - closedCentreDepth) / 0.003
                                : (0.62 - texelFetch(groundMap, fullPx, 0).r) / 0.003 + ambient.view.w;
    vec3 here = lotPoint(p.xy, key, centre.w > 0.25, ambient.frame.xy);
    if (centre.w < 0.25) here = roomPoint(here, built);
    float riseHere;
    if (centre.w > 0.25) {
        riseHere = 0.0;
    } else if (ambient.sunLot.w > 0.0 && textureSize(overheadMap, 0).x > 1) {
        float gAtHere = groundAt(pixel);
        float fallbackBaseZ = gAtHere > -1.0e4
            ? lotPoint(p.xy, gAtHere / DEPTH_UNIT, true, ambient.frame.xy).z
            : terrainBaseClamped(here.xy, ambient.contact.w);
        float groundBaseZ = terrainBaseAt(here.xy, fallbackBaseZ);
        riseHere = max(0.0, here.z - groundBaseZ) * 40.0;
    } else {
        riseHere = (groundAt(pixel) < -1.0e4 || groundAt(pixel + vec2(0.0, 4.0)) < -1.0e4)
            ? max(20.0, (here.z - ambient.contact.w) * 40.0)
            : riseAt(pixel, p.z);
    }
    float onGround = (1.0 - smoothstep(2.0, 6.0, riseHere))
        * (centre.w > 0.25 || riseHere >= 6.0 ? 1.0 : spriteFlatness(pixel, here.z, scale));
    vec3 snowOffset = snowSurfaceOffset(lift);
    if (onSnow) {
        here += snowOffset;
        onGround = 1.0;
        occlusion = 1.0;
        if (centre.w < 0.25) nSurf = normal = bentNormal = WORLD_UP;
    }
    ivec2 hereCell = ivec2(floor(here.xy + ambient.frame.w));
    int storiesCount = indoorStories();
    float hereBase0 = floorAt(hereCell, 0, here.z);
    int candUpperRow = clamp(int(floor((here.z - hereBase0) / STORY_HEIGHT + 0.5)), 1, max(1, storiesCount - 1));
    float floor2Z = candUpperRow < storiesCount ? floorAt(hereCell, candUpperRow, -100.0) : -100.0;
    float onLevel2Floor = floor2Z > -50.0
        ? (1.0 - smoothstep(0.08, 0.22, abs(here.z - floor2Z))) * smoothstep(0.55, 0.82, dot(nSurf, WORLD_UP))
        : 0.0;
    float seamZ = floor2Z > -50.0 ? floor2Z : (candUpperRow < storiesCount ? hereBase0 + float(candUpperRow) * STORY_HEIGHT : -100.0);
    float rimKeyShift = smoothstep(0.45, 0.75, dot(nSurf, WORLD_UP)) * 0.10;
    float onRaisedFloor = builtKind == 1 && maskCatAt(hereCell, 1, 0) != 0 && abs(here.z - hereBase0) < 0.15
        ? smoothstep(0.55, 0.82, dot(nSurf, WORLD_UP))
        : 0.0;
    onGround = max(onGround, onRaisedFloor);
    float slabRim = 0.0;
    float slabDz = 0.0;
    if ((builtKind == 0 || builtKind == 1) && !onSnow && centre.w < 0.25 && seamZ > -50.0 && here.z >= seamZ - 0.06 && here.z <= seamZ + 0.24) {
        float rimStep = max(max(4.0, ambScale * 1.75), (max(0.0, here.z - seamZ) * 40.0 + 6.5) * scale);
        vec4 belowP = positionAt(pixel + vec2(0.0, rimStep));
        bool dropsBelow = belowP.w >= 0.25;
        if (!dropsBelow) {
            vec3 belowLot = lotPoint(belowP.xy, belowP.z / DEPTH_UNIT, false, ambient.frame.xy);
            dropsBelow = belowLot.z < seamZ - 0.07;
        }
        if (dropsBelow) {
            float testDz = max(0.0, seamZ + 0.18 - here.z);
            vec3 tmpPos;
            vec2 tmpN;
            float rimWall = matchArchWall(here + vec3(0.0, 0.0, testDz), p.xy - vec2(0.0, 40.0 * testDz), key - rimKeyShift + 0.8 * testDz, 0.0, tmpPos, tmpN);
            if (rimWall > 0.5) {
                slabRim = 1.0;
                slabDz = testDz;
            }
        }
    }
    onLevel2Floor *= 1.0 - slabRim;
    float onFlatFloor = max(onGround, onLevel2Floor);
    float onDynamicSim = onAvatarMask;
    if (textureSize(simMaskMap, 0).x <= 1 && onDynamicSim < 0.99 && hasVoxels && ambient.shadowView.w > 0.5 && centre.w < 0.25) {
        vec2 wpSelf = ambient.shadowView.xy + p.xy * ambient.shadowView.z;
        if (wpSelf.x >= ambient.dynShadowBounds.x && wpSelf.y >= ambient.dynShadowBounds.y &&
            wpSelf.x <= ambient.dynShadowBounds.z && wpSelf.y <= ambient.dynShadowBounds.w) {
            vec2 wSize = vec2(textureSize(worldDepthMap, 0));
            if (all(greaterThanEqual(wpSelf, vec2(0.0))) && all(lessThan(wpSelf, wSize))) {
                float wSelf = texelFetch(worldDepthMap, clamp(ivec2(floor(wpSelf)), ivec2(0), ivec2(wSize) - 1), 0).r;
                if (wSelf < 0.9999 && abs((0.62 - wSelf) / 0.003 - key) < 0.08) {
                    onDynamicSim = 1.0;
                }
            }
        }
    }
    float roofSnow = lift.w;
    vec3 matchedWallPos = here;
    vec2 matchedWallN = vec2(0.0);
    float archWallMatch = 0.0;
    if (onDynamicSim < 0.5 && worldSpaceAO && builtKind == 2) {
        onLevel2Floor = 0.0;
        onFlatFloor = 0.0;
        matchedWallN = normalize(built.xy * 2.0 - 1.0);
        matchedWallPos = builtWallPoint(p.xy, key, matchedWallN);
        archWallMatch = 1.0;
    } else if ((builtKind == 0 || (builtKind == 1 && slabRim > 0.5)) && worldSpaceAO && !onSnow && centre.w < 0.25 && onFlatFloor < 0.5 && onDynamicSim < 0.5 && roofSnow < 0.5) {
        float upCheck = (hasVertGrad && slabRim < 0.5) ? dot(nSurf, WORLD_UP) : 0.0;
        float wallStoryRel = max(0.0, (here.z - hereBase0) - floor(max(0.0, here.z - hereBase0 + 0.05) / STORY_HEIGHT) * STORY_HEIGHT);
        float midWallBand = smoothstep(0.46, 0.60, wallStoryRel) * (1.0 - smoothstep(STORY_HEIGHT - 0.28, STORY_HEIGHT - 0.14, wallStoryRel));
        float upLo = mix(0.28, 0.56, midWallBand);
        float upHi = mix(0.44, 0.72, midWallBand);
        if (upCheck < upHi) {
            float wallKey = key - slabRim * rimKeyShift;
            archWallMatch = matchArchWall(here + vec3(0.0, 0.0, slabDz), p.xy - vec2(0.0, 40.0 * slabDz), wallKey + 0.8 * slabDz, slabRim > 0.5 ? 0.0 : nSurf.x, matchedWallPos, matchedWallN);
            if (archWallMatch > 0.001) {
                if (slabRim > 0.5) matchedWallPos.z = here.z;
                archWallMatch *= 1.0 - smoothstep(upLo, upHi, upCheck);
                float frontOfWall = slabRim > 0.5 ? 0.0 : smoothstep(0.03, 0.10, dot(here.xy - matchedWallPos.xy, matchedWallN));
                if (hasVoxels && frontOfWall > 0.001) {
                    float selfHull = frontOfWall * dualViewHullSolid(here, vSize, vHalfH, vTopMarginHalf, vSliceMax, lotSz, 0.08);
                    archWallMatch *= 1.0 - smoothstep(0.18, 0.58, selfHull);
                }
            }
        }
    }
    float highRoof = (!onSnow && hasVertGrad && archWallMatch < 0.5 && centre.w < 0.25 && onLevel2Floor < 0.25 && ambient.sunLot.w > 0.0 && riseHere > 108.0 && indoors(here) < 0.20)
        ? smoothstep(108.0, 116.0, riseHere) * smoothstep(0.32, 0.60, dot(normal, WORLD_UP)) * (1.0 - archWallMatch)
        : 0.0;
    float roofCalm = clamp(max(roofSnow, highRoof), 0.0, 1.0);
    if (roofCalm > 0.01) {
        occlusion = mix(occlusion, 1.0 - (1.0 - occlusion) * 0.14, roofCalm);
    }
    if (worldSpaceAO && onLevel2Floor > 0.01) {
        occlusion = mix(occlusion, 1.0, onLevel2Floor);
    }
    float wallFloor = 0.0;
    if (onFlatFloor > 0.5 && worldSpaceAO && (ambient.params.y > 0.001 || (onSnow && ambient.contact.y > 0.0))) {
        wallFloor = floorWallAO(here);
        if (!onSnow && ambient.params.y > 0.001) {
            occlusion *= 1.0 - 0.42 * clamp(ambient.params.y, 0.0, 1.0) * clamp(wallFloor, 0.0, 1.35);
        }
    }
    float simContact = 0.0;
    float contact = 1.0;
    if (worldSpaceAO) {
        if ((centre.w > 0.25 || onSnow || onLevel2Floor > 0.5 || onRaisedFloor > 0.5) && (ambient.contact.y > 0.0 || (!onSnow && hasVoxels && ambient.params.y > 0.001))) {
            simContact = simFootAO(here - snowOffset);
            if (hasVoxels) {
                int levelRow = onLevel2Floor > 0.5 ? candUpperRow : 0;
                float voxelContact = 0.0;
                float voxelHemi = voxelGroundAO(here, simContact, levelRow, vSize, voxelContact);
                float borderDist = min(min(here.x, lotSz.x - here.x), min(here.y, lotSz.y - here.y));
                if (onLevel2Floor <= 0.5 && borderDist < 0.35) {
                    float wOff = 1.0 - smoothstep(-0.05, 0.35, borderDist);
                    float offContact = 0.0;
                    float offHemi = offLotGroundAO(here, scale, offContact);
                    voxelContact = max(voxelContact, offContact * wOff);
                    voxelHemi = max(voxelHemi, offHemi * wOff);
                }
                if (!onSnow && ambient.params.y > 0.001) {
                    float voxelVis = 1.0 - 0.90 * clamp(ambient.params.y, 0.0, 1.0) * voxelHemi;
                    occlusion = max(occlusion * voxelVis, 0.30);
                }
                if (ambient.contact.y > 0.0) {
                    float combinedContact = voxelContact;
                    if (onSnow) {
                        combinedContact = max(combinedContact, 0.55 * clamp(wallFloor, 0.0, 1.0));
                    }
                    contact = 1.0 - ambient.contact.y * clamp(combinedContact, 0.0, 1.0);
                }
            } else if (ambient.contact.y > 0.0) {
                const float FOOT_REACH = 0.22;
                float detail = ambient.frame.z;
                ivec2 footSize = textureSize(contactMap, 0);
                vec2 invFootSize = 1.0 / vec2(footSize);
                vec2 at = (here.xy + ambient.frame.w) * detail;
                float best = 0.0, sum = 0.0;
                ivec2 base = ivec2(floor(at - 1.5));
                for (int qy = 0; qy < 4; qy += 2) {
                    for (int qx = 0; qx < 4; qx += 2) {
                        ivec2 qb = base + ivec2(qx, qy);
                        if (qb.x + 1 < 0 || qb.y + 1 < 0 || qb.x >= footSize.x || qb.y >= footSize.y) continue;
                        vec4 g = textureGather(contactMap, (vec2(qb) + 1.0) * invFootSize);
                        if (min(min(g.x, g.y), min(g.z, g.w)) >= 1.0) continue;
                        for (int k = 0; k < 4; k++) {
                            float stored = k == 0 ? g.x : (k == 1 ? g.y : (k == 2 ? g.z : g.w));
                            if (stored >= 1.0) continue;
                            ivec2 qo = k == 0 ? ivec2(0, 1) : (k == 1 ? ivec2(1, 1) : (k == 2 ? ivec2(1, 0) : ivec2(0, 0)));
                            ivec2 texel = qb + qo;
                            if (any(lessThan(texel, ivec2(0))) || any(greaterThanEqual(texel, footSize))) continue;
                            float footZ = (0.5 - stored) * HEIGHT_RANGE;
                            if (abs(footZ - here.z) > 0.25) continue;
                            float near = max(0.0, 1.0 - length((vec2(texel) + 0.5 - at) / detail) / FOOT_REACH);
                            float w = pow(near, 1.35);
                            best = max(best, w);
                            sum += w;
                        }
                    }
                }
                float feet = max(clamp(0.82 * best + 0.035 * sum, 0.0, 1.0), simContact);
                vec2 gridSize = vec2(textureSize(heightMap, 0));
                vec2 hCenter = (here.xy + ambient.frame.w) * ambient.frame.z;
                float over = (0.5 - textureLod(heightMap, hCenter / gridSize, 0.0).r) * HEIGHT_RANGE - here.z;
                float under = smoothstep(0.2, 0.4, over) * (1.0 - smoothstep(2.0, 2.6, over));
                contact = 1.0 - ambient.contact.y * clamp(feet + 0.35 * under, 0.0, 1.0);
            }
        }
    } else if (onGround > 0.0 && ambient.contact.y > 0.0) {
        float contactRadius = ambient.contact.x;
        vec2 footHere = p.xy + vec2(0.0, riseHere);
        float covered = 0.0;
        for (int d = 0; d < CONTACT_DIRECTIONS; d++) {
            float phi = (float(d) + 0.5) * 2.0 * PI / float(CONTACT_DIRECTIONS);
            vec2 direction = vec2(cos(phi), sin(phi));
            float dirShift = 0.20 + 0.25 * float(d & 1);
            float best = 0.0;
            for (int i = 1; i <= CONTACT_STEPS; i++) {
                float t = (float(i) - dirShift) / float(CONTACT_STEPS);
                vec2 samplePixel = pixel + direction * contactRadius * t * scale;
                if (any(lessThan(samplePixel, vec2(0))) || samplePixel.x >= ambient.extent.x || samplePixel.y >= ambient.extent.y) break;
                vec4 q = positionAt(samplePixel);
                if (q.w > 0.75) continue;
                float rise = riseAt(samplePixel, q.z);
                float height = (rise - riseHere) / 0.8660254;
                float along = length((q.xy + vec2(0.0, rise) - footHere) * vec2(1.0, 2.0));
                if (height < 1.0 || along > contactRadius) continue;
                float near = 1.0 - along / contactRadius;
                best = max(best, height / (height + 0.5 * along + 2.0) * near);
            }
            covered += best;
        }
        contact = 1.0 - ambient.contact.y * onGround * clamp(covered / float(CONTACT_DIRECTIONS) * 4.0, 0.0, 1.0);
    }

    float nUp = dot(nSurf, WORLD_UP);
    float nToward = dot(nSurf, WORLD_TOWARD);
    float nRight = nSurf.x;
    vec3 nLot = vec3((nToward + nRight) * 0.70710678, (nToward - nRight) * 0.70710678, nUp);
    vec2 horizN = length(nLot.xy) > 0.15 ? normalize(nLot.xy) : vec2(0.0);

    float gableWall = 0.0;
    if (worldSpaceAO && !onSnow && hasVertGrad && archWallMatch < 0.99 && centre.w < 0.25 && onFlatFloor < 0.5 && onDynamicSim < 0.5 && roofSnow < 0.5 && ambient.sunLot.w > 0.0 && riseHere > 102.0 && indoors(here) < 0.20) {
        float upAbs = abs(nUp);
        if (upAbs < 0.32 && length(nLot.xy) > 0.5) {
            gableWall = smoothstep(102.0, 112.0, riseHere) * (1.0 - smoothstep(0.18, 0.32, upAbs)) * (1.0 - archWallMatch);
            if (hasVoxels && gableWall > 0.001) {
                float gHull = dualViewHullSolid(here, vSize, vHalfH, vTopMarginHalf, vSliceMax, lotSz, 0.16);
                gableWall *= 1.0 - smoothstep(0.18, 0.58, gHull);
            }
        }
    }

    float isVertical = 0.0;
    vec3 hereSurf = here;
    if (worldSpaceAO) {
        if (archWallMatch > 0.001) {
            isVertical = archWallMatch * (1.0 - onFlatFloor) * (1.0 - roofCalm) * (1.0 - onDynamicSim);
            hereSurf = mix(here, matchedWallPos, archWallMatch);
            horizN = matchedWallN;
            vec3 wallViewN = normalize(WORLD_TOWARD * ((matchedWallN.x + matchedWallN.y) * 0.70710678)
                                     + vec3((matchedWallN.x - matchedWallN.y) * 0.70710678, 0.0, 0.0));
            nSurf = normalize(mix(nSurf, wallViewN, archWallMatch));
            normal = normalize(mix(normal, wrappedNormal(wallViewN), archWallMatch));
            nUp = dot(nSurf, WORLD_UP);
            nLot = vec3(matchedWallN, 0.0);
        }
        if (gableWall > 0.001) {
            isVertical = max(isVertical, gableWall * (1.0 - roofCalm));
            nLot = normalize(mix(nLot, vec3(horizN, 0.0), gableWall));
        }
    } else {
        isVertical = (1.0 - onFlatFloor)
            * (1.0 - smoothstep(0.22, 0.42, abs(nUp)))
            * (1.0 - roofCalm)
            * (1.0 - smoothstep(2.5, 4.5, gradJump))
            * (1.0 - onDynamicSim);
    }
    if (onDynamicSim > 0.01) {
        occlusion = mix(occlusion, 1.0 - (1.0 - occlusion) * 0.20, onDynamicSim);
    }

    float inside = 0.0;
    if (ambient.sunLot.w > 0.0) {
        vec2 insideOffset = horizN * (0.25 * isVertical);
        inside = indoors(hereSurf + vec3(insideOffset, 0.0));
    }

    float hereRelZ = hereSurf.z - terrainBaseAt(hereSurf.xy, hereSurf.z);
    float vertSkyLift = 1.0;
    if (isVertical > 0.01 && !onSnow && onDynamicSim < 0.5 && ambient.params.y > 0.001) {
        vec3 hereWall = (centre.w < 0.25 && !worldSpaceAO) ? lotPoint(p.xy, pSmooth.z / DEPTH_UNIT, false, ambient.frame.xy) : hereSurf;
        float wallRelZ = hereWall.z - terrainBaseAt(hereWall.xy, hereWall.z);
        float aoStr = clamp(ambient.params.y, 0.0, 1.0) * isVertical;
        float zWall = max(0.0, wallRelZ);
        float storyIdx = floor(max(0.0, wallRelZ + 0.05) / STORY_HEIGHT);
        float storyRelZ = max(0.0, wallRelZ - storyIdx * STORY_HEIGHT);
        float zNorm = zWall / STORY_HEIGHT;
        float ramp = zNorm / (0.70 + zNorm);
        float rawVertGrad = mix(0.54, 1.20, ramp);
        vertSkyLift = mix(1.0, rawVertGrad, aoStr);
        float groundCrease = exp(-zWall / 0.11) * (1.0 - smoothstep(0.26, 0.52, zWall));
        float upperFloorCrease = step(0.5, storyIdx) * inside * exp(-storyRelZ / 0.09) * (1.0 - smoothstep(0.20, 0.42, storyRelZ));
        float baseAO = 1.0 - aoStr * clamp(0.22 * groundCrease + 0.14 * upperFloorCrease, 0.0, 0.32);
        float cornerOcc = worldSpaceAO ? wallCornerAO(hereWall, horizN) : 0.0;
        if (worldSpaceAO && builtKind == 2)
            cornerOcc = max(cornerOcc, foundationFenceAO(here, horizN, hereWall.z - wallRelZ));
        float cornerAO = 1.0 - 0.34 * aoStr * cornerOcc;
        float wallFloorZ = (hereWall.z - wallRelZ) + storyIdx * STORY_HEIGHT;
        float staticWallOcc = (hasVoxels && worldSpaceAO)
            ? voxelWallAO(hereWall, horizN, wallFloorZ, vSize, vHalfH, vTopMarginHalf, vSliceMax, lotSz) * (1.0 - 0.72 * cornerOcc)
            : 0.0;
        float simWallOcc = worldSpaceAO ? simWallProximityAO(hereWall, horizN) * (1.0 - 0.65 * cornerOcc) : 0.0;
        float combinedWallOcc = max(staticWallOcc, simWallOcc);
        float vWallOcc = staticWallOcc + (combinedWallOcc - staticWallOcc) * 0.50;
        float vWallAO = 1.0 - 0.44 * aoStr * vWallOcc;
        occlusion = mix(occlusion, 1.0, 0.72 * isVertical * cornerOcc);
        occlusion = max(occlusion * baseAO * cornerAO * vWallAO, 0.22);
    }
    float isObjectSprite = (centre.w < 0.25 ? 1.0 : 0.0)
        * (1.0 - onFlatFloor)
        * (1.0 - isVertical)
        * (1.0 - roofCalm)
        * (1.0 - onDynamicSim);
    if (!onSnow && isObjectSprite > 0.01 && worldSpaceAO && ambient.params.y > 0.001) {
        float aoParam = clamp(ambient.params.y, 0.0, 1.0);
        float creviceOcc = textureSize(objectAoMap, 0).x > 1
            ? (1.0 - texelFetch(objectAoMap, ivec2(gl_FragCoord.xy), 0).r) * isObjectSprite
            : 0.0;
        vec2 fineScene = (pixel - ambient.view.xy) / max(scale, 0.25);
        vec3 hereObj = lotPoint(fineScene, pSmooth.z / DEPTH_UNIT, false, ambient.frame.xy);
        float hereObjRelZ = hereObj.z - terrainBaseAt(hereObj.xy, hereObj.z);

        float zProp = max(0.0, hereObjRelZ);
        float propNorm = zProp / STORY_HEIGHT;
        float propGrad = mix(0.94, 1.02, propNorm / (0.55 + propNorm));
        vertSkyLift *= mix(1.0, propGrad, aoParam * isObjectSprite);
        float storySpriteZ = max(0.0, hereObjRelZ - floor(max(0.0, hereObjRelZ + 0.05) / STORY_HEIGHT) * STORY_HEIGHT);
        int spriteRow = clamp(int(floor((hereObjRelZ + 0.15) / STORY_HEIGHT)), 0, storiesCount - 1);
        float worldSpriteOcc = 0.0;
        if (storySpriteZ < 0.28) {
            float selfBase = 0.60;
            if (hasVoxels && all(greaterThanEqual(hereObj.xy, vec2(0.0))) && all(lessThan(hereObj.xy, lotSz))) {
                vec3 selfGround = sampleBakedGroundAO(hereObj.xy, spriteRow, vSize);
                selfBase = clamp(0.24 + selfGround.r * 0.58 + selfGround.g * 0.36, 0.0, 1.0);
            }
            float rootFade = 1.0 - smoothstep(0.02, 0.26, storySpriteZ);
            worldSpriteOcc += 0.25 * selfBase * rootFade;
        }
        float wallCrevice = spriteWallProximityAO(hereObj, spriteRow, storySpriteZ) * (1.0 - smoothstep(STORY_HEIGHT - 0.35, STORY_HEIGHT, storySpriteZ));
        worldSpriteOcc += 0.25 * wallCrevice;
        worldSpriteOcc = clamp(worldSpriteOcc, 0.0, 0.44) * isObjectSprite;
        float combinedObjOcc = 1.0 - (1.0 - creviceOcc) * (1.0 - worldSpriteOcc * (1.0 - 0.45 * creviceOcc));
        occlusion = max(occlusion * (1.0 - aoParam * combinedObjOcc), 0.22);
    }

    float lit = 1.0, litColumn = 1.0, litShell = 1.0;
    float window = 0.0;
    if (ambient.sunLot.w > 0.0 && ambient.params.z > 0.001 && textureSize(sunShadowMap, 0).x > 1) {
        vec4 sunTap = texelFetch(sunShadowMap, ivec2(gl_FragCoord.xy), 0);
        lit = sunTap.x;
        window = sunTap.y;
        litColumn = sunTap.z;
        litShell = sunTap.w;
    }
    float boltLit = lit;
    if (ambient.tone.z > 0.5) lit = litColumn = 1.0;
    float shadowStr = clamp(ambient.params.z * mix(1.0, 0.68, inside) * (1.0 + 0.28 * isVertical * (1.0 - 0.55 * inside)) * mix(1.0, 0.72, roofCalm), 0.0, 0.85);
    float shadow = mix(1.0, lit, shadowStr);

    vec3 lampLight = vec3(0.0);
    vec3 fireLight = vec3(0.0);
    vec3 roomGlow = vec3(0.0);
    float maxNearBulb = 0.0;
    int lampCount = int(ambient.lamp.x);
    float reach = ambient.lamp.y;
    bool sides = ambient.sunLot.w > 0.0;
    float tFire = ambient.weather.z;
    vec3 pLamp = vec3(p.xy, (here.x + here.y + 0.8 * here.z) * DEPTH_UNIT);
    vec3 spriteLampNormal = normalize(mix(nSurf, vec3(0.0, 0.0, 1.0), max(mix(0.36, 0.85, onDynamicSim), 0.78 * isObjectSprite)));
    vec3 lampNormal = centre.w > 0.25 ? nSurf : normalize(mix(spriteLampNormal, nSurf, onLevel2Floor));
    if (lampCount > 0 && centre.w > 0.25 && kind != 2 && onGround > 0.5)
        lampNormal = groundLampNormal(pixel, lampNormal);
    float fireGainEst = ambient.lamp.z * mix(2.35, 1.15, smoothstep(0.35, 1.35, ambient.lamp.z));
    if (lampCount > 0 && (ambient.lamp.z > 0.001 || ambient.extent.z > 5.5)) {
        uvec2 candidates = lampsAt(pixel);
        while ((candidates.x | candidates.y) != 0u) {
            int index = nextLamp(candidates);
            vec4 lamp = ambient.lamps[index];
            bool isFire = lamp.w < 0.0;
            float strength = abs(lamp.w);
            vec3 toLamp = vec3(lamp.xy, lamp.z * DEPTH_UNIT) - pLamp;
            float distance = length(toLamp);
            float flicker01 = 0.5;
            float flicker = 1.0;
            if (isFire) {
                float phase = dot(lamp.xy, vec2(0.037, 0.053));
                float wave = 0.50 * sin(tFire * 5.7 + phase)
                           + 0.32 * sin(tFire * 11.3 + phase * 1.7 + 1.1)
                           + 0.18 * sin(tFire * 19.1 + phase * 2.3 + 2.4);
                flicker01 = clamp(0.5 + 0.5 * wave, 0.0, 1.0);
                flicker = 0.84 + 0.30 * flicker01;
            }
            float lampReach = isFire ? reach * (1.42 + 0.08 * flicker01) : reach * 1.35;
            if (distance >= lampReach) continue;
            vec3 direction = toLamp / max(distance, 1e-4);
            float normD = clamp(distance / max(lampReach, 1e-4), 0.0, 1.0);
            float win = clamp(1.0 - normD * normD, 0.0, 1.0);
            float falloff = 1.12 * (win * win) / (1.0 + 11.0 * normD * normD);
            float nearBulb = 1.0 - smoothstep(14.0, 34.0, distance);
            float facing = isFire
                ? clamp(dot(lampNormal, direction) * 0.65 + 0.35, 0.0, 1.0)
                : clamp(dot(lampNormal, direction) * 0.72 + 0.28, 0.0, 1.0);
            facing = mix(facing, 1.0, nearBulb);
            float rawContrib = strength * flicker * falloff * facing;
            if (rawContrib < 0.0012) continue;
            if (ambient.extent.z < 0.5 && rawContrib * (isFire ? fireGainEst : ambient.lamp.z) < 0.0005) continue;
            vec3 lampLot = vec3(0.0);
            float sameSide = 1.0;
            if (sides) {
                lampLot = lotPoint(lamp.xy, lamp.z, false, ambient.frame.xy);
                if ((roofCalm > 0.20 || (inside < 0.25 && hereSurf.z > lampLot.z + 1.0)) && indoors(lampLot) > 0.25) continue;
                sameSide = lampFloorVis(hereSurf, lampLot, onFlatFloor);
                if (sameSide <= 0.01) continue;
                sameSide *= lampWallVis(hereSurf, lampLot, onFlatFloor, horizN);
                if (sameSide <= 0.01) continue;
            }
            roomGlow += (isFire ? FIRE_COLOR : LAMP_COLOR) * (strength * win * win * sameSide * smoothstep(0.0012, 0.0080, rawContrib * sameSide));
            float contrib = rawContrib * sameSide;
            if (contrib < 0.0012) continue;
            falloff *= smoothstep(0.0012, 0.0035, contrib);
            maxNearBulb = max(maxNearBulb, nearBulb * clamp(strength * falloff * sameSide, 0.0, 1.0));
            float open = 1.0;
            if (sides) {
                open = lampMarch(hereSurf, snowOffset, lampLot, onFlatFloor, isVertical, nUp, mix(horizN, vec2(0.0), onDynamicSim), isFire, onDynamicSim);
            } else {
                for (int i = 1; i < LAMP_STEPS; i++) {
                    float t = (float(i) - 0.5) / float(LAMP_STEPS) * distance;
                    if (isFire && distance - t < 22.0) continue;
                    vec3 q = pLamp + direction * t;
                    vec2 samplePixel = ambient.view.xy + q.xy * scale;
                    if (any(lessThan(samplePixel, vec2(0))) || samplePixel.x >= ambient.extent.x || samplePixel.y >= ambient.extent.y) break;
                    vec4 samplePos = positionAt(samplePixel);
                    float sampleZ = samplePos.z;
                    if (samplePos.w > 0.25 && samplePos.w < 0.75) {
                        vec3 sampleLot = lotPoint(samplePos.xy, samplePos.z / DEPTH_UNIT, true, ambient.frame.xy);
                        sampleZ = (sampleLot.x + sampleLot.y + 0.8 * sampleLot.z) * DEPTH_UNIT;
                    }
                    float h = sampleZ - q.z;
                    if (h > 2.0) {
                        float thickFade = 1.0 - smoothstep(0.65 * thickness, thickness, h);
                        open = min(open, 1.0 - thickFade * clamp((h - 2.0) / (0.1 * t + 3.0), 0.0, 1.0));
                    }
                }
            }
            if (isFire) {
                vec3 fireTint = mix(vec3(1.0, 0.24, 0.03), vec3(1.0, 0.42, 0.08), flicker01);
                fireLight += fireTint * (strength * flicker * falloff * facing * open * sameSide);
            } else {
                vec3 coreLampCol = mix(vec3(1.10, 0.96, 0.78), LAMP_COLOR, smoothstep(0.05, 0.48, normD));
                lampLight += coreLampCol * (strength * falloff * facing * open * sameSide);
            }
        }
    }
    float nightFactor = clamp(ambient.weather.w, 0.0, 1.0);
    float lowSun = 1.0 - smoothstep(0.12, 0.52, ambient.sunLot.z);
    float dayProgress = ambient.tone.w >= 0.0 ? clamp(ambient.tone.w, 0.0, 1.0) : (0.5 + 0.45 * lowSun);
    vec3 warmSun, coolShade, dayWindowColor;
    dayPalette(dayProgress, warmSun, coolShade, dayWindowColor);
    vec3 moonWindowColor = vec3(0.68, 0.82, 1.18);
    vec3 windowColor = mix(dayWindowColor, moonWindowColor, smoothstep(0.55, 0.90, nightFactor));
    float fireBoost = mix(2.35, 1.15, smoothstep(0.35, 1.35, ambient.lamp.z));
    vec3 lamps = snowLampLight(ambient.lamp.z * lampLight, -lift.z);
    vec3 fires = ambient.lamp.z * fireBoost * fireLight;
    float firePeak = max(fires.r, max(fires.g, fires.b));
    if (firePeak > 1.35) {
        float compressed = 1.35 + (firePeak - 1.35) / (1.0 + (firePeak - 1.35) * 1.6);
        fires *= compressed / firePeak;
    }
    roomGlow *= ambient.lamp.z * LAMP_ROOM_GLOW * inside / (1.0 + 0.6 * max(0.0, roomGlow.r - 1.0));
    vec3 lamplight = lamps + roomGlow;
    lamplight *= mix(vec3(1.0), vec3(1.19, 1.04, 0.86), inside * nightFactor);
    vec3 totalLamps = lamplight + fires;

    float outdoor = 1.0 - inside;
    float sunWeight = mix(1.0, 0.70, inside);
    vec3 sunViewDir = normalize(ambient.light.xyz + vec3(0.0, 0.0, 1e-4));
    float keyWrap = dot(normal, sunViewDir);
    float bentSunOcc = (runScreenGTAO || hasObjectGTAO)
        ? mix(1.0, smoothstep(-0.42, 0.52, dot(bentNormal, sunViewDir)), 0.42 * isObjectSprite)
        : 1.0;
    float shadowActive = clamp(ambient.params.z * 1.8, 0.0, 1.0) * (1.0 - 0.80 * nightFactor);
    float dirShade = 1.0 + (keyWrap * 0.20 - 0.04) * mix(1.0, 0.55, inside) * lit * shadowActive * (1.0 - 0.45 * onFlatFloor) * (1.0 - onDynamicSim) * (1.0 - 0.88 * isObjectSprite);
    dirShade *= mix(1.0, bentSunOcc, shadowActive * lit);
    float deBakeWeight = smoothstep(0.02, 0.10, ambient.params.z) * (1.0 - 0.85 * nightFactor);
    float wallDeBake = exp(-0.42 * clamp(nSurf.x, -0.70, 0.70) * isVertical * deBakeWeight);
    dirShade *= wallDeBake;
    float sunBloom = 1.0 + 0.12 * (1.0 - nightFactor) * lit * sunWeight * shadowActive;

    float bentUp = clamp(dot(mix(bentNormal, WORLD_UP, 0.5 * isObjectSprite), WORLD_UP) * 0.5 + 0.5, 0.0, 1.0);
    vec3 skyFill = vec3(0.84, 0.93, 1.14);
    vec3 groundBounce = vec3(1.12, 1.03, 0.86);
    vec3 hemiGI = mix(groundBounce, skyFill, bentUp);
    hemiGI /= dot(hemiGI, LUMA);
    float giStrength = (1.0 - nightFactor) * (1.0 - lit * 0.55) * mix(0.32, 0.16, inside) * (1.0 - 0.65 * onFlatFloor) * (1.0 - 0.75 * isVertical) * (1.0 - 0.70 * isObjectSprite);

    vec3 surfaceColor = vec3(0.35);
    vec3 bounceAlbedo = vec3(0.28);
    bool hasSceneAlbedo = false;
    if (!onSnow && textureSize(sceneColorMap, 0).x > 1) {
        vec4 baseCol = texelFetch(sceneColorMap, fullPx, 0);
        if (baseCol.a > 0.02) {
            surfaceColor = baseCol.rgb;
            vec3 rawAlb = clamp(baseCol.rgb, vec3(0.03), vec3(0.88));
            float rawLum = max(dot(rawAlb, LUMA), 1e-4);
            bounceAlbedo = clamp(rawAlb * (mix(0.34, rawLum, 0.46) / rawLum), vec3(0.05), vec3(0.76));
            hasSceneAlbedo = true;
        }
    }
    vec3 mbOcc = (!onSnow && hasSceneAlbedo && occlusion < 0.999)
        ? mix(vec3(occlusion), multiBounceAO(occlusion, bounceAlbedo), mix(0.64, 0.26, isObjectSprite))
        : vec3(occlusion);

    vec3 roomBounceGI = (builtKind != 3 && !onSnow && worldSpaceAO && ambient.params.y > 0.001)
        ? gatherRoomBounceGI(hereSurf, horizN, nLot.xy, isVertical, onFlatFloor, onDynamicSim, storiesCount)
        : vec3(0.0);
    float bounceShadeMask = (1.0 - 0.68 * lit * clamp(shadowStr * 1.6, 0.0, 1.0)) * mix(0.22, 1.0, inside);
    vec3 giTerm = roomBounceGI * (0.30 * clamp(ambient.params.y, 0.0, 1.2) * bounceShadeMask) * mix(vec3(1.0), mbOcc, 0.45);

    float effVertGrad = mix(mix(vertSkyLift, mix(vertSkyLift, 1.03, 0.22), lit * shadowActive), 1.0, 0.65 * maxNearBulb);
    vec3 envBase = (dirShade * effVertGrad) * sunBloom * ambient.lamp.w * mix(vec3(1.0), hemiGI, giStrength);
    vec3 skyTerm = (1.0 - shadowStr) * envBase;
    vec3 sunTerm = (shadowStr * lit) * envBase;
    vec3 sunPatch = mix(vec3(1.42, 1.23, 0.95), vec3(1.0), nightFactor);
    vec3 windowTerm = 0.22 * ambient.contact.z * window * windowColor * sunPatch;
    vec3 ambOcc = mix(mbOcc * contact, vec3(1.0), maxNearBulb);
    float roomFill = 0.85 * inside;
    float sunOccCouple = max(max(mix(0.08, 0.38, isVertical), 0.68 * isObjectSprite), roomFill);
    vec3 sunMicroOcc = mix(mix(vec3(1.0), mbOcc, sunOccCouple) * mix(1.0, contact, max(0.26, roomFill)), vec3(1.0), maxNearBulb);
    vec3 lampOcc = mix(mix(vec3(1.0), mbOcc, 0.52) * mix(1.0, contact, 0.58), vec3(1.0), maxNearBulb);
    vec3 light = ambOcc * skyTerm + sunMicroOcc * sunTerm + windowTerm + lampOcc * totalLamps + giTerm;
    light *= 1.0 - min(1.45 * ambient.contact.y, 0.50) * simContact;

    float daylight = 1.0 - nightFactor;
    vec3 sunTint = mix(coolShade, warmSun, lit);
    sunTint /= dot(sunTint, LUMA);
    float fireShare = dot(fires, LUMA) / (ambient.lamp.w + dot(fires, LUMA) + 1e-4);
    vec3 tint = mix(vec3(1.0), sunTint, clamp(ambient.tone.x, 0.0, 1.35) * daylight * mix(1.0, 0.65, inside) * (1.0 - 0.85 * fireShare));

    float twilight = dayProgress < 0.5
        ? smoothstep(0.55, 0.80, nightFactor) * (1.0 - smoothstep(0.85, 0.98, nightFactor))
        : smoothstep(0.28, 0.58, nightFactor) * (1.0 - smoothstep(0.72, 0.96, nightFactor));
    vec3 blueHour = vec3(0.76, 0.88, 1.24) / dot(vec3(0.76, 0.88, 1.24), LUMA);
    float lampShare = dot(totalLamps, LUMA) / (ambient.lamp.w + dot(totalLamps, LUMA) + 1e-4);
    tint = mix(tint, blueHour, twilight * mix(1.0, 0.35, inside) * ambient.tone.x * 0.70 * (1.0 - lampShare));

    vec3 moonLit = vec3(0.63, 0.91, 1.72);
    vec3 moonShade = vec3(0.51, 0.81, 1.78);
    vec3 moon = mix(moonShade, moonLit, lit);
    tint = mix(tint, moon, nightFactor * mix(1.0, 0.42, inside) * 0.88 * (1.0 - lampShare));
    light *= tint;

    float rawWet = ambient.skyExtra.x > 0.5 ? 0.0 : ambient.weather.y * outdoor;
    bool wetPaving = rawWet > 0.0 && ambient.clouds.y > 0.5 && centre.w > 0.25 && onGround > 0.5 && pavedGround(here.xy);
    float reflectedWindow = 0.0;
    vec2 spill = vec2(0.0);
    if (builtKind < 2 && onDynamicSim < 0.5 && roofCalm < 0.5
        && nightFactor > 0.05 && ambient.sunLot.w > 0.0 && lampCount > 0) {
        if (onGround > 0.5) {
            spill = windowGroundLight(hereSurf, wetPaving, reflectedWindow);
            vec3 spillColor = mix(vec3(1.0, 0.65, 0.30), FIRE_COLOR, spill.y);
            light += mix(0.45, 1.0, occlusion) * 0.86 * nightFactor * spill.x * spillColor;
        } else if (ambient.clouds.y > 0.5 && builtKind == 0 && onFlatFloor < 0.5 && riseHere > 8.0) {
            float rim = windowRim(hereSurf, fullPx, limitPx);
            light += vec3(0.135, 0.064, 0.020) * (nightFactor * rim);
        }
    }

    float flashLight = 0.75 * mix(0.55, 1.0, outdoor);
    if (ambient.tone.z > 0.5) {
        float boltFacing = 0.45 + 0.75 * clamp(dot(mix(nLot, vec3(0.0, 0.0, 1.0), onFlatFloor), ambient.sunLot.xyz), 0.0, 1.0);
        flashLight = 0.26 * mix(0.45, 1.0, outdoor) + 1.20 * boltLit * mix(boltFacing, 0.85, max(0.6 * isObjectSprite, onDynamicSim));
    }
    light += occlusion * vec3(0.85, 0.95, 1.25) * (ambient.tone.y * flashLight);

    float wet = rawWet * architecturalExposure(here);
    float standing = 0.0;
    if (rawWet > 0.0) {
        bool onRoof = centre.w < 0.25 && ambient.sunLot.w > 0.0 && isRainRoofPixel(pixel, p, here, nSurf);
        if (onRoof) {
            float roofWet = rawWet * architecturalExposure(here + vec3(0.0, 0.0, 0.45));
            vec2 source = lotSource(here.xy);
            vec2 a = mat2(0.8, 0.6, -0.6, 0.8) * source;
            vec2 b = mat2(0.28, -0.96, 0.96, 0.28) * source;
            float roofField = 0.55 * smoothNoise(a / 1.9 + 5.3)
                            + 0.30 * smoothNoise(b / 0.85 + 19.7)
                            + 0.15 * smoothNoise(vec2(source.x * 2.6 + here.z * 0.4, source.y * 2.6 - here.z * 0.4));
            float spread = smoothstep(0.08, 0.82, roofWet);
            float roofPatch = smoothstep(mix(0.62, 0.08, spread), mix(0.80, 0.34, spread), roofField)
                            * smoothstep(0.05, 0.26, roofWet);
            float roofFull = smoothstep(0.45, 0.88, roofWet);
            float roofSoak = max(roofPatch, roofFull * (0.80 + 0.20 * smoothstep(0.20, 0.80, roofField)));
            vec3 roofTint = mix(vec3(0.62, 0.65, 0.70), vec3(0.50, 0.54, 0.60),
                                roofFull * 0.65 + smoothstep(0.45, 0.85, roofField) * 0.35);
            light *= mix(vec3(1.0), roofTint, roofSoak);
            standing = clamp(roofSoak * mix(0.35, 0.72, smoothstep(0.35, 0.80, roofField)), 0.0, 0.78);
            if (ambient.weather.x <= 0.0 || roofSoak <= 0.20) {
                light *= 1.0 + 0.06 * roofSoak * (1.0 - smoothstep(0.2, 0.6, ambient.weather.w))
                       * (1.0 - clamp(ambient.clouds.x, 0.0, 1.0));
            }
        } else if (wet > 0.0) {
            // Vertical walls & props dampen modestly; ground darkens further via the spreading wet sheet below.
            light *= mix(vec3(1.0), vec3(0.82, 0.84, 0.87), wet * mix(0.45, 0.65, onGround));
            if (centre.w > 0.25 && onGround > 0.5) {
                vec2 source = lotSource(here.xy);
                // Multi-scale organic drainage field turned off the tile grid so wet areas follow broad natural basins
                // rather than small repetitive blobs.
                vec2 a = mat2(0.8, 0.6, -0.6, 0.8) * source;
                vec2 b = mat2(0.28, -0.96, 0.96, 0.28) * source;
                vec2 c = mat2(-0.6, 0.8, -0.8, -0.6) * source;
                float field = 0.52 * smoothNoise(a / 2.4)
                            + 0.33 * smoothNoise(b / 1.15 + 13.0)
                            + 0.15 * smoothNoise(c / 0.55 + 29.0);

                // Progressive ground coverage: starts as discrete soft-edged dark damp patches/puddles (wet 0.2..0.55),
                // spreads and merges across the yard (0.55..0.82), and covers the soaked ground cleanly at high saturation (0.82..1.0).
                float spread = smoothstep(0.12, 0.92, wet);
                float level = mix(0.68, 0.10, spread);
                float edge = mix(0.16, 0.24, spread);
                float patchWet = smoothstep(level, level + edge, field) * smoothstep(0.08, 0.30, wet);
                float fullSheet = smoothstep(0.68, 0.95, wet);
                float soaked = max(patchWet, fullSheet * (0.72 + 0.28 * smoothstep(0.25, 0.78, field)));

                // Deeper drainage depressions where a thin film of standing rainwater collects and ripples.
                float poolLevel = mix(0.72, 0.42, spread);
                float pool = smoothstep(poolLevel, poolLevel + 0.16, field) * smoothstep(0.22, 0.55, wet);

                // Wet ground looks genuinely darker and richer (water lowers diffuse albedo) — never lighter than dry ground.
                // Deep pools darken slightly more with a subtle cool damp tint.
                vec3 soakTint = mix(vec3(0.72, 0.74, 0.78), vec3(0.62, 0.66, 0.73), pool * 0.75);
                light *= mix(vec3(1.0), soakTint, soaked);

                standing = clamp(pool * 0.72 + soaked * 0.48, 0.0, 0.92);
                if (ambient.clouds.y > 0.5 && !wetPaving)
                    standing *= 0.10 + 0.31 * pool;
                if (reflectedWindow > 0.0)
                    light += wetWindowLight(here.xy, surfaceColor, reflectedWindow * nightFactor * standing);

                if (ambient.weather.x <= 0.0) {
                    light *= 1.0 + 0.04 * soaked * (1.0 - smoothstep(0.2, 0.6, ambient.weather.w)) * (1.0 - clamp(ambient.clouds.x, 0.0, 1.0));
                }
            }
        }
    }

    float mode = ambient.extent.z;
    if (mode > 16.5) {
        color = built.a > 0.1 ? vec4(built.rgb, 1.0) : vec4(0.12, 0.12, 0.12, 1.0);
        return;
    }
    if (mode > 14.5) {
        color = vec4(clamp(roomBounceGI * 1.8 + (mbOcc - vec3(occlusion)) * 1.4, 0.0, 1.0), 1.0);
        return;
    }
    if (mode > 13.5) {
        ivec2 oSize = textureSize(voxelMap, 0);
        vec2 lotSz = max(ambient.drift.zw, vec2(1.0));
        float gDepth = textureLod(groundMap, pixel / ambient.extent.xy, 0.0).r;
        vec3 rayBase = gDepth < 0.9999 ? lotPoint(p.xy, (0.62 - gDepth) / 0.003, true, ambient.frame.xy) : here;
        float gridLine = (fract(rayBase.x) < 0.04 || fract(rayBase.y) < 0.04) ? 1.15 : 1.0;
        vec3 litGround = vec3(0.46, 0.50, 0.44) * gridLine;
        vec3 shadowGround = vec3(0.06, 0.08, 0.14) * gridLine;
        vec3 baseCol = mix(shadowGround, litGround, clamp(lit, 0.0, 1.0));
        if (oSize.x > 1 && ambient.shadowView.w > 0.5) {
            vec2 wSize = vec2(textureSize(worldDepthMap, 0));
            vec2 wp = ambient.shadowView.xy + p.xy * ambient.shadowView.z;
            float wFront = texelFetch(worldDepthMap, clamp(ivec2(floor(wp)), ivec2(0), ivec2(wSize) - 1), 0).r;
            if (wFront < 0.9999) {
                float frontKeyA = (0.62 - wFront) / 0.003;
                float baseKeyA = rayBase.x + rayBase.y + 0.8 * rayBase.z;
                float sFront = (frontKeyA - baseKeyA) / 2.64;
                float sEnd = max(-0.2, sFront - 2.4);
                const int STEPS_DBG = 48;
                vec3 hitCol = baseCol;
                bool hit = false;
                for (int i = 0; i <= STEPS_DBG; i++) {
                    float s = mix(sFront, sEnd, float(i) / float(STEPS_DBG));
                    vec3 q = rayBase + vec3(1.0, 1.0, 0.8) * s;
                    float oOcc = dualViewHullAt(q, oSize, lotSz, vec2(0.0), 0.0);
                    if (oOcc > 0.35) {
                        float relZ = max(0.0, q.z - rayBase.z);
                        float hNorm = clamp(relZ / 4.5, 0.0, 1.0);
                        vec3 ramp = mix(vec3(0.20, 0.78, 0.98), mix(vec3(0.35, 0.95, 0.40), vec3(1.0, 0.55, 0.18), clamp(hNorm * 2.0 - 1.0, 0.0, 1.0)), clamp(hNorm * 2.0, 0.0, 1.0));
                        hitCol = ramp * (0.65 + 0.35 * oOcc);
                        hit = true;
                        break;
                    }
                }
                color = vec4(hit ? hitCol : vec3(0.85, 0.20, 0.45), 1.0);
            } else {
                color = vec4(baseCol, 1.0);
            }
        } else {
            color = vec4(baseCol, 1.0);
        }
        return;
    }
    if (mode > 12.5) {
        // Lit windows: the spill on the ground in green over the firelight share in blue.
        color = vec4(0.0, spill.x, spill.y, 1.0);
        return;
    }
    if (mode > 11.5) { color = vec4(1.0); return; }
    if (mode > 10.5) {
        ivec2 dbgCell = ivec2(floor(here.xy + ambient.frame.w));
        int dbgRow = storyRowAt(dbgCell, here.z, here.z, 0.15);
        int cellMask = maskCatAt(dbgCell, 0, dbgRow);
        color = vec4(window, (((cellMask & 1) | (maskCatAt(dbgCell, 4, dbgRow) & 0xC0)) != 0 ? 0.6 : 0.0), inside * 0.5, 1.0);
        return;
    }
    if (mode > 9.5) {
        color = vec4(litColumn, lit, litShell, 1.0);
        return;
    }
    if (mode > 8.5) {
        // The height map from above, under the pixel's lot point: the highest point over it in bands of one tile.
        vec2 gridSize = vec2(textureSize(heightMap, 0));
        float top = (0.5 - textureLod(heightMap, (here.xy + ambient.frame.w) * ambient.frame.z / gridSize, 0.0).r) * HEIGHT_RANGE;
        color = vec4(clamp(top / 6.0, 0.0, 1.0), fract(top), top < -16.0 ? 1.0 : 0.0, 1.0);
        return;
    }
    if (mode > 7.5) {
        float depth = texelFetch(depthMap, ivec2(pixel), 0).r;
        float ground = texelFetch(groundMap, ivec2(pixel), 0).r;
        float key = depth < 1.0 ? (0.62 - depth) / 0.003 : (0.62 - ground) / 0.003 + ambient.view.w;
        vec3 lot = lotPoint(p.xy, key, depth >= 1.0, ambient.frame.xy);
        vec2 grid = step(0.9, fract(lot.xy));
        color = vec4(grid, step(0.5, fract(lot.z)), 1.0);
        color.rgb = mix(color.rgb, vec3(1.0, 0.8, 0.2), 0.6 * indoors(lot));
        return;
    }
    if (mode > 6.5) { color = vec4(vec3(contact), 1.0); return; }
    if (mode > 5.5) { color = vec4(clamp(lampLight + fireLight, 0.0, 1.0), 1.0); return; }
    if (mode > 4.5) {
        float ground = texelFetch(groundMap, ivec2(pixel), 0).r;
        float difference = centre.w < 0.25 && ground < 1.0 ? ((0.62 - texelFetch(depthMap, ivec2(pixel), 0).r) - (0.62 - ground)) / 0.003 : 0.0;
        color = vec4(clamp(0.5 + difference / 64.0, 0.0, 1.0), centre.w, ground < 1.0 ? 1.0 : 0.0, 1.0);
        return;
    }
    if (mode > 3.5) { color = vec4(fract(p.z / 32.0), fract(p.z / 256.0), centre.w, 1.0); return; }
    if (mode > 2.5) { color = vec4(normal * 0.5 + 0.5, 1.0); return; }
    if (mode > 1.5) { color = vec4(vec3(shadow), 1.0); return; }
    if (mode > 0.5) { color = vec4(vec3(occlusion * contact), 1.0); return; }
    vec3 outHalf = clamp(light * 0.5, 0.0, 1.0);
    color = vec4(outHalf, 1.0 - standing);
}
