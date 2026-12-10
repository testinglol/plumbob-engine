struct SurfaceSample
{
    float3 lot;
    float z;
    float soft;
    int cls;
};

static const int2 _1721[8] = { int2(-1, 1), int2(4, 1), int2(1, -1), int2(1, 4), int2(-1, 2), int2(4, 2), int2(2, -1), int2(2, 4) };
static const int2 _2195[8] = { int2(2, 0), int2(-2, 0), int2(0, 2), int2(0, -2), int2(2, 2), int2(-2, 2), int2(2, -2), int2(-2, -2) };
static const uint _2620[25] = { 7399u, 15855u, 32767u, 31710u, 29596u, 236775u, 507375u, 1048575u, 1014750u, 947100u, 7576807u, 16236015u, 33554431u, 32472030u, 30307228u, 7576800u, 16236000u, 33554400u, 32472000u, 30307200u, 7576576u, 16235520u, 33553408u, 32471040u, 30306304u };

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

float mod(float x, float y)
{
    return x - y * floor(x / y);
}

float2 mod(float2 x, float2 y)
{
    return x - y * floor(x / y);
}

float3 mod(float3 x, float3 y)
{
    return x - y * floor(x / y);
}

float4 mod(float4 x, float4 y)
{
    return x - y * floor(x / y);
}

uint2 spvTextureSize(Texture2D<float4> Tex, uint Level, out uint Param)
{
    uint2 ret;
    Tex.GetDimensions(Level, ret.x, ret.y, Param);
    return ret;
}

float2 termShift(float s)
{
    return mod(floor(ambient_view.xy + 0.5f.xx), s.xx);
}

float2 termPixel(float2 texel, float s)
{
    float param = s;
    return (texel * s) + termShift(param);
}

float3 lotPoint(float2 scene, float key, bool terrain, float2 frame)
{
    float2 local = scene - frame;
    float _89;
    if (terrain)
    {
        _89 = ((16.0f * key) - local.y) / 40.0f;
    }
    else
    {
        _89 = ((16.0f * key) - local.y) / 52.799999237060546875f;
    }
    float h = _89;
    float _113;
    if (terrain)
    {
        _113 = key;
    }
    else
    {
        _113 = key - (0.800000011920928955078125f * h);
    }
    float s = _113;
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
            bool _337 = max(dR, max(dU, dD)) < 1.0f;
            bool _346;
            if (_337)
            {
                _346 = abs(dL - dR) < 0.00179999996908009052276611328125f;
            }
            else
            {
                _346 = _337;
            }
            bool _354;
            if (_346)
            {
                _354 = abs(dU - dD) < 0.00179999996908009052276611328125f;
            }
            else
            {
                _354 = _346;
            }
            if (_354)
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
    float _400;
    if (terrain)
    {
        _400 = ambient_view.w;
    }
    else
    {
        _400 = 0.0f;
    }
    float key = ((0.62000000476837158203125f - depth) / 0.0030000000260770320892333984375f) + _400;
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
            bool _462 = !terrain;
            bool _469;
            if (_462)
            {
                _469 = lift.z < (-0.00200000009499490261077880859375f);
            }
            else
            {
                _469 = _462;
            }
            if (_469)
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
    bool _535 = l.cls == c.cls;
    bool _546;
    if (_535)
    {
        _546 = length(c.lot - l.lot) < maxStep;
    }
    else
    {
        _546 = _535;
    }
    bool lOk = _546;
    bool _552 = r.cls == c.cls;
    bool _563;
    if (_552)
    {
        _563 = length(r.lot - c.lot) < maxStep;
    }
    else
    {
        _563 = _552;
    }
    bool rOk = _563;
    bool _569 = u.cls == c.cls;
    bool _580;
    if (_569)
    {
        _580 = length(c.lot - u.lot) < maxStep;
    }
    else
    {
        _580 = _569;
    }
    bool uOk = _580;
    bool _586 = d.cls == c.cls;
    bool _597;
    if (_586)
    {
        _597 = length(d.lot - c.lot) < maxStep;
    }
    else
    {
        _597 = _586;
    }
    bool dOk = _597;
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
    bool _698;
    if (isPlanar)
    {
        _698 = tap.cls == here.cls;
    }
    else
    {
        _698 = isPlanar;
    }
    if (_698)
    {
        float planeDist = abs(dot(nLot, tap.lot - here.lot));
        float maxInPlane = (length(deltaPx) / (13.5f * max(scale, 0.25f))) + 0.119999997317790985107421875f;
        float excess3D = max(0.0f, length(tap.lot - here.lot) - maxInPlane);
        return ((planeDist * 2.150000095367431640625f) + (excess3D * 1.85000002384185791015625f)) * 27.7128124237060546875f;
    }
    bool _741 = here.cls >= 1;
    bool _747;
    if (_741)
    {
        _747 = tap.cls >= 1;
    }
    else
    {
        _747 = _741;
    }
    bool snowVsTerrain = _747;
    float _757;
    if ((tap.cls != here.cls) && (!snowVsTerrain))
    {
        _757 = (1.5499999523162841796875f * localTol) * (1.0f - smoothstep(0.100000001490116119384765625f, 0.550000011920928955078125f, minSoft));
    }
    else
    {
        _757 = 0.0f;
    }
    float clsPenalty = _757;
    return rawDz + clsPenalty;
}

float4 resolveLight(int2 pixel)
{
    int2 limit = int2(ambient_extent.xy) - int2(1, 1);
    if (any(bool2(pixel.x > limit.x, pixel.y > limit.y)))
    {
        return float4(0.5f, 0.5f, 0.5f, -1.0f);
    }
    uint _855_dummy_parameter;
    bool hasLift = int2(spvTextureSize(liftMap, uint(0), _855_dummy_parameter)).x > 1;
    uint _861_dummy_parameter;
    bool hasSimMask = int2(spvTextureSize(simMaskMap, uint(0), _861_dummy_parameter)).x > 1;
    float scale = max(ambient_view.z, 0.25f);
    float tolerance = lerp(3.2000000476837158203125f, 8.5f, clamp((1.5f - ambient_view.z) / 1.0f, 0.0f, 1.0f));
    float _882;
    if (ambient_extent.w > 0.5f)
    {
        _882 = ambient_extent.w;
    }
    else
    {
        _882 = 1.0f;
    }
    float ambScale = _882;
    float3 total = 0.0f.xxx;
    float weight = 0.0f;
    if (ambScale > 1.5f)
    {
        uint _899_dummy_parameter;
        int2 ambLimit = int2(spvTextureSize(ambientMap, uint(0), _899_dummy_parameter)) - int2(1, 1);
        float2 pCenter = float2(pixel) + 0.5f.xx;
        float param = ambScale;
        float2 ambCoord = ((pCenter - 0.5f.xx) - termShift(param)) / ambScale.xx;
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
                float2 param_1 = float2(ambTap);
                float param_2 = ambScale;
                int2 fullTap = clamp(int2(termPixel(param_1, param_2)), int2(0, 0), limit);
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
            bool _1228 = maxSpan <= 0.008000000379979610443115234375f;
            bool _1241;
            if (_1228)
            {
                _1241 = max(dC, max(max(dTL, dTR), max(dBL, dBR))) < 1.0f;
            }
            else
            {
                _1241 = _1228;
            }
            bool _1253;
            if (_1241)
            {
                _1253 = abs((0.5f * (dTL + dBR)) - dC) < 0.00011999999696854501962661743164062f;
            }
            else
            {
                _1253 = _1241;
            }
            bool _1264;
            if (_1253)
            {
                _1264 = abs((0.5f * (dTR + dBL)) - dC) < 0.00011999999696854501962661743164062f;
            }
            else
            {
                _1264 = _1253;
            }
            bool _1278;
            if (_1264)
            {
                _1278 = max(abs(dBR - dTL), abs(dBL - dTR)) < 0.00200000009499490261077880859375f;
            }
            else
            {
                _1278 = _1264;
            }
            bool _1294;
            if (_1278)
            {
                bool _1282 = !hasSimMask;
                bool _1293;
                if (!_1282)
                {
                    _1293 = simMaskMap.Load(int3(pixel, 0)).x <= 0.001000000047497451305389404296875f;
                }
                else
                {
                    _1293 = _1282;
                }
                _1294 = _1293;
            }
            else
            {
                _1294 = _1278;
            }
            if (_1294 && (radWeight > 9.9999997473787516355514526367188e-05f))
            {
                if (!hasLift)
                {
                    return float4(radTotal / radWeight.xxx, 0.0f);
                }
                float4 lC = liftMap.Load(int3(pixel, 0));
                float4 lTL = liftMap.Load(int3(pTL, 0));
                float4 lBR = liftMap.Load(int3(pBR, 0));
                bool _1330 = lC.z <= 0.5f;
                bool _1336;
                if (_1330)
                {
                    _1336 = lTL.z <= 0.5f;
                }
                else
                {
                    _1336 = _1330;
                }
                bool _1342;
                if (_1336)
                {
                    _1342 = lBR.z <= 0.5f;
                }
                else
                {
                    _1342 = _1336;
                }
                if (_1342)
                {
                    return float4(radTotal / radWeight.xxx, 0.0f);
                }
                bool _1356 = lC.z > 0.5f;
                bool _1362;
                if (_1356)
                {
                    _1362 = lTL.z > 0.5f;
                }
                else
                {
                    _1362 = _1356;
                }
                bool _1368;
                if (_1362)
                {
                    _1368 = lBR.z > 0.5f;
                }
                else
                {
                    _1368 = _1362;
                }
                bool _1386;
                if (_1368)
                {
                    _1386 = max(abs(lTL.y - lC.y), abs(lBR.y - lC.y)) < 0.0599999986588954925537109375f;
                }
                else
                {
                    _1386 = _1368;
                }
                if (_1386)
                {
                    return float4(radTotal / radWeight.xxx, 2.0f);
                }
            }
        }
        int2 param_3 = pixel;
        bool param_4 = hasLift;
        bool param_5 = hasSimMask;
        SurfaceSample here = surfaceSampleAt(param_3, param_4, param_5);
        if (here.cls < 0)
        {
            return float4(0.5f, 0.5f, 0.5f, -1.0f);
        }
        int _1416;
        if (here.cls == 0)
        {
            _1416 = max(1, int(ceil(scale * 1.14999997615814208984375f)));
        }
        else
        {
            _1416 = 1;
        }
        int pStep = _1416;
        int2 param_6 = clamp(pixel + int2(-pStep, 0), int2(0, 0), limit);
        bool param_7 = hasLift;
        bool param_8 = hasSimMask;
        SurfaceSample sL = surfaceSampleAt(param_6, param_7, param_8);
        int2 param_9 = clamp(pixel + int2(pStep, 0), int2(0, 0), limit);
        bool param_10 = hasLift;
        bool param_11 = hasSimMask;
        SurfaceSample sR = surfaceSampleAt(param_9, param_10, param_11);
        int2 param_12 = clamp(pixel + int2(0, -pStep), int2(0, 0), limit);
        bool param_13 = hasLift;
        bool param_14 = hasSimMask;
        SurfaceSample sU = surfaceSampleAt(param_12, param_13, param_14);
        int2 param_15 = clamp(pixel + int2(0, pStep), int2(0, 0), limit);
        bool param_16 = hasLift;
        bool param_17 = hasSimMask;
        SurfaceSample sD = surfaceSampleAt(param_15, param_16, param_17);
        SurfaceSample param_18 = here;
        SurfaceSample param_19 = sL;
        SurfaceSample param_20 = sR;
        SurfaceSample param_21 = sU;
        SurfaceSample param_22 = sD;
        float param_23 = scale;
        float param_24 = float(pStep);
        float3 param_25;
        bool _1498 = reconstructPlane(param_18, param_19, param_20, param_21, param_22, param_23, param_24, param_25);
        float3 nLot = param_25;
        bool isPlanar = _1498;
        float bestDz = 1000000000.0f;
        float maxTapZ = -1000000000.0f;
        float bestLuma = -1.0f;
        float3 bestColor = 0.5f.xxx;
        float3 brightColor = c00;
        float _1653;
        for (int y_1 = 0; y_1 < 4; y_1++)
        {
            for (int x_1 = 0; x_1 < 4; x_1++)
            {
                int2 ambTap_1 = clamp(baseAmb + int2(x_1, y_1), int2(0, 0), ambLimit);
                float2 param_26 = float2(ambTap_1);
                float param_27 = ambScale;
                int2 fullTap_1 = clamp(int2(termPixel(param_26, param_27)), int2(0, 0), limit);
                float2 fullCenter = float2(fullTap_1) + 0.5f.xx;
                float2 delta = fullCenter - pCenter;
                float uDist_1 = clamp(1.0f - (length(delta) / rMax), 0.0f, 1.0f);
                if (uDist_1 <= 0.0f)
                {
                    continue;
                }
                int2 param_28 = fullTap_1;
                bool param_29 = hasLift;
                bool param_30 = hasSimMask;
                SurfaceSample tap = surfaceSampleAt(param_28, param_29, param_30);
                if (tap.cls < 0)
                {
                    continue;
                }
                float3 tapCol = ambientMap.Load(int3(ambTap_1, 0)).xyz;
                float localTol = tolerance + (22.0f * smoothstep(0.100000001490116119384765625f, 0.64999997615814208984375f, min(here.soft, tap.soft)));
                SurfaceSample param_31 = here;
                SurfaceSample param_32 = tap;
                bool param_33 = isPlanar;
                float3 param_34 = nLot;
                float2 param_35 = delta;
                float param_36 = scale;
                float param_37 = localTol;
                float dz = effectiveDepthDelta(param_31, param_32, param_33, param_34, param_35, param_36, param_37);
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
                bool _1646 = here.cls == 0;
                bool _1652;
                if (_1646)
                {
                    _1652 = tap.cls == 0;
                }
                else
                {
                    _1652 = _1646;
                }
                if (_1652)
                {
                    _1653 = (0.2800000011920928955078125f * smoothstep(0.60000002384185791015625f, 0.89999997615814208984375f, uDist_1)) * (1.0f - smoothstep(5.0f, 18.0f, dz));
                }
                else
                {
                    _1653 = 0.0f;
                }
                float creaseAA = _1653;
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
                int2 ambTap_2 = clamp(baseAmb + _1721[i], int2(0, 0), ambLimit);
                float2 param_38 = float2(ambTap_2);
                float param_39 = ambScale;
                int2 fullTap_2 = clamp(int2(termPixel(param_38, param_39)), int2(0, 0), limit);
                float2 fullCenter_1 = float2(fullTap_2) + 0.5f.xx;
                float2 delta_1 = fullCenter_1 - pCenter;
                float uDist_2 = clamp(1.0f - (length(delta_1) / rOuter), 0.0f, 1.0f);
                if (uDist_2 <= 0.0f)
                {
                    continue;
                }
                int2 param_40 = fullTap_2;
                bool param_41 = hasLift;
                bool param_42 = hasSimMask;
                SurfaceSample tap_1 = surfaceSampleAt(param_40, param_41, param_42);
                if (tap_1.cls < 0)
                {
                    continue;
                }
                float localTol_1 = tolerance + (22.0f * smoothstep(0.100000001490116119384765625f, 0.64999997615814208984375f, min(here.soft, tap_1.soft)));
                SurfaceSample param_43 = here;
                SurfaceSample param_44 = tap_1;
                bool param_45 = isPlanar;
                float3 param_46 = nLot;
                float2 param_47 = delta_1;
                float param_48 = scale;
                float param_49 = localTol_1;
                float dz_1 = effectiveDepthDelta(param_43, param_44, param_45, param_46, param_47, param_48, param_49);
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
        bool3 _1854 = ((here.z - maxTapZ) > (2.5f * tolerance)).xxx;
        float3 fallbackCol = float3(_1854.x ? brightColor.x : bestColor.x, _1854.y ? brightColor.y : bestColor.y, _1854.z ? brightColor.z : bestColor.z);
        float3 _1859;
        if (weight > 9.9999997473787516355514526367188e-05f)
        {
            _1859 = total / weight.xxx;
        }
        else
        {
            _1859 = fallbackCol;
        }
        float3 resolved = _1859;
        return float4(resolved, float(here.cls));
    }
    int2 param_50 = pixel;
    bool param_51 = hasLift;
    bool param_52 = hasSimMask;
    SurfaceSample here_1 = surfaceSampleAt(param_50, param_51, param_52);
    if (here_1.cls < 0)
    {
        return float4(0.5f, 0.5f, 0.5f, -1.0f);
    }
    int gIdx = 0;
    SurfaceSample grid[9];
    SurfaceSample _1920;
    for (int y_2 = -1; y_2 <= 1; y_2++)
    {
        for (int x_2 = -1; x_2 <= 1; x_2++)
        {
            int _1913 = gIdx;
            gIdx = _1913 + 1;
            if ((x_2 == 0) && (y_2 == 0))
            {
                _1920 = here_1;
            }
            else
            {
                int2 param_53 = clamp(pixel + int2(x_2, y_2), int2(0, 0), limit);
                bool param_54 = hasLift;
                bool param_55 = hasSimMask;
                _1920 = surfaceSampleAt(param_53, param_54, param_55);
            }
            grid[_1913] = _1920;
        }
    }
    int _1948;
    if (here_1.cls == 0)
    {
        _1948 = max(1, int(ceil(scale * 1.14999997615814208984375f)));
    }
    else
    {
        _1948 = 1;
    }
    int pStep1 = _1948;
    bool _1961;
    float3 nLot_1;
    if (pStep1 == 1)
    {
        SurfaceSample param_56 = here_1;
        SurfaceSample param_57 = grid[3];
        SurfaceSample param_58 = grid[5];
        SurfaceSample param_59 = grid[1];
        SurfaceSample param_60 = grid[7];
        float param_61 = scale;
        float param_62 = 1.0f;
        float3 param_63;
        bool _1985 = reconstructPlane(param_56, param_57, param_58, param_59, param_60, param_61, param_62, param_63);
        nLot_1 = param_63;
        _1961 = _1985;
    }
    else
    {
        int2 param_64 = clamp(pixel + int2(-pStep1, 0), int2(0, 0), limit);
        bool param_65 = hasLift;
        bool param_66 = hasSimMask;
        int2 param_67 = clamp(pixel + int2(pStep1, 0), int2(0, 0), limit);
        bool param_68 = hasLift;
        bool param_69 = hasSimMask;
        int2 param_70 = clamp(pixel + int2(0, -pStep1), int2(0, 0), limit);
        bool param_71 = hasLift;
        bool param_72 = hasSimMask;
        int2 param_73 = clamp(pixel + int2(0, pStep1), int2(0, 0), limit);
        bool param_74 = hasLift;
        bool param_75 = hasSimMask;
        SurfaceSample param_76 = here_1;
        SurfaceSample param_77 = surfaceSampleAt(param_64, param_65, param_66);
        SurfaceSample param_78 = surfaceSampleAt(param_67, param_68, param_69);
        SurfaceSample param_79 = surfaceSampleAt(param_70, param_71, param_72);
        SurfaceSample param_80 = surfaceSampleAt(param_73, param_74, param_75);
        float param_81 = scale;
        float param_82 = float(pStep1);
        float3 param_83;
        bool _2050 = reconstructPlane(param_76, param_77, param_78, param_79, param_80, param_81, param_82, param_83);
        nLot_1 = param_83;
        _1961 = _2050;
    }
    bool isPlanar_1 = _1961;
    float _2057;
    if (here_1.cls == 0)
    {
        _2057 = max(tolerance * 2.099999904632568359375f, 9.5f);
    }
    else
    {
        _2057 = tolerance;
    }
    float baseTol1 = _2057;
    gIdx = 0;
    for (int y_3 = -1; y_3 <= 1; y_3++)
    {
        for (int x_3 = -1; x_3 <= 1; x_3++)
        {
            int2 tapPx = clamp(pixel + int2(x_3, y_3), int2(0, 0), limit);
            int _2093 = gIdx;
            gIdx = _2093 + 1;
            SurfaceSample tap_2 = grid[_2093];
            if (tap_2.cls < 0)
            {
                continue;
            }
            float localTol_2 = baseTol1 + (22.0f * smoothstep(0.100000001490116119384765625f, 0.64999997615814208984375f, min(here_1.soft, tap_2.soft)));
            SurfaceSample param_84 = here_1;
            SurfaceSample param_85 = tap_2;
            bool param_86 = isPlanar_1;
            float3 param_87 = nLot_1;
            float2 param_88 = float2(float(x_3), float(y_3));
            float param_89 = scale;
            float param_90 = localTol_2;
            float dz_2 = effectiveDepthDelta(param_84, param_85, param_86, param_87, param_88, param_89, param_90);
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
            float d2 = float((_2195[i_1].x * _2195[i_1].x) + (_2195[i_1].y * _2195[i_1].y));
            float outerSpatial = outerFade * exp((-d2) / 3.400000095367431640625f);
            int2 tapPx_1 = clamp(pixel + _2195[i_1], int2(0, 0), limit);
            int2 param_91 = tapPx_1;
            bool param_92 = hasLift;
            bool param_93 = hasSimMask;
            SurfaceSample tap_3 = surfaceSampleAt(param_91, param_92, param_93);
            if (tap_3.cls < 0)
            {
                continue;
            }
            float localTol_3 = baseTol1 + (22.0f * smoothstep(0.100000001490116119384765625f, 0.64999997615814208984375f, min(here_1.soft, tap_3.soft)));
            SurfaceSample param_94 = here_1;
            SurfaceSample param_95 = tap_3;
            bool param_96 = isPlanar_1;
            float3 param_97 = nLot_1;
            float2 param_98 = float2(_2195[i_1]);
            float param_99 = scale;
            float param_100 = localTol_3;
            float dz_3 = effectiveDepthDelta(param_94, param_95, param_96, param_97, param_98, param_99, param_100);
            float w_3 = exp((-dz_3) / localTol_3) * outerSpatial;
            total += (ambientMap.Load(int3(tapPx_1, 0)).xyz * w_3);
            weight += w_3;
        }
    }
    float3 _2302;
    if (weight > 9.9999997473787516355514526367188e-05f)
    {
        _2302 = total / weight.xxx;
    }
    else
    {
        _2302 = ambientMap.Load(int3(pixel, 0)).xyz;
    }
    float3 outCol = _2302;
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
    uint frontMask = 0u;
    for (int i_1 = 0; i_1 < 25; i_1++)
    {
        if (depths[i_1] < mid)
        {
            frontMask |= (1u << uint(i_1));
        }
    }
    float3 front = 0.0f.xxx;
    float3 back = 0.0f.xxx;
    float frontCount = 0.0f;
    float backCount = 0.0f;
    float3 colors[25];
    for (int i_2 = 0; i_2 < 25; i_2++)
    {
        colors[i_2] = sceneColorMap.Load(int3(clamp(pixel + int2((i_2 % 5) - 2, (i_2 / 5) - 2), int2(0, 0), limit), 0)).xyz;
        if (i_2 == 12)
        {
            continue;
        }
        if (depths[i_2] < mid)
        {
            front += colors[i_2];
            frontCount += 1.0f;
        }
        else
        {
            back += colors[i_2];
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
    for (int i_3 = 0; i_3 < 25; i_3++)
    {
        if (i_3 == 12)
        {
            continue;
        }
        float t = dot(colors[i_3] - back, across) / acrossLength;
        if (depths[i_3] < mid)
        {
            if (t > maxT)
            {
                maxT = t;
                frontTap = i_3;
            }
        }
        else
        {
            if (t < minT)
            {
                minT = t;
                backTap = i_3;
            }
        }
    }
    float3 pureFront = 0.0f.xxx;
    float3 pureBack = 0.0f.xxx;
    float pureFrontCount = 0.0f;
    float pureBackCount = 0.0f;
    uint _2586;
    for (int i_4 = 0; i_4 < 25; i_4++)
    {
        if (i_4 == 12)
        {
            continue;
        }
        bool isFront = depths[i_4] < mid;
        if (isFront)
        {
            _2586 = ~frontMask;
        }
        else
        {
            _2586 = frontMask;
        }
        if ((_2586 & _2620[i_4]) != 0u)
        {
            continue;
        }
        if (isFront)
        {
            pureFront += colors[i_4];
            pureFrontCount += 1.0f;
        }
        else
        {
            pureBack += colors[i_4];
            pureBackCount += 1.0f;
        }
    }
    bool frontFallback = pureFrontCount < 1.0f;
    bool backFallback = pureBackCount < 1.0f;
    for (int i_5 = 0; i_5 < 25; i_5++)
    {
        if (i_5 == 12)
        {
            continue;
        }
        float t_1 = dot(colors[i_5] - back, across) / acrossLength;
        if (depths[i_5] < mid)
        {
            bool _2695;
            if (frontFallback)
            {
                _2695 = t_1 >= (maxT - 0.1500000059604644775390625f);
            }
            else
            {
                _2695 = frontFallback;
            }
            if (_2695)
            {
                pureFront += colors[i_5];
                pureFrontCount += 1.0f;
            }
        }
        else
        {
            bool _2713;
            if (backFallback)
            {
                _2713 = t_1 <= (minT + 0.1500000059604644775390625f);
            }
            else
            {
                _2713 = backFallback;
            }
            if (_2713)
            {
                pureBack += colors[i_5];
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
    float3 frontLight = light;
    float3 backLight = light;
    if (hereIsFront)
    {
        int2 param = backPx;
        backLight = resolveLight(param).xyz;
    }
    else
    {
        int2 param_1 = frontPx;
        frontLight = resolveLight(param_1).xyz;
    }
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
    float3 _2870 = ditherOut(param_3, param_4, param_5);
    color = float4(_2870, 1.0f);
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
