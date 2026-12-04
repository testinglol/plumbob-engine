struct SurfaceSample
{
    float3 lot;
    float z;
    float soft;
    int cls;
};

static const int2 _796[4] = { int2(1, 0), int2(-1, 0), int2(0, 1), int2(0, -1) };
static const int2 _866[4] = { int2(1, 1), int2(-1, 1), int2(1, -1), int2(-1, -1) };

cbuffer Ambient : register(b0, space3)
{
    float4 ambient_view : packoffset(c0);
    float4 ambient_params : packoffset(c1);
    float4 ambient_light : packoffset(c2);
    float4 ambient_extent : packoffset(c3);
    float4 ambient_lamp : packoffset(c4);
    float4 ambient_contact : packoffset(c5);
    float4 ambient_frame : packoffset(c6);
    float4 ambient_sunLot : packoffset(c7);
    float4 ambient_clouds : packoffset(c8);
    float4 ambient_drift : packoffset(c9);
    float4 ambient_weather : packoffset(c10);
    float4 ambient_tone : packoffset(c11);
    float4 ambient_lamps[16] : packoffset(c12);
    float4 ambient_skyExtra : packoffset(c28);
    float4 ambient_shadowView : packoffset(c29);
    float4 ambient_dynShadowBounds : packoffset(c30);
    float4 ambient_voxShadowBounds : packoffset(c31);
    float4 ambient_roofShadowBounds : packoffset(c32);
    float4 ambient_casterZBounds : packoffset(c33);
    float4 ambient_sceneryShadowView : packoffset(c34);
};

Texture2D<float4> depthMap : register(t1, space2);
SamplerState _depthMap_sampler : register(s1, space2);
Texture2D<float4> groundMap : register(t2, space2);
SamplerState _groundMap_sampler : register(s2, space2);
Texture2D<float4> liftMap : register(t3, space2);
SamplerState _liftMap_sampler : register(s3, space2);
Texture2D<float4> simMaskMap : register(t4, space2);
SamplerState _simMaskMap_sampler : register(s4, space2);
Texture2D<float4> sunRawMap : register(t0, space2);
SamplerState _sunRawMap_sampler : register(s0, space2);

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

void accumPenumbra(float4 s, float spatialW, inout float3 minVal, inout float3 maxVal, inout float penSum, inout float penW)
{
    minVal = min(minVal, s.xyz);
    maxVal = max(maxVal, s.xyz);
    float occ = max(max(1.0f - s.x, 1.0f - s.z), s.y);
    bool _608 = occ > 0.00200000009499490261077880859375f;
    bool _615;
    if (_608)
    {
        _615 = s.w > 0.001000000047497451305389404296875f;
    }
    else
    {
        _615 = _608;
    }
    if (_615)
    {
        float w = occ * spatialW;
        penSum += (w * s.w);
        penW += w;
    }
}

float3 lotPoint(float2 scene, float key, bool terrain, float2 frame)
{
    float2 local = scene - frame;
    float _74;
    if (terrain)
    {
        _74 = ((16.0f * key) - local.y) / 40.0f;
    }
    else
    {
        _74 = ((16.0f * key) - local.y) / 52.799999237060546875f;
    }
    float h = _74;
    float _98;
    if (terrain)
    {
        _98 = key;
    }
    else
    {
        _98 = key - (0.800000011920928955078125f * h);
    }
    float s = _98;
    float u = local.x / 32.0f;
    return float3(0.5f * (s + u), 0.5f * (s - u), h);
}

SurfaceSample surfaceSampleAt(int2 pixel, bool hasLift, bool hasSimMask)
{
    SurfaceSample s;
    s.lot = 0.0f.xxx;
    s.z = -100000.0f;
    s.soft = 0.0f;
    s.cls = -1;
    float depth = depthMap.Load(int3(pixel, 0)).x;
    bool terrain = depth >= 1.0f;
    if (terrain)
    {
        depth = groundMap.Load(int3(pixel, 0)).x;
    }
    if (depth >= 1.0f)
    {
        return s;
    }
    float scale = max(ambient_view.z, 0.25f);
    float2 scene = ((float2(pixel) + 0.5f.xx) - ambient_view.xy) / scale.xx;
    float _214;
    if (terrain)
    {
        _214 = ambient_view.w;
    }
    else
    {
        _214 = 0.0f;
    }
    float key = ((0.62000000476837158203125f - depth) / 0.0030000000260770320892333984375f) + _214;
    float2 param = scene;
    float param_1 = key;
    bool param_2 = terrain;
    float2 param_3 = ambient_frame.xy;
    float3 surface = lotPoint(param, param_1, param_2, param_3);
    int cls = int(terrain);
    if (hasLift)
    {
        float4 lift = liftMap.Load(int3(pixel, 0));
        if (lift.z > 0.5f)
        {
            surface += float3(0.5f * lift.x, 0.5f * lift.x, lift.y);
            key = (surface.x + surface.y) + (0.800000011920928955078125f * surface.z);
            cls = 2;
        }
        else
        {
            bool _275 = !terrain;
            bool _282;
            if (_275)
            {
                _282 = lift.z < (-0.00200000009499490261077880859375f);
            }
            else
            {
                _282 = _275;
            }
            if (_282)
            {
                s.soft = clamp(-lift.z, 0.0f, 1.0f);
            }
        }
    }
    else
    {
        if (terrain)
        {
            key = (surface.x + surface.y) + (0.800000011920928955078125f * surface.z);
        }
    }
    if ((cls == 0) && hasSimMask)
    {
        s.soft = max(s.soft, simMaskMap.Load(int3(pixel, 0)).x * 0.64999997615814208984375f);
    }
    s.lot = surface;
    s.z = key * 27.7128124237060546875f;
    s.cls = cls;
    return s;
}

bool reconstructPlane(SurfaceSample c, SurfaceSample l, SurfaceSample r, SurfaceSample u, SurfaceSample d, float spanPx, float scale, out float3 outN)
{
    outN = float3(0.0f, 0.0f, 1.0f);
    float maxStep = ((0.2800000011920928955078125f * spanPx) / max(scale, 0.3499999940395355224609375f)) + 0.07999999821186065673828125f;
    bool _348 = l.cls == c.cls;
    bool _359;
    if (_348)
    {
        _359 = length(c.lot - l.lot) < maxStep;
    }
    else
    {
        _359 = _348;
    }
    bool lOk = _359;
    bool _365 = r.cls == c.cls;
    bool _376;
    if (_365)
    {
        _376 = length(r.lot - c.lot) < maxStep;
    }
    else
    {
        _376 = _365;
    }
    bool rOk = _376;
    bool _382 = u.cls == c.cls;
    bool _393;
    if (_382)
    {
        _393 = length(c.lot - u.lot) < maxStep;
    }
    else
    {
        _393 = _382;
    }
    bool uOk = _393;
    bool _399 = d.cls == c.cls;
    bool _410;
    if (_399)
    {
        _410 = length(d.lot - c.lot) < maxStep;
    }
    else
    {
        _410 = _399;
    }
    bool dOk = _410;
    if (!(((lOk && rOk) && uOk) && dOk))
    {
        return false;
    }
    float curvX = length((r.lot - c.lot) - (c.lot - l.lot));
    float curvY = length((d.lot - c.lot) - (c.lot - u.lot));
    if (max(curvX, curvY) > (0.054999999701976776123046875f * spanPx))
    {
        return false;
    }
    float3 cr = cross(r.lot - l.lot, d.lot - u.lot);
    float crLen = length(cr);
    if (crLen <= 9.9999999747524270787835121154785e-07f)
    {
        return false;
    }
    outN = cr / crLen.xxx;
    return true;
}

float effectiveDepthDelta(SurfaceSample here, SurfaceSample tap, bool isPlanar, float3 nLot, float2 deltaPx, float scale, float localTol)
{
    float rawDz = abs(tap.z - here.z);
    float minSoft = min(here.soft, tap.soft);
    bool _508;
    if (isPlanar)
    {
        _508 = tap.cls == here.cls;
    }
    else
    {
        _508 = isPlanar;
    }
    if (_508)
    {
        float planeDist = abs(dot(nLot, tap.lot - here.lot));
        float maxInPlane = (length(deltaPx) / (13.5f * max(scale, 0.25f))) + 0.119999997317790985107421875f;
        float excess3D = max(0.0f, length(tap.lot - here.lot) - maxInPlane);
        return ((planeDist * 2.150000095367431640625f) + (excess3D * 1.85000002384185791015625f)) * 27.7128124237060546875f;
    }
    bool _552 = here.cls >= 1;
    bool _558;
    if (_552)
    {
        _558 = tap.cls >= 1;
    }
    else
    {
        _558 = _552;
    }
    bool snowVsTerrain = _558;
    float _568;
    if ((tap.cls != here.cls) && (!snowVsTerrain))
    {
        _568 = (1.64999997615814208984375f * localTol) * (1.0f - smoothstep(0.100000001490116119384765625f, 0.550000011920928955078125f, minSoft));
    }
    else
    {
        _568 = 0.0f;
    }
    float clsPenalty = _568;
    return rawDz + clsPenalty;
}

float ignFilter(float2 pixel)
{
    return frac(52.98291778564453125f * frac(dot(pixel, float2(0.067110560834407806396484375f, 0.005837149918079376220703125f))));
}

void frag_main()
{
    int2 ip = int2(gl_FragCoord.xy);
    uint _641_dummy_parameter;
    int2 sunSize = int2(spvTextureSize(sunRawMap, uint(0), _641_dummy_parameter));
    int2 sunLimit = max((sunSize - int2(1, 1)), int2(0, 0));
    uint _651_dummy_parameter;
    bool hasLift = int2(spvTextureSize(liftMap, uint(0), _651_dummy_parameter)).x > 1;
    uint _657_dummy_parameter;
    bool hasSimMask = int2(spvTextureSize(simMaskMap, uint(0), _657_dummy_parameter)).x > 1;
    float _664;
    if (ambient_extent.w > 0.5f)
    {
        _664 = ambient_extent.w;
    }
    else
    {
        _664 = 1.0f;
    }
    float ambScale = _664;
    float2 rawCenter = (float2(ip) + 0.5f.xx) * ambScale;
    bool _682 = rawCenter.x >= ambient_extent.x;
    bool _691;
    if (!_682)
    {
        _691 = rawCenter.y >= ambient_extent.y;
    }
    else
    {
        _691 = _682;
    }
    bool _699;
    if (!_691)
    {
        _699 = ambient_sunLot.w <= 0.0f;
    }
    else
    {
        _699 = _691;
    }
    bool _706;
    if (!_699)
    {
        _706 = ambient_params.z <= 0.001000000047497451305389404296875f;
    }
    else
    {
        _706 = _699;
    }
    if (_706)
    {
        color = float4(1.0f, 0.0f, 1.0f, 1.0f);
        return;
    }
    float4 c0 = sunRawMap.Load(int3(clamp(ip, int2(0, 0), sunLimit), 0));
    float scale = max(ambient_view.z, 0.25f);
    float scaleInSun = scale / ambScale;
    int rInner = max(1, int(floor((2.0f * scaleInSun) + 0.5f)));
    int rOuter = clamp(int(ceil(7.0f * scaleInSun)), 3, 9);
    int rDiag = max(2, int(floor((float(rOuter) * 0.707106769084930419921875f) + 0.5f)));
    float3 minVal = c0.xyz;
    float3 maxVal = c0.xyz;
    float penSum = 0.0f;
    float penW = 0.0f;
    float4 param = c0;
    float param_1 = 2.5f;
    float3 param_2 = minVal;
    float3 param_3 = maxVal;
    float param_4 = penSum;
    float param_5 = penW;
    accumPenumbra(param, param_1, param_2, param_3, param_4, param_5);
    minVal = param_2;
    maxVal = param_3;
    penSum = param_4;
    penW = param_5;
    for (int i = 0; i < 4; i++)
    {
        float4 sIn = sunRawMap.Load(int3(clamp(ip + (_796[i] * rInner.xx), int2(0, 0), sunLimit), 0));
        float4 param_6 = sIn;
        float param_7 = 1.10000002384185791015625f;
        float3 param_8 = minVal;
        float3 param_9 = maxVal;
        float param_10 = penSum;
        float param_11 = penW;
        accumPenumbra(param_6, param_7, param_8, param_9, param_10, param_11);
        minVal = param_8;
        maxVal = param_9;
        penSum = param_10;
        penW = param_11;
        float4 sOutC = sunRawMap.Load(int3(clamp(ip + (_796[i] * rOuter.xx), int2(0, 0), sunLimit), 0));
        float4 param_12 = sOutC;
        float param_13 = 0.449999988079071044921875f;
        float3 param_14 = minVal;
        float3 param_15 = maxVal;
        float param_16 = penSum;
        float param_17 = penW;
        accumPenumbra(param_12, param_13, param_14, param_15, param_16, param_17);
        minVal = param_14;
        maxVal = param_15;
        penSum = param_16;
        penW = param_17;
        float4 sOutD = sunRawMap.Load(int3(clamp(ip + (_866[i] * rDiag.xx), int2(0, 0), sunLimit), 0));
        float4 param_18 = sOutD;
        float param_19 = 0.449999988079071044921875f;
        float3 param_20 = minVal;
        float3 param_21 = maxVal;
        float param_22 = penSum;
        float param_23 = penW;
        accumPenumbra(param_18, param_19, param_20, param_21, param_22, param_23);
        minVal = param_20;
        maxVal = param_21;
        penSum = param_22;
        penW = param_23;
    }
    float3 span = maxVal - minVal;
    if (max(span.x, max(span.y, span.z)) <= 0.00200000009499490261077880859375f)
    {
        color = float4(c0.xyz, 1.0f);
        return;
    }
    int2 fullLimit = max((int2(ambient_extent.xy) - int2(1, 1)), int2(0, 0));
    int2 fullCenter = clamp(int2(floor(rawCenter)), int2(0, 0), fullLimit);
    int2 param_24 = fullCenter;
    bool param_25 = hasLift;
    bool param_26 = hasSimMask;
    SurfaceSample here = surfaceSampleAt(param_24, param_25, param_26);
    if (here.cls < 0)
    {
        color = float4(c0.xyz, 1.0f);
        return;
    }
    int stepFull = max(1, int(floor(ambScale + 0.5f)));
    int2 param_27 = clamp(fullCenter + int2(-stepFull, 0), int2(0, 0), fullLimit);
    bool param_28 = hasLift;
    bool param_29 = hasSimMask;
    SurfaceSample sL = surfaceSampleAt(param_27, param_28, param_29);
    int2 param_30 = clamp(fullCenter + int2(stepFull, 0), int2(0, 0), fullLimit);
    bool param_31 = hasLift;
    bool param_32 = hasSimMask;
    SurfaceSample sR = surfaceSampleAt(param_30, param_31, param_32);
    int2 param_33 = clamp(fullCenter + int2(0, -stepFull), int2(0, 0), fullLimit);
    bool param_34 = hasLift;
    bool param_35 = hasSimMask;
    SurfaceSample sU = surfaceSampleAt(param_33, param_34, param_35);
    int2 param_36 = clamp(fullCenter + int2(0, stepFull), int2(0, 0), fullLimit);
    bool param_37 = hasLift;
    bool param_38 = hasSimMask;
    SurfaceSample sD = surfaceSampleAt(param_36, param_37, param_38);
    SurfaceSample param_39 = here;
    SurfaceSample param_40 = sL;
    SurfaceSample param_41 = sR;
    SurfaceSample param_42 = sU;
    SurfaceSample param_43 = sD;
    float param_44 = float(stepFull);
    float param_45 = scale;
    float3 param_46;
    bool _1031 = reconstructPlane(param_39, param_40, param_41, param_42, param_43, param_44, param_45, param_46);
    float3 nLot = param_46;
    bool isPlanar = _1031;
    float _1037;
    if (penW > 9.9999997473787516355514526367188e-05f)
    {
        _1037 = clamp(penSum / penW, 0.039999999105930328369140625f, 1.0f);
    }
    else
    {
        _1037 = 0.2199999988079071044921875f;
    }
    float localPenumbra = _1037;
    float radTexels = clamp((1.4500000476837158203125f + (6.19999980926513671875f * localPenumbra)) * scaleInSun, 1.39999997615814208984375f, 8.80000019073486328125f);
    float tolerance = lerp(3.2000000476837158203125f, 8.5f, clamp((1.5f - ambient_view.z) / 1.0f, 0.0f, 1.0f));
    bool _1076;
    if (isPlanar)
    {
        _1076 = here.cls >= 1;
    }
    else
    {
        _1076 = isPlanar;
    }
    bool _1083;
    if (_1076)
    {
        _1083 = here.soft < 0.0199999995529651641845703125f;
    }
    else
    {
        _1083 = _1076;
    }
    bool openTerrainPlane = _1083;
    if (openTerrainPlane)
    {
        int rFull = int(ceil((radTexels + 1.0f) * ambScale));
        int rHalf = max(1, (rFull / 2));
        for (int i_1 = 0; (i_1 < 4) && openTerrainPlane; i_1++)
        {
            int2 pC1 = clamp(fullCenter + (_796[i_1] * rHalf.xx), int2(0, 0), fullLimit);
            int2 pC2 = clamp(fullCenter + (_796[i_1] * rFull.xx), int2(0, 0), fullLimit);
            int2 pD1 = clamp(fullCenter + (_866[i_1] * rHalf.xx), int2(0, 0), fullLimit);
            int2 pD2 = clamp(fullCenter + (_866[i_1] * rFull.xx), int2(0, 0), fullLimit);
            bool _1161 = depthMap.Load(int3(pC1, 0)).x < 1.0f;
            bool _1171;
            if (!_1161)
            {
                _1171 = depthMap.Load(int3(pC2, 0)).x < 1.0f;
            }
            else
            {
                _1171 = _1161;
            }
            bool _1181;
            if (!_1171)
            {
                _1181 = depthMap.Load(int3(pD1, 0)).x < 1.0f;
            }
            else
            {
                _1181 = _1171;
            }
            bool _1191;
            if (!_1181)
            {
                _1191 = depthMap.Load(int3(pD2, 0)).x < 1.0f;
            }
            else
            {
                _1191 = _1181;
            }
            if (_1191)
            {
                openTerrainPlane = false;
                break;
            }
            int2 param_47 = pD2;
            bool param_48 = hasLift;
            bool param_49 = false;
            SurfaceSample corner = surfaceSampleAt(param_47, param_48, param_49);
            bool _1204 = corner.cls < 1;
            bool _1229;
            if (!_1204)
            {
                SurfaceSample param_50 = here;
                SurfaceSample param_51 = corner;
                bool param_52 = true;
                float3 param_53 = nLot;
                float2 param_54 = float2(pD2 - fullCenter);
                float param_55 = scale;
                float param_56 = tolerance;
                _1229 = effectiveDepthDelta(param_50, param_51, param_52, param_53, param_54, param_55, param_56) > (0.319999992847442626953125f * tolerance);
            }
            else
            {
                _1229 = _1204;
            }
            if (_1229)
            {
                openTerrainPlane = false;
            }
        }
    }
    float2 ignCoord = (float2(ip) - floor((ambient_view.xy / ambScale.xx) + 0.5f.xx)) + float2(11.0f, 23.0f);
    float2 param_57 = ignCoord;
    float baseAng = ignFilter(param_57) * 6.283185482025146484375f;
    float2 sunSizeF = float2(max(sunSize, int2(1, 1)));
    float2 invSunSize = 1.0f.xx / sunSizeF;
    float2 centerSunPos = float2(ip) + 0.5f.xx;
    float2 uvMin = 0.5f.xx * invSunSize;
    float2 uvMax = (sunSizeF - 0.5f.xx) * invSunSize;
    float3 total = c0.xyz;
    float weight = 1.0f;
    if (openTerrainPlane)
    {
        for (int k = 0; k < 20; k++)
        {
            float rNorm2 = (float(k) + 0.5f) * 0.0500000007450580596923828125f;
            float rNorm = sqrt(rNorm2);
            float theta = baseAng + (float(k) * 2.3999631404876708984375f);
            float2 off = float2(cos(theta), sin(theta)) * (rNorm * radTexels);
            float2 uv = clamp((centerSunPos + off) * invSunSize, uvMin, uvMax);
            float w = exp((-2.099999904632568359375f) * rNorm2);
            total += (sunRawMap.Sample(_sunRawMap_sampler, uv).xyz * w);
            weight += w;
        }
        color = float4(total / weight.xxx, 1.0f);
        return;
    }
    float2 pFullCenter = float2(fullCenter) + 0.5f.xx;
    int2 prevTapSun = int2(-99999, -99999);
    float prevExpDz = 0.0f;
    float3 prevTapRgb = 0.0f.xxx;
    bool prevValid = false;
    for (int k_1 = 0; k_1 < 20; k_1++)
    {
        float rNorm2_1 = (float(k_1) + 0.5f) * 0.0500000007450580596923828125f;
        float rNorm_1 = sqrt(rNorm2_1);
        float theta_1 = baseAng + (float(k_1) * 2.3999631404876708984375f);
        float2 off_1 = float2(cos(theta_1), sin(theta_1)) * (rNorm_1 * radTexels);
        int2 tapSun = clamp(int2(floor(centerSunPos + off_1)), int2(0, 0), sunLimit);
        if (any(bool2(tapSun.x != prevTapSun.x, tapSun.y != prevTapSun.y)))
        {
            prevTapSun = tapSun;
            int2 tapFull = clamp(int2(floor((float2(tapSun) + 0.5f.xx) * ambScale)), int2(0, 0), fullLimit);
            int2 param_58 = tapFull;
            bool param_59 = hasLift;
            bool param_60 = hasSimMask;
            SurfaceSample tap = surfaceSampleAt(param_58, param_59, param_60);
            if (tap.cls < 0)
            {
                prevValid = false;
                continue;
            }
            float2 deltaFull = (float2(tapFull) + 0.5f.xx) - pFullCenter;
            float localTol = tolerance + (22.0f * smoothstep(0.100000001490116119384765625f, 0.64999997615814208984375f, min(here.soft, tap.soft)));
            SurfaceSample param_61 = here;
            SurfaceSample param_62 = tap;
            bool param_63 = isPlanar;
            float3 param_64 = nLot;
            float2 param_65 = deltaFull;
            float param_66 = scale;
            float param_67 = localTol;
            float dz = effectiveDepthDelta(param_61, param_62, param_63, param_64, param_65, param_66, param_67);
            prevExpDz = exp((-dz) / localTol);
            prevTapRgb = sunRawMap.Load(int3(tapSun, 0)).xyz;
            prevValid = true;
        }
        else
        {
            if (!prevValid)
            {
                continue;
            }
        }
        float w_1 = exp((-2.099999904632568359375f) * rNorm2_1) * prevExpDz;
        total += (prevTapRgb * w_1);
        weight += w_1;
    }
    color = float4(total / max(weight, 9.9999997473787516355514526367188e-05f).xxx, 1.0f);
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
