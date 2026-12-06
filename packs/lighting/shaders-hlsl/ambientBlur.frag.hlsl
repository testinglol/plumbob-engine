struct SurfaceSample
{
    float3 lot;
    float z;
    float soft;
    int cls;
};

static const int2 _1694[8] = { int2(-1, 1), int2(4, 1), int2(1, -1), int2(1, 4), int2(-1, 2), int2(4, 2), int2(2, -1), int2(2, 4) };
static const int2 _2169[8] = { int2(2, 0), int2(-2, 0), int2(0, 2), int2(0, -2), int2(2, 2), int2(-2, 2), int2(2, -2), int2(-2, -2) };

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
Texture2D<float4> ambientMap : register(t0, space2);
SamplerState _ambientMap_sampler : register(s0, space2);
Texture2D<float4> sceneColorMap : register(t5, space2);
SamplerState _sceneColorMap_sampler : register(s5, space2);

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

float3 lotPoint(float2 scene, float key, bool terrain, float2 frame)
{
    float2 local = scene - frame;
    float _80;
    if (terrain)
    {
        _80 = ((16.0f * key) - local.y) / 40.0f;
    }
    else
    {
        _80 = ((16.0f * key) - local.y) / 52.799999237060546875f;
    }
    float h = _80;
    float _104;
    if (terrain)
    {
        _104 = key;
    }
    else
    {
        _104 = key - (0.800000011920928955078125f * h);
    }
    float s = _104;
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
    float scale = max(ambient_view.z, 0.25f);
    if (terrain)
    {
        int2 lim = max((int2(ambient_extent.xy) - int2(1, 1)), int2(0, 0));
        int s1 = max(1, int(round(scale * 0.550000011920928955078125f)));
        int s2 = max(2, int(round(scale * 1.14999997615814208984375f)));
        float dL = min(depthMap.Load(int3(clamp(pixel - int2(s1, 0), int2(0, 0), lim), 0)).x, depthMap.Load(int3(clamp(pixel - int2(s2, 0), int2(0, 0), lim), 0)).x);
        if (dL < 1.0f)
        {
            float dR = min(depthMap.Load(int3(clamp(pixel + int2(s1, 0), int2(0, 0), lim), 0)).x, depthMap.Load(int3(clamp(pixel + int2(s2, 0), int2(0, 0), lim), 0)).x);
            float dU = min(depthMap.Load(int3(clamp(pixel - int2(0, s1), int2(0, 0), lim), 0)).x, depthMap.Load(int3(clamp(pixel - int2(0, s2), int2(0, 0), lim), 0)).x);
            float dD = min(depthMap.Load(int3(clamp(pixel + int2(0, s1), int2(0, 0), lim), 0)).x, depthMap.Load(int3(clamp(pixel + int2(0, s2), int2(0, 0), lim), 0)).x);
            bool _308 = max(dR, max(dU, dD)) < 1.0f;
            bool _317;
            if (_308)
            {
                _317 = abs(dL - dR) < 0.00179999996908009052276611328125f;
            }
            else
            {
                _317 = _308;
            }
            bool _325;
            if (_317)
            {
                _325 = abs(dU - dD) < 0.00179999996908009052276611328125f;
            }
            else
            {
                _325 = _317;
            }
            if (_325)
            {
                depth = 0.25f * (((dL + dR) + dU) + dD);
                terrain = false;
            }
        }
    }
    if (terrain)
    {
        depth = groundMap.Load(int3(pixel, 0)).x;
    }
    if (depth >= 1.0f)
    {
        return s;
    }
    float2 scene = ((float2(pixel) + 0.5f.xx) - ambient_view.xy) / scale.xx;
    float _371;
    if (terrain)
    {
        _371 = ambient_view.w;
    }
    else
    {
        _371 = 0.0f;
    }
    float key = ((0.62000000476837158203125f - depth) / 0.0030000000260770320892333984375f) + _371;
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
            bool _433 = !terrain;
            bool _440;
            if (_433)
            {
                _440 = lift.z < (-0.00200000009499490261077880859375f);
            }
            else
            {
                _440 = _433;
            }
            if (_440)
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

bool reconstructPlane(SurfaceSample c, SurfaceSample l, SurfaceSample r, SurfaceSample u, SurfaceSample d, float scale, float pStep, out float3 outN)
{
    outN = float3(0.0f, 0.0f, 1.0f);
    float maxStep = ((0.300000011920928955078125f * pStep) / max(scale, 0.3499999940395355224609375f)) + 0.119999997317790985107421875f;
    bool _506 = l.cls == c.cls;
    bool _517;
    if (_506)
    {
        _517 = length(c.lot - l.lot) < maxStep;
    }
    else
    {
        _517 = _506;
    }
    bool lOk = _517;
    bool _523 = r.cls == c.cls;
    bool _534;
    if (_523)
    {
        _534 = length(r.lot - c.lot) < maxStep;
    }
    else
    {
        _534 = _523;
    }
    bool rOk = _534;
    bool _540 = u.cls == c.cls;
    bool _551;
    if (_540)
    {
        _551 = length(c.lot - u.lot) < maxStep;
    }
    else
    {
        _551 = _540;
    }
    bool uOk = _551;
    bool _557 = d.cls == c.cls;
    bool _568;
    if (_557)
    {
        _568 = length(d.lot - c.lot) < maxStep;
    }
    else
    {
        _568 = _557;
    }
    bool dOk = _568;
    if (!(((lOk && rOk) && uOk) && dOk))
    {
        return false;
    }
    float curvX = length((r.lot - c.lot) - (c.lot - l.lot));
    float curvY = length((d.lot - c.lot) - (c.lot - u.lot));
    if (max(curvX, curvY) > (0.07500000298023223876953125f * max(1.0f, pStep / max(scale, 1.0f))))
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
    bool _669;
    if (isPlanar)
    {
        _669 = tap.cls == here.cls;
    }
    else
    {
        _669 = isPlanar;
    }
    if (_669)
    {
        float planeDist = abs(dot(nLot, tap.lot - here.lot));
        float maxInPlane = (length(deltaPx) / (13.5f * max(scale, 0.25f))) + 0.119999997317790985107421875f;
        float excess3D = max(0.0f, length(tap.lot - here.lot) - maxInPlane);
        return ((planeDist * 2.150000095367431640625f) + (excess3D * 1.85000002384185791015625f)) * 27.7128124237060546875f;
    }
    bool _712 = here.cls >= 1;
    bool _718;
    if (_712)
    {
        _718 = tap.cls >= 1;
    }
    else
    {
        _718 = _712;
    }
    bool snowVsTerrain = _718;
    float _728;
    if ((tap.cls != here.cls) && (!snowVsTerrain))
    {
        _728 = (1.5499999523162841796875f * localTol) * (1.0f - smoothstep(0.100000001490116119384765625f, 0.550000011920928955078125f, minSoft));
    }
    else
    {
        _728 = 0.0f;
    }
    float clsPenalty = _728;
    return rawDz + clsPenalty;
}

float4 resolveLight(int2 pixel)
{
    int2 limit = int2(ambient_extent.xy) - int2(1, 1);
    if (any(bool2(pixel.x > limit.x, pixel.y > limit.y)))
    {
        return float4(0.5f, 0.5f, 0.5f, -1.0f);
    }
    uint _826_dummy_parameter;
    bool hasLift = int2(spvTextureSize(liftMap, uint(0), _826_dummy_parameter)).x > 1;
    uint _832_dummy_parameter;
    bool hasSimMask = int2(spvTextureSize(simMaskMap, uint(0), _832_dummy_parameter)).x > 1;
    float scale = max(ambient_view.z, 0.25f);
    float tolerance = lerp(3.2000000476837158203125f, 8.5f, clamp((1.5f - ambient_view.z) / 1.0f, 0.0f, 1.0f));
    float _853;
    if (ambient_extent.w > 0.5f)
    {
        _853 = ambient_extent.w;
    }
    else
    {
        _853 = 1.0f;
    }
    float ambScale = _853;
    float3 total = 0.0f.xxx;
    float weight = 0.0f;
    if (ambScale > 1.5f)
    {
        uint _870_dummy_parameter;
        int2 ambLimit = int2(spvTextureSize(ambientMap, uint(0), _870_dummy_parameter)) - int2(1, 1);
        float2 pCenter = float2(pixel) + 0.5f.xx;
        float2 ambCoord = (pCenter - (floor(0.5f * ambScale) + 0.5f).xx) / ambScale.xx;
        int2 baseAmb = int2(floor(ambCoord)) - int2(1, 1);
        float rMax = 1.96000003814697265625f * ambScale;
        float3 minC = 2.0f.xxx;
        float3 maxC = (-1.0f).xxx;
        float3 c00 = 0.5f.xxx;
        float3 c10 = 0.5f.xxx;
        float3 c01 = 0.5f.xxx;
        float3 c11 = 0.5f.xxx;
        float3 radTotal = 0.0f.xxx;
        float radWeight = 0.0f;
        for (int y = 0; y < 4; y++)
        {
            for (int x = 0; x < 4; x++)
            {
                int2 ambTap = clamp(baseAmb + int2(x, y), int2(0, 0), ambLimit);
                float3 v = ambientMap.Load(int3(ambTap, 0)).xyz;
                minC = min(minC, v);
                maxC = max(maxC, v);
                if ((y == 1) && (x == 1))
                {
                    c00 = v;
                }
                else
                {
                    if ((y == 1) && (x == 2))
                    {
                        c10 = v;
                    }
                    else
                    {
                        if ((y == 2) && (x == 1))
                        {
                            c01 = v;
                        }
                        else
                        {
                            if ((y == 2) && (x == 2))
                            {
                                c11 = v;
                            }
                        }
                    }
                }
                int2 fullTap = clamp(int2(floor((float2(ambTap) + 0.5f.xx) * ambScale)), int2(0, 0), limit);
                float uDist = clamp(1.0f - (length((float2(fullTap) + 0.5f.xx) - pCenter) / rMax), 0.0f, 1.0f);
                float sw = (uDist * uDist) * (3.0f - (2.0f * uDist));
                radTotal += (v * sw);
                radWeight += sw;
            }
        }
        float2 biFrac = clamp(ambCoord - float2(baseAmb + int2(1, 1)), 0.0f.xx, 1.0f.xx);
        float3 biCol = lerp(lerp(c00, c10, biFrac.x.xxx), lerp(c01, c11, biFrac.x.xxx), biFrac.y.xxx);
        float3 span = maxC - minC;
        float maxSpan = max(span.x, max(span.y, span.z));
        if (maxSpan <= 0.0024999999441206455230712890625f)
        {
            return float4(biCol, 0.0f);
        }
        float dC = depthMap.Load(int3(pixel, 0)).x;
        int2 pTL = clamp(pixel + int2(-3, -3), int2(0, 0), limit);
        int2 pTR = clamp(pixel + int2(3, -3), int2(0, 0), limit);
        int2 pBL = clamp(pixel + int2(-3, 3), int2(0, 0), limit);
        int2 pBR = clamp(pixel + int2(3, 3), int2(0, 0), limit);
        float dTL = depthMap.Load(int3(pTL, 0)).x;
        float dTR = depthMap.Load(int3(pTR, 0)).x;
        float dBL = depthMap.Load(int3(pBL, 0)).x;
        float dBR = depthMap.Load(int3(pBR, 0)).x;
        if (min(dC, min(min(dTL, dTR), min(dBL, dBR))) >= 1.0f)
        {
            float gC = groundMap.Load(int3(pixel, 0)).x;
            if (gC >= 1.0f)
            {
                return float4(0.5f, 0.5f, 0.5f, -1.0f);
            }
            float gTL = groundMap.Load(int3(pTL, 0)).x;
            float gBR = groundMap.Load(int3(pBR, 0)).x;
            if ((max(abs(gTL - gC), abs(gBR - gC)) < 0.00120000005699694156646728515625f) && (radWeight > 9.9999997473787516355514526367188e-05f))
            {
                return float4(radTotal / radWeight.xxx, float(hasLift ? 2 : 1));
            }
        }
        else
        {
            bool _1200 = maxSpan <= 0.008000000379979610443115234375f;
            bool _1213;
            if (_1200)
            {
                _1213 = max(dC, max(max(dTL, dTR), max(dBL, dBR))) < 1.0f;
            }
            else
            {
                _1213 = _1200;
            }
            bool _1225;
            if (_1213)
            {
                _1225 = abs((0.5f * (dTL + dBR)) - dC) < 0.00011999999696854501962661743164062f;
            }
            else
            {
                _1225 = _1213;
            }
            bool _1236;
            if (_1225)
            {
                _1236 = abs((0.5f * (dTR + dBL)) - dC) < 0.00011999999696854501962661743164062f;
            }
            else
            {
                _1236 = _1225;
            }
            bool _1250;
            if (_1236)
            {
                _1250 = max(abs(dBR - dTL), abs(dBL - dTR)) < 0.00200000009499490261077880859375f;
            }
            else
            {
                _1250 = _1236;
            }
            bool _1266;
            if (_1250)
            {
                bool _1254 = !hasSimMask;
                bool _1265;
                if (!_1254)
                {
                    _1265 = simMaskMap.Load(int3(pixel, 0)).x <= 0.001000000047497451305389404296875f;
                }
                else
                {
                    _1265 = _1254;
                }
                _1266 = _1265;
            }
            else
            {
                _1266 = _1250;
            }
            if (_1266 && (radWeight > 9.9999997473787516355514526367188e-05f))
            {
                if (!hasLift)
                {
                    return float4(radTotal / radWeight.xxx, 0.0f);
                }
                float4 lC = liftMap.Load(int3(pixel, 0));
                float4 lTL = liftMap.Load(int3(pTL, 0));
                float4 lBR = liftMap.Load(int3(pBR, 0));
                bool _1302 = lC.z <= 0.5f;
                bool _1308;
                if (_1302)
                {
                    _1308 = lTL.z <= 0.5f;
                }
                else
                {
                    _1308 = _1302;
                }
                bool _1314;
                if (_1308)
                {
                    _1314 = lBR.z <= 0.5f;
                }
                else
                {
                    _1314 = _1308;
                }
                if (_1314)
                {
                    return float4(radTotal / radWeight.xxx, 0.0f);
                }
                bool _1328 = lC.z > 0.5f;
                bool _1334;
                if (_1328)
                {
                    _1334 = lTL.z > 0.5f;
                }
                else
                {
                    _1334 = _1328;
                }
                bool _1340;
                if (_1334)
                {
                    _1340 = lBR.z > 0.5f;
                }
                else
                {
                    _1340 = _1334;
                }
                bool _1358;
                if (_1340)
                {
                    _1358 = max(abs(lTL.y - lC.y), abs(lBR.y - lC.y)) < 0.0599999986588954925537109375f;
                }
                else
                {
                    _1358 = _1340;
                }
                if (_1358)
                {
                    return float4(radTotal / radWeight.xxx, 2.0f);
                }
            }
        }
        int2 param = pixel;
        bool param_1 = hasLift;
        bool param_2 = hasSimMask;
        SurfaceSample here = surfaceSampleAt(param, param_1, param_2);
        if (here.cls < 0)
        {
            return float4(0.5f, 0.5f, 0.5f, -1.0f);
        }
        int _1388;
        if (here.cls == 0)
        {
            _1388 = max(1, int(ceil(scale * 1.14999997615814208984375f)));
        }
        else
        {
            _1388 = 1;
        }
        int pStep = _1388;
        int2 param_3 = clamp(pixel + int2(-pStep, 0), int2(0, 0), limit);
        bool param_4 = hasLift;
        bool param_5 = hasSimMask;
        SurfaceSample sL = surfaceSampleAt(param_3, param_4, param_5);
        int2 param_6 = clamp(pixel + int2(pStep, 0), int2(0, 0), limit);
        bool param_7 = hasLift;
        bool param_8 = hasSimMask;
        SurfaceSample sR = surfaceSampleAt(param_6, param_7, param_8);
        int2 param_9 = clamp(pixel + int2(0, -pStep), int2(0, 0), limit);
        bool param_10 = hasLift;
        bool param_11 = hasSimMask;
        SurfaceSample sU = surfaceSampleAt(param_9, param_10, param_11);
        int2 param_12 = clamp(pixel + int2(0, pStep), int2(0, 0), limit);
        bool param_13 = hasLift;
        bool param_14 = hasSimMask;
        SurfaceSample sD = surfaceSampleAt(param_12, param_13, param_14);
        SurfaceSample param_15 = here;
        SurfaceSample param_16 = sL;
        SurfaceSample param_17 = sR;
        SurfaceSample param_18 = sU;
        SurfaceSample param_19 = sD;
        float param_20 = scale;
        float param_21 = float(pStep);
        float3 param_22;
        bool _1470 = reconstructPlane(param_15, param_16, param_17, param_18, param_19, param_20, param_21, param_22);
        float3 nLot = param_22;
        bool isPlanar = _1470;
        float bestDz = 1000000000.0f;
        float maxTapZ = -1000000000.0f;
        float bestLuma = -1.0f;
        float3 bestColor = 0.5f.xxx;
        float3 brightColor = c00;
        float _1626;
        for (int y_1 = 0; y_1 < 4; y_1++)
        {
            for (int x_1 = 0; x_1 < 4; x_1++)
            {
                int2 ambTap_1 = clamp(baseAmb + int2(x_1, y_1), int2(0, 0), ambLimit);
                int2 fullTap_1 = clamp(int2(floor((float2(ambTap_1) + 0.5f.xx) * ambScale)), int2(0, 0), limit);
                float2 fullCenter = float2(fullTap_1) + 0.5f.xx;
                float2 delta = fullCenter - pCenter;
                float uDist_1 = clamp(1.0f - (length(delta) / rMax), 0.0f, 1.0f);
                if (uDist_1 <= 0.0f)
                {
                    continue;
                }
                int2 param_23 = fullTap_1;
                bool param_24 = hasLift;
                bool param_25 = hasSimMask;
                SurfaceSample tap = surfaceSampleAt(param_23, param_24, param_25);
                if (tap.cls < 0)
                {
                    continue;
                }
                float3 tapCol = ambientMap.Load(int3(ambTap_1, 0)).xyz;
                float localTol = tolerance + (22.0f * smoothstep(0.100000001490116119384765625f, 0.64999997615814208984375f, min(here.soft, tap.soft)));
                SurfaceSample param_26 = here;
                SurfaceSample param_27 = tap;
                bool param_28 = isPlanar;
                float3 param_29 = nLot;
                float2 param_30 = delta;
                float param_31 = scale;
                float param_32 = localTol;
                float dz = effectiveDepthDelta(param_26, param_27, param_28, param_29, param_30, param_31, param_32);
                maxTapZ = max(maxTapZ, tap.z);
                float lum = dot(tapCol, float3(0.2125999927520751953125f, 0.715200006961822509765625f, 0.072200000286102294921875f));
                if (lum > bestLuma)
                {
                    bestLuma = lum;
                    brightColor = tapCol;
                }
                if (dz < bestDz)
                {
                    bestDz = dz;
                    bestColor = tapCol;
                }
                float spatialW = (uDist_1 * uDist_1) * (3.0f - (2.0f * uDist_1));
                bool _1619 = here.cls == 0;
                bool _1625;
                if (_1619)
                {
                    _1625 = tap.cls == 0;
                }
                else
                {
                    _1625 = _1619;
                }
                if (_1625)
                {
                    _1626 = (0.2800000011920928955078125f * smoothstep(0.60000002384185791015625f, 0.89999997615814208984375f, uDist_1)) * (1.0f - smoothstep(5.0f, 18.0f, dz));
                }
                else
                {
                    _1626 = 0.0f;
                }
                float creaseAA = _1626;
                float w = max(exp((-dz) / localTol), creaseAA) * spatialW;
                total += (tapCol * w);
                weight += w;
            }
        }
        if (weight < 0.0500000007450580596923828125f)
        {
            float rOuter = 2.849999904632568359375f * ambScale;
            for (int i = 0; i < 8; i++)
            {
                int2 ambTap_2 = clamp(baseAmb + _1694[i], int2(0, 0), ambLimit);
                int2 fullTap_2 = clamp(int2(floor((float2(ambTap_2) + 0.5f.xx) * ambScale)), int2(0, 0), limit);
                float2 fullCenter_1 = float2(fullTap_2) + 0.5f.xx;
                float2 delta_1 = fullCenter_1 - pCenter;
                float uDist_2 = clamp(1.0f - (length(delta_1) / rOuter), 0.0f, 1.0f);
                if (uDist_2 <= 0.0f)
                {
                    continue;
                }
                int2 param_33 = fullTap_2;
                bool param_34 = hasLift;
                bool param_35 = hasSimMask;
                SurfaceSample tap_1 = surfaceSampleAt(param_33, param_34, param_35);
                if (tap_1.cls < 0)
                {
                    continue;
                }
                float localTol_1 = tolerance + (22.0f * smoothstep(0.100000001490116119384765625f, 0.64999997615814208984375f, min(here.soft, tap_1.soft)));
                SurfaceSample param_36 = here;
                SurfaceSample param_37 = tap_1;
                bool param_38 = isPlanar;
                float3 param_39 = nLot;
                float2 param_40 = delta_1;
                float param_41 = scale;
                float param_42 = localTol_1;
                float dz_1 = effectiveDepthDelta(param_36, param_37, param_38, param_39, param_40, param_41, param_42);
                float3 tapCol_1 = ambientMap.Load(int3(ambTap_2, 0)).xyz;
                maxTapZ = max(maxTapZ, tap_1.z);
                if (dz_1 < bestDz)
                {
                    bestDz = dz_1;
                    bestColor = tapCol_1;
                }
                float w_1 = exp((-dz_1) / localTol_1) * ((uDist_2 * uDist_2) * (3.0f - (2.0f * uDist_2)));
                total += (tapCol_1 * w_1);
                weight += w_1;
            }
        }
        bool3 _1828 = ((here.z - maxTapZ) > (2.5f * tolerance)).xxx;
        float3 fallbackCol = float3(_1828.x ? brightColor.x : bestColor.x, _1828.y ? brightColor.y : bestColor.y, _1828.z ? brightColor.z : bestColor.z);
        float3 _1833;
        if (weight > 9.9999997473787516355514526367188e-05f)
        {
            _1833 = total / weight.xxx;
        }
        else
        {
            _1833 = fallbackCol;
        }
        float3 resolved = _1833;
        return float4(resolved, float(here.cls));
    }
    int2 param_43 = pixel;
    bool param_44 = hasLift;
    bool param_45 = hasSimMask;
    SurfaceSample here_1 = surfaceSampleAt(param_43, param_44, param_45);
    if (here_1.cls < 0)
    {
        return float4(0.5f, 0.5f, 0.5f, -1.0f);
    }
    int gIdx = 0;
    SurfaceSample grid[9];
    SurfaceSample _1894;
    for (int y_2 = -1; y_2 <= 1; y_2++)
    {
        for (int x_2 = -1; x_2 <= 1; x_2++)
        {
            int _1887 = gIdx;
            gIdx = _1887 + 1;
            if ((x_2 == 0) && (y_2 == 0))
            {
                _1894 = here_1;
            }
            else
            {
                int2 param_46 = clamp(pixel + int2(x_2, y_2), int2(0, 0), limit);
                bool param_47 = hasLift;
                bool param_48 = hasSimMask;
                _1894 = surfaceSampleAt(param_46, param_47, param_48);
            }
            grid[_1887] = _1894;
        }
    }
    int _1922;
    if (here_1.cls == 0)
    {
        _1922 = max(1, int(ceil(scale * 1.14999997615814208984375f)));
    }
    else
    {
        _1922 = 1;
    }
    int pStep1 = _1922;
    bool _1935;
    float3 nLot_1;
    if (pStep1 == 1)
    {
        SurfaceSample param_49 = here_1;
        SurfaceSample param_50 = grid[3];
        SurfaceSample param_51 = grid[5];
        SurfaceSample param_52 = grid[1];
        SurfaceSample param_53 = grid[7];
        float param_54 = scale;
        float param_55 = 1.0f;
        float3 param_56;
        bool _1959 = reconstructPlane(param_49, param_50, param_51, param_52, param_53, param_54, param_55, param_56);
        nLot_1 = param_56;
        _1935 = _1959;
    }
    else
    {
        int2 param_57 = clamp(pixel + int2(-pStep1, 0), int2(0, 0), limit);
        bool param_58 = hasLift;
        bool param_59 = hasSimMask;
        int2 param_60 = clamp(pixel + int2(pStep1, 0), int2(0, 0), limit);
        bool param_61 = hasLift;
        bool param_62 = hasSimMask;
        int2 param_63 = clamp(pixel + int2(0, -pStep1), int2(0, 0), limit);
        bool param_64 = hasLift;
        bool param_65 = hasSimMask;
        int2 param_66 = clamp(pixel + int2(0, pStep1), int2(0, 0), limit);
        bool param_67 = hasLift;
        bool param_68 = hasSimMask;
        SurfaceSample param_69 = here_1;
        SurfaceSample param_70 = surfaceSampleAt(param_57, param_58, param_59);
        SurfaceSample param_71 = surfaceSampleAt(param_60, param_61, param_62);
        SurfaceSample param_72 = surfaceSampleAt(param_63, param_64, param_65);
        SurfaceSample param_73 = surfaceSampleAt(param_66, param_67, param_68);
        float param_74 = scale;
        float param_75 = float(pStep1);
        float3 param_76;
        bool _2024 = reconstructPlane(param_69, param_70, param_71, param_72, param_73, param_74, param_75, param_76);
        nLot_1 = param_76;
        _1935 = _2024;
    }
    bool isPlanar_1 = _1935;
    float _2031;
    if (here_1.cls == 0)
    {
        _2031 = max(tolerance * 2.099999904632568359375f, 9.5f);
    }
    else
    {
        _2031 = tolerance;
    }
    float baseTol1 = _2031;
    gIdx = 0;
    for (int y_3 = -1; y_3 <= 1; y_3++)
    {
        for (int x_3 = -1; x_3 <= 1; x_3++)
        {
            int2 tapPx = clamp(pixel + int2(x_3, y_3), int2(0, 0), limit);
            int _2067 = gIdx;
            gIdx = _2067 + 1;
            SurfaceSample tap_2 = grid[_2067];
            if (tap_2.cls < 0)
            {
                continue;
            }
            float localTol_2 = baseTol1 + (22.0f * smoothstep(0.100000001490116119384765625f, 0.64999997615814208984375f, min(here_1.soft, tap_2.soft)));
            SurfaceSample param_77 = here_1;
            SurfaceSample param_78 = tap_2;
            bool param_79 = isPlanar_1;
            float3 param_80 = nLot_1;
            float2 param_81 = float2(float(x_3), float(y_3));
            float param_82 = scale;
            float param_83 = localTol_2;
            float dz_2 = effectiveDepthDelta(param_77, param_78, param_79, param_80, param_81, param_82, param_83);
            float w_2 = exp((-dz_2) / localTol_2) * exp((-float((x_3 * x_3) + (y_3 * y_3))) / 2.599999904632568359375f);
            total += (ambientMap.Load(int3(tapPx, 0)).xyz * w_2);
            weight += w_2;
        }
    }
    float outerFade = smoothstep(1.14999997615814208984375f, 1.64999997615814208984375f, ambient_view.z);
    if (outerFade > 0.001000000047497451305389404296875f)
    {
        for (int i_1 = 0; i_1 < 8; i_1++)
        {
            float d2 = float((_2169[i_1].x * _2169[i_1].x) + (_2169[i_1].y * _2169[i_1].y));
            float outerSpatial = outerFade * exp((-d2) / 3.400000095367431640625f);
            int2 tapPx_1 = clamp(pixel + _2169[i_1], int2(0, 0), limit);
            int2 param_84 = tapPx_1;
            bool param_85 = hasLift;
            bool param_86 = hasSimMask;
            SurfaceSample tap_3 = surfaceSampleAt(param_84, param_85, param_86);
            if (tap_3.cls < 0)
            {
                continue;
            }
            float localTol_3 = baseTol1 + (22.0f * smoothstep(0.100000001490116119384765625f, 0.64999997615814208984375f, min(here_1.soft, tap_3.soft)));
            SurfaceSample param_87 = here_1;
            SurfaceSample param_88 = tap_3;
            bool param_89 = isPlanar_1;
            float3 param_90 = nLot_1;
            float2 param_91 = float2(_2169[i_1]);
            float param_92 = scale;
            float param_93 = localTol_3;
            float dz_3 = effectiveDepthDelta(param_87, param_88, param_89, param_90, param_91, param_92, param_93);
            float w_3 = exp((-dz_3) / localTol_3) * outerSpatial;
            total += (ambientMap.Load(int3(tapPx_1, 0)).xyz * w_3);
            weight += w_3;
        }
    }
    float3 _2276;
    if (weight > 9.9999997473787516355514526367188e-05f)
    {
        _2276 = total / weight.xxx;
    }
    else
    {
        _2276 = ambientMap.Load(int3(pixel, 0)).xyz;
    }
    float3 outCol = _2276;
    return float4(outCol, float(here_1.cls));
}

float3 edgeBlendedLight(int2 pixel, float3 light)
{
    int2 limit = int2(ambient_extent.xy) - int2(1, 1);
    float frontD = 2.0f;
    float backD = -1.0f;
    float depths[25];
    for (int i = 0; i < 25; i++)
    {
        int2 tap = clamp(pixel + int2((i % 5) - 2, (i / 5) - 2), int2(0, 0), limit);
        depths[i] = depthMap.Load(int3(tap, 0)).x;
        frontD = min(frontD, depths[i]);
        backD = max(backD, depths[i]);
    }
    if ((backD - frontD) < 0.000600000028498470783233642578125f)
    {
        return light;
    }
    float mid = 0.5f * (frontD + backD);
    float3 front = 0.0f.xxx;
    float3 back = 0.0f.xxx;
    float frontCount = 0.0f;
    float backCount = 0.0f;
    float3 colors[25];
    for (int i_1 = 0; i_1 < 25; i_1++)
    {
        colors[i_1] = sceneColorMap.Load(int3(clamp(pixel + int2((i_1 % 5) - 2, (i_1 / 5) - 2), int2(0, 0), limit), 0)).xyz;
        if (i_1 == 12)
        {
            continue;
        }
        if (depths[i_1] < mid)
        {
            front += colors[i_1];
            frontCount += 1.0f;
        }
        else
        {
            back += colors[i_1];
            backCount += 1.0f;
        }
    }
    if ((frontCount < 1.0f) || (backCount < 1.0f))
    {
        return light;
    }
    front /= frontCount.xxx;
    back /= backCount.xxx;
    float3 across = front - back;
    float acrossLength = dot(across, across);
    if (acrossLength < 9.9999997473787516355514526367188e-05f)
    {
        return light;
    }
    float minT = 1000000000.0f;
    float maxT = -1000000000.0f;
    int frontTap = -1;
    int backTap = -1;
    for (int i_2 = 0; i_2 < 25; i_2++)
    {
        if (i_2 == 12)
        {
            continue;
        }
        float t = dot(colors[i_2] - back, across) / acrossLength;
        if (depths[i_2] < mid)
        {
            if (t > maxT)
            {
                maxT = t;
                frontTap = i_2;
            }
        }
        else
        {
            if (t < minT)
            {
                minT = t;
                backTap = i_2;
            }
        }
    }
    float3 pureFront = 0.0f.xxx;
    float3 pureBack = 0.0f.xxx;
    float pureFrontCount = 0.0f;
    float pureBackCount = 0.0f;
    for (int i_3 = 0; i_3 < 25; i_3++)
    {
        if (i_3 == 12)
        {
            continue;
        }
        bool isFront = depths[i_3] < mid;
        int x = i_3 % 5;
        int y = i_3 / 5;
        bool clear = true;
        for (int j = 0; (j < 25) && clear; j++)
        {
            bool _2557 = abs((j % 5) - x) <= 2;
            bool _2566;
            if (_2557)
            {
                _2566 = abs((j / 5) - y) <= 2;
            }
            else
            {
                _2566 = _2557;
            }
            bool _2576;
            if (_2566)
            {
                _2576 = (depths[j] < mid) != isFront;
            }
            else
            {
                _2576 = _2566;
            }
            if (_2576)
            {
                clear = false;
            }
        }
        if (!clear)
        {
            continue;
        }
        if (isFront)
        {
            pureFront += colors[i_3];
            pureFrontCount += 1.0f;
        }
        else
        {
            pureBack += colors[i_3];
            pureBackCount += 1.0f;
        }
    }
    bool frontFallback = pureFrontCount < 1.0f;
    bool backFallback = pureBackCount < 1.0f;
    for (int i_4 = 0; i_4 < 25; i_4++)
    {
        if (i_4 == 12)
        {
            continue;
        }
        float t_1 = dot(colors[i_4] - back, across) / acrossLength;
        if (depths[i_4] < mid)
        {
            bool _2650;
            if (frontFallback)
            {
                _2650 = t_1 >= (maxT - 0.1500000059604644775390625f);
            }
            else
            {
                _2650 = frontFallback;
            }
            if (_2650)
            {
                pureFront += colors[i_4];
                pureFrontCount += 1.0f;
            }
        }
        else
        {
            bool _2668;
            if (backFallback)
            {
                _2668 = t_1 <= (minT + 0.1500000059604644775390625f);
            }
            else
            {
                _2668 = backFallback;
            }
            if (_2668)
            {
                pureBack += colors[i_4];
                pureBackCount += 1.0f;
            }
        }
    }
    front = pureFront / pureFrontCount.xxx;
    back = pureBack / pureBackCount.xxx;
    float3 here = colors[12];
    across = front - back;
    acrossLength = dot(across, across);
    if (acrossLength < 9.9999997473787516355514526367188e-05f)
    {
        return light;
    }
    float coverage = clamp(dot(here - back, across) / acrossLength, 0.0f, 1.0f);
    bool hereIsFront = depths[12] < mid;
    int2 frontPx = clamp(pixel + int2((frontTap % 5) - 2, (frontTap / 5) - 2), int2(0, 0), limit);
    int2 backPx = clamp(pixel + int2((backTap % 5) - 2, (backTap / 5) - 2), int2(0, 0), limit);
    float3 _2743;
    if (hereIsFront)
    {
        _2743 = light;
    }
    else
    {
        int2 param = frontPx;
        _2743 = resolveLight(param).xyz;
    }
    float3 frontLight = _2743;
    float3 _2755;
    if (hereIsFront)
    {
        int2 param_1 = backPx;
        _2755 = resolveLight(param_1).xyz;
    }
    else
    {
        _2755 = light;
    }
    float3 backLight = _2755;
    float3 lit = ((front * coverage) * frontLight) + ((back * (1.0f - coverage)) * backLight);
    float3 blended = lit / max(here, 0.001000000047497451305389404296875f.xxx);
    return clamp(blended, min(frontLight, backLight), max(frontLight, backLight));
}

float ignBlur(float2 pixel)
{
    return frac(52.98291778564453125f * frac(dot(pixel, float2(0.067110560834407806396484375f, 0.005837149918079376220703125f))));
}

float3 ditherOut(inout float3 c, int2 pixel, int cls)
{
    c = clamp(c, 0.0f.xxx, 1.0f.xxx);
    if (cls == 2)
    {
        return c;
    }
    float2 cell = float2(pixel);
    float2 param = cell + float2(5.0f, 13.0f);
    float2 param_1 = cell + float2(29.0f, 47.0f);
    float tri = (ignBlur(param) + ignBlur(param_1)) - 1.0f;
    float3 stepLin = lerp(0.000303526991046965122222900390625f.xxx, (pow(max(c, 0.003130800090730190277099609375f.xxx), 0.545000016689300537109375f.xxx) * 2.2000000476837158203125f) / 255.0f.xxx, step(0.003130800090730190277099609375f.xxx, c));
    return clamp(c + (stepLin * (tri * 0.2199999988079071044921875f)), 0.0f.xxx, 1.0f.xxx);
}

void frag_main()
{
    int2 pixel = int2(gl_FragCoord.xy);
    int2 param = pixel;
    float4 resolved = resolveLight(param);
    if (resolved.w < 0.0f)
    {
        color = float4(resolved.xyz, 1.0f);
        return;
    }
    int2 param_1 = pixel;
    float3 param_2 = resolved.xyz;
    float3 light = edgeBlendedLight(param_1, param_2);
    float3 param_3 = light;
    int2 param_4 = pixel;
    int param_5 = int(resolved.w);
    float3 _2833 = ditherOut(param_3, param_4, param_5);
    color = float4(_2833, 1.0f);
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
