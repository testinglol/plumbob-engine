#version 450
#extension GL_GOOGLE_include_directive : require
#include "lot.glsl"

layout(set = 2, binding = 0) uniform sampler2D resolvedMap;
layout(set = 2, binding = 1) uniform sampler2D origMap;
layout(set = 2, binding = 2) uniform sampler2D simMap;
#include "ambientUniforms.glsl"
layout(location = 0) out vec4 color;
#include "seasonCommon.glsl"

float snowLuma(vec3 c) {
    return sqrt(max(dot(unlitOutdoor(c), LUMA), 0.0));
}

void main() {
    ivec2 ip = ivec2(floor(gl_FragCoord.xy));
    vec4 origFull = texelFetch(origMap, ip, 0);
    vec2 pixel = vec2(ip) + 0.5;
    if (pixel.x >= ambient.extent.x || pixel.y >= ambient.extent.y) {
        color = origFull;
        return;
    }
    ivec2 maxI = max(ivec2(ambient.extent.xy) - 1, ivec2(0));
    vec4 cM = texelFetch(resolvedMap, ip, 0);
    vec3 origM = origFull.rgb;
    bool hasSim = textureSize(simMap, 0).x > 1;
    if (hasSim && texelFetch(simMap, ip, 0).r > 0.5) {
        color = all(lessThan(abs(cM.rgb - origM), vec3(1e-4))) ? origFull : vec4(cM.rgb, 1.0);
        return;
    }
    vec4 cN  = texelFetch(resolvedMap, clamp(ip + ivec2( 0, -1), ivec2(0), maxI), 0);
    vec4 cS  = texelFetch(resolvedMap, clamp(ip + ivec2( 0,  1), ivec2(0), maxI), 0);
    vec4 cW  = texelFetch(resolvedMap, clamp(ip + ivec2(-1,  0), ivec2(0), maxI), 0);
    vec4 cE  = texelFetch(resolvedMap, clamp(ip + ivec2( 1,  0), ivec2(0), maxI), 0);
    vec4 cNW = texelFetch(resolvedMap, clamp(ip + ivec2(-1, -1), ivec2(0), maxI), 0);
    vec4 cNE = texelFetch(resolvedMap, clamp(ip + ivec2( 1, -1), ivec2(0), maxI), 0);
    vec4 cSW = texelFetch(resolvedMap, clamp(ip + ivec2(-1,  1), ivec2(0), maxI), 0);
    vec4 cSE = texelFetch(resolvedMap, clamp(ip + ivec2( 1,  1), ivec2(0), maxI), 0);
    float sMax = max(cM.a, max(max(max(cN.a, cS.a), max(cE.a, cW.a)), max(max(cNW.a, cNE.a), max(cSW.a, cSE.a))));
    if (sMax < 0.03) {
        color = all(lessThan(abs(cM.rgb - origM), vec3(1e-4))) ? origFull : vec4(cM.rgb, 1.0);
        return;
    }
    float lM = snowLuma(cM.rgb);
    float lN = snowLuma(cN.rgb);
    float lS = snowLuma(cS.rgb);
    float lW = snowLuma(cW.rgb);
    float lE = snowLuma(cE.rgb);
    float lNW = snowLuma(cNW.rgb);
    float lNE = snowLuma(cNE.rgb);
    float lSW = snowLuma(cSW.rgb);
    float lSE = snowLuma(cSE.rgb);
    float lMin = min(lM, min(min(lN, lS), min(lE, lW)));
    float lMax = max(lM, max(max(lN, lS), max(lE, lW)));
    float lRange = lMax - lMin;
    if (lRange < max(0.035, lMax * 0.065) || sMax < 0.04) {
        color = vec4(cM.rgb, 1.0);
        return;
    }
    float edgeHorz = abs(-2.0 * lW + lNW + lSW) + 2.0 * abs(-2.0 * lM + lN + lS) + abs(-2.0 * lE + lNE + lSE);
    float edgeVert = abs(-2.0 * lN + lNW + lNE) + 2.0 * abs(-2.0 * lM + lW + lE) + abs(-2.0 * lS + lSW + lSE);
    bool isHorz = edgeHorz >= edgeVert;
    float l1 = isHorz ? lN : lW;
    float l2 = isHorz ? lS : lE;
    float g1 = abs(l1 - lM);
    float g2 = abs(l2 - lM);
    bool is1Steeper = g1 >= g2;
    float gradScaled = 0.25 * max(g1, g2);
    ivec2 stepPerp = isHorz ? ivec2(0, is1Steeper ? -1 : 1) : ivec2(is1Steeper ? -1 : 1, 0);
    ivec2 stepTan = isHorz ? ivec2(1, 0) : ivec2(0, 1);
    float lAvg = 0.5 * (lM + (is1Steeper ? l1 : l2));
    float lEndN = lAvg, lEndP = lAvg;
    bool doneN = false, doneP = false;
    int distN = 7, distP = 7;
    for (int s = 1; s <= 6; s++) {
        if (!doneN) {
            ivec2 pN = ip - stepTan * s;
            float aN = 0.5 * (snowLuma(texelFetch(resolvedMap, clamp(pN, ivec2(0), maxI), 0).rgb)
                            + snowLuma(texelFetch(resolvedMap, clamp(pN + stepPerp, ivec2(0), maxI), 0).rgb));
            lEndN = aN - lAvg;
            if (abs(lEndN) >= gradScaled) { doneN = true; distN = s; }
        }
        if (!doneP) {
            ivec2 pP = ip + stepTan * s;
            float aP = 0.5 * (snowLuma(texelFetch(resolvedMap, clamp(pP, ivec2(0), maxI), 0).rgb)
                            + snowLuma(texelFetch(resolvedMap, clamp(pP + stepPerp, ivec2(0), maxI), 0).rgb));
            lEndP = aP - lAvg;
            if (abs(lEndP) >= gradScaled) { doneP = true; distP = s; }
        }
        if (doneN && doneP) break;
    }
    float dMin = float(min(distN, distP));
    float spanLen = float(distN + distP);
    bool goodSpan = ((distN <= distP ? lEndN : lEndP) < 0.0) != (lM < lAvg);
    float edgeBlend = goodSpan ? max(0.0, 0.5 - dMin / spanLen) : 0.0;
    float avg9 = (2.0 * (lN + lS + lE + lW) + lNW + lNE + lSW + lSE) / 12.0;
    float subpix = clamp(abs(avg9 - lM) / max(lRange, 1e-4), 0.0, 1.0);
    subpix = smoothstep(0.0, 1.0, subpix);
    float subpixAA = 0.65 * subpix * subpix;
    ivec2 perpPx = clamp(ip + stepPerp, ivec2(0), maxI);
    bool perpSim = hasSim && texelFetch(simMap, perpPx, 0).r > 0.5;
    float finalBlend = perpSim ? 0.0 : max(edgeBlend, subpixAA) * smoothstep(0.04, 0.18, sMax);
    vec3 perpCol = stepPerp.y < 0 ? cN.rgb : (stepPerp.y > 0 ? cS.rgb : (stepPerp.x < 0 ? cW.rgb : cE.rgb));
    color = vec4(mixPerceptual(cM.rgb, perpCol, clamp(finalBlend, 0.0, 0.72)), 1.0);
}
