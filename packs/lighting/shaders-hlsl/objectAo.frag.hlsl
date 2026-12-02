static const float2 _1303[8] = { float2(1.0f, 0.0f), float2(0.92387950420379638671875f, 0.38268339633941650390625f), 0.7071068286895751953125f.xx, float2(0.38268339633941650390625f, 0.92387950420379638671875f), float2(0.0f, 1.0f), float2(-0.38268339633941650390625f, 0.92387950420379638671875f), float2(-0.7071068286895751953125f, 0.7071068286895751953125f), float2(-0.92387950420379638671875f, 0.38268339633941650390625f) };
static const float _1326[4] = { 2.400000095367431640625f, 4.80000019073486328125f, 8.3999996185302734375f, 13.0f };
static const float _1574[4] = { 1.0f, 0.89999997615814208984375f, 0.699999988079071044921875f, 0.4600000083446502685546875f };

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

Texture2D<float4> depthMap : register(t0, space2);
SamplerState _depthMap_sampler : register(s0, space2);
Texture2D<float4> liftMap : register(t1, space2);
SamplerState _liftMap_sampler : register(s1, space2);
Texture2D<float4> simMaskMap : register(t2, space2);
SamplerState _simMaskMap_sampler : register(s2, space2);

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

float min3Tap(int2 fullPx, int2 axis, int s1, int s2, int s3, int2 limitPx)
{
    float a = depthMap.Load(int3(clamp(fullPx + (axis * s1.xx), int2(0, 0), limitPx), 0)).x;
    float b = depthMap.Load(int3(clamp(fullPx + (axis * s2.xx), int2(0, 0), limitPx), 0)).x;
    float c = depthMap.Load(int3(clamp(fullPx + (axis * s3.xx), int2(0, 0), limitPx), 0)).x;
    return min(a, min(b, c));
}

float closePinholesDepth(int2 fullPx, float rawDepth, float scale, int2 limitPx)
{
    int s1 = max(1, int(round(scale * 0.449999988079071044921875f)));
    int s2 = max((s1 + 1), int(round(scale * 0.85000002384185791015625f)));
    int s3 = max((s2 + 1), int(round(scale * 1.25f)));
    int2 param = fullPx;
    int2 param_1 = int2(-1, 0);
    int param_2 = s1;
    int param_3 = s2;
    int param_4 = s3;
    int2 param_5 = limitPx;
    float dL = min3Tap(param, param_1, param_2, param_3, param_4, param_5);
    int2 param_6 = fullPx;
    int2 param_7 = int2(1, 0);
    int param_8 = s1;
    int param_9 = s2;
    int param_10 = s3;
    int2 param_11 = limitPx;
    float dR = min3Tap(param_6, param_7, param_8, param_9, param_10, param_11);
    int2 param_12 = fullPx;
    int2 param_13 = int2(0, -1);
    int param_14 = s1;
    int param_15 = s2;
    int param_16 = s3;
    int2 param_17 = limitPx;
    float dU = min3Tap(param_12, param_13, param_14, param_15, param_16, param_17);
    int2 param_18 = fullPx;
    int2 param_19 = int2(0, 1);
    int param_20 = s1;
    int param_21 = s2;
    int param_22 = s3;
    int2 param_23 = limitPx;
    float dD = min3Tap(param_18, param_19, param_20, param_21, param_22, param_23);
    if (rawDepth >= 1.0f)
    {
        float hMax = max(dL, dR);
        float vMax = max(dU, dD);
        bool _260 = (hMax < 1.0f) && (vMax < 1.0f);
        bool _269;
        if (_260)
        {
            _269 = abs(dL - dR) < 0.00200000009499490261077880859375f;
        }
        else
        {
            _269 = _260;
        }
        bool _277;
        if (_269)
        {
            _277 = abs(dU - dD) < 0.00200000009499490261077880859375f;
        }
        else
        {
            _277 = _269;
        }
        if (_277)
        {
            return 0.25f * (((dL + dR) + dU) + dD);
        }
        return rawDepth;
    }
    float dNW = min(depthMap.Load(int3(clamp(fullPx + int2(-s1, -s1), int2(0, 0), limitPx), 0)).x, depthMap.Load(int3(clamp(fullPx + int2(-s2, -s2), int2(0, 0), limitPx), 0)).x);
    float dSE = min(depthMap.Load(int3(clamp(fullPx + s1.xx, int2(0, 0), limitPx), 0)).x, depthMap.Load(int3(clamp(fullPx + s2.xx, int2(0, 0), limitPx), 0)).x);
    float dNE = min(depthMap.Load(int3(clamp(fullPx + int2(s1, -s1), int2(0, 0), limitPx), 0)).x, depthMap.Load(int3(clamp(fullPx + int2(s2, -s2), int2(0, 0), limitPx), 0)).x);
    float dSW = min(depthMap.Load(int3(clamp(fullPx + int2(-s1, s1), int2(0, 0), limitPx), 0)).x, depthMap.Load(int3(clamp(fullPx + int2(-s2, s2), int2(0, 0), limitPx), 0)).x);
    float bridge = min(min(max(dL, dR), max(dU, dD)), min(max(dNW, dSE), max(dNE, dSW)));
    bool _411 = bridge < 1.0f;
    bool _419;
    if (_411)
    {
        _419 = (rawDepth - bridge) > 0.0005000000237487256526947021484375f;
    }
    else
    {
        _419 = _411;
    }
    return _419 ? bridge : rawDepth;
}

float sampleSmoothSpriteKey(float2 samplePx, float scale, int2 limitPx, out float outValid)
{
    float sp = max(scale * 0.64999997615814208984375f, 1.0f);
    float2 gc = (samplePx / sp.xx) - 0.5f.xx;
    float2 base = floor(gc);
    float2 f = gc - base;
    float2 u = (f * f) * (3.0f.xx - (f * 2.0f));
    int2 p00 = clamp(int2(floor((base + 0.5f.xx) * sp)), int2(0, 0), limitPx);
    int2 p10 = clamp(int2(floor((base + float2(1.5f, 0.5f)) * sp)), int2(0, 0), limitPx);
    int2 p01 = clamp(int2(floor((base + float2(0.5f, 1.5f)) * sp)), int2(0, 0), limitPx);
    int2 p11 = clamp(int2(floor((base + 1.5f.xx) * sp)), int2(0, 0), limitPx);
    int2 param = p00;
    float param_1 = depthMap.Load(int3(p00, 0)).x;
    float param_2 = scale;
    int2 param_3 = limitPx;
    float d00 = closePinholesDepth(param, param_1, param_2, param_3);
    int2 param_4 = p10;
    float param_5 = depthMap.Load(int3(p10, 0)).x;
    float param_6 = scale;
    int2 param_7 = limitPx;
    float d10 = closePinholesDepth(param_4, param_5, param_6, param_7);
    int2 param_8 = p01;
    float param_9 = depthMap.Load(int3(p01, 0)).x;
    float param_10 = scale;
    int2 param_11 = limitPx;
    float d01 = closePinholesDepth(param_8, param_9, param_10, param_11);
    int2 param_12 = p11;
    float param_13 = depthMap.Load(int3(p11, 0)).x;
    float param_14 = scale;
    int2 param_15 = limitPx;
    float d11 = closePinholesDepth(param_12, param_13, param_14, param_15);
    float _555;
    if (d00 < 1.0f)
    {
        _555 = (1.0f - u.x) * (1.0f - u.y);
    }
    else
    {
        _555 = 0.0f;
    }
    float v00 = _555;
    float _571;
    if (d10 < 1.0f)
    {
        _571 = u.x * (1.0f - u.y);
    }
    else
    {
        _571 = 0.0f;
    }
    float v10 = _571;
    float _585;
    if (d01 < 1.0f)
    {
        _585 = (1.0f - u.x) * u.y;
    }
    else
    {
        _585 = 0.0f;
    }
    float v01 = _585;
    float _599;
    if (d11 < 1.0f)
    {
        _599 = u.x * u.y;
    }
    else
    {
        _599 = 0.0f;
    }
    float v11 = _599;
    float vSum = ((v00 + v10) + v01) + v11;
    if (vSum < 0.25f)
    {
        outValid = 0.0f;
        return 0.0f;
    }
    outValid = smoothstep(0.25f, 0.75f, vSum);
    float dSmooth = ((((d00 * v00) + (d10 * v10)) + (d01 * v01)) + (d11 * v11)) / vSum;
    return (0.62000000476837158203125f - dSmooth) / 0.0030000000260770320892333984375f;
}

float3 lotPoint(float2 scene, float key, bool terrain, float2 frame)
{
    float2 local = scene - frame;
    float _53;
    if (terrain)
    {
        _53 = ((16.0f * key) - local.y) / 40.0f;
    }
    else
    {
        _53 = ((16.0f * key) - local.y) / 52.799999237060546875f;
    }
    float h = _53;
    float _77;
    if (terrain)
    {
        _77 = key;
    }
    else
    {
        _77 = key - (0.800000011920928955078125f * h);
    }
    float s = _77;
    float u = local.x / 32.0f;
    return float3(0.5f * (s + u), 0.5f * (s - u), h);
}

void frag_main()
{
    float _662;
    if (ambient_extent.w > 0.5f)
    {
        _662 = ambient_extent.w;
    }
    else
    {
        _662 = 1.0f;
    }
    float ambScale = _662;
    float2 rawPx = (floor(gl_FragCoord.xy) + 0.5f.xx) * ambScale;
    bool _683 = rawPx.x >= ambient_extent.x;
    bool _692;
    if (!_683)
    {
        _692 = rawPx.y >= ambient_extent.y;
    }
    else
    {
        _692 = _683;
    }
    bool _700;
    if (!_692)
    {
        _700 = ambient_params.y <= 0.001000000047497451305389404296875f;
    }
    else
    {
        _700 = _692;
    }
    bool _708;
    if (!_700)
    {
        _708 = ambient_sunLot.w <= 0.0f;
    }
    else
    {
        _708 = _700;
    }
    if (_708)
    {
        color = 1.0f.xxxx;
        return;
    }
    int2 limitPx = max((int2(ambient_extent.xy) - int2(1, 1)), int2(0, 0));
    int2 fullPx = clamp(int2(floor(rawPx)), int2(0, 0), limitPx);
    float scale = max(ambient_view.z, 0.25f);
    float rawD = depthMap.Load(int3(fullPx, 0)).x;
    int2 param = fullPx;
    float param_1 = rawD;
    float param_2 = scale;
    int2 param_3 = limitPx;
    float closedD = closePinholesDepth(param, param_1, param_2, param_3);
    if (closedD >= 1.0f)
    {
        color = 1.0f.xxxx;
        return;
    }
    float snowCap = 0.0f;
    uint _760_dummy_parameter;
    if (int2(spvTextureSize(liftMap, uint(0), _760_dummy_parameter)).x > 1)
    {
        float4 lift = liftMap.Load(int3(fullPx, 0));
        if (lift.z > 0.5f)
        {
            color = 1.0f.xxxx;
            return;
        }
        if (lift.z < (-0.00200000009499490261077880859375f))
        {
            snowCap = clamp(-lift.z, 0.0f, 1.0f);
        }
    }
    float2 pixel = float2(fullPx) + 0.5f.xx;
    uint _795_dummy_parameter;
    bool _797 = int2(spvTextureSize(simMaskMap, uint(0), _795_dummy_parameter)).x > 1;
    bool _809;
    if (_797)
    {
        _809 = simMaskMap.Sample(_simMaskMap_sampler, pixel / ambient_extent.xy).x > 0.449999988079071044921875f;
    }
    else
    {
        _809 = _797;
    }
    if (_809)
    {
        color = 1.0f.xxxx;
        return;
    }
    float baseKey = (0.62000000476837158203125f - closedD) / 0.0030000000260770320892333984375f;
    float sp = max(scale, 1.0f);
    float2 param_4 = pixel;
    float param_5 = scale;
    int2 param_6 = limitPx;
    float param_7;
    float _829 = sampleSmoothSpriteKey(param_4, param_5, param_6, param_7);
    float vC = param_7;
    float kC = _829;
    bool _832 = vC < 0.5f;
    bool _840;
    if (!_832)
    {
        _840 = (baseKey - kC) > 0.25f;
    }
    else
    {
        _840 = _832;
    }
    if (_840)
    {
        kC = baseKey;
    }
    float mStep = 1.0499999523162841796875f * sp;
    float2 param_8 = pixel + float2(mStep, 0.0f);
    float param_9 = scale;
    int2 param_10 = limitPx;
    float param_11;
    float _860 = sampleSmoothSpriteKey(param_8, param_9, param_10, param_11);
    float vE = param_11;
    float kE = _860;
    float2 param_12 = pixel - float2(mStep, 0.0f);
    float param_13 = scale;
    int2 param_14 = limitPx;
    float param_15;
    float _874 = sampleSmoothSpriteKey(param_12, param_13, param_14, param_15);
    float vW = param_15;
    float kW = _874;
    float2 param_16 = pixel + float2(0.0f, mStep);
    float param_17 = scale;
    int2 param_18 = limitPx;
    float param_19;
    float _888 = sampleSmoothSpriteKey(param_16, param_17, param_18, param_19);
    float vS = param_19;
    float kS = _888;
    float2 param_20 = pixel - float2(0.0f, mStep);
    float param_21 = scale;
    int2 param_22 = limitPx;
    float param_23;
    float _902 = sampleSmoothSpriteKey(param_20, param_21, param_22, param_23);
    float vN = param_23;
    float kN = _902;
    if ((((vE > 0.5f) && (vW > 0.5f)) && (vS > 0.5f)) && (vN > 0.5f))
    {
        float nMin = min(min(kE, kW), min(kS, kN));
        float nMax = max(max(kE, kW), max(kS, kN));
        if ((nMax - nMin) < 0.3400000035762786865234375f)
        {
            kC = clamp(kC, nMin, nMax);
        }
    }
    float kSum = kC * 1.7999999523162841796875f;
    float kWgt = 1.7999999523162841796875f;
    bool _950 = vE > 0.5f;
    bool _959;
    if (_950)
    {
        _959 = abs(kE - kC) < 0.2599999904632568359375f;
    }
    else
    {
        _959 = _950;
    }
    if (_959)
    {
        kSum += kE;
        kWgt += 1.0f;
    }
    bool _968 = vW > 0.5f;
    bool _976;
    if (_968)
    {
        _976 = abs(kW - kC) < 0.2599999904632568359375f;
    }
    else
    {
        _976 = _968;
    }
    if (_976)
    {
        kSum += kW;
        kWgt += 1.0f;
    }
    bool _985 = vS > 0.5f;
    bool _993;
    if (_985)
    {
        _993 = abs(kS - kC) < 0.2599999904632568359375f;
    }
    else
    {
        _993 = _985;
    }
    if (_993)
    {
        kSum += kS;
        kWgt += 1.0f;
    }
    bool _1002 = vN > 0.5f;
    bool _1010;
    if (_1002)
    {
        _1010 = abs(kN - kC) < 0.2599999904632568359375f;
    }
    else
    {
        _1010 = _1002;
    }
    if (_1010)
    {
        kSum += kN;
        kWgt += 1.0f;
    }
    float k0 = kSum / kWgt;
    float invScale = 1.0f / scale;
    float2 scene0 = (pixel - ambient_view.xy) * invScale;
    float2 param_24 = scene0;
    float param_25 = k0;
    bool param_26 = false;
    float2 param_27 = ambient_frame.xy;
    float3 lot0 = lotPoint(param_24, param_25, param_26, param_27);
    float hSpanPx = max(3.2000000476837158203125f * scale, 2.5f);
    float hSpanScene = hSpanPx * invScale;
    float2 param_28 = pixel + float2(hSpanPx, 0.0f);
    float param_29 = scale;
    int2 param_30 = limitPx;
    float param_31;
    float _1069 = sampleSmoothSpriteKey(param_28, param_29, param_30, param_31);
    float vhE = param_31;
    float khE = _1069;
    float2 param_32 = pixel - float2(hSpanPx, 0.0f);
    float param_33 = scale;
    int2 param_34 = limitPx;
    float param_35;
    float _1083 = sampleSmoothSpriteKey(param_32, param_33, param_34, param_35);
    float vhW = param_35;
    float khW = _1083;
    float2 param_36 = pixel + float2(0.0f, hSpanPx);
    float param_37 = scale;
    int2 param_38 = limitPx;
    float param_39;
    float _1097 = sampleSmoothSpriteKey(param_36, param_37, param_38, param_39);
    float vhS = param_39;
    float khS = _1097;
    float2 param_40 = pixel - float2(0.0f, hSpanPx);
    float param_41 = scale;
    int2 param_42 = limitPx;
    float param_43;
    float _1111 = sampleSmoothSpriteKey(param_40, param_41, param_42, param_43);
    float vhN = param_43;
    float khN = _1111;
    float2 param_44 = scene0 + float2(hSpanScene, 0.0f);
    float param_45 = khE;
    bool param_46 = false;
    float2 param_47 = ambient_frame.xy;
    float zmE = lotPoint(param_44, param_45, param_46, param_47).z;
    float2 param_48 = scene0 + float2(-hSpanScene, 0.0f);
    float param_49 = khW;
    bool param_50 = false;
    float2 param_51 = ambient_frame.xy;
    float zmW = lotPoint(param_48, param_49, param_50, param_51).z;
    float2 param_52 = scene0 + float2(0.0f, hSpanScene);
    float param_53 = khS;
    bool param_54 = false;
    float2 param_55 = ambient_frame.xy;
    float zmS = lotPoint(param_52, param_53, param_54, param_55).z;
    float2 param_56 = scene0 + float2(0.0f, -hSpanScene);
    float param_57 = khN;
    bool param_58 = false;
    float2 param_59 = ambient_frame.xy;
    float zmN = lotPoint(param_56, param_57, param_58, param_59).z;
    float flatX = max(vhE * (1.0f - smoothstep(0.01600000075995922088623046875f, 0.02999999932944774627685546875f, abs(zmE - lot0.z))), vhW * (1.0f - smoothstep(0.01600000075995922088623046875f, 0.02999999932944774627685546875f, abs(zmW - lot0.z))));
    float flatY = max(vhS * (1.0f - smoothstep(0.01600000075995922088623046875f, 0.02999999932944774627685546875f, abs(zmS - lot0.z))), vhN * (1.0f - smoothstep(0.01600000075995922088623046875f, 0.02999999932944774627685546875f, abs(zmN - lot0.z))));
    float isHorizShelf = flatX * flatY;
    float contE = vhE * (1.0f - smoothstep(0.180000007152557373046875f, 0.36000001430511474609375f, abs(khE - k0)));
    float contW = vhW * (1.0f - smoothstep(0.180000007152557373046875f, 0.36000001430511474609375f, abs(khW - k0)));
    float contS = vhS * (1.0f - smoothstep(0.23999999463558197021484375f, 0.439999997615814208984375f, abs(khS - k0)));
    float contN = vhN * (1.0f - smoothstep(0.23999999463558197021484375f, 0.439999997615814208984375f, abs(khN - k0)));
    float patchSupport = max(isHorizShelf, max(contE, contW) * max(contS, contN));
    float pairBias = lerp(3.150000095367431640625f, 2.349999904632568359375f, patchSupport);
    float dirAccum = 0.0f;
    float param_63;
    float param_67;
    for (int d = 0; d < 8; d++)
    {
        float2 dir = _1303[d];
        float radAccum = 0.0f;
        for (int s = 0; s < 4; s++)
        {
            float stepPx = max(_1326[s] * scale, float(s + 1) * 1.25f);
            float2 offPx = dir * stepPx;
            float rScene = stepPx * invScale;
            float2 param_60 = pixel + offPx;
            float param_61 = scale;
            int2 param_62 = limitPx;
            float _1358 = sampleSmoothSpriteKey(param_60, param_61, param_62, param_63);
            float vp = param_63;
            float kp = _1358;
            float2 param_64 = pixel - offPx;
            float param_65 = scale;
            int2 param_66 = limitPx;
            float _1371 = sampleSmoothSpriteKey(param_64, param_65, param_66, param_67);
            float vn = param_67;
            float kn = _1371;
            float3 lotP = lot0;
            float3 lotN = lot0;
            float wp = 0.0f;
            float wn = 0.0f;
            if (vp > 0.00999999977648258209228515625f)
            {
                float2 param_68 = scene0 + (dir * rScene);
                float param_69 = kp;
                bool param_70 = false;
                float2 param_71 = ambient_frame.xy;
                lotP = lotPoint(param_68, param_69, param_70, param_71);
                wp = vp * (1.0f - smoothstep(0.1500000059604644775390625f, 0.3499999940395355224609375f, length(lotP - lot0) - (0.0460000000894069671630859375f * rScene)));
            }
            if (vn > 0.00999999977648258209228515625f)
            {
                float2 param_72 = scene0 - (dir * rScene);
                float param_73 = kn;
                bool param_74 = false;
                float2 param_75 = ambient_frame.xy;
                lotN = lotPoint(param_72, param_73, param_74, param_75);
                wn = vn * (1.0f - smoothstep(0.1500000059604644775390625f, 0.3499999940395355224609375f, length(lotN - lot0) - (0.0460000000894069671630859375f * rScene)));
            }
            float wPair = wp * wn;
            float chord = sqrt(max(256.0f - (rScene * rScene), 12.0f));
            float pairObs = 0.0f;
            if (wPair > 0.00999999977648258209228515625f)
            {
                float pairDz = ((kp - k0) + (kn - k0)) * 27.7128124237060546875f;
                pairObs = clamp((pairDz - pairBias) / (0.7400000095367431640625f * chord), 0.0f, 1.0f) * wPair;
            }
            float shelfObs = 0.0f;
            if (isHorizShelf > 0.0199999995529651641845703125f)
            {
                float pBest = 0.0f;
                if (vp > 0.0500000007450580596923828125f)
                {
                    float dzP = lotP.z - lot0.z;
                    float dxyP = length(lotP.xy - lot0.xy);
                    float wSp = (vp * (1.0f - smoothstep(0.180000007152557373046875f, 0.36000001430511474609375f, dxyP))) * smoothstep(0.0350000001490116119384765625f, 0.07999999821186065673828125f, dzP);
                    pBest = max(pBest, clamp(((dzP * 40.0f) - 1.35000002384185791015625f) / (0.579999983310699462890625f * chord), 0.0f, 1.0f) * wSp);
                }
                if (vn > 0.0500000007450580596923828125f)
                {
                    float dzN = lotN.z - lot0.z;
                    float dxyN = length(lotN.xy - lot0.xy);
                    float wSn = (vn * (1.0f - smoothstep(0.180000007152557373046875f, 0.36000001430511474609375f, dxyN))) * smoothstep(0.0350000001490116119384765625f, 0.07999999821186065673828125f, dzN);
                    pBest = max(pBest, clamp(((dzN * 40.0f) - 1.35000002384185791015625f) / (0.579999983310699462890625f * chord), 0.0f, 1.0f) * wSn);
                }
                shelfObs = pBest * isHorizShelf;
            }
            radAccum += (max(pairObs, shelfObs) * _1574[s]);
        }
        float sliceNorm = radAccum / 1.480000019073486328125f;
        dirAccum += clamp(sliceNorm / (1.0f + (0.300000011920928955078125f * sliceNorm)), 0.0f, 1.0f);
    }
    float supportGain = lerp(0.180000007152557373046875f, 1.0f, patchSupport);
    float occ = clamp(((dirAccum * 0.125f) * 1.34000003337860107421875f) * supportGain, 0.0f, 0.680000007152557373046875f) * (1.0f - (0.300000011920928955078125f * snowCap));
    color = float4(1.0f - occ, 0.0f, 0.0f, 1.0f);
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
