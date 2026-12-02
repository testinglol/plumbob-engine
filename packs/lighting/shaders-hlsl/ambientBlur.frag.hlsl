struct SurfaceSample
{
    float3 lot;
    float z;
    float soft;
    int cls;
};

static const int2 _1718[8] = { int2(-1, 1), int2(4, 1), int2(1, -1), int2(1, 4), int2(-1, 2), int2(4, 2), int2(2, -1), int2(2, 4) };
static const int2 _2197[8] = { int2(2, 0), int2(-2, 0), int2(0, 2), int2(0, -2), int2(2, 2), int2(-2, 2), int2(2, -2), int2(-2, -2) };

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

float3 lotPoint(float2 scene, float key, bool terrain, float2 frame)
{
    float2 local = scene - frame;
    float _70;
    if (terrain)
    {
        _70 = ((16.0f * key) - local.y) / 40.0f;
    }
    else
    {
        _70 = ((16.0f * key) - local.y) / 52.799999237060546875f;
    }
    float h = _70;
    float _94;
    if (terrain)
    {
        _94 = key;
    }
    else
    {
        _94 = key - (0.800000011920928955078125f * h);
    }
    float s = _94;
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
            bool _299 = max(dR, max(dU, dD)) < 1.0f;
            bool _308;
            if (_299)
            {
                _308 = abs(dL - dR) < 0.00179999996908009052276611328125f;
            }
            else
            {
                _308 = _299;
            }
            bool _316;
            if (_308)
            {
                _316 = abs(dU - dD) < 0.00179999996908009052276611328125f;
            }
            else
            {
                _316 = _308;
            }
            if (_316)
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
    float _362;
    if (terrain)
    {
        _362 = ambient_view.w;
    }
    else
    {
        _362 = 0.0f;
    }
    float key = ((0.62000000476837158203125f - depth) / 0.0030000000260770320892333984375f) + _362;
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
            bool _424 = !terrain;
            bool _431;
            if (_424)
            {
                _431 = lift.z < (-0.00200000009499490261077880859375f);
            }
            else
            {
                _431 = _424;
            }
            if (_431)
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
    bool _497 = l.cls == c.cls;
    bool _508;
    if (_497)
    {
        _508 = length(c.lot - l.lot) < maxStep;
    }
    else
    {
        _508 = _497;
    }
    bool lOk = _508;
    bool _514 = r.cls == c.cls;
    bool _525;
    if (_514)
    {
        _525 = length(r.lot - c.lot) < maxStep;
    }
    else
    {
        _525 = _514;
    }
    bool rOk = _525;
    bool _531 = u.cls == c.cls;
    bool _542;
    if (_531)
    {
        _542 = length(c.lot - u.lot) < maxStep;
    }
    else
    {
        _542 = _531;
    }
    bool uOk = _542;
    bool _548 = d.cls == c.cls;
    bool _559;
    if (_548)
    {
        _559 = length(d.lot - c.lot) < maxStep;
    }
    else
    {
        _559 = _548;
    }
    bool dOk = _559;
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
    bool _660;
    if (isPlanar)
    {
        _660 = tap.cls == here.cls;
    }
    else
    {
        _660 = isPlanar;
    }
    if (_660)
    {
        float planeDist = abs(dot(nLot, tap.lot - here.lot));
        float maxInPlane = (length(deltaPx) / (13.5f * max(scale, 0.25f))) + 0.119999997317790985107421875f;
        float excess3D = max(0.0f, length(tap.lot - here.lot) - maxInPlane);
        return ((planeDist * 2.150000095367431640625f) + (excess3D * 1.85000002384185791015625f)) * 27.7128124237060546875f;
    }
    bool _703 = here.cls >= 1;
    bool _709;
    if (_703)
    {
        _709 = tap.cls >= 1;
    }
    else
    {
        _709 = _703;
    }
    bool snowVsTerrain = _709;
    float _719;
    if ((tap.cls != here.cls) && (!snowVsTerrain))
    {
        _719 = (1.5499999523162841796875f * localTol) * (1.0f - smoothstep(0.100000001490116119384765625f, 0.550000011920928955078125f, minSoft));
    }
    else
    {
        _719 = 0.0f;
    }
    float clsPenalty = _719;
    return rawDz + clsPenalty;
}

void frag_main()
{
    int2 pixel = int2(gl_FragCoord.xy);
    int2 limit = int2(ambient_extent.xy) - int2(1, 1);
    if (any(bool2(pixel.x > limit.x, pixel.y > limit.y)))
    {
        color = 0.5f.xxxx;
        return;
    }
    uint _824_dummy_parameter;
    bool hasLift = int2(spvTextureSize(liftMap, uint(0), _824_dummy_parameter)).x > 1;
    uint _830_dummy_parameter;
    bool hasSimMask = int2(spvTextureSize(simMaskMap, uint(0), _830_dummy_parameter)).x > 1;
    float scale = max(ambient_view.z, 0.25f);
    float tolerance = lerp(3.2000000476837158203125f, 8.5f, clamp((1.5f - ambient_view.z) / 1.0f, 0.0f, 1.0f));
    float _851;
    if (ambient_extent.w > 0.5f)
    {
        _851 = ambient_extent.w;
    }
    else
    {
        _851 = 1.0f;
    }
    float ambScale = _851;
    float3 total = 0.0f.xxx;
    float weight = 0.0f;
    if (ambScale > 1.5f)
    {
        uint _868_dummy_parameter;
        int2 ambLimit = int2(spvTextureSize(ambientMap, uint(0), _868_dummy_parameter)) - int2(1, 1);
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
            float3 param = biCol;
            int2 param_1 = pixel;
            int param_2 = 0;
            float3 _1076 = ditherOut(param, param_1, param_2);
            color = float4(_1076, 1.0f);
            return;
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
                color = float4(0.5f, 0.5f, 0.5f, 1.0f);
                return;
            }
            float gTL = groundMap.Load(int3(pTL, 0)).x;
            float gBR = groundMap.Load(int3(pBR, 0)).x;
            if ((max(abs(gTL - gC), abs(gBR - gC)) < 0.00120000005699694156646728515625f) && (radWeight > 9.9999997473787516355514526367188e-05f))
            {
                float3 param_3 = radTotal / radWeight.xxx;
                int2 param_4 = pixel;
                int param_5 = hasLift ? 2 : 1;
                float3 _1200 = ditherOut(param_3, param_4, param_5);
                color = float4(_1200, 1.0f);
                return;
            }
        }
        else
        {
            bool _1209 = maxSpan <= 0.008000000379979610443115234375f;
            bool _1222;
            if (_1209)
            {
                _1222 = max(dC, max(max(dTL, dTR), max(dBL, dBR))) < 1.0f;
            }
            else
            {
                _1222 = _1209;
            }
            bool _1234;
            if (_1222)
            {
                _1234 = abs((0.5f * (dTL + dBR)) - dC) < 0.00011999999696854501962661743164062f;
            }
            else
            {
                _1234 = _1222;
            }
            bool _1245;
            if (_1234)
            {
                _1245 = abs((0.5f * (dTR + dBL)) - dC) < 0.00011999999696854501962661743164062f;
            }
            else
            {
                _1245 = _1234;
            }
            bool _1259;
            if (_1245)
            {
                _1259 = max(abs(dBR - dTL), abs(dBL - dTR)) < 0.00200000009499490261077880859375f;
            }
            else
            {
                _1259 = _1245;
            }
            bool _1275;
            if (_1259)
            {
                bool _1263 = !hasSimMask;
                bool _1274;
                if (!_1263)
                {
                    _1274 = simMaskMap.Load(int3(pixel, 0)).x <= 0.001000000047497451305389404296875f;
                }
                else
                {
                    _1274 = _1263;
                }
                _1275 = _1274;
            }
            else
            {
                _1275 = _1259;
            }
            if (_1275 && (radWeight > 9.9999997473787516355514526367188e-05f))
            {
                if (!hasLift)
                {
                    float3 param_6 = radTotal / radWeight.xxx;
                    int2 param_7 = pixel;
                    int param_8 = 0;
                    float3 _1293 = ditherOut(param_6, param_7, param_8);
                    color = float4(_1293, 1.0f);
                    return;
                }
                float4 lC = liftMap.Load(int3(pixel, 0));
                float4 lTL = liftMap.Load(int3(pTL, 0));
                float4 lBR = liftMap.Load(int3(pBR, 0));
                bool _1316 = lC.z <= 0.5f;
                bool _1322;
                if (_1316)
                {
                    _1322 = lTL.z <= 0.5f;
                }
                else
                {
                    _1322 = _1316;
                }
                bool _1328;
                if (_1322)
                {
                    _1328 = lBR.z <= 0.5f;
                }
                else
                {
                    _1328 = _1322;
                }
                if (_1328)
                {
                    float3 param_9 = radTotal / radWeight.xxx;
                    int2 param_10 = pixel;
                    int param_11 = 0;
                    float3 _1339 = ditherOut(param_9, param_10, param_11);
                    color = float4(_1339, 1.0f);
                    return;
                }
                bool _1347 = lC.z > 0.5f;
                bool _1353;
                if (_1347)
                {
                    _1353 = lTL.z > 0.5f;
                }
                else
                {
                    _1353 = _1347;
                }
                bool _1359;
                if (_1353)
                {
                    _1359 = lBR.z > 0.5f;
                }
                else
                {
                    _1359 = _1353;
                }
                bool _1377;
                if (_1359)
                {
                    _1377 = max(abs(lTL.y - lC.y), abs(lBR.y - lC.y)) < 0.0599999986588954925537109375f;
                }
                else
                {
                    _1377 = _1359;
                }
                if (_1377)
                {
                    float3 param_12 = radTotal / radWeight.xxx;
                    int2 param_13 = pixel;
                    int param_14 = 2;
                    float3 _1388 = ditherOut(param_12, param_13, param_14);
                    color = float4(_1388, 1.0f);
                    return;
                }
            }
        }
        int2 param_15 = pixel;
        bool param_16 = hasLift;
        bool param_17 = hasSimMask;
        SurfaceSample here = surfaceSampleAt(param_15, param_16, param_17);
        if (here.cls < 0)
        {
            color = float4(0.5f, 0.5f, 0.5f, 1.0f);
            return;
        }
        int _1412;
        if (here.cls == 0)
        {
            _1412 = max(1, int(ceil(scale * 1.14999997615814208984375f)));
        }
        else
        {
            _1412 = 1;
        }
        int pStep = _1412;
        int2 param_18 = clamp(pixel + int2(-pStep, 0), int2(0, 0), limit);
        bool param_19 = hasLift;
        bool param_20 = hasSimMask;
        SurfaceSample sL = surfaceSampleAt(param_18, param_19, param_20);
        int2 param_21 = clamp(pixel + int2(pStep, 0), int2(0, 0), limit);
        bool param_22 = hasLift;
        bool param_23 = hasSimMask;
        SurfaceSample sR = surfaceSampleAt(param_21, param_22, param_23);
        int2 param_24 = clamp(pixel + int2(0, -pStep), int2(0, 0), limit);
        bool param_25 = hasLift;
        bool param_26 = hasSimMask;
        SurfaceSample sU = surfaceSampleAt(param_24, param_25, param_26);
        int2 param_27 = clamp(pixel + int2(0, pStep), int2(0, 0), limit);
        bool param_28 = hasLift;
        bool param_29 = hasSimMask;
        SurfaceSample sD = surfaceSampleAt(param_27, param_28, param_29);
        SurfaceSample param_30 = here;
        SurfaceSample param_31 = sL;
        SurfaceSample param_32 = sR;
        SurfaceSample param_33 = sU;
        SurfaceSample param_34 = sD;
        float param_35 = scale;
        float param_36 = float(pStep);
        float3 param_37;
        bool _1494 = reconstructPlane(param_30, param_31, param_32, param_33, param_34, param_35, param_36, param_37);
        float3 nLot = param_37;
        bool isPlanar = _1494;
        float bestDz = 1000000000.0f;
        float maxTapZ = -1000000000.0f;
        float bestLuma = -1.0f;
        float3 bestColor = 0.5f.xxx;
        float3 brightColor = c00;
        float _1650;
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
                int2 param_38 = fullTap_1;
                bool param_39 = hasLift;
                bool param_40 = hasSimMask;
                SurfaceSample tap = surfaceSampleAt(param_38, param_39, param_40);
                if (tap.cls < 0)
                {
                    continue;
                }
                float3 tapCol = ambientMap.Load(int3(ambTap_1, 0)).xyz;
                float localTol = tolerance + (22.0f * smoothstep(0.100000001490116119384765625f, 0.64999997615814208984375f, min(here.soft, tap.soft)));
                SurfaceSample param_41 = here;
                SurfaceSample param_42 = tap;
                bool param_43 = isPlanar;
                float3 param_44 = nLot;
                float2 param_45 = delta;
                float param_46 = scale;
                float param_47 = localTol;
                float dz = effectiveDepthDelta(param_41, param_42, param_43, param_44, param_45, param_46, param_47);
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
                bool _1643 = here.cls == 0;
                bool _1649;
                if (_1643)
                {
                    _1649 = tap.cls == 0;
                }
                else
                {
                    _1649 = _1643;
                }
                if (_1649)
                {
                    _1650 = (0.2800000011920928955078125f * smoothstep(0.60000002384185791015625f, 0.89999997615814208984375f, uDist_1)) * (1.0f - smoothstep(5.0f, 18.0f, dz));
                }
                else
                {
                    _1650 = 0.0f;
                }
                float creaseAA = _1650;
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
                int2 ambTap_2 = clamp(baseAmb + _1718[i], int2(0, 0), ambLimit);
                int2 fullTap_2 = clamp(int2(floor((float2(ambTap_2) + 0.5f.xx) * ambScale)), int2(0, 0), limit);
                float2 fullCenter_1 = float2(fullTap_2) + 0.5f.xx;
                float2 delta_1 = fullCenter_1 - pCenter;
                float uDist_2 = clamp(1.0f - (length(delta_1) / rOuter), 0.0f, 1.0f);
                if (uDist_2 <= 0.0f)
                {
                    continue;
                }
                int2 param_48 = fullTap_2;
                bool param_49 = hasLift;
                bool param_50 = hasSimMask;
                SurfaceSample tap_1 = surfaceSampleAt(param_48, param_49, param_50);
                if (tap_1.cls < 0)
                {
                    continue;
                }
                float localTol_1 = tolerance + (22.0f * smoothstep(0.100000001490116119384765625f, 0.64999997615814208984375f, min(here.soft, tap_1.soft)));
                SurfaceSample param_51 = here;
                SurfaceSample param_52 = tap_1;
                bool param_53 = isPlanar;
                float3 param_54 = nLot;
                float2 param_55 = delta_1;
                float param_56 = scale;
                float param_57 = localTol_1;
                float dz_1 = effectiveDepthDelta(param_51, param_52, param_53, param_54, param_55, param_56, param_57);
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
        bool3 _1852 = ((here.z - maxTapZ) > (2.5f * tolerance)).xxx;
        float3 fallbackCol = float3(_1852.x ? brightColor.x : bestColor.x, _1852.y ? brightColor.y : bestColor.y, _1852.z ? brightColor.z : bestColor.z);
        float3 _1857;
        if (weight > 9.9999997473787516355514526367188e-05f)
        {
            _1857 = total / weight.xxx;
        }
        else
        {
            _1857 = fallbackCol;
        }
        float3 resolved = _1857;
        float3 param_58 = resolved;
        int2 param_59 = pixel;
        int param_60 = here.cls;
        float3 _1874 = ditherOut(param_58, param_59, param_60);
        color = float4(_1874, 1.0f);
        return;
    }
    int2 param_61 = pixel;
    bool param_62 = hasLift;
    bool param_63 = hasSimMask;
    SurfaceSample here_1 = surfaceSampleAt(param_61, param_62, param_63);
    if (here_1.cls < 0)
    {
        color = float4(0.5f, 0.5f, 0.5f, 1.0f);
        return;
    }
    int gIdx = 0;
    SurfaceSample grid[9];
    SurfaceSample _1922;
    for (int y_2 = -1; y_2 <= 1; y_2++)
    {
        for (int x_2 = -1; x_2 <= 1; x_2++)
        {
            int _1915 = gIdx;
            gIdx = _1915 + 1;
            if ((x_2 == 0) && (y_2 == 0))
            {
                _1922 = here_1;
            }
            else
            {
                int2 param_64 = clamp(pixel + int2(x_2, y_2), int2(0, 0), limit);
                bool param_65 = hasLift;
                bool param_66 = hasSimMask;
                _1922 = surfaceSampleAt(param_64, param_65, param_66);
            }
            grid[_1915] = _1922;
        }
    }
    int _1950;
    if (here_1.cls == 0)
    {
        _1950 = max(1, int(ceil(scale * 1.14999997615814208984375f)));
    }
    else
    {
        _1950 = 1;
    }
    int pStep1 = _1950;
    bool _1963;
    float3 nLot_1;
    if (pStep1 == 1)
    {
        SurfaceSample param_67 = here_1;
        SurfaceSample param_68 = grid[3];
        SurfaceSample param_69 = grid[5];
        SurfaceSample param_70 = grid[1];
        SurfaceSample param_71 = grid[7];
        float param_72 = scale;
        float param_73 = 1.0f;
        float3 param_74;
        bool _1987 = reconstructPlane(param_67, param_68, param_69, param_70, param_71, param_72, param_73, param_74);
        nLot_1 = param_74;
        _1963 = _1987;
    }
    else
    {
        int2 param_75 = clamp(pixel + int2(-pStep1, 0), int2(0, 0), limit);
        bool param_76 = hasLift;
        bool param_77 = hasSimMask;
        int2 param_78 = clamp(pixel + int2(pStep1, 0), int2(0, 0), limit);
        bool param_79 = hasLift;
        bool param_80 = hasSimMask;
        int2 param_81 = clamp(pixel + int2(0, -pStep1), int2(0, 0), limit);
        bool param_82 = hasLift;
        bool param_83 = hasSimMask;
        int2 param_84 = clamp(pixel + int2(0, pStep1), int2(0, 0), limit);
        bool param_85 = hasLift;
        bool param_86 = hasSimMask;
        SurfaceSample param_87 = here_1;
        SurfaceSample param_88 = surfaceSampleAt(param_75, param_76, param_77);
        SurfaceSample param_89 = surfaceSampleAt(param_78, param_79, param_80);
        SurfaceSample param_90 = surfaceSampleAt(param_81, param_82, param_83);
        SurfaceSample param_91 = surfaceSampleAt(param_84, param_85, param_86);
        float param_92 = scale;
        float param_93 = float(pStep1);
        float3 param_94;
        bool _2052 = reconstructPlane(param_87, param_88, param_89, param_90, param_91, param_92, param_93, param_94);
        nLot_1 = param_94;
        _1963 = _2052;
    }
    bool isPlanar_1 = _1963;
    float _2059;
    if (here_1.cls == 0)
    {
        _2059 = max(tolerance * 2.099999904632568359375f, 9.5f);
    }
    else
    {
        _2059 = tolerance;
    }
    float baseTol1 = _2059;
    gIdx = 0;
    for (int y_3 = -1; y_3 <= 1; y_3++)
    {
        for (int x_3 = -1; x_3 <= 1; x_3++)
        {
            int2 tapPx = clamp(pixel + int2(x_3, y_3), int2(0, 0), limit);
            int _2095 = gIdx;
            gIdx = _2095 + 1;
            SurfaceSample tap_2 = grid[_2095];
            if (tap_2.cls < 0)
            {
                continue;
            }
            float localTol_2 = baseTol1 + (22.0f * smoothstep(0.100000001490116119384765625f, 0.64999997615814208984375f, min(here_1.soft, tap_2.soft)));
            SurfaceSample param_95 = here_1;
            SurfaceSample param_96 = tap_2;
            bool param_97 = isPlanar_1;
            float3 param_98 = nLot_1;
            float2 param_99 = float2(float(x_3), float(y_3));
            float param_100 = scale;
            float param_101 = localTol_2;
            float dz_2 = effectiveDepthDelta(param_95, param_96, param_97, param_98, param_99, param_100, param_101);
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
            float d2 = float((_2197[i_1].x * _2197[i_1].x) + (_2197[i_1].y * _2197[i_1].y));
            float outerSpatial = outerFade * exp((-d2) / 3.400000095367431640625f);
            int2 tapPx_1 = clamp(pixel + _2197[i_1], int2(0, 0), limit);
            int2 param_102 = tapPx_1;
            bool param_103 = hasLift;
            bool param_104 = hasSimMask;
            SurfaceSample tap_3 = surfaceSampleAt(param_102, param_103, param_104);
            if (tap_3.cls < 0)
            {
                continue;
            }
            float localTol_3 = baseTol1 + (22.0f * smoothstep(0.100000001490116119384765625f, 0.64999997615814208984375f, min(here_1.soft, tap_3.soft)));
            SurfaceSample param_105 = here_1;
            SurfaceSample param_106 = tap_3;
            bool param_107 = isPlanar_1;
            float3 param_108 = nLot_1;
            float2 param_109 = float2(_2197[i_1]);
            float param_110 = scale;
            float param_111 = localTol_3;
            float dz_3 = effectiveDepthDelta(param_105, param_106, param_107, param_108, param_109, param_110, param_111);
            float w_3 = exp((-dz_3) / localTol_3) * outerSpatial;
            total += (ambientMap.Load(int3(tapPx_1, 0)).xyz * w_3);
            weight += w_3;
        }
    }
    float3 _2304;
    if (weight > 9.9999997473787516355514526367188e-05f)
    {
        _2304 = total / weight.xxx;
    }
    else
    {
        _2304 = ambientMap.Load(int3(pixel, 0)).xyz;
    }
    float3 outCol = _2304;
    float3 param_112 = outCol;
    int2 param_113 = pixel;
    int param_114 = here_1.cls;
    float3 _2325 = ditherOut(param_112, param_113, param_114);
    color = float4(_2325, 1.0f);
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
