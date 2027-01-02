#version 450
#extension GL_GOOGLE_include_directive : require
#include "lot.glsl"

layout(set = 2, binding = 0) uniform sampler2D staticSunMap;
layout(set = 2, binding = 1) uniform sampler2D surfaceMap;
layout(set = 2, binding = 2) uniform sampler2D worldDepthMap;
layout(set = 2, binding = 3) uniform sampler2D worldBackDepthMap;
layout(set = 2, binding = 4) uniform sampler2D indoorMap;
#define SUN_SHADOW_PASS
#include "ambientUniforms.glsl"
layout(location = 0) out vec4 color;
#include "sunRay.glsl"
#include "keptBytes.glsl"
#include "simDepth.glsl"

const int SHADOW_STEPS = 168;
const float MAX_CASTER_HEIGHT = 10.5;

float dynamicSimOccInterval(vec2 wp, vec2 wSize, float kMin, float kMax, float pad) {
    if (any(lessThan(wp, vec2(0.5))) || any(greaterThanEqual(wp, wSize - 0.5))) return 0.0;
    vec2 uv = wp / wSize;
    vec4 wFront = textureGather(worldDepthMap, uv);
    if (min(min(wFront.x, wFront.y), min(wFront.z, wFront.w)) >= 0.9999) return 0.0;
    vec4 wBack = textureGather(worldBackDepthMap, uv);
    vec4 inSim = simSpanOcc(wFront, wBack, kMin, kMax, pad, 0.05);
    vec2 f = fract(wp - 0.5);
    return mix(mix(inSim.w, inSim.z, f.x), mix(inSim.x, inSim.y, f.x), f.y);
}

void stepSimCone2(vec3 qMid, vec3 dQ, float pad, float rPx, vec2 simOffUnit, float distFade, vec2 wSize, inout vec2 simLaneLit) {
    if (ambient.shadowView.w <= 0.5) return;
    vec2 sceneMid = vec2(32.0 * (qMid.x - qMid.y), 16.0 * (qMid.x + qMid.y) - 40.0 * qMid.z) + ambient.frame.xy;
    vec2 wpMid = ambient.shadowView.xy + sceneMid * ambient.shadowView.z;
    float rBound = 0.65 * rPx + 2.0;
    if (wpMid.x < ambient.dynShadowBounds.x - rBound || wpMid.y < ambient.dynShadowBounds.y - rBound ||
        wpMid.x > ambient.dynShadowBounds.z + rBound || wpMid.y > ambient.dynShadowBounds.w + rBound) return;
    if (any(lessThan(wpMid, vec2(-3.0))) || any(greaterThanEqual(wpMid, wSize + 3.0))) return;
    if (!coversCaster(wpMid, wSize)) return;
    float kMid = qMid.x + qMid.y + 0.8 * qMid.z;
    float dkHalf = 0.5 * abs(dQ.x + dQ.y + 0.8 * dQ.z);
    float kMin = kMid - dkHalf;
    float kMax = kMid + dkHalf;
    if (rPx <= 0.75) {
        if (max(simLaneLit.x, simLaneLit.y) > 0.006) {
            float occ = dynamicSimOccInterval(wpMid, wSize, kMin, kMax, pad) * distFade;
            simLaneLit = min(simLaneLit, vec2(1.0 - occ));
        }
        return;
    }
    vec2 off = simOffUnit * (0.58 * rPx);
    if (simLaneLit.x > 0.006) {
        float occ0 = dynamicSimOccInterval(wpMid - off, wSize, kMin, kMax, pad) * distFade;
        simLaneLit.x = min(simLaneLit.x, 1.0 - occ0);
    }
    if (simLaneLit.y > 0.006) {
        float occ1 = dynamicSimOccInterval(wpMid + off, wSize, kMin, kMax, pad) * distFade;
        simLaneLit.y = min(simLaneLit.y, 1.0 - occ1);
    }
}

int storyCount() {
    ivec2 size = textureSize(indoorMap, 0);
    float depth = (int(ambient.clouds.z + 0.5) & 1) == 0 ? ambient.drift.w : ambient.drift.z;
    int band = depth > 0.5 ? int(depth + 0.5) + 2 * int(ambient.frame.w + 0.5) : size.x;
    return size.x <= 1 ? 2 : max(1, size.y / (2 * band));
}

// x: how much sun passes the Sims, y: how far away they block it.
vec2 simShadow(vec3 here, float start, float guard, float phase, float angle) {
    vec3 sunDir = ambient.sunLot.xyz;
    vec2 sunProj = vec2(32.0 * (sunDir.x - sunDir.y), 16.0 * (sunDir.x + sunDir.y) - 40.0 * sunDir.z);
    vec2 wSize = vec2(textureSize(worldDepthMap, 0));
    vec2 origin = ambient.shadowView.xy + sceneOf(here) * ambient.shadowView.z;
    ivec2 cell = casterCell(origin, wSize);
    if ((ambient.rayRows[cell.y][cell.x >> 5] & (1u << (cell.x & 31))) == 0u) return vec2(1.0, 0.0);

    float storyTop = float(storyCount()) * STORY_HEIGHT;
    float maxReach = ambient.sunLot.w + 0.2;
    float maxT = min(maxReach, max(MAX_CASTER_HEIGHT, storyTop + 4.6) / max(sunDir.z, 0.14));
    float wScale = max(ambient.shadowView.z, 0.5);
    vec2 direction = sunProj * ambient.shadowView.z;
    float pad = 1.6 * wScale + 0.25 * length(direction) + 4.0;
    float enter = max(start, guard - 0.18);
    float leave = min(maxT, (storyTop + 2.65) / max(sunDir.z, 1e-4));
    clipAxisSlab(origin.x, direction.x, ambient.dynShadowBounds.x - pad, ambient.dynShadowBounds.z + pad, enter, leave);
    clipAxisSlab(origin.y, direction.y, ambient.dynShadowBounds.y - pad, ambient.dynShadowBounds.w + pad, enter, leave);
    if (enter > leave) return vec2(1.0, 0.0);

    float projLen = length(sunProj);
    vec2 along = projLen > 1e-3 ? sunProj / projLen : vec2(1.0, 0.0);
    vec2 offset = normalize(vec2(-along.y, along.x) * cos(angle * 6.2831853) + along * (0.35 * sin(angle * 6.2831853)));
    float dtBase = clamp(1.32 / max(projLen, 20.0), 0.048, 0.058);
    float sCap = log(0.20 / dtBase) / MARCH_K;
    float relTCap = (0.20 - dtBase) / MARCH_K;
    int first = max(0, int(floor(rayStepOf(enter - start, dtBase, sCap, relTCap))));
    int last = min(SHADOW_STEPS, int(ceil(rayStepOf(leave - start, dtBase, sCap, relTCap))) + 1);
    vec2 lanes = vec2(1.0);
    float blockedT = 0.0;
    float blocked = 0.0;
    float t = start + rayRelT(float(first), dtBase, sCap, relTCap);
    for (int i = first; i < last && t < leave; i++) {
        float tNext = min(start + rayRelT(float(i + 1), dtBase, sCap, relTCap), leave);
        float tMid = min(start + rayRelT(float(i) + phase, dtBase, sCap, relTCap), leave);
        if (tMid >= guard) {
            float reachFade = 1.0 - smoothstep(maxReach * 0.86, maxReach, tMid);
            float gate = guard <= 0.0 ? reachFade
                : smoothstep(guard, guard + 0.22, tMid) * reachFade * smoothstep(0.0, dtBase * 1.15, tMid - start);
            float radius = clamp(0.35 + 0.48 * tMid, 0.35, 2.60) * wScale;
            float before = lanes.x + lanes.y;
            stepSimCone2(here + sunDir * tMid, sunDir * (tNext - t), 0.18 + 0.02 * radius, radius, offset, gate, wSize, lanes);
            float added = 0.5 * (before - lanes.x - lanes.y);
            blockedT += added * tMid;
            blocked += added;
            if (max(lanes.x, lanes.y) <= 0.005) break;
        }
        t = tNext;
    }
    return vec2(0.5 * (lanes.x + lanes.y), blocked > 1e-4 ? blockedT / blocked : 0.0);
}

void main() {
    ivec2 texel = ivec2(gl_FragCoord.xy);
    vec4 cached = bytesFromTarget(texelFetch(staticSunMap, texel, 0));
    vec4 surface = texelFetch(surfaceMap, texel, 0);
    float march = cached.b;
    color = vec4(cached.rg, cached.r, cached.a);
    if (surface.w < 0.0 || march <= 0.005 || ambient.shadowView.w <= 0.5
        || ambient.dynShadowBounds.x > ambient.dynShadowBounds.z) return;

    float scale = ambient.extent.w > 0.5 ? ambient.extent.w : 1.0;
    ivec2 limit = max(ivec2(ambient.extent.xy) - 1, ivec2(0));
    vec2 pixel = vec2(clamp(ivec2(floor(termPixel(vec2(texel), scale))), ivec2(0), limit)) + 0.5;
    float start;
    float guard;
    vec3 here = unpackSunSurface(surface, pixel, start, guard);
    vec2 cell = vec2(texel) - floor(floor(ambient.view.xy + 0.5) / scale);
    float phase = fract(52.9829189 * fract(dot(cell, vec2(0.06711056, 0.00583715))));
    float angle = fract(52.9829189 * fract(dot(cell + vec2(17.0, 31.0), vec2(0.06711056, 0.00583715))));
    vec2 sim = simShadow(here, start, guard, phase, angle);
    if (sim.x >= march) return;

    float lit = min(cached.r, sim.x);
    float simT = clamp(sim.y / 7.5, 0.04, 1.0);
    // The nearer blocker sets the penumbra, and the farther one only counts for the light it still takes.
    float added = max(0.0, cached.r - lit);
    float houseWeight = cached.a > simT ? added : 1.0 - cached.r;
    float simWeight = cached.a > simT ? 1.0 - sim.x : added;
    float weight = houseWeight + simWeight;
    color = vec4(lit, cached.g * (sim.x / march), lit,
        weight > 1e-4 ? clamp((houseWeight * cached.a + simWeight * simT) / weight, 0.04, 1.0) : cached.a);
}
