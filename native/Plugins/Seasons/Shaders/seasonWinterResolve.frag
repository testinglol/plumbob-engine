#version 450
#extension GL_GOOGLE_include_directive : require
#include "lot.glsl"

layout(set = 2, binding = 0) uniform sampler2D depthMap;
layout(set = 2, binding = 1) uniform sampler2D stageMap;
layout(set = 2, binding = 2) uniform sampler2D stageLiftMap;
layout(set = 2, binding = 3) uniform sampler2D origMap;
layout(set = 2, binding = 4) uniform sampler2D spriteMap;
#include "ambientUniforms.glsl"
layout(location = 0) out vec4 color;
#include "seasonCommon.glsl"

void main() {
    ivec2 ip = ivec2(floor(gl_FragCoord.xy));
    vec2 pixel = vec2(ip) + 0.5;
    if (pixel.x >= ambient.extent.x || pixel.y >= ambient.extent.y) {
        color = vec4(texelFetch(origMap, ip, 0).rgb, 0.0);
        return;
    }
    ivec2 maxI = max(ivec2(ambient.extent.xy) - 1, ivec2(0));
    ip = clamp(ip, ivec2(0), maxI);
    vec3 pre = texelFetch(stageMap, ip, 0).rgb;
    vec4 stLift = texelFetch(stageLiftMap, ip, 0);
    vec3 orig = texelFetch(origMap, ip, 0).rgb;
    float capCover = stLift.z < -0.002 ? -stLift.z : 0.0;
    float snowAct = stLift.z > 0.5 ? 1.0 : capCover;
    bool hasSpriteLayer = textureSize(spriteMap, 0).x > 4;

    if (ambient.view.z >= 1.35 && stLift.z < -0.0005) {
        float dC = texelFetch(depthMap, ip, 0).r;
        float dTol = mix(0.0018, 0.0050, clamp(stLift.x, 0.0, 1.0));
        const ivec2 RING8[8] = ivec2[8](
            ivec2(-1, 0), ivec2(1, 0), ivec2(0, -1), ivec2(0, 1),
            ivec2(-1, -1), ivec2(1, -1), ivec2(-1, 1), ivec2(1, 1));
        vec3 accCol = pre * 0.48;
        float accCov = capCover * 0.48;
        float accW = 0.48;
        for (int k = 0; k < 8; k++) {
            ivec2 np = clamp(ip + RING8[k], ivec2(0), maxI);
            vec4 nLift = texelFetch(stageLiftMap, np, 0);
            if (nLift.z >= -0.0005) continue;
            float nCov = nLift.z < -0.002 ? -nLift.z : 0.0;
            float pairSnow = max(capCover, nCov);
            if (pairSnow < 0.03) continue;
            float dN = texelFetch(depthMap, np, 0).r;
            float dzW = 1.0 - smoothstep(0.55 * dTol, dTol, abs(dN - dC));
            float matW = 1.0 - smoothstep(0.25, 0.65, abs(nLift.x - stLift.x));
            float spW = k < 4 ? 0.105 : 0.055;
            float w = spW * dzW * matW * smoothstep(0.03, 0.18, pairSnow);
            if (w <= 1e-4) continue;
            accCol += w * texelFetch(stageMap, np, 0).rgb;
            accCov += w * nCov;
            accW += w;
        }
        pre = accCol / accW;
        snowAct = max(snowAct, accCov / accW);
    } else if (hasSpriteLayer && stLift.z >= -0.0005) {
        vec4 sp = texelFetch(spriteMap, ip, 0);
        if (sp.a > 0.004 && sp.a < 0.99) {
            vec3 F = clamp(sp.rgb / sp.a, vec3(0.0), vec3(1.0));
            vec3 F_unlit = unlitOutdoor(F);
            float fFol = foliageOf(F_unlit);
            float fBlos = smoothstep(0.08, 0.16, F_unlit.b) * smoothstep(0.68, 0.92, F_unlit.b / max(F_unlit.g, 0.02));
            float fPlant = clamp(max(fFol, fBlos), 0.0, 1.0);
            bool hasDrift = stLift.z > 0.5;
            float driftH = hasDrift ? stLift.y : -1.0;
            float coreW = 0.0;
            float snowCovSum = 0.0;
            vec3 snowColSum = vec3(0.0);
            for (int oy = -2; oy <= 2; oy++) {
                for (int ox = -2; ox <= 2; ox++) {
                    int r2 = ox * ox + oy * oy;
                    if (r2 == 0 || r2 > 5) continue;
                    ivec2 np = clamp(ip + ivec2(ox, oy), ivec2(0), maxI);
                    vec4 nLift = texelFetch(stageLiftMap, np, 0);
                    if (nLift.z >= -0.0005) continue;
                    if (hasDrift && nLift.y <= driftH + 0.06) continue;
                    float w = r2 == 1 ? 2.0 : (r2 == 2 ? 1.2 : (r2 == 4 ? 0.55 : 0.35));
                    float matW = nLift.x > 0.30
                        ? smoothstep(0.05, 0.25, fPlant)
                        : (r2 <= 2 ? 1.0 - smoothstep(0.20, 0.50, fFol) : 0.0);
                    float cw = w * matW;
                    if (cw <= 1e-4) continue;
                    coreW += cw;
                    if (nLift.z < -0.002) {
                        float nc = -nLift.z;
                        vec3 nCol = texelFetch(stageMap, np, 0).rgb;
                        snowCovSum += cw * nc;
                        snowColSum += cw * nc * nCol;
                    }
                }
            }
            if (coreW > 1e-4 && (snowCovSum > 1e-4 || hasDrift || stLift.x > 0.5)) {
                float avgCov = clamp(snowCovSum / coreW, 0.0, 1.0);
                vec3 B_winter = (hasDrift || stLift.x > 0.5) ? pre : clamp((orig - sp.rgb) / max(1.0 - sp.a, 0.02), vec3(0.0), vec3(1.0));
                vec3 F_dull = mix(F, recolor(F, vec3(0.30, 0.42, 0.36)), 0.38 * greenOf(F_unlit) * smoothstep(0.0, 0.35, ambient.season.y));
                vec3 F_snow = avgCov > 0.005 ? mix(F_dull, snowColSum / max(snowCovSum, 1e-4), avgCov) : F_dull;
                pre = sp.a * F_snow + (1.0 - sp.a) * B_winter;
                snowAct = hasDrift ? 1.0 : max(snowAct, sp.a * avgCov);
            }
        }
    }
    snowAct = max(snowAct, smoothstep(0.025, 0.14, length(unlitOutdoor(pre - orig))));
    color = vec4(pre, clamp(snowAct, 0.0, 1.0));
}
