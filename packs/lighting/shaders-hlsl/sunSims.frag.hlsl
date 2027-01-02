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
    uint4 ambient_casterRows[64] : packoffset(c12);
    float4 ambient_skyExtra : packoffset(c76);
    float4 ambient_shadowView : packoffset(c77);
    float4 ambient_dynShadowBounds : packoffset(c78);
    float4 ambient_voxShadowBounds : packoffset(c79);
    float4 ambient_roofShadowBounds : packoffset(c80);
    float4 ambient_casterZBounds : packoffset(c81);
    float4 ambient_sceneryShadowView : packoffset(c82);
    float4 ambient_previousView : packoffset(c83);
    uint4 ambient_rayRows[64] : packoffset(c84);
};

Texture2D<float4> worldDepthMap : register(t2, space2);
SamplerState _worldDepthMap_sampler : register(s2, space2);
Texture2D<float4> worldBackDepthMap : register(t3, space2);
SamplerState _worldBackDepthMap_sampler : register(s3, space2);
Texture2D<float4> indoorMap : register(t4, space2);
SamplerState _indoorMap_sampler : register(s4, space2);
Texture2D<float4> staticSunMap : register(t0, space2);
SamplerState _staticSunMap_sampler : register(s0, space2);
Texture2D<float4> surfaceMap : register(t1, space2);
SamplerState _surfaceMap_sampler : register(s1, space2);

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

float4 bytesFromTarget(float4 v)
{
    return float4(lerp(v.xyz * 12.9200000762939453125f, (pow(max(v.xyz, 9.9999999747524270787835121154785e-07f.xxx), 0.4166666567325592041015625f.xxx) * 1.05499994754791259765625f) - 0.054999999701976776123046875f.xxx, step(0.003130800090730190277099609375f.xxx, v.xyz)), v.w);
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

float3 unpackSunSurface(float4 surface, float2 pixel, out float start, out float guard)
{
    float2 scene = ((pixel - ambient_view.xy) / ambient_view.z.xx) - ambient_frame.xy;
    float across = scene.x / 32.0f;
    float down = (scene.y + (40.0f * surface.x)) / 16.0f;
    guard = floor(surface.w / 32.0f) * 0.009841269813477993011474609375f;
    start = mod(surface.w, 32.0f) * 0.02096774242818355560302734375f;
    return float3((float2(down + across, down - across) * 0.5f) + surface.yz, surface.x);
}

float2 sceneOf(float3 q)
{
    return float2(32.0f * (q.x - q.y), (16.0f * (q.x + q.y)) - (40.0f * q.z)) + ambient_frame.xy;
}

int2 casterCell(float2 pixel, float2 size)
{
    return clamp(int2(pixel * (float2(128.0f, 64.0f) / size)), int2(0, 0), int2(127, 63));
}

int storyCount()
{
    uint _830_dummy_parameter;
    int2 size = int2(spvTextureSize(indoorMap, uint(0), _830_dummy_parameter));
    float _840;
    if ((int(ambient_clouds.z + 0.5f) & 1) == 0)
    {
        _840 = ambient_drift.w;
    }
    else
    {
        _840 = ambient_drift.z;
    }
    float depth = _840;
    int _853;
    if (depth > 0.5f)
    {
        _853 = int(depth + 0.5f) + (2 * int(ambient_frame.w + 0.5f));
    }
    else
    {
        _853 = size.x;
    }
    int band = _853;
    int _873;
    if (size.x <= 1)
    {
        _873 = 2;
    }
    else
    {
        _873 = max(1, (size.y / (2 * band)));
    }
    return _873;
}

void clipAxisSlab(float orig, float dir, float lo, float hi, inout float tEnter, inout float tExit)
{
    if (abs(dir) < 9.9999999747524270787835121154785e-07f)
    {
        if ((orig < lo) || (orig > hi))
        {
            tEnter = 1000000.0f;
            tExit = -1000000.0f;
        }
        return;
    }
    float invD = 1.0f / dir;
    float a = (lo - orig) * invD;
    float b = (hi - orig) * invD;
    tEnter = max(tEnter, min(a, b));
    tExit = min(tExit, max(a, b));
}

float rayStepOf(float relT, float dtBase, float sCap, float relTCap)
{
    if (relT <= 0.0f)
    {
        return 0.0f;
    }
    float _293;
    if (relT <= relTCap)
    {
        _293 = log(1.0f + ((0.03599999845027923583984375f * relT) / dtBase)) / 0.03599999845027923583984375f;
    }
    else
    {
        _293 = sCap + ((relT - relTCap) / 0.20000000298023223876953125f);
    }
    return _293;
}

float rayRelT(float s, float dtBase, float sCap, float relTCap)
{
    float _262;
    if (s <= sCap)
    {
        _262 = (dtBase / 0.03599999845027923583984375f) * (exp(0.03599999845027923583984375f * s) - 1.0f);
    }
    else
    {
        _262 = relTCap + (0.20000000298023223876953125f * (s - sCap));
    }
    return _262;
}

bool coversCaster(float2 pixel, float2 size)
{
    float2 param = pixel;
    float2 param_1 = size;
    int2 cell = casterCell(param, param_1);
    return (ambient_casterRows[cell.y][cell.x >> 5] & (1u << uint(cell.x & 31))) != 0u;
}

float4 simSpanOcc(float4 wFront, float4 wBack, float kMin, float kMax, float pad, float soft)
{
    float4 valid = step(wFront, 0.99989998340606689453125f.xxxx) * step(9.9999997473787516355514526367188e-05f.xxxx, wBack);
    float4 fKey = (0.62000000476837158203125f.xxxx - wFront) / 0.0030000000260770320892333984375f.xxxx;
    float4 bKey = (0.62000000476837158203125f.xxxx - wBack) / 0.0030000000260770320892333984375f.xxxx;
    float4 apart = step(1.60000002384185791015625f.xxxx, fKey - bKey);
    float4 nearBack = lerp(bKey, fKey - 0.699999988079071044921875f.xxxx, apart);
    float4 farFront = lerp(fKey, bKey + 0.699999988079071044921875f.xxxx, apart);
    float4 nearSpan = smoothstep((-pad).xxxx, soft.xxxx, fKey - kMin.xxxx) * smoothstep((-pad).xxxx, soft.xxxx, kMax.xxxx - nearBack);
    float4 farSpan = smoothstep((-pad).xxxx, soft.xxxx, farFront - kMin.xxxx) * smoothstep((-pad).xxxx, soft.xxxx, kMax.xxxx - bKey);
    return valid * max(nearSpan, farSpan);
}

float dynamicSimOccInterval(float2 wp, float2 wSize, float kMin, float kMax, float pad)
{
    bool _501 = any(bool2(wp.x < 0.5f.xx.x, wp.y < 0.5f.xx.y));
    bool _511;
    if (!_501)
    {
        float2 _508 = wSize - 0.5f.xx;
        _511 = any(bool2(wp.x >= _508.x, wp.y >= _508.y));
    }
    else
    {
        _511 = _501;
    }
    if (_511)
    {
        return 0.0f;
    }
    float2 uv = wp / wSize;
    float4 wFront = worldDepthMap.GatherRed(_worldDepthMap_sampler, uv);
    if (min(min(wFront.x, wFront.y), min(wFront.z, wFront.w)) >= 0.99989998340606689453125f)
    {
        return 0.0f;
    }
    float4 wBack = worldBackDepthMap.GatherRed(_worldBackDepthMap_sampler, uv);
    float4 param = wFront;
    float4 param_1 = wBack;
    float param_2 = kMin;
    float param_3 = kMax;
    float param_4 = pad;
    float param_5 = 0.0500000007450580596923828125f;
    float4 inSim = simSpanOcc(param, param_1, param_2, param_3, param_4, param_5);
    float2 f = frac(wp - 0.5f.xx);
    return lerp(lerp(inSim.w, inSim.z, f.x), lerp(inSim.x, inSim.y, f.x), f.y);
}

void stepSimCone2(float3 qMid, float3 dQ, float pad, float rPx, float2 simOffUnit, float distFade, float2 wSize, inout float2 simLaneLit)
{
    if (ambient_shadowView.w <= 0.5f)
    {
        return;
    }
    float2 sceneMid = float2(32.0f * (qMid.x - qMid.y), (16.0f * (qMid.x + qMid.y)) - (40.0f * qMid.z)) + ambient_frame.xy;
    float2 wpMid = ambient_shadowView.xy + (sceneMid * ambient_shadowView.z);
    float rBound = (0.64999997615814208984375f * rPx) + 2.0f;
    bool _636 = wpMid.x < (ambient_dynShadowBounds.x - rBound);
    bool _647;
    if (!_636)
    {
        _647 = wpMid.y < (ambient_dynShadowBounds.y - rBound);
    }
    else
    {
        _647 = _636;
    }
    bool _658;
    if (!_647)
    {
        _658 = wpMid.x > (ambient_dynShadowBounds.z + rBound);
    }
    else
    {
        _658 = _647;
    }
    bool _669;
    if (!_658)
    {
        _669 = wpMid.y > (ambient_dynShadowBounds.w + rBound);
    }
    else
    {
        _669 = _658;
    }
    if (_669)
    {
        return;
    }
    bool _677 = any(bool2(wpMid.x < (-3.0f).xx.x, wpMid.y < (-3.0f).xx.y));
    bool _688;
    if (!_677)
    {
        float2 _685 = wSize + 3.0f.xx;
        _688 = any(bool2(wpMid.x >= _685.x, wpMid.y >= _685.y));
    }
    else
    {
        _688 = _677;
    }
    if (_688)
    {
        return;
    }
    float2 param = wpMid;
    float2 param_1 = wSize;
    if (!coversCaster(param, param_1))
    {
        return;
    }
    float kMid = (qMid.x + qMid.y) + (0.800000011920928955078125f * qMid.z);
    float dkHalf = 0.5f * abs((dQ.x + dQ.y) + (0.800000011920928955078125f * dQ.z));
    float kMin = kMid - dkHalf;
    float kMax = kMid + dkHalf;
    if (rPx <= 0.75f)
    {
        if (max(simLaneLit.x, simLaneLit.y) > 0.006000000052154064178466796875f)
        {
            float2 param_2 = wpMid;
            float2 param_3 = wSize;
            float param_4 = kMin;
            float param_5 = kMax;
            float param_6 = pad;
            float occ = dynamicSimOccInterval(param_2, param_3, param_4, param_5, param_6) * distFade;
            simLaneLit = min(simLaneLit, (1.0f - occ).xx);
        }
        return;
    }
    float2 off = simOffUnit * (0.579999983310699462890625f * rPx);
    if (simLaneLit.x > 0.006000000052154064178466796875f)
    {
        float2 param_7 = wpMid - off;
        float2 param_8 = wSize;
        float param_9 = kMin;
        float param_10 = kMax;
        float param_11 = pad;
        float occ0 = dynamicSimOccInterval(param_7, param_8, param_9, param_10, param_11) * distFade;
        simLaneLit.x = min(simLaneLit.x, 1.0f - occ0);
    }
    if (simLaneLit.y > 0.006000000052154064178466796875f)
    {
        float2 param_12 = wpMid + off;
        float2 param_13 = wSize;
        float param_14 = kMin;
        float param_15 = kMax;
        float param_16 = pad;
        float occ1 = dynamicSimOccInterval(param_12, param_13, param_14, param_15, param_16) * distFade;
        simLaneLit.y = min(simLaneLit.y, 1.0f - occ1);
    }
}

float2 simShadow(float3 here, float start, float guard, float phase, float angle)
{
    float3 sunDir = ambient_sunLot.xyz;
    float2 sunProj = float2(32.0f * (sunDir.x - sunDir.y), (16.0f * (sunDir.x + sunDir.y)) - (40.0f * sunDir.z));
    uint _912_dummy_parameter;
    float2 wSize = float2(int2(spvTextureSize(worldDepthMap, uint(0), _912_dummy_parameter)));
    float3 param = here;
    float2 origin = ambient_shadowView.xy + (sceneOf(param) * ambient_shadowView.z);
    float2 param_1 = origin;
    float2 param_2 = wSize;
    int2 cell = casterCell(param_1, param_2);
    if ((ambient_rayRows[cell.y][cell.x >> 5] & (1u << uint(cell.x & 31))) == 0u)
    {
        return float2(1.0f, 0.0f);
    }
    float storyTop = float(storyCount()) * 2.9500000476837158203125f;
    float maxReach = ambient_sunLot.w + 0.20000000298023223876953125f;
    float maxT = min(maxReach, max(10.5f, storyTop + 4.599999904632568359375f) / max(sunDir.z, 0.14000000059604644775390625f));
    float wScale = max(ambient_shadowView.z, 0.5f);
    float2 direction = sunProj * ambient_shadowView.z;
    float pad = ((1.60000002384185791015625f * wScale) + (0.25f * length(direction))) + 4.0f;
    float enter = max(start, guard - 0.180000007152557373046875f);
    float leave = min(maxT, (storyTop + 2.650000095367431640625f) / max(sunDir.z, 9.9999997473787516355514526367188e-05f));
    float param_3 = origin.x;
    float param_4 = direction.x;
    float param_5 = ambient_dynShadowBounds.x - pad;
    float param_6 = ambient_dynShadowBounds.z + pad;
    float param_7 = enter;
    float param_8 = leave;
    clipAxisSlab(param_3, param_4, param_5, param_6, param_7, param_8);
    enter = param_7;
    leave = param_8;
    float param_9 = origin.y;
    float param_10 = direction.y;
    float param_11 = ambient_dynShadowBounds.y - pad;
    float param_12 = ambient_dynShadowBounds.w + pad;
    float param_13 = enter;
    float param_14 = leave;
    clipAxisSlab(param_9, param_10, param_11, param_12, param_13, param_14);
    enter = param_13;
    leave = param_14;
    if (enter > leave)
    {
        return float2(1.0f, 0.0f);
    }
    float projLen = length(sunProj);
    float2 _1065;
    if (projLen > 0.001000000047497451305389404296875f)
    {
        _1065 = sunProj / projLen.xx;
    }
    else
    {
        _1065 = float2(1.0f, 0.0f);
    }
    float2 along = _1065;
    float2 offset = normalize((float2(-along.y, along.x) * cos(angle * 6.283185482025146484375f)) + (along * (0.3499999940395355224609375f * sin(angle * 6.283185482025146484375f))));
    float dtBase = clamp(1.32000005245208740234375f / max(projLen, 20.0f), 0.048000000417232513427734375f, 0.0579999983310699462890625f);
    float sCap = log(0.20000000298023223876953125f / dtBase) / 0.03599999845027923583984375f;
    float relTCap = (0.20000000298023223876953125f - dtBase) / 0.03599999845027923583984375f;
    float param_15 = enter - start;
    float param_16 = dtBase;
    float param_17 = sCap;
    float param_18 = relTCap;
    int first = max(0, int(floor(rayStepOf(param_15, param_16, param_17, param_18))));
    float param_19 = leave - start;
    float param_20 = dtBase;
    float param_21 = sCap;
    float param_22 = relTCap;
    int last = min(168, (int(ceil(rayStepOf(param_19, param_20, param_21, param_22))) + 1));
    float2 lanes = 1.0f.xx;
    float blockedT = 0.0f;
    float blocked = 0.0f;
    float param_23 = float(first);
    float param_24 = dtBase;
    float param_25 = sCap;
    float param_26 = relTCap;
    float t = start + rayRelT(param_23, param_24, param_25, param_26);
    float _1225;
    for (int i = first; (i < last) && (t < leave); i++)
    {
        float param_27 = float(i + 1);
        float param_28 = dtBase;
        float param_29 = sCap;
        float param_30 = relTCap;
        float tNext = min(start + rayRelT(param_27, param_28, param_29, param_30), leave);
        float param_31 = float(i) + phase;
        float param_32 = dtBase;
        float param_33 = sCap;
        float param_34 = relTCap;
        float tMid = min(start + rayRelT(param_31, param_32, param_33, param_34), leave);
        if (tMid >= guard)
        {
            float reachFade = 1.0f - smoothstep(maxReach * 0.86000001430511474609375f, maxReach, tMid);
            if (guard <= 0.0f)
            {
                _1225 = reachFade;
            }
            else
            {
                _1225 = (smoothstep(guard, guard + 0.2199999988079071044921875f, tMid) * reachFade) * smoothstep(0.0f, dtBase * 1.14999997615814208984375f, tMid - start);
            }
            float gate = _1225;
            float radius = clamp(0.3499999940395355224609375f + (0.4799999892711639404296875f * tMid), 0.3499999940395355224609375f, 2.599999904632568359375f) * wScale;
            float before = lanes.x + lanes.y;
            float3 param_35 = here + (sunDir * tMid);
            float3 param_36 = sunDir * (tNext - t);
            float param_37 = 0.180000007152557373046875f + (0.0199999995529651641845703125f * radius);
            float param_38 = radius;
            float2 param_39 = offset;
            float param_40 = gate;
            float2 param_41 = wSize;
            float2 param_42 = lanes;
            stepSimCone2(param_35, param_36, param_37, param_38, param_39, param_40, param_41, param_42);
            lanes = param_42;
            float added = 0.5f * ((before - lanes.x) - lanes.y);
            blockedT += (added * tMid);
            blocked += added;
            if (max(lanes.x, lanes.y) <= 0.004999999888241291046142578125f)
            {
                break;
            }
        }
        t = tNext;
    }
    float _1329;
    if (blocked > 9.9999997473787516355514526367188e-05f)
    {
        _1329 = blockedT / blocked;
    }
    else
    {
        _1329 = 0.0f;
    }
    return float2(0.5f * (lanes.x + lanes.y), _1329);
}

void frag_main()
{
    int2 texel = int2(gl_FragCoord.xy);
    float4 param = staticSunMap.Load(int3(texel, 0));
    float4 cached = bytesFromTarget(param);
    float4 surface = surfaceMap.Load(int3(texel, 0));
    float march = cached.z;
    color = float4(cached.xy, cached.x, cached.w);
    bool _1379 = (surface.w < 0.0f) || (march <= 0.004999999888241291046142578125f);
    bool _1386;
    if (!_1379)
    {
        _1386 = ambient_shadowView.w <= 0.5f;
    }
    else
    {
        _1386 = _1379;
    }
    bool _1395;
    if (!_1386)
    {
        _1395 = ambient_dynShadowBounds.x > ambient_dynShadowBounds.z;
    }
    else
    {
        _1395 = _1386;
    }
    if (_1395)
    {
        return;
    }
    float _1404;
    if (ambient_extent.w > 0.5f)
    {
        _1404 = ambient_extent.w;
    }
    else
    {
        _1404 = 1.0f;
    }
    float scale = _1404;
    int2 limit = max((int2(ambient_extent.xy) - int2(1, 1)), int2(0, 0));
    float2 param_1 = float2(texel);
    float param_2 = scale;
    float2 pixel = float2(clamp(int2(floor(termPixel(param_1, param_2))), int2(0, 0), limit)) + 0.5f.xx;
    float4 param_3 = surface;
    float2 param_4 = pixel;
    float param_5;
    float param_6;
    float3 _1442 = unpackSunSurface(param_3, param_4, param_5, param_6);
    float start = param_5;
    float guard = param_6;
    float3 here = _1442;
    float2 cell = float2(texel) - floor(floor(ambient_view.xy + 0.5f.xx) / scale.xx);
    float phase = frac(52.98291778564453125f * frac(dot(cell, float2(0.067110560834407806396484375f, 0.005837149918079376220703125f))));
    float angle = frac(52.98291778564453125f * frac(dot(cell + float2(17.0f, 31.0f), float2(0.067110560834407806396484375f, 0.005837149918079376220703125f))));
    float3 param_7 = here;
    float param_8 = start;
    float param_9 = guard;
    float param_10 = phase;
    float param_11 = angle;
    float2 sim = simShadow(param_7, param_8, param_9, param_10, param_11);
    if (sim.x >= march)
    {
        return;
    }
    float lit = min(cached.x, sim.x);
    float simT = clamp(sim.y / 7.5f, 0.039999999105930328369140625f, 1.0f);
    float added = max(0.0f, cached.x - lit);
    float _1522;
    if (cached.w > simT)
    {
        _1522 = added;
    }
    else
    {
        _1522 = 1.0f - cached.x;
    }
    float houseWeight = _1522;
    float _1536;
    if (cached.w > simT)
    {
        _1536 = 1.0f - sim.x;
    }
    else
    {
        _1536 = added;
    }
    float simWeight = _1536;
    float weight = houseWeight + simWeight;
    float _1560;
    if (weight > 9.9999997473787516355514526367188e-05f)
    {
        _1560 = clamp(((houseWeight * cached.w) + (simWeight * simT)) / weight, 0.039999999105930328369140625f, 1.0f);
    }
    else
    {
        _1560 = cached.w;
    }
    color = float4(lit, cached.y * (sim.x / march), lit, _1560);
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
