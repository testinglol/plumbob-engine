#version 450
layout(set = 2, binding = 0) uniform sampler2D source;
layout(set = 2, binding = 1) uniform sampler2D sourceDepth;
layout(set = 2, binding = 2) uniform sampler2D sourceFace;
// map.xy: source pixels per output pixel; map.zw: source position of output pixel (0, 0).
// depth.x: smallest depth gap that separates a front object from what is behind it; depth.y: edge tightening.
// face.x: smallest slope change, in depth-map steps per pixel, that makes a crease; face.y: largest face fit error; face.z: depth of one depth-map step.
layout(set = 3, binding = 0) uniform Params {
    vec4 map;
    vec4 depth;
    vec4 face;
} params;
layout(location = 0) out vec4 color;

vec4 fetchSource(ivec2 dims, ivec2 c) {
    vec4 linear = texelFetch(source, clamp(c, ivec2(0), dims - 1), 0);
    return vec4(sqrt(max(linear.rgb, vec3(0.0))), linear.a);
}

// Edge-adaptive upsampling from AMD FidelityFX Super Resolution 1.0 (EASU), MIT licensed: see THIRD-PARTY-NOTICES.md.
float easuLuma(vec4 c) {
    return c.b * 0.5 + (c.r * 0.5 + c.g);
}

void easuSet(inout vec2 dir, inout float len, float w, float lA, float lB, float lC, float lD, float lE) {
    float dc = lD - lC;
    float cb = lC - lB;
    float lenX = max(abs(dc), abs(cb));
    lenX = lenX > 0.0 ? 1.0 / lenX : 0.0;
    float dirX = lD - lB;
    dir.x += dirX * w;
    lenX = clamp(abs(dirX) * lenX, 0.0, 1.0);
    len += lenX * lenX * w;

    float ec = lE - lC;
    float ca = lC - lA;
    float lenY = max(abs(ec), abs(ca));
    lenY = lenY > 0.0 ? 1.0 / lenY : 0.0;
    float dirY = lE - lA;
    dir.y += dirY * w;
    lenY = clamp(abs(dirY) * lenY, 0.0, 1.0);
    len += lenY * lenY * w;
}

float fetchDepth(ivec2 dims, ivec2 c) {
    return texelFetch(sourceDepth, clamp(c, ivec2(0), dims - 1), 0).r;
}

struct Layers {
    vec4 front;
    float frontW;
    vec4 back;
    float backW;
};

void easuTap(inout vec4 acc, inout float accW, inout Layers layers, float isFront,
             vec2 off, vec2 dir, vec2 len2, float lob, float clp, vec4 c) {
    vec2 v = vec2(off.x * dir.x + off.y * dir.y, off.x * -dir.y + off.y * dir.x) * len2;
    float d2 = min(v.x * v.x + v.y * v.y, clp);
    float wB = 0.4 * d2 - 1.0;
    float wA = lob * d2 - 1.0;
    wB *= wB;
    wA *= wA;
    wB = 1.5625 * wB - 0.5625;
    float w = wB * wA;
    acc += c * w;
    accW += w;
    float positive = max(w, 0.0);
    layers.front += c * (positive * isFront);
    layers.frontW += positive * isFront;
    layers.back += c * (positive * (1.0 - isFront));
    layers.backW += positive * (1.0 - isFront);
}

struct Face {
    vec2 slope;
    float depth;
    float error;
};

Face fetchFace(ivec2 dims, ivec2 c, float d) {
    vec4 fit = texelFetch(sourceFace, clamp(c, ivec2(0), dims - 1), 0);
    return Face(fit.xy, d / params.face.z + fit.w, fit.z);
}

vec4 fetchBilinear(ivec2 dims, vec2 pos) {
    vec2 base = floor(pos);
    vec2 t = pos - base;
    ivec2 c = ivec2(base);
    vec4 top = mix(fetchSource(dims, c), fetchSource(dims, c + ivec2(1, 0)), t.x);
    vec4 bottom = mix(fetchSource(dims, c + ivec2(0, 1)), fetchSource(dims, c + ivec2(1, 1)), t.x);
    return mix(top, bottom, t.y);
}

float faceDistance(Face a, Face b, vec2 ca, vec2 cb, vec2 p) {
    return (a.depth + dot(a.slope, p - ca)) - (b.depth + dot(b.slope, p - cb));
}

vec4 creaseSample(vec4 result, vec4 lo, vec4 hi, ivec2 fp, vec2 pp, ivec2 dims,
                  vec2 dir, vec2 len2, float lob, float clp,
                  float fD, float gD, float jD, float kD, vec4 colors[12]) {
    if (params.face.x <= 0.0) {
        return result;
    }

    Face faces[4] = Face[4](
        fetchFace(dims, fp, fD),
        fetchFace(dims, fp + ivec2(1, 0), gD),
        fetchFace(dims, fp + ivec2(0, 1), jD),
        fetchFace(dims, fp + ivec2(1, 1), kD));
    vec2 centers[4] = vec2[4](vec2(0.0), vec2(1.0, 0.0), vec2(0.0, 1.0), vec2(1.0));
    int ia = 0;
    int ib = 0;
    float bestStrength = 0.0;
    for (int a = 0; a < 3; a++) {
        for (int b = a + 1; b < 4; b++) {
            float change = length(faces[a].slope - faces[b].slope);
            float strength = smoothstep(params.face.x * 0.75, params.face.x * 1.5, change)
                * (1.0 - smoothstep(params.face.y, params.face.y * 2.0, max(faces[a].error, faces[b].error)));
            if (strength > bestStrength) {
                bestStrength = strength;
                ia = a;
                ib = b;
            }
        }
    }

    if (ia == ib) {
        return result;
    }

    float bestChange = length(faces[ia].slope - faces[ib].slope);

    Face fa = faces[ia];
    Face fb = faces[ib];
    vec2 ca = centers[ia];
    vec2 cb = centers[ib];
    float side = faceDistance(fa, fb, ca, cb, ca) - faceDistance(fa, fb, ca, cb, cb);
    if (abs(side) < 0.25) {
        return result;
    }

    float sideSign = sign(side);
    vec2 across = faces[ia].slope - faces[ib].slope;
    vec2 along = vec2(-across.y, across.x) / bestChange;
    vec2 origin = vec2(fp) + pp;
    vec4 alongSum = vec4(0.0);
    float alongWeight = 0.0;
    for (int s = -2; s <= 2; s++) {
        vec4 sampleColor = fetchBilinear(dims, origin + along * (float(s) * 0.8));
        vec3 difference = sampleColor.rgb - result.rgb;
        float w = (3.0 - abs(float(s))) * exp(-dot(difference, difference) * 40.0);
        alongSum += sampleColor * w;
        alongWeight += w;
    }
    result = mix(result, alongSum / alongWeight, bestStrength);
    lo = min(lo, result);
    hi = max(hi, result);
    vec2 offsets[12] = vec2[12](
        vec2(0.0, -1.0), vec2(1.0, -1.0), vec2(-1.0, 0.0), vec2(0.0, 0.0),
        vec2(1.0, 0.0), vec2(2.0, 0.0), vec2(-1.0, 1.0), vec2(0.0, 1.0),
        vec2(1.0, 1.0), vec2(2.0, 1.0), vec2(0.0, 2.0), vec2(1.0, 2.0));
    vec4 accA = vec4(0.0);
    float wA = 0.0;
    vec4 accB = vec4(0.0);
    float wB = 0.0;
    for (int t = 0; t < 12; t++) {
        vec2 v = offsets[t] - pp;
        v = vec2(v.x * dir.x + v.y * dir.y, v.x * -dir.y + v.y * dir.x) * len2;
        float w = max(1.0 - min(dot(v, v), clp) * lob, 0.0) + 1e-3;
        if (sideSign * faceDistance(fa, fb, ca, cb, offsets[t]) > 0.0) {
            accA += colors[t] * w;
            wA += w;
        } else {
            accB += colors[t] * w;
            wB += w;
        }
    }

    if (wA < 1e-3 || wB < 1e-3) {
        return result;
    }

    vec4 colorA = accA / wA;
    vec4 colorB = accB / wB;
    vec3 tone = colorA.rgb - colorB.rgb;
    float toneLength = dot(tone, tone);
    if (toneLength < 1e-4) {
        return result;
    }

    float coverage = clamp(dot(result.rgb - colorB.rgb, tone) / toneLength, 0.0, 1.0);
    float pixels = sideSign * faceDistance(fa, fb, ca, cb, pp) / (bestChange * params.map.x);
    float sharp = mix(coverage, clamp(0.5 + pixels, 0.0, 1.0), bestStrength);
    return clamp(result + (sharp - coverage) * (colorA - colorB), min(lo, min(colorA, colorB)), max(hi, max(colorA, colorB)));
}

vec4 easuSample(vec2 texel, ivec2 dims) {
    vec2 pp = texel - 0.5;
    ivec2 fp = ivec2(floor(pp));
    pp -= vec2(fp);

    vec4 b = fetchSource(dims, fp + ivec2(0, -1));
    vec4 c = fetchSource(dims, fp + ivec2(1, -1));
    vec4 e = fetchSource(dims, fp + ivec2(-1, 0));
    vec4 f = fetchSource(dims, fp);
    vec4 g = fetchSource(dims, fp + ivec2(1, 0));
    vec4 h = fetchSource(dims, fp + ivec2(2, 0));
    vec4 i = fetchSource(dims, fp + ivec2(-1, 1));
    vec4 j = fetchSource(dims, fp + ivec2(0, 1));
    vec4 k = fetchSource(dims, fp + ivec2(1, 1));
    vec4 l = fetchSource(dims, fp + ivec2(2, 1));
    vec4 n = fetchSource(dims, fp + ivec2(0, 2));
    vec4 o = fetchSource(dims, fp + ivec2(1, 2));

    float bL = easuLuma(b), cL = easuLuma(c), eL = easuLuma(e), fL = easuLuma(f);
    float gL = easuLuma(g), hL = easuLuma(h), iL = easuLuma(i), jL = easuLuma(j);
    float kL = easuLuma(k), lL = easuLuma(l), nL = easuLuma(n), oL = easuLuma(o);

    vec2 dir = vec2(0.0);
    float len = 0.0;
    easuSet(dir, len, (1.0 - pp.x) * (1.0 - pp.y), bL, eL, fL, gL, jL);
    easuSet(dir, len, pp.x * (1.0 - pp.y), cL, fL, gL, hL, kL);
    easuSet(dir, len, (1.0 - pp.x) * pp.y, fL, iL, jL, kL, nL);
    easuSet(dir, len, pp.x * pp.y, gL, jL, kL, lL, oL);

    float dirR = dot(dir, dir);
    bool zero = dirR < (1.0 / 32768.0);
    dirR = zero ? 1.0 : inversesqrt(dirR);
    dir.x = zero ? 1.0 : dir.x;
    dir *= dirR;
    len *= 0.5;
    len *= len;
    float stretch = dot(dir, dir) / max(abs(dir.x), abs(dir.y));
    vec2 len2 = vec2(1.0 + (stretch - 1.0) * len, 1.0 - 0.5 * len);
    float lob = 0.5 + (0.21 - 0.5) * len;
    float clp = 1.0 / lob;

    float bD = fetchDepth(dims, fp + ivec2(0, -1));
    float cD = fetchDepth(dims, fp + ivec2(1, -1));
    float eD = fetchDepth(dims, fp + ivec2(-1, 0));
    float fD = fetchDepth(dims, fp);
    float gD = fetchDepth(dims, fp + ivec2(1, 0));
    float hD = fetchDepth(dims, fp + ivec2(2, 0));
    float iD = fetchDepth(dims, fp + ivec2(-1, 1));
    float jD = fetchDepth(dims, fp + ivec2(0, 1));
    float kD = fetchDepth(dims, fp + ivec2(1, 1));
    float lD = fetchDepth(dims, fp + ivec2(2, 1));
    float nD = fetchDepth(dims, fp + ivec2(0, 2));
    float oD = fetchDepth(dims, fp + ivec2(1, 2));
    float minD = min(min(min(min(bD, cD), min(eD, fD)), min(min(gD, hD), min(iD, jD))), min(min(kD, lD), min(nD, oD)));
    float maxD = max(max(max(max(bD, cD), max(eD, fD)), max(max(gD, hD), max(iD, jD))), max(max(kD, lD), max(nD, oD)));
    float split = 0.5 * (minD + maxD);
    float frontMax = minD;
    float backMin = maxD;
    float taps[12] = float[12](bD, cD, eD, fD, gD, hD, iD, jD, kD, lD, nD, oD);
    for (int t = 0; t < 12; t++) {
        if (taps[t] < split) {
            frontMax = max(frontMax, taps[t]);
        } else {
            backMin = min(backMin, taps[t]);
        }
    }

    float gap = backMin - frontMax;
    bool layered = params.depth.x > 0.0 && gap > params.depth.x && gap > 0.5 * ((frontMax - minD) + (maxD - backMin));

    vec4 acc = vec4(0.0);
    float accW = 0.0;
    Layers layers = Layers(vec4(0.0), 0.0, vec4(0.0), 0.0);
    easuTap(acc, accW, layers, step(bD, split - 1e-7), vec2(0.0, -1.0) - pp, dir, len2, lob, clp, b);
    easuTap(acc, accW, layers, step(cD, split - 1e-7), vec2(1.0, -1.0) - pp, dir, len2, lob, clp, c);
    easuTap(acc, accW, layers, step(iD, split - 1e-7), vec2(-1.0, 1.0) - pp, dir, len2, lob, clp, i);
    easuTap(acc, accW, layers, step(jD, split - 1e-7), vec2(0.0, 1.0) - pp, dir, len2, lob, clp, j);
    easuTap(acc, accW, layers, step(fD, split - 1e-7), vec2(0.0, 0.0) - pp, dir, len2, lob, clp, f);
    easuTap(acc, accW, layers, step(eD, split - 1e-7), vec2(-1.0, 0.0) - pp, dir, len2, lob, clp, e);
    easuTap(acc, accW, layers, step(kD, split - 1e-7), vec2(1.0, 1.0) - pp, dir, len2, lob, clp, k);
    easuTap(acc, accW, layers, step(lD, split - 1e-7), vec2(2.0, 1.0) - pp, dir, len2, lob, clp, l);
    easuTap(acc, accW, layers, step(hD, split - 1e-7), vec2(2.0, 0.0) - pp, dir, len2, lob, clp, h);
    easuTap(acc, accW, layers, step(gD, split - 1e-7), vec2(1.0, 0.0) - pp, dir, len2, lob, clp, g);
    easuTap(acc, accW, layers, step(oD, split - 1e-7), vec2(1.0, 2.0) - pp, dir, len2, lob, clp, o);
    easuTap(acc, accW, layers, step(nD, split - 1e-7), vec2(0.0, 2.0) - pp, dir, len2, lob, clp, n);

    vec4 lo = min(min(f, g), min(j, k));
    vec4 hi = max(max(f, g), max(j, k));
    vec4 result = clamp(acc / max(accW, 1e-5), lo, hi);
    if (!layered) {
        return creaseSample(result, lo, hi, fp, pp, dims, dir, len2, lob, clp, fD, gD, jD, kD,
                            vec4[12](b, c, e, f, g, h, i, j, k, l, n, o));
    }

    if (layers.frontW < 1e-3 || layers.backW < 1e-3) {
        return result;
    }

    vec4 front = layers.front / layers.frontW;
    vec4 back = layers.back / layers.backW;
    vec3 across = front.rgb - back.rgb;
    float acrossLength = dot(across, across);
    if (acrossLength < 1e-4) {
        return result;
    }

    float coverage = clamp(dot(result.rgb - back.rgb, across) / acrossLength, 0.0, 1.0);
    float tightened = clamp((coverage - 0.5) * params.depth.y + 0.5, 0.0, 1.0);
    return clamp(result + (tightened - coverage) * (front - back), min(lo, min(front, back)), max(hi, max(front, back)));
}

void main() {
    ivec2 dims = textureSize(source, 0);
    vec2 sourcePos = gl_FragCoord.xy * params.map.xy + params.map.zw;
    vec4 perceptual = easuSample(sourcePos, dims);
    color = vec4(perceptual.rgb * perceptual.rgb, 1.0);
}
