struct Layers
{
    float4 front;
    float frontW;
    float4 back;
    float backW;
};

struct Face
{
    float2 slope;
    float depth;
    float error;
};

static const float2 _523[4] = { 0.0f.xx, float2(1.0f, 0.0f), float2(0.0f, 1.0f), 1.0f.xx };
static const float2 _767[12] = { float2(0.0f, -1.0f), float2(1.0f, -1.0f), float2(-1.0f, 0.0f), 0.0f.xx, float2(1.0f, 0.0f), float2(2.0f, 0.0f), float2(-1.0f, 1.0f), float2(0.0f, 1.0f), 1.0f.xx, float2(2.0f, 1.0f), float2(0.0f, 2.0f), float2(1.0f, 2.0f) };
static const Layers _1490 = { 0.0f.xxxx, 0.0f, 0.0f.xxxx, 0.0f };

cbuffer Params : register(b0, space3)
{
    float4 params_map : packoffset(c0);
    float4 params_depth : packoffset(c1);
    float4 params_face : packoffset(c2);
};

Texture2D<float4> source : register(t0, space2);
SamplerState _source_sampler : register(s0, space2);
Texture2D<float4> sourceDepth : register(t1, space2);
SamplerState _sourceDepth_sampler : register(s1, space2);
Texture2D<float4> sourceFace : register(t2, space2);
SamplerState _sourceFace_sampler : register(s2, space2);

static float4 gl_FragCoord;
static float4 color;

struct SPIRV_Cross_Input
{
    float4 gl_FragCoord : SV_Position;
};

struct SPIRV_Cross_Output
{
    float4 color : SV_Target0;
};

uint2 spvTextureSize(Texture2D<float4> Tex, uint Level, out uint Param)
{
    uint2 ret;
    Tex.GetDimensions(Level, ret.x, ret.y, Param);
    return ret;
}

float4 fetchSource(int2 dims, int2 c)
{
    float4 _linear = source.Load(int3(clamp(c, int2(0, 0), dims - int2(1, 1)), 0));
    return float4(sqrt(max(_linear.xyz, 0.0f.xxx)), _linear.w);
}

float easuLuma(float4 c)
{
    return (c.z * 0.5f) + ((c.x * 0.5f) + c.y);
}

void easuSet(inout float2 dir, inout float len, float w, float lA, float lB, float lC, float lD, float lE)
{
    float dc = lD - lC;
    float cb = lC - lB;
    float lenX = max(abs(dc), abs(cb));
    float _168;
    if (lenX > 0.0f)
    {
        _168 = 1.0f / lenX;
    }
    else
    {
        _168 = 0.0f;
    }
    lenX = _168;
    float dirX = lD - lB;
    dir.x += (dirX * w);
    lenX = clamp(abs(dirX) * lenX, 0.0f, 1.0f);
    len += ((lenX * lenX) * w);
    float ec = lE - lC;
    float ca = lC - lA;
    float lenY = max(abs(ec), abs(ca));
    float _215;
    if (lenY > 0.0f)
    {
        _215 = 1.0f / lenY;
    }
    else
    {
        _215 = 0.0f;
    }
    lenY = _215;
    float dirY = lE - lA;
    dir.y += (dirY * w);
    lenY = clamp(abs(dirY) * lenY, 0.0f, 1.0f);
    len += ((lenY * lenY) * w);
}

float fetchDepth(int2 dims, int2 c)
{
    return sourceDepth.Load(int3(clamp(c, int2(0, 0), dims - int2(1, 1)), 0)).x;
}

void easuTap(inout float4 acc, inout float accW, inout Layers layers, float isFront, float2 off, float2 dir, float2 len2, float lob, float clp, float4 c)
{
    float2 v = float2((off.x * dir.x) + (off.y * dir.y), (off.x * (-dir.y)) + (off.y * dir.x)) * len2;
    float d2 = min((v.x * v.x) + (v.y * v.y), clp);
    float wB = (0.4000000059604644775390625f * d2) - 1.0f;
    float wA = (lob * d2) - 1.0f;
    wB *= wB;
    wA *= wA;
    wB = (1.5625f * wB) - 0.5625f;
    float w = wB * wA;
    acc += (c * w);
    accW += w;
    float positive = max(w, 0.0f);
    layers.front += (c * (positive * isFront));
    layers.frontW += (positive * isFront);
    layers.back += (c * (positive * (1.0f - isFront)));
    layers.backW += (positive * (1.0f - isFront));
}

Face fetchFace(int2 dims, int2 c, float d)
{
    float4 fit = sourceFace.Load(int3(clamp(c, int2(0, 0), dims - int2(1, 1)), 0));
    Face _395 = { fit.xy, (d / params_face.z) + fit.w, fit.z };
    return _395;
}

float faceDistance(Face a, Face b, float2 ca, float2 cb, float2 p)
{
    return (a.depth + dot(a.slope, p - ca)) - (b.depth + dot(b.slope, p - cb));
}

float4 fetchBilinear(int2 dims, float2 pos)
{
    float2 base = floor(pos);
    float2 t = pos - base;
    int2 c = int2(base);
    int2 param = dims;
    int2 param_1 = c;
    int2 param_2 = dims;
    int2 param_3 = c + int2(1, 0);
    float4 top = lerp(fetchSource(param, param_1), fetchSource(param_2, param_3), t.x.xxxx);
    int2 param_4 = dims;
    int2 param_5 = c + int2(0, 1);
    int2 param_6 = dims;
    int2 param_7 = c + int2(1, 1);
    float4 bottom = lerp(fetchSource(param_4, param_5), fetchSource(param_6, param_7), t.x.xxxx);
    return lerp(top, bottom, t.y.xxxx);
}

float4 creaseSample(inout float4 result, inout float4 lo, inout float4 hi, int2 fp, float2 pp, int2 dims, float2 dir, float2 len2, float lob, float clp, float fD, float gD, float jD, float kD, float4 colors[12])
{
    if (params_face.x <= 0.0f)
    {
        return result;
    }
    int2 param = dims;
    int2 param_1 = fp;
    float param_2 = fD;
    int2 param_3 = dims;
    int2 param_4 = fp + int2(1, 0);
    float param_5 = gD;
    int2 param_6 = dims;
    int2 param_7 = fp + int2(0, 1);
    float param_8 = jD;
    int2 param_9 = dims;
    int2 param_10 = fp + int2(1, 1);
    float param_11 = kD;
    Face _515[4] = { fetchFace(param, param_1, param_2), fetchFace(param_3, param_4, param_5), fetchFace(param_6, param_7, param_8), fetchFace(param_9, param_10, param_11) };
    Face faces[4] = _515;
    int ia = 0;
    int ib = 0;
    float bestStrength = 0.0f;
    for (int a = 0; a < 3; a++)
    {
        int _538 = a + 1;
        for (int b = _538; b < 4; b++)
        {
            float change = length(faces[a].slope - faces[b].slope);
            float strength = smoothstep(params_face.x * 0.75f, params_face.x * 1.5f, change) * (1.0f - smoothstep(params_face.y, params_face.y * 2.0f, max(faces[a].error, faces[b].error)));
            if (strength > bestStrength)
            {
                bestStrength = strength;
                ia = a;
                ib = b;
            }
        }
    }
    if (ia == ib)
    {
        return result;
    }
    float bestChange = length(faces[ia].slope - faces[ib].slope);
    Face fa = faces[ia];
    Face fb = faces[ib];
    float2 ca = _523[ia];
    float2 cb = _523[ib];
    Face param_12 = fa;
    Face param_13 = fb;
    float2 param_14 = ca;
    float2 param_15 = cb;
    float2 param_16 = ca;
    Face param_17 = fa;
    Face param_18 = fb;
    float2 param_19 = ca;
    float2 param_20 = cb;
    float2 param_21 = cb;
    float side = faceDistance(param_12, param_13, param_14, param_15, param_16) - faceDistance(param_17, param_18, param_19, param_20, param_21);
    if (abs(side) < 0.25f)
    {
        return result;
    }
    float sideSign = sign(side);
    float2 across = faces[ia].slope - faces[ib].slope;
    float2 along = float2(-across.y, across.x) / bestChange.xx;
    float2 origin = float2(fp) + pp;
    float4 alongSum = 0.0f.xxxx;
    float alongWeight = 0.0f;
    for (int s = -2; s <= 2; s++)
    {
        int2 param_22 = dims;
        float2 param_23 = origin + (along * (float(s) * 0.800000011920928955078125f));
        float4 sampleColor = fetchBilinear(param_22, param_23);
        float3 difference = sampleColor.xyz - result.xyz;
        float w = (3.0f - abs(float(s))) * exp((-dot(difference, difference)) * 40.0f);
        alongSum += (sampleColor * w);
        alongWeight += w;
    }
    result = lerp(result, alongSum / alongWeight.xxxx, bestStrength.xxxx);
    lo = min(lo, result);
    hi = max(hi, result);
    float4 accA = 0.0f.xxxx;
    float wA = 0.0f;
    float4 accB = 0.0f.xxxx;
    float wB = 0.0f;
    for (int t = 0; t < 12; t++)
    {
        float2 v = _767[t] - pp;
        v = float2((v.x * dir.x) + (v.y * dir.y), (v.x * (-dir.y)) + (v.y * dir.x)) * len2;
        float w_1 = max(1.0f - (min(dot(v, v), clp) * lob), 0.0f) + 0.001000000047497451305389404296875f;
        Face param_24 = fa;
        Face param_25 = fb;
        float2 param_26 = ca;
        float2 param_27 = cb;
        float2 param_28 = _767[t];
        if ((sideSign * faceDistance(param_24, param_25, param_26, param_27, param_28)) > 0.0f)
        {
            accA += (colors[t] * w_1);
            wA += w_1;
        }
        else
        {
            accB += (colors[t] * w_1);
            wB += w_1;
        }
    }
    if ((wA < 0.001000000047497451305389404296875f) || (wB < 0.001000000047497451305389404296875f))
    {
        return result;
    }
    float4 colorA = accA / wA.xxxx;
    float4 colorB = accB / wB.xxxx;
    float3 tone = colorA.xyz - colorB.xyz;
    float toneLength = dot(tone, tone);
    if (toneLength < 9.9999997473787516355514526367188e-05f)
    {
        return result;
    }
    float coverage = clamp(dot(result.xyz - colorB.xyz, tone) / toneLength, 0.0f, 1.0f);
    Face param_29 = fa;
    Face param_30 = fb;
    float2 param_31 = ca;
    float2 param_32 = cb;
    float2 param_33 = pp;
    float pixels = (sideSign * faceDistance(param_29, param_30, param_31, param_32, param_33)) / (bestChange * params_map.x);
    float sharp = lerp(coverage, clamp(0.5f + pixels, 0.0f, 1.0f), bestStrength);
    return clamp(result + ((colorA - colorB) * (sharp - coverage)), min(lo, min(colorA, colorB)), max(hi, max(colorA, colorB)));
}

float4 easuSample(float2 texel, int2 dims)
{
    float2 pp = texel - 0.5f.xx;
    int2 fp = int2(floor(pp));
    pp -= float2(fp);
    int2 param = dims;
    int2 param_1 = fp + int2(0, -1);
    float4 b = fetchSource(param, param_1);
    int2 param_2 = dims;
    int2 param_3 = fp + int2(1, -1);
    float4 c = fetchSource(param_2, param_3);
    int2 param_4 = dims;
    int2 param_5 = fp + int2(-1, 0);
    float4 e = fetchSource(param_4, param_5);
    int2 param_6 = dims;
    int2 param_7 = fp;
    float4 f = fetchSource(param_6, param_7);
    int2 param_8 = dims;
    int2 param_9 = fp + int2(1, 0);
    float4 g = fetchSource(param_8, param_9);
    int2 param_10 = dims;
    int2 param_11 = fp + int2(2, 0);
    float4 h = fetchSource(param_10, param_11);
    int2 param_12 = dims;
    int2 param_13 = fp + int2(-1, 1);
    float4 i = fetchSource(param_12, param_13);
    int2 param_14 = dims;
    int2 param_15 = fp + int2(0, 1);
    float4 j = fetchSource(param_14, param_15);
    int2 param_16 = dims;
    int2 param_17 = fp + int2(1, 1);
    float4 k = fetchSource(param_16, param_17);
    int2 param_18 = dims;
    int2 param_19 = fp + int2(2, 1);
    float4 l = fetchSource(param_18, param_19);
    int2 param_20 = dims;
    int2 param_21 = fp + int2(0, 2);
    float4 n = fetchSource(param_20, param_21);
    int2 param_22 = dims;
    int2 param_23 = fp + int2(1, 2);
    float4 o = fetchSource(param_22, param_23);
    float4 param_24 = b;
    float bL = easuLuma(param_24);
    float4 param_25 = c;
    float cL = easuLuma(param_25);
    float4 param_26 = e;
    float eL = easuLuma(param_26);
    float4 param_27 = f;
    float fL = easuLuma(param_27);
    float4 param_28 = g;
    float gL = easuLuma(param_28);
    float4 param_29 = h;
    float hL = easuLuma(param_29);
    float4 param_30 = i;
    float iL = easuLuma(param_30);
    float4 param_31 = j;
    float jL = easuLuma(param_31);
    float4 param_32 = k;
    float kL = easuLuma(param_32);
    float4 param_33 = l;
    float lL = easuLuma(param_33);
    float4 param_34 = n;
    float nL = easuLuma(param_34);
    float4 param_35 = o;
    float oL = easuLuma(param_35);
    float2 dir = 0.0f.xx;
    float len = 0.0f;
    float2 param_36 = dir;
    float param_37 = len;
    float param_38 = (1.0f - pp.x) * (1.0f - pp.y);
    float param_39 = bL;
    float param_40 = eL;
    float param_41 = fL;
    float param_42 = gL;
    float param_43 = jL;
    easuSet(param_36, param_37, param_38, param_39, param_40, param_41, param_42, param_43);
    dir = param_36;
    len = param_37;
    float2 param_44 = dir;
    float param_45 = len;
    float param_46 = pp.x * (1.0f - pp.y);
    float param_47 = cL;
    float param_48 = fL;
    float param_49 = gL;
    float param_50 = hL;
    float param_51 = kL;
    easuSet(param_44, param_45, param_46, param_47, param_48, param_49, param_50, param_51);
    dir = param_44;
    len = param_45;
    float2 param_52 = dir;
    float param_53 = len;
    float param_54 = (1.0f - pp.x) * pp.y;
    float param_55 = fL;
    float param_56 = iL;
    float param_57 = jL;
    float param_58 = kL;
    float param_59 = nL;
    easuSet(param_52, param_53, param_54, param_55, param_56, param_57, param_58, param_59);
    dir = param_52;
    len = param_53;
    float2 param_60 = dir;
    float param_61 = len;
    float param_62 = pp.x * pp.y;
    float param_63 = gL;
    float param_64 = jL;
    float param_65 = kL;
    float param_66 = lL;
    float param_67 = oL;
    easuSet(param_60, param_61, param_62, param_63, param_64, param_65, param_66, param_67);
    dir = param_60;
    len = param_61;
    float dirR = dot(dir, dir);
    bool zero = dirR < 3.0517578125e-05f;
    float _1221;
    if (zero)
    {
        _1221 = 1.0f;
    }
    else
    {
        _1221 = rsqrt(dirR);
    }
    dirR = _1221;
    float _1229;
    if (zero)
    {
        _1229 = 1.0f;
    }
    else
    {
        _1229 = dir.x;
    }
    dir.x = _1229;
    dir *= dirR;
    len *= 0.5f;
    len *= len;
    float stretch = dot(dir, dir) / max(abs(dir.x), abs(dir.y));
    float2 len2 = float2(1.0f + ((stretch - 1.0f) * len), 1.0f - (0.5f * len));
    float lob = 0.5f + ((-0.2899999916553497314453125f) * len);
    float clp = 1.0f / lob;
    int2 param_68 = dims;
    int2 param_69 = fp + int2(0, -1);
    float bD = fetchDepth(param_68, param_69);
    int2 param_70 = dims;
    int2 param_71 = fp + int2(1, -1);
    float cD = fetchDepth(param_70, param_71);
    int2 param_72 = dims;
    int2 param_73 = fp + int2(-1, 0);
    float eD = fetchDepth(param_72, param_73);
    int2 param_74 = dims;
    int2 param_75 = fp;
    float fD = fetchDepth(param_74, param_75);
    int2 param_76 = dims;
    int2 param_77 = fp + int2(1, 0);
    float gD = fetchDepth(param_76, param_77);
    int2 param_78 = dims;
    int2 param_79 = fp + int2(2, 0);
    float hD = fetchDepth(param_78, param_79);
    int2 param_80 = dims;
    int2 param_81 = fp + int2(-1, 1);
    float iD = fetchDepth(param_80, param_81);
    int2 param_82 = dims;
    int2 param_83 = fp + int2(0, 1);
    float jD = fetchDepth(param_82, param_83);
    int2 param_84 = dims;
    int2 param_85 = fp + int2(1, 1);
    float kD = fetchDepth(param_84, param_85);
    int2 param_86 = dims;
    int2 param_87 = fp + int2(2, 1);
    float lD = fetchDepth(param_86, param_87);
    int2 param_88 = dims;
    int2 param_89 = fp + int2(0, 2);
    float nD = fetchDepth(param_88, param_89);
    int2 param_90 = dims;
    int2 param_91 = fp + int2(1, 2);
    float oD = fetchDepth(param_90, param_91);
    float minD = min(min(min(min(bD, cD), min(eD, fD)), min(min(gD, hD), min(iD, jD))), min(min(kD, lD), min(nD, oD)));
    float maxD = max(max(max(max(bD, cD), max(eD, fD)), max(max(gD, hD), max(iD, jD))), max(max(kD, lD), max(nD, oD)));
    float split = 0.5f * (minD + maxD);
    float frontMax = minD;
    float backMin = maxD;
    float _1430[12] = { bD, cD, eD, fD, gD, hD, iD, jD, kD, lD, nD, oD };
    float taps[12] = _1430;
    for (int t = 0; t < 12; t++)
    {
        if (taps[t] < split)
        {
            frontMax = max(frontMax, taps[t]);
        }
        else
        {
            backMin = min(backMin, taps[t]);
        }
    }
    float gap = backMin - frontMax;
    bool _1466 = params_depth.x > 0.0f;
    bool _1473;
    if (_1466)
    {
        _1473 = gap > params_depth.x;
    }
    else
    {
        _1473 = _1466;
    }
    bool _1486;
    if (_1473)
    {
        _1486 = gap > (0.5f * ((frontMax - minD) + (maxD - backMin)));
    }
    else
    {
        _1486 = _1473;
    }
    bool layered = _1486;
    float4 acc = 0.0f.xxxx;
    float accW = 0.0f;
    Layers layers = _1490;
    float4 param_92 = acc;
    float param_93 = accW;
    Layers param_94 = layers;
    float param_95 = step(bD, split - 1.0000000116860974230803549289703e-07f);
    float2 param_96 = float2(0.0f, -1.0f) - pp;
    float2 param_97 = dir;
    float2 param_98 = len2;
    float param_99 = lob;
    float param_100 = clp;
    float4 param_101 = b;
    easuTap(param_92, param_93, param_94, param_95, param_96, param_97, param_98, param_99, param_100, param_101);
    acc = param_92;
    accW = param_93;
    layers = param_94;
    float4 param_102 = acc;
    float param_103 = accW;
    Layers param_104 = layers;
    float param_105 = step(cD, split - 1.0000000116860974230803549289703e-07f);
    float2 param_106 = float2(1.0f, -1.0f) - pp;
    float2 param_107 = dir;
    float2 param_108 = len2;
    float param_109 = lob;
    float param_110 = clp;
    float4 param_111 = c;
    easuTap(param_102, param_103, param_104, param_105, param_106, param_107, param_108, param_109, param_110, param_111);
    acc = param_102;
    accW = param_103;
    layers = param_104;
    float4 param_112 = acc;
    float param_113 = accW;
    Layers param_114 = layers;
    float param_115 = step(iD, split - 1.0000000116860974230803549289703e-07f);
    float2 param_116 = float2(-1.0f, 1.0f) - pp;
    float2 param_117 = dir;
    float2 param_118 = len2;
    float param_119 = lob;
    float param_120 = clp;
    float4 param_121 = i;
    easuTap(param_112, param_113, param_114, param_115, param_116, param_117, param_118, param_119, param_120, param_121);
    acc = param_112;
    accW = param_113;
    layers = param_114;
    float4 param_122 = acc;
    float param_123 = accW;
    Layers param_124 = layers;
    float param_125 = step(jD, split - 1.0000000116860974230803549289703e-07f);
    float2 param_126 = float2(0.0f, 1.0f) - pp;
    float2 param_127 = dir;
    float2 param_128 = len2;
    float param_129 = lob;
    float param_130 = clp;
    float4 param_131 = j;
    easuTap(param_122, param_123, param_124, param_125, param_126, param_127, param_128, param_129, param_130, param_131);
    acc = param_122;
    accW = param_123;
    layers = param_124;
    float4 param_132 = acc;
    float param_133 = accW;
    Layers param_134 = layers;
    float param_135 = step(fD, split - 1.0000000116860974230803549289703e-07f);
    float2 param_136 = 0.0f.xx - pp;
    float2 param_137 = dir;
    float2 param_138 = len2;
    float param_139 = lob;
    float param_140 = clp;
    float4 param_141 = f;
    easuTap(param_132, param_133, param_134, param_135, param_136, param_137, param_138, param_139, param_140, param_141);
    acc = param_132;
    accW = param_133;
    layers = param_134;
    float4 param_142 = acc;
    float param_143 = accW;
    Layers param_144 = layers;
    float param_145 = step(eD, split - 1.0000000116860974230803549289703e-07f);
    float2 param_146 = float2(-1.0f, 0.0f) - pp;
    float2 param_147 = dir;
    float2 param_148 = len2;
    float param_149 = lob;
    float param_150 = clp;
    float4 param_151 = e;
    easuTap(param_142, param_143, param_144, param_145, param_146, param_147, param_148, param_149, param_150, param_151);
    acc = param_142;
    accW = param_143;
    layers = param_144;
    float4 param_152 = acc;
    float param_153 = accW;
    Layers param_154 = layers;
    float param_155 = step(kD, split - 1.0000000116860974230803549289703e-07f);
    float2 param_156 = 1.0f.xx - pp;
    float2 param_157 = dir;
    float2 param_158 = len2;
    float param_159 = lob;
    float param_160 = clp;
    float4 param_161 = k;
    easuTap(param_152, param_153, param_154, param_155, param_156, param_157, param_158, param_159, param_160, param_161);
    acc = param_152;
    accW = param_153;
    layers = param_154;
    float4 param_162 = acc;
    float param_163 = accW;
    Layers param_164 = layers;
    float param_165 = step(lD, split - 1.0000000116860974230803549289703e-07f);
    float2 param_166 = float2(2.0f, 1.0f) - pp;
    float2 param_167 = dir;
    float2 param_168 = len2;
    float param_169 = lob;
    float param_170 = clp;
    float4 param_171 = l;
    easuTap(param_162, param_163, param_164, param_165, param_166, param_167, param_168, param_169, param_170, param_171);
    acc = param_162;
    accW = param_163;
    layers = param_164;
    float4 param_172 = acc;
    float param_173 = accW;
    Layers param_174 = layers;
    float param_175 = step(hD, split - 1.0000000116860974230803549289703e-07f);
    float2 param_176 = float2(2.0f, 0.0f) - pp;
    float2 param_177 = dir;
    float2 param_178 = len2;
    float param_179 = lob;
    float param_180 = clp;
    float4 param_181 = h;
    easuTap(param_172, param_173, param_174, param_175, param_176, param_177, param_178, param_179, param_180, param_181);
    acc = param_172;
    accW = param_173;
    layers = param_174;
    float4 param_182 = acc;
    float param_183 = accW;
    Layers param_184 = layers;
    float param_185 = step(gD, split - 1.0000000116860974230803549289703e-07f);
    float2 param_186 = float2(1.0f, 0.0f) - pp;
    float2 param_187 = dir;
    float2 param_188 = len2;
    float param_189 = lob;
    float param_190 = clp;
    float4 param_191 = g;
    easuTap(param_182, param_183, param_184, param_185, param_186, param_187, param_188, param_189, param_190, param_191);
    acc = param_182;
    accW = param_183;
    layers = param_184;
    float4 param_192 = acc;
    float param_193 = accW;
    Layers param_194 = layers;
    float param_195 = step(oD, split - 1.0000000116860974230803549289703e-07f);
    float2 param_196 = float2(1.0f, 2.0f) - pp;
    float2 param_197 = dir;
    float2 param_198 = len2;
    float param_199 = lob;
    float param_200 = clp;
    float4 param_201 = o;
    easuTap(param_192, param_193, param_194, param_195, param_196, param_197, param_198, param_199, param_200, param_201);
    acc = param_192;
    accW = param_193;
    layers = param_194;
    float4 param_202 = acc;
    float param_203 = accW;
    Layers param_204 = layers;
    float param_205 = step(nD, split - 1.0000000116860974230803549289703e-07f);
    float2 param_206 = float2(0.0f, 2.0f) - pp;
    float2 param_207 = dir;
    float2 param_208 = len2;
    float param_209 = lob;
    float param_210 = clp;
    float4 param_211 = n;
    easuTap(param_202, param_203, param_204, param_205, param_206, param_207, param_208, param_209, param_210, param_211);
    acc = param_202;
    accW = param_203;
    layers = param_204;
    float4 lo = min(min(f, g), min(j, k));
    float4 hi = max(max(f, g), max(j, k));
    float4 result = clamp(acc / max(accW, 9.9999997473787516355514526367188e-06f).xxxx, lo, hi);
    if (!layered)
    {
        float4 _1870[12] = { b, c, e, f, g, h, i, j, k, l, n, o };
        float4 param_212 = result;
        float4 param_213 = lo;
        float4 param_214 = hi;
        int2 param_215 = fp;
        float2 param_216 = pp;
        int2 param_217 = dims;
        float2 param_218 = dir;
        float2 param_219 = len2;
        float param_220 = lob;
        float param_221 = clp;
        float param_222 = fD;
        float param_223 = gD;
        float param_224 = jD;
        float param_225 = kD;
        float4 param_226[12] = _1870;
        float4 _1900 = creaseSample(param_212, param_213, param_214, param_215, param_216, param_217, param_218, param_219, param_220, param_221, param_222, param_223, param_224, param_225, param_226);
        return _1900;
    }
    bool _1904 = layers.frontW < 0.001000000047497451305389404296875f;
    bool _1911;
    if (!_1904)
    {
        _1911 = layers.backW < 0.001000000047497451305389404296875f;
    }
    else
    {
        _1911 = _1904;
    }
    if (_1911)
    {
        return result;
    }
    float4 front = layers.front / layers.frontW.xxxx;
    float4 back = layers.back / layers.backW.xxxx;
    float3 across = front.xyz - back.xyz;
    float acrossLength = dot(across, across);
    if (acrossLength < 9.9999997473787516355514526367188e-05f)
    {
        return result;
    }
    float coverage = clamp(dot(result.xyz - back.xyz, across) / acrossLength, 0.0f, 1.0f);
    float tightened = clamp(((coverage - 0.5f) * params_depth.y) + 0.5f, 0.0f, 1.0f);
    return clamp(result + ((front - back) * (tightened - coverage)), min(lo, min(front, back)), max(hi, max(front, back)));
}

void frag_main()
{
    uint _1990_dummy_parameter;
    int2 dims = int2(spvTextureSize(source, uint(0), _1990_dummy_parameter));
    float2 sourcePos = (gl_FragCoord.xy * params_map.xy) + params_map.zw;
    float2 param = sourcePos;
    int2 param_1 = dims;
    float4 perceptual = easuSample(param, param_1);
    color = float4(perceptual.xyz * perceptual.xyz, 1.0f);
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    gl_FragCoord = stage_input.gl_FragCoord;
    gl_FragCoord.w = 1.0 / gl_FragCoord.w;
    frag_main();
    SPIRV_Cross_Output stage_output;
    stage_output.color = color;
    return stage_output;
}
