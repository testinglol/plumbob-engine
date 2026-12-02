#version 450
#extension GL_GOOGLE_include_directive : require

layout(set = 2, binding = 0) uniform sampler2D resolvedMap;
#include "ambientUniforms.glsl"
layout(location = 0) out vec4 color;

float dbgLuma(vec3 c) {
    return dot(c, vec3(0.299, 0.587, 0.114));
}

void main() {
    ivec2 ip = ivec2(floor(gl_FragCoord.xy));
    ivec2 maxI = max(ivec2(ambient.extent.xy) - 1, ivec2(0));
    vec4 cM = texelFetch(resolvedMap, clamp(ip, ivec2(0), maxI), 0);
    if (ip.x > maxI.x || ip.y > maxI.y) {
        color = cM;
        return;
    }

    vec3 cN  = texelFetch(resolvedMap, clamp(ip + ivec2( 0, -1), ivec2(0), maxI), 0).rgb;
    vec3 cS  = texelFetch(resolvedMap, clamp(ip + ivec2( 0,  1), ivec2(0), maxI), 0).rgb;
    vec3 cW  = texelFetch(resolvedMap, clamp(ip + ivec2(-1,  0), ivec2(0), maxI), 0).rgb;
    vec3 cE  = texelFetch(resolvedMap, clamp(ip + ivec2( 1,  0), ivec2(0), maxI), 0).rgb;
    float lM = dbgLuma(cM.rgb);
    float lN = dbgLuma(cN);
    float lS = dbgLuma(cS);
    float lW = dbgLuma(cW);
    float lE = dbgLuma(cE);
    float lMin = min(lM, min(min(lN, lS), min(lE, lW)));
    float lMax = max(lM, max(max(lN, lS), max(lE, lW)));
    float lRange = lMax - lMin;
    if (lRange < 0.022) {
        color = cM;
        return;
    }

    float lNW = dbgLuma(texelFetch(resolvedMap, clamp(ip + ivec2(-1, -1), ivec2(0), maxI), 0).rgb);
    float lNE = dbgLuma(texelFetch(resolvedMap, clamp(ip + ivec2( 1, -1), ivec2(0), maxI), 0).rgb);
    float lSW = dbgLuma(texelFetch(resolvedMap, clamp(ip + ivec2(-1,  1), ivec2(0), maxI), 0).rgb);
    float lSE = dbgLuma(texelFetch(resolvedMap, clamp(ip + ivec2( 1,  1), ivec2(0), maxI), 0).rgb);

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
    int distN = 9, distP = 9;
    for (int s = 1; s <= 8; s++) {
        if (!doneN) {
            ivec2 pN = ip - stepTan * s;
            float aN = 0.5 * (dbgLuma(texelFetch(resolvedMap, clamp(pN, ivec2(0), maxI), 0).rgb)
                            + dbgLuma(texelFetch(resolvedMap, clamp(pN + stepPerp, ivec2(0), maxI), 0).rgb));
            lEndN = aN - lAvg;
            if (abs(lEndN) >= gradScaled) { doneN = true; distN = s; }
        }
        if (!doneP) {
            ivec2 pP = ip + stepTan * s;
            float aP = 0.5 * (dbgLuma(texelFetch(resolvedMap, clamp(pP, ivec2(0), maxI), 0).rgb)
                            + dbgLuma(texelFetch(resolvedMap, clamp(pP + stepPerp, ivec2(0), maxI), 0).rgb));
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
    float subpixAA = 0.72 * subpix * subpix;
    float finalBlend = clamp(max(edgeBlend, subpixAA), 0.0, 0.75);
    vec3 perpCol = stepPerp.y < 0 ? cN : (stepPerp.y > 0 ? cS : (stepPerp.x < 0 ? cW : cE));
    color = vec4(mix(cM.rgb, perpCol, finalBlend), cM.a);
}
