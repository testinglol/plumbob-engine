#version 450
#extension GL_GOOGLE_include_directive : require
#include "lot.glsl"

layout(set = 2, binding = 0) uniform sampler2D stageMap;
layout(set = 2, binding = 1) uniform sampler2D folActMap;
layout(set = 2, binding = 2) uniform sampler2D origMap;
layout(set = 2, binding = 3) uniform sampler2D simMap;
#include "ambientUniforms.glsl"
layout(location = 0) out vec4 color;
#include "seasonCommon.glsl"

float autumnEdgeMetric(vec3 c) {
    vec3 p = sqrt(max(unlitOutdoor(c), vec3(0.0)));
    return dot(p, vec3(0.30, 0.56, 0.14)) + 0.36 * (p.r - p.b);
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
    vec3 cM = texelFetch(stageMap, ip, 0).rgb;
    vec3 origM = origFull.rgb;
    bool hasSim = textureSize(simMap, 0).x > 1;
    if (hasSim && texelFetch(simMap, ip, 0).r > 0.5) {
        color = all(lessThan(abs(cM - origM), vec3(1e-4))) ? origFull : vec4(cM, 1.0);
        return;
    }
    float fM = texelFetch(folActMap, ip, 0).x;
    float fN = texelFetch(folActMap, clamp(ip + ivec2(0, -1), ivec2(0), maxI), 0).x;
    float fS = texelFetch(folActMap, clamp(ip + ivec2(0,  1), ivec2(0), maxI), 0).x;
    float fW = texelFetch(folActMap, clamp(ip + ivec2(-1, 0), ivec2(0), maxI), 0).x;
    float fE = texelFetch(folActMap, clamp(ip + ivec2( 1, 0), ivec2(0), maxI), 0).x;
    float fNW = texelFetch(folActMap, clamp(ip + ivec2(-1, -1), ivec2(0), maxI), 0).x;
    float fNE = texelFetch(folActMap, clamp(ip + ivec2( 1, -1), ivec2(0), maxI), 0).x;
    float fSW = texelFetch(folActMap, clamp(ip + ivec2(-1,  1), ivec2(0), maxI), 0).x;
    float fSE = texelFetch(folActMap, clamp(ip + ivec2( 1,  1), ivec2(0), maxI), 0).x;
    float fMax = max(fM, max(max(max(fN, fS), max(fE, fW)), max(max(fNW, fNE), max(fSW, fSE))));
    if (fMax < 0.03) {
        color = all(lessThan(abs(cM - origM), vec3(1e-4))) ? origFull : vec4(cM, 1.0);
        return;
    }
    vec3 cN = texelFetch(stageMap, clamp(ip + ivec2(0, -1), ivec2(0), maxI), 0).rgb;
    vec3 cS = texelFetch(stageMap, clamp(ip + ivec2(0,  1), ivec2(0), maxI), 0).rgb;
    vec3 cW = texelFetch(stageMap, clamp(ip + ivec2(-1, 0), ivec2(0), maxI), 0).rgb;
    vec3 cE = texelFetch(stageMap, clamp(ip + ivec2( 1, 0), ivec2(0), maxI), 0).rgb;
    vec3 cNW = texelFetch(stageMap, clamp(ip + ivec2(-1, -1), ivec2(0), maxI), 0).rgb;
    vec3 cNE = texelFetch(stageMap, clamp(ip + ivec2( 1, -1), ivec2(0), maxI), 0).rgb;
    vec3 cSW = texelFetch(stageMap, clamp(ip + ivec2(-1,  1), ivec2(0), maxI), 0).rgb;
    vec3 cSE = texelFetch(stageMap, clamp(ip + ivec2( 1,  1), ivec2(0), maxI), 0).rgb;
    float lM = autumnEdgeMetric(cM);
    float lN = autumnEdgeMetric(cN);
    float lS = autumnEdgeMetric(cS);
    float lW = autumnEdgeMetric(cW);
    float lE = autumnEdgeMetric(cE);
    float lNW = autumnEdgeMetric(cNW);
    float lNE = autumnEdgeMetric(cNE);
    float lSW = autumnEdgeMetric(cSW);
    float lSE = autumnEdgeMetric(cSE);
    float lMin = min(lM, min(min(lN, lS), min(lE, lW)));
    float lMax = max(lM, max(max(lN, lS), max(lE, lW)));
    float lRange = lMax - lMin;
    if (lRange < max(0.030, abs(lMax) * 0.055)) {
        color = all(lessThan(abs(cM - origM), vec3(1e-4))) ? origFull : vec4(cM, 1.0);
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
    float gradScaled = 0.24 * max(g1, g2);
    ivec2 stepPerp = isHorz ? ivec2(0, is1Steeper ? -1 : 1) : ivec2(is1Steeper ? -1 : 1, 0);
    ivec2 stepTan = isHorz ? ivec2(1, 0) : ivec2(0, 1);
    float lAvg = 0.5 * (lM + (is1Steeper ? l1 : l2));
    float lEndN = lAvg, lEndP = lAvg;
    bool doneN = false, doneP = false;
    int distN = 7, distP = 7;
    for (int s = 1; s <= 6; s++) {
        if (!doneN) {
            ivec2 pN = clamp(ip - stepTan * s, ivec2(0), maxI);
            ivec2 pNp = clamp(pN + stepPerp, ivec2(0), maxI);
            float aN = 0.5 * (autumnEdgeMetric(texelFetch(stageMap, pN, 0).rgb) + autumnEdgeMetric(texelFetch(stageMap, pNp, 0).rgb));
            lEndN = aN - lAvg;
            if (abs(lEndN) >= gradScaled) { doneN = true; distN = s; }
        }
        if (!doneP) {
            ivec2 pP = clamp(ip + stepTan * s, ivec2(0), maxI);
            ivec2 pPp = clamp(pP + stepPerp, ivec2(0), maxI);
            float aP = 0.5 * (autumnEdgeMetric(texelFetch(stageMap, pP, 0).rgb) + autumnEdgeMetric(texelFetch(stageMap, pPp, 0).rgb));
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
    float subpixAA = 0.58 * subpix * subpix;
    ivec2 perpPx = clamp(ip + stepPerp, ivec2(0), maxI);
    bool perpSim = hasSim && texelFetch(simMap, perpPx, 0).r > 0.5;
    float finalBlend = perpSim ? 0.0 : max(edgeBlend, subpixAA) * smoothstep(0.03, 0.16, fMax);
    vec3 perpCol = stepPerp.y < 0 ? cN : (stepPerp.y > 0 ? cS : (stepPerp.x < 0 ? cW : cE));
    float fMinCard = min(fM, min(min(fN, fS), min(fE, fW)));
    vec3 cardSqrt = 0.25 * (sqrt(max(cN, vec3(0.0))) + sqrt(max(cS, vec3(0.0))) + sqrt(max(cW, vec3(0.0))) + sqrt(max(cE, vec3(0.0))));
    vec3 targetCol = fMinCard > 0.45 ? mixPerceptual(cardSqrt * cardSqrt, perpCol, clamp(edgeBlend * 2.0, 0.0, 1.0)) : perpCol;
    vec3 aaCol = mixPerceptual(cM, targetCol, clamp(finalBlend, 0.0, 0.68));
    color = all(lessThan(abs(aaCol - origM), vec3(1e-4))) ? origFull : vec4(aaCol, 1.0);
}
