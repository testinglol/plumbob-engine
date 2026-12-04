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
Texture2D<float4> groundMap : register(t1, space2);
SamplerState _groundMap_sampler : register(s1, space2);
Texture2D<float4> indoorMap : register(t2, space2);
SamplerState _indoorMap_sampler : register(s2, space2);
Texture2D<float4> overheadMap : register(t4, space2);
SamplerState _overheadMap_sampler : register(s4, space2);
Texture2D<float4> voxelMap : register(t7, space2);
SamplerState _voxelMap_sampler : register(s7, space2);
Texture2D<float4> worldDepthMap : register(t5, space2);
SamplerState _worldDepthMap_sampler : register(s5, space2);
Texture2D<float4> worldBackDepthMap : register(t6, space2);
SamplerState _worldBackDepthMap_sampler : register(s6, space2);
Texture2D<float4> sceneryDepthMap : register(t9, space2);
SamplerState _sceneryDepthMap_sampler : register(s9, space2);
Texture2D<float4> liftMap : register(t3, space2);
SamplerState _liftMap_sampler : register(s3, space2);
Texture2D<float4> simMaskMap : register(t8, space2);
SamplerState _simMaskMap_sampler : register(s8, space2);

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

float4 positionAt(float2 pixel)
{
    int2 ip = clamp(int2(floor(pixel)), int2(0, 0), max((int2(ambient_extent.xy) - int2(1, 1)), int2(0, 0)));
    float2 scene = ((float2(ip) + 0.5f.xx) - ambient_view.xy) / ambient_view.z.xx;
    float depth = depthMap.Load(int3(ip, 0)).x;
    if (depth < 1.0f)
    {
        return float4(scene, ((0.62000000476837158203125f - depth) / 0.0030000000260770320892333984375f) * 27.7128124237060546875f, 0.0f);
    }
    float ground = groundMap.Load(int3(ip, 0)).x;
    if (ground < 1.0f)
    {
        return float4(scene, (((0.62000000476837158203125f - ground) / 0.0030000000260770320892333984375f) + ambient_view.w) * 27.7128124237060546875f, 0.5f);
    }
    return float4(scene, -100000.0f, 1.0f);
}

int indoorBandH(int2 size)
{
    if (size.x <= 1)
    {
        return max(1, (size.y / 10));
    }
    int orient = int(ambient_clouds.z + 0.5f);
    int _506;
    if ((orient & 1) == 0)
    {
        _506 = int(ambient_drift.w + 0.5f);
    }
    else
    {
        _506 = int(ambient_drift.z + 0.5f);
    }
    int hTiles = _506;
    int margin = int(ambient_frame.w + 0.5f);
    int _527;
    if (hTiles > 0)
    {
        _527 = hTiles + (2 * margin);
    }
    else
    {
        _527 = size.x;
    }
    return _527;
}

int indoorStories()
{
    uint _545_dummy_parameter;
    int2 size = int2(spvTextureSize(indoorMap, uint(0), _545_dummy_parameter));
    int2 param = size;
    int bandH = indoorBandH(param);
    return max(1, (size.y / max(1, (5 * bandH))));
}

float3 lotPoint(float2 scene, float key, bool terrain, float2 frame)
{
    float2 local = scene - frame;
    float _277;
    if (terrain)
    {
        _277 = ((16.0f * key) - local.y) / 40.0f;
    }
    else
    {
        _277 = ((16.0f * key) - local.y) / 52.799999237060546875f;
    }
    float h = _277;
    float _301;
    if (terrain)
    {
        _301 = key;
    }
    else
    {
        _301 = key - (0.800000011920928955078125f * h);
    }
    float s = _301;
    float u = local.x / 32.0f;
    return float3(0.5f * (s + u), 0.5f * (s - u), h);
}

float groundAt(float2 pixel)
{
    int2 ip = clamp(int2(floor(pixel)), int2(0, 0), max((int2(ambient_extent.xy) - int2(1, 1)), int2(0, 0)));
    float ground = groundMap.Load(int3(ip, 0)).x;
    float _471;
    if (ground < 1.0f)
    {
        _471 = (((0.62000000476837158203125f - ground) / 0.0030000000260770320892333984375f) + ambient_view.w) * 27.7128124237060546875f;
    }
    else
    {
        _471 = -100000.0f;
    }
    return _471;
}

float terrainBaseClamped(float2 _point, float fallback)
{
    float2 size = ambient_drift.zw;
    bool _1082 = size.x <= 0.0f;
    bool _1089;
    if (!_1082)
    {
        _1089 = size.y <= 0.0f;
    }
    else
    {
        _1089 = _1082;
    }
    if (_1089)
    {
        return fallback;
    }
    int orientation = int(ambient_clouds.z + 0.5f);
    float2 _1102;
    if (orientation == 1)
    {
        _1102 = float2(_point.y, size.y - _point.x);
    }
    else
    {
        float2 _1116;
        if (orientation == 2)
        {
            _1116 = size - _point;
        }
        else
        {
            float2 _1125;
            if (orientation == 3)
            {
                _1125 = float2(size.x - _point.y, _point.x);
            }
            else
            {
                _1125 = _point;
            }
            _1116 = _1125;
        }
        _1102 = _1116;
    }
    float2 source = _1102;
    uint _1144_dummy_parameter;
    int2 mapSize = int2(spvTextureSize(overheadMap, uint(0), _1144_dummy_parameter));
    bool _1151 = mapSize.y >= (mapSize.x * 2);
    bool _1157;
    if (_1151)
    {
        _1157 = mapSize.x > 1;
    }
    else
    {
        _1157 = _1151;
    }
    int2 _1158;
    if (_1157)
    {
        _1158 = int2(mapSize.x, mapSize.x);
    }
    else
    {
        _1158 = mapSize;
    }
    int2 baseSize = _1158;
    if (baseSize.x <= 1)
    {
        return fallback;
    }
    float2 clamped = clamp(source, 0.0f.xx, max(size - 0.001000000047497451305389404296875f.xx, 0.0f.xx));
    float2 texelsPerTile = float2(baseSize) / max(size, 1.0f.xx);
    int2 at = clamp(int2(floor(clamped * texelsPerTile)), int2(0, 0), baseSize - int2(1, 1));
    int4 data = int4((overheadMap.Load(int3(at, 0)) * 255.0f) + 0.5f.xxxx);
    if (data.w == 0)
    {
        return fallback;
    }
    return float(((data.y * 256) + data.z) - 32768) / 256.0f;
}

float terrainBaseAt(float2 _point, float fallback)
{
    float2 size = ambient_drift.zw;
    int orientation = int(ambient_clouds.z + 0.5f);
    float2 _942;
    if (orientation == 1)
    {
        _942 = float2(_point.y, size.y - _point.x);
    }
    else
    {
        float2 _956;
        if (orientation == 2)
        {
            _956 = size - _point;
        }
        else
        {
            float2 _965;
            if (orientation == 3)
            {
                _965 = float2(size.x - _point.y, _point.x);
            }
            else
            {
                _965 = _point;
            }
            _956 = _965;
        }
        _942 = _956;
    }
    float2 source = _942;
    bool _984 = any(bool2(source.x < 0.0f.xx.x, source.y < 0.0f.xx.y));
    bool _992;
    if (!_984)
    {
        _992 = any(bool2(source.x >= size.x, source.y >= size.y));
    }
    else
    {
        _992 = _984;
    }
    if (_992)
    {
        return fallback;
    }
    uint _1001_dummy_parameter;
    int2 mapSize = int2(spvTextureSize(overheadMap, uint(0), _1001_dummy_parameter));
    bool _1008 = mapSize.y >= (mapSize.x * 2);
    bool _1014;
    if (_1008)
    {
        _1014 = mapSize.x > 1;
    }
    else
    {
        _1014 = _1008;
    }
    int2 _1015;
    if (_1014)
    {
        _1015 = int2(mapSize.x, mapSize.x);
    }
    else
    {
        _1015 = mapSize;
    }
    int2 baseSize = _1015;
    float2 texelsPerTile = float2(baseSize) / max(size, 1.0f.xx);
    int2 at = int2(floor(source * texelsPerTile));
    if (any(bool2(at.x >= baseSize.x, at.y >= baseSize.y)))
    {
        return fallback;
    }
    int4 data = int4((overheadMap.Load(int3(at, 0)) * 255.0f) + 0.5f.xxxx);
    if (data.w == 0)
    {
        return fallback;
    }
    return float(((data.y * 256) + data.z) - 32768) / 256.0f;
}

float riseAt(float2 pixel, float z)
{
    float2 param = pixel;
    float ground = groundAt(param);
    float2 param_1 = pixel + float2(0.0f, 4.0f);
    float below = groundAt(param_1);
    if ((ground < (-10000.0f)) || (below < (-10000.0f)))
    {
        return 0.0f;
    }
    float slope = ((below - ground) * ambient_view.z) / 4.0f;
    float _2811;
    if (slope > 0.100000001490116119384765625f)
    {
        _2811 = max(0.0f, (z - ground) / ((slope * 4.0f) / 3.0f));
    }
    else
    {
        _2811 = 0.0f;
    }
    return _2811;
}

int maskCatFast(int2 at, int cat, int row, int2 size, int bandH, int stories)
{
    bool _565 = (row < 0) || (row >= stories);
    bool _572;
    if (!_565)
    {
        _572 = at.x < 0;
    }
    else
    {
        _572 = _565;
    }
    bool _579;
    if (!_572)
    {
        _579 = at.y < 0;
    }
    else
    {
        _579 = _572;
    }
    bool _588;
    if (!_579)
    {
        _588 = at.x >= size.x;
    }
    else
    {
        _588 = _579;
    }
    bool _596;
    if (!_588)
    {
        _596 = at.y >= bandH;
    }
    else
    {
        _596 = _588;
    }
    if (_596)
    {
        return 0;
    }
    int band = (cat * stories) + row;
    bool _607 = band < 0;
    bool _618;
    if (!_607)
    {
        _618 = ((band + 1) * bandH) > size.y;
    }
    else
    {
        _618 = _607;
    }
    if (_618)
    {
        return 0;
    }
    return int((indoorMap.Load(int3(int2(at.x, at.y + (band * bandH)), 0)).x * 255.0f) + 0.5f);
}

int maskCatAt(int2 at, int cat, int row)
{
    uint _644_dummy_parameter;
    int2 size = int2(spvTextureSize(indoorMap, uint(0), _644_dummy_parameter));
    int2 param = size;
    int bandH = indoorBandH(param);
    int stories = max(1, (size.y / max(1, (5 * bandH))));
    int2 param_1 = at;
    int param_2 = cat;
    int param_3 = row;
    int2 param_4 = size;
    int param_5 = bandH;
    int param_6 = stories;
    return maskCatFast(param_1, param_2, param_3, param_4, param_5, param_6);
}

float floorAt(int2 at, int row, float fallback)
{
    int2 param = at;
    int param_1 = 1;
    int param_2 = row;
    int code = maskCatAt(param, param_1, param_2);
    float _681;
    if (code == 0)
    {
        _681 = fallback;
    }
    else
    {
        _681 = (ambient_contact.w + (float(row) * 2.9500000476837158203125f)) + (float(code - 1) / 8.0f);
    }
    return _681;
}

float matchArchWall(float3 rawHere, float2 sceneXY, float rawKey, float nSurfX, out float3 outWallPos, out float2 outWallN)
{
    outWallPos = rawHere;
    outWallN = 0.0f.xx;
    uint _4742_dummy_parameter;
    int2 mSize = int2(spvTextureSize(indoorMap, uint(0), _4742_dummy_parameter));
    if (mSize.x <= 1)
    {
        return 0.0f;
    }
    int2 param = mSize;
    int bandH = indoorBandH(param);
    int stories = max(1, (mSize.y / max(1, (5 * bandH))));
    float2 param_1 = sceneXY;
    float param_2 = rawKey + 0.14000000059604644775390625f;
    bool param_3 = false;
    float2 param_4 = ambient_frame.xy;
    float3 shifted = lotPoint(param_1, param_2, param_3, param_4);
    float2 atS = shifted.xy + ambient_frame.w.xx;
    float2 atR = rawHere.xy + ambient_frame.w.xx;
    int2 baseCell = int2(floor(atS - 0.5f.xx));
    float bestW = 0.0f;
    float bestScore = -100000.0f;
    float2 bestN = 0.707106769084930419921875f.xx;
    float2 snappedAt = atS;
    float hasNx = step(0.1500000059604644775390625f, abs(nSurfX));
    float clampedNx = clamp(nSurfX, -0.75f, 0.75f);
    float _4877;
    int _4925;
    int _4932;
    int _4954;
    float _4975;
    float _5096;
    float _5116;
    float2 _5136;
    float2 _5143;
    float2 _5154;
    float2 _5170;
    float2 _5181;
    float2 _5188;
    float _5284;
    float _5461;
    float _5628;
    for (int cy = 0; cy <= 1; cy++)
    {
        for (int cx = 0; cx <= 1; cx++)
        {
            int2 cell = baseCell + int2(cx, cy);
            bool _4834 = cell.x < 0;
            bool _4841;
            if (!_4834)
            {
                _4841 = cell.y < 0;
            }
            else
            {
                _4841 = _4834;
            }
            bool _4850;
            if (!_4841)
            {
                _4850 = cell.x >= mSize.x;
            }
            else
            {
                _4850 = _4841;
            }
            bool _4858;
            if (!_4850)
            {
                _4858 = cell.y >= bandH;
            }
            else
            {
                _4858 = _4850;
            }
            if (_4858)
            {
                continue;
            }
            int2 param_5 = cell;
            int param_6 = 1;
            int param_7 = 0;
            int2 param_8 = mSize;
            int param_9 = bandH;
            int param_10 = stories;
            int baseCode = maskCatFast(param_5, param_6, param_7, param_8, param_9, param_10);
            if (baseCode == 0)
            {
                float2 param_11 = (float2(cell) + 0.5f.xx) - ambient_frame.w.xx;
                float param_12 = ambient_contact.w;
                _4877 = terrainBaseAt(param_11, param_12);
            }
            else
            {
                _4877 = ambient_contact.w + (float(baseCode - 1) / 8.0f);
            }
            float base0 = _4877;
            int rBase = clamp(int(floor((shifted.z - base0) / 2.9500000476837158203125f)), 0, stories - 1);
            int wBits = 0;
            for (int rOff = 0; rOff <= 2; rOff++)
            {
                if (rOff == 0)
                {
                    _4925 = rBase;
                }
                else
                {
                    if (rOff == 1)
                    {
                        _4932 = rBase - 1;
                    }
                    else
                    {
                        _4932 = rBase + 1;
                    }
                    _4925 = _4932;
                }
                int r = _4925;
                if ((r < 0) || (r >= stories))
                {
                    continue;
                }
                if (r == 0)
                {
                    _4954 = baseCode;
                }
                else
                {
                    int2 param_13 = cell;
                    int param_14 = 1;
                    int param_15 = r;
                    int2 param_16 = mSize;
                    int param_17 = bandH;
                    int param_18 = stories;
                    _4954 = maskCatFast(param_13, param_14, param_15, param_16, param_17, param_18);
                }
                int rowCode = _4954;
                if (rowCode == 0)
                {
                    _4975 = base0 + (float(r) * 2.9500000476837158203125f);
                }
                else
                {
                    _4975 = (ambient_contact.w + (float(r) * 2.9500000476837158203125f)) + (float(rowCode - 1) / 8.0f);
                }
                float floorZ = _4975;
                bool _5000 = shifted.z < (floorZ - 0.1599999964237213134765625f);
                bool _5011;
                if (!_5000)
                {
                    _5011 = shifted.z > ((floorZ + 2.9500000476837158203125f) + 0.07999999821186065673828125f);
                }
                else
                {
                    _5011 = _5000;
                }
                if (_5011)
                {
                    continue;
                }
                int2 param_19 = cell;
                int param_20 = 3;
                int param_21 = r;
                int2 param_22 = mSize;
                int param_23 = bandH;
                int param_24 = stories;
                int cellW = maskCatFast(param_19, param_20, param_21, param_22, param_23, param_24);
                if (shifted.z > (floorZ + 0.319999992847442626953125f))
                {
                    int upMask = (((cellW & 64) != 0) ? 3 : 0) | (((cellW & 128) != 0) ? 60 : 0);
                    cellW &= upMask;
                }
                wBits |= (cellW & 63);
            }
            if (wBits == 0)
            {
                continue;
            }
            float2 cMin = float2(cell);
            float2 cMax = cMin + 1.0f.xx;
            for (int d = 0; d < 4; d++)
            {
                if ((wBits & (1 << d)) == 0)
                {
                    continue;
                }
                bool2 _5091 = (d <= 1).xx;
                float2 wn = float2(_5091.x ? float2(1.0f, 0.0f).x : float2(0.0f, 1.0f).x, _5091.y ? float2(1.0f, 0.0f).y : float2(0.0f, 1.0f).y);
                if (d <= 1)
                {
                    _5096 = clamp(atS.y - cMin.y, 0.0f, 1.0f);
                }
                else
                {
                    _5096 = clamp(atS.x - cMin.x, 0.0f, 1.0f);
                }
                float pS = _5096;
                if (d <= 1)
                {
                    _5116 = clamp(atR.y - cMin.y, 0.0f, 1.0f);
                }
                else
                {
                    _5116 = clamp(atR.x - cMin.x, 0.0f, 1.0f);
                }
                float pR = _5116;
                if (d == 0)
                {
                    _5136 = cMin;
                }
                else
                {
                    if (d == 1)
                    {
                        _5143 = float2(cMax.x, cMin.y);
                    }
                    else
                    {
                        if (d == 2)
                        {
                            _5154 = cMin;
                        }
                        else
                        {
                            _5154 = float2(cMin.x, cMax.y);
                        }
                        _5143 = _5154;
                    }
                    _5136 = _5143;
                }
                float2 segA = _5136;
                if (d == 0)
                {
                    _5170 = float2(cMin.x, cMax.y);
                }
                else
                {
                    if (d == 1)
                    {
                        _5181 = cMax;
                    }
                    else
                    {
                        if (d == 2)
                        {
                            _5188 = float2(cMax.x, cMin.y);
                        }
                        else
                        {
                            _5188 = cMax;
                        }
                        _5181 = _5188;
                    }
                    _5170 = _5181;
                }
                float2 segB = _5170;
                float2 clS = lerp(segA, segB, pS.xx);
                float2 clR = lerp(segA, segB, pR.xx);
                float dS = length(atS - clS);
                float dR = length(atR - clR);
                bool useR = (dot(atR - clR, wn) >= (-0.0199999995529651641845703125f)) && (dR < dS);
                float dist = useR ? dR : dS;
                float w = 1.0f - smoothstep(0.07999999821186065673828125f, 0.1599999964237213134765625f, dist);
                if (w > 0.0f)
                {
                    bool2 _5252 = useR.xx;
                    float2 closest = float2(_5252.x ? clR.x : clS.x, _5252.y ? clR.y : clS.y);
                    float pSeg = useR ? pR : pS;
                    float2 segMid = (segA + segB) * 0.5f;
                    float camDelta = (segMid.x + segMid.y) - (closest.x + closest.y);
                    if ((pSeg <= 0.00200000009499490261077880859375f) || (pSeg >= 0.99800002574920654296875f))
                    {
                        _5284 = (camDelta < (-0.20000000298023223876953125f)) ? 0.449999988079071044921875f : 0.14000000059604644775390625f;
                    }
                    else
                    {
                        _5284 = 0.0f;
                    }
                    float endPen = _5284;
                    float expNx = (wn.x - wn.y) * 0.4799999892711639404296875f;
                    float nxBonus = (hasNx * 0.119999997317790985107421875f) * (1.0f - abs(clampedNx - expNx));
                    float score = ((1.0f - (dist / 0.1599999964237213134765625f)) - endPen) + nxBonus;
                    bestW = max(bestW, w);
                    if (score > bestScore)
                    {
                        bestScore = score;
                        bestN = wn;
                        snappedAt = closest + (wn * 0.0350000001490116119384765625f);
                    }
                }
            }
            if ((wBits & 32) != 0)
            {
                float2 wn_1 = 0.707106769084930419921875f.xx;
                float2 segA_1 = float2(cMin.x, cMax.y);
                float2 segB_1 = float2(cMax.x, cMin.y);
                float pS_1 = clamp(0.5f * ((atS.x - cMin.x) - (atS.y - cMax.y)), 0.0f, 1.0f);
                float pR_1 = clamp(0.5f * ((atR.x - cMin.x) - (atR.y - cMax.y)), 0.0f, 1.0f);
                float2 clS_1 = lerp(segA_1, segB_1, pS_1.xx);
                float2 clR_1 = lerp(segA_1, segB_1, pR_1.xx);
                float dS_1 = length(atS - clS_1);
                float dR_1 = length(atR - clR_1);
                bool useR_1 = (dot(atR - clR_1, wn_1) >= (-0.0199999995529651641845703125f)) && (dR_1 < dS_1);
                float dist_1 = useR_1 ? dR_1 : dS_1;
                float w_1 = 1.0f - smoothstep(0.07999999821186065673828125f, 0.1599999964237213134765625f, dist_1);
                if (w_1 > 0.0f)
                {
                    bool2 _5431 = useR_1.xx;
                    float2 closest_1 = float2(_5431.x ? clR_1.x : clS_1.x, _5431.y ? clR_1.y : clS_1.y);
                    float pSeg_1 = useR_1 ? pR_1 : pS_1;
                    float2 segMid_1 = (segA_1 + segB_1) * 0.5f;
                    float camDelta_1 = (segMid_1.x + segMid_1.y) - (closest_1.x + closest_1.y);
                    if ((pSeg_1 <= 0.00200000009499490261077880859375f) || (pSeg_1 >= 0.99800002574920654296875f))
                    {
                        _5461 = (camDelta_1 < (-0.20000000298023223876953125f)) ? 0.449999988079071044921875f : 0.14000000059604644775390625f;
                    }
                    else
                    {
                        _5461 = 0.0f;
                    }
                    float endPen_1 = _5461;
                    float nxBonus_1 = (hasNx * 0.119999997317790985107421875f) * (1.0f - abs(clampedNx));
                    float score_1 = ((1.0f - (dist_1 / 0.1599999964237213134765625f)) - endPen_1) + nxBonus_1;
                    bestW = max(bestW, w_1);
                    if (score_1 > bestScore)
                    {
                        bestScore = score_1;
                        bestN = wn_1;
                        snappedAt = closest_1 + (wn_1 * 0.0350000001490116119384765625f);
                    }
                }
            }
            if ((wBits & 16) != 0)
            {
                float pS_2 = clamp(0.5f * ((atS.x - cMin.x) + (atS.y - cMin.y)), 0.0f, 1.0f);
                float pR_2 = clamp(0.5f * ((atR.x - cMin.x) + (atR.y - cMin.y)), 0.0f, 1.0f);
                float2 clS_2 = cMin + pS_2.xx;
                float2 clR_2 = cMin + pR_2.xx;
                float side = ((atS.x - cMin.x) >= (atS.y - cMin.y)) ? 1.0f : (-1.0f);
                float2 wn_2 = float2(0.707106769084930419921875f * side, (-0.707106769084930419921875f) * side);
                float dS_2 = length(atS - clS_2);
                float dR_2 = length(atR - clR_2);
                bool useR_2 = (dot(atR - clR_2, wn_2) >= (-0.0199999995529651641845703125f)) && (dR_2 < dS_2);
                float dist_2 = useR_2 ? dR_2 : dS_2;
                float w_2 = 1.0f - smoothstep(0.07999999821186065673828125f, 0.1599999964237213134765625f, dist_2);
                if (w_2 > 0.0f)
                {
                    bool2 _5599 = useR_2.xx;
                    float2 closest_2 = float2(_5599.x ? clR_2.x : clS_2.x, _5599.y ? clR_2.y : clS_2.y);
                    float pSeg_2 = useR_2 ? pR_2 : pS_2;
                    float2 segMid_2 = cMin + 0.5f.xx;
                    float camDelta_2 = (segMid_2.x + segMid_2.y) - (closest_2.x + closest_2.y);
                    if ((pSeg_2 <= 0.00200000009499490261077880859375f) || (pSeg_2 >= 0.99800002574920654296875f))
                    {
                        _5628 = (camDelta_2 < (-0.20000000298023223876953125f)) ? 0.449999988079071044921875f : 0.14000000059604644775390625f;
                    }
                    else
                    {
                        _5628 = 0.0f;
                    }
                    float endPen_2 = _5628;
                    float score_2 = (1.0f - (dist_2 / 0.1599999964237213134765625f)) - endPen_2;
                    bestW = max(bestW, w_2);
                    if (score_2 > bestScore)
                    {
                        bestScore = score_2;
                        bestN = wn_2;
                        snappedAt = closest_2 + (wn_2 * 0.0350000001490116119384765625f);
                    }
                }
            }
        }
    }
    if (bestW <= 0.001000000047497451305389404296875f)
    {
        return 0.0f;
    }
    outWallN = bestN;
    outWallPos = float3(snappedAt - ambient_frame.w.xx, shifted.z);
    return bestW;
}

int voxelAoRows(int2 oSize)
{
    int aoSize = max(1, (oSize.x / 4));
    return max(1, (((oSize.y - oSize.x) - 256) / (512 + aoSize)));
}

float sampleHullDilated(float2 op, float key, int yOffset, int2 sliceMax, float pad)
{
    int2 center = int2(floor(op));
    float best = 0.0f;
    for (int dy = -1; dy <= 1; dy++)
    {
        for (int dx = -1; dx <= 1; dx++)
        {
            int2 c = clamp(center + int2(dx, dy), int2(0, 0), sliceMax);
            int4 r = int4((voxelMap.Load(int3(int2(c.x, c.y + yOffset), 0)) * 255.0f) + 0.5f.xxxx);
            int f = (r.x * 256) + r.y;
            if (f == 0)
            {
                continue;
            }
            float frontKey = (float(f) / 256.0f) - 16.0f;
            float backKey = (float((r.z * 256) + r.w) / 256.0f) - 16.0f;
            float v = smoothstep(-pad, 0.0599999986588954925537109375f, frontKey - key) * smoothstep(-pad, 0.0599999986588954925537109375f, key - backKey);
            best = max(best, v);
        }
    }
    return best;
}

float dualViewHullSolid(float3 q, int2 oSize, int halfH, float topMarginHalf, int2 sliceMax, float2 lotSz, float pad)
{
    float2 op0 = float2(((q.x - q.y) + lotSz.x) * 16.0f, (((q.x + q.y) * 8.0f) - (q.z * 20.0f)) + topMarginHalf);
    bool _4607 = any(bool2(op0.x < 0.0f.xx.x, op0.y < 0.0f.xx.y));
    bool _4617;
    if (!_4607)
    {
        _4617 = op0.x >= float(oSize.x);
    }
    else
    {
        _4617 = _4607;
    }
    bool _4626;
    if (!_4617)
    {
        _4626 = op0.y >= float(halfH);
    }
    else
    {
        _4626 = _4617;
    }
    if (_4626)
    {
        return 0.0f;
    }
    float2 param = op0;
    float param_1 = (q.x + q.y) + (0.800000011920928955078125f * q.z);
    int param_2 = 0;
    int2 param_3 = sliceMax;
    float param_4 = pad;
    float in0 = sampleHullDilated(param, param_1, param_2, param_3, param_4);
    if (in0 <= 0.00999999977648258209228515625f)
    {
        return 0.0f;
    }
    float3 qB = float3(lotSz.y - q.y, q.x, q.z);
    float2 op1 = float2(((qB.x - qB.y) + lotSz.x) * 16.0f, (((qB.x + qB.y) * 8.0f) - (qB.z * 20.0f)) + topMarginHalf);
    bool _4690 = any(bool2(op1.x < 0.0f.xx.x, op1.y < 0.0f.xx.y));
    bool _4700;
    if (!_4690)
    {
        _4700 = op1.x >= float(oSize.x);
    }
    else
    {
        _4700 = _4690;
    }
    bool _4709;
    if (!_4700)
    {
        _4709 = op1.y >= float(halfH);
    }
    else
    {
        _4709 = _4700;
    }
    if (_4709)
    {
        return 0.0f;
    }
    float2 param_5 = op1;
    float param_6 = (qB.x + qB.y) + (0.800000011920928955078125f * qB.z);
    int param_7 = halfH;
    int2 param_8 = sliceMax;
    float param_9 = pad;
    float in1 = sampleHullDilated(param_5, param_6, param_7, param_8, param_9);
    return min(in0, in1);
}

float indoors(float3 lot)
{
    uint _705_dummy_parameter;
    int2 mSize = int2(spvTextureSize(indoorMap, uint(0), _705_dummy_parameter));
    int2 param = mSize;
    int bandH = indoorBandH(param);
    int stories = max(1, (mSize.y / max(1, (5 * bandH))));
    float2 cell = (lot.xy + ambient_frame.w.xx) - 0.5f.xx;
    int2 base = int2(floor(cell));
    float2 f = clamp(((frac(cell) - 0.5f.xx) / 0.20000000298023223876953125f.xx) + 0.5f.xx, 0.0f.xx, 1.0f.xx);
    float sum = 0.0f;
    float _758;
    float _771;
    float2 _883;
    float2 _891;
    for (int i = 0; i < 4; i++)
    {
        if ((i & 1) == 1)
        {
            _758 = f.x;
        }
        else
        {
            _758 = 1.0f - f.x;
        }
        if ((i >> 1) == 1)
        {
            _771 = f.y;
        }
        else
        {
            _771 = 1.0f - f.y;
        }
        float weight = _758 * _771;
        int2 at = base + int2(i & 1, i >> 1);
        int2 param_1 = at;
        int param_2 = 1;
        int param_3 = 0;
        int2 param_4 = mSize;
        int param_5 = bandH;
        int param_6 = stories;
        int baseCode = maskCatFast(param_1, param_2, param_3, param_4, param_5, param_6);
        if (baseCode == 0)
        {
            continue;
        }
        float ground = ambient_contact.w + (float(baseCode - 1) / 8.0f);
        if (lot.z > ((ground + (float(stories) * 2.9500000476837158203125f)) - 0.100000001490116119384765625f))
        {
            continue;
        }
        int row = clamp(int(floor(((lot.z - ground) + 0.099899999797344207763671875f) / 2.9500000476837158203125f)), 0, stories - 1);
        int2 param_7 = at;
        int param_8 = 0;
        int param_9 = row;
        int2 param_10 = mSize;
        int param_11 = bandH;
        int param_12 = stories;
        if (maskCatFast(param_7, param_8, param_9, param_10, param_11, param_12) < 2)
        {
            continue;
        }
        int2 param_13 = at;
        int param_14 = 2;
        int param_15 = row;
        int2 param_16 = mSize;
        int param_17 = bandH;
        int param_18 = stories;
        int part = maskCatFast(param_13, param_14, param_15, param_16, param_17, param_18) & 7;
        if (part == 0)
        {
            sum += weight;
            continue;
        }
        if (part == 1)
        {
            _883 = float2(1.0f, -1.0f);
        }
        else
        {
            if (part == 2)
            {
                _891 = float2(-1.0f, 1.0f);
            }
            else
            {
                bool2 _901 = (part == 3).xx;
                _891 = float2(_901.x ? (-1.0f).xx.x : 1.0f.xx.x, _901.y ? (-1.0f).xx.y : 1.0f.xx.y);
            }
            _883 = _891;
        }
        float2 toward = _883;
        sum += (weight * smoothstep(-0.0599999986588954925537109375f, 0.0599999986588954925537109375f, dot(((lot.xy + ambient_frame.w.xx) - float2(at)) - 0.5f.xx, toward)));
    }
    return sum;
}

int effectiveRoomAt(int2 cell, int row, float2 localU)
{
    int2 param = cell;
    int param_1 = 0;
    int param_2 = row;
    int code = maskCatAt(param, param_1, param_2);
    int room = code >> 1;
    if (room == 0)
    {
        return 0;
    }
    int2 param_3 = cell;
    int param_4 = 2;
    int param_5 = row;
    int part = maskCatAt(param_3, param_4, param_5) & 7;
    if (part == 0)
    {
        return room;
    }
    float2 _2858;
    if (part == 1)
    {
        _2858 = float2(1.0f, -1.0f);
    }
    else
    {
        float2 _2864;
        if (part == 2)
        {
            _2864 = float2(-1.0f, 1.0f);
        }
        else
        {
            bool2 _2870 = (part == 3).xx;
            _2864 = float2(_2870.x ? (-1.0f).xx.x : 1.0f.xx.x, _2870.y ? (-1.0f).xx.y : 1.0f.xx.y);
        }
        _2858 = _2864;
    }
    float2 toward = _2858;
    return (dot(localU - 0.5f.xx, toward) >= 0.0f) ? room : 0;
}

float3 wallRay(float3 here, float onFlatFloor, float2 horizN)
{
    float3 sun = ambient_sunLot.xyz;
    float across = length(sun.xy);
    if (across < 0.001000000047497451305389404296875f)
    {
        return float3(1.0f, 0.0f, 0.0f);
    }
    uint _2901_dummy_parameter;
    int2 maskTexSize = int2(spvTextureSize(indoorMap, uint(0), _2901_dummy_parameter));
    int2 param = maskTexSize;
    int maskBandH = indoorBandH(param);
    int stories = max(1, (maskTexSize.y / max(1, (5 * maskBandH))));
    float2 direction = sun.xy / across.xx;
    float rise = sun.z / across;
    float invAcross = length(sun) / across;
    float2 start = (here.xy + ambient_frame.w.xx) + (horizN * (0.0599999986588954925537109375f * (1.0f - onFlatFloor)));
    float startZ = here.z;
    float topGuard = lerp(0.0f, 0.119999997317790985107421875f, onFlatFloor);
    int2 cell = int2(floor(start));
    int2 stepDir = int2(sign(direction));
    float2 safeDir = direction + (float2(bool2(direction.x == 0.0f.xx.x, direction.y == 0.0f.xx.y)) * 9.9999997473787516355514526367188e-06f);
    float2 delta = abs(1.0f.xx / safeDir);
    float2 next = ((float2(cell) + max(float2(stepDir), 0.0f.xx)) - start) / safeDir;
    float maxReachH = (ambient_sunLot.w * across) + 0.25f;
    float maxDist = min(maxReachH, ((float(stories) * 2.9500000476837158203125f) + 1.5f) / max(rise, 0.119999997317790985107421875f));
    float vis = 1.0f;
    float winHit = 0.0f;
    float wallOccTSum = 0.0f;
    float wallOccW = 0.0f;
    float tPrev = 0.0f;
    float _3075;
    float _3232;
    float _3256;
    int2 _3827;
    float _3860;
    float2 _3909;
    int _3950;
    int _3957;
    int _3979;
    int _3994;
    int _4039;
    int _4055;
    int _4099;
    int _4115;
    int _4264;
    int _4279;
    float _4340;
    for (int i = 0; i < 64; i++)
    {
        bool _3015 = cell.x < 0;
        bool _3021;
        if (_3015)
        {
            _3021 = stepDir.x <= 0;
        }
        else
        {
            _3021 = _3015;
        }
        bool _3036;
        if (!_3021)
        {
            bool _3029 = cell.x >= maskTexSize.x;
            bool _3035;
            if (_3029)
            {
                _3035 = stepDir.x >= 0;
            }
            else
            {
                _3035 = _3029;
            }
            _3036 = _3035;
        }
        else
        {
            _3036 = _3021;
        }
        bool _3049;
        if (!_3036)
        {
            bool _3042 = cell.y < 0;
            bool _3048;
            if (_3042)
            {
                _3048 = stepDir.y <= 0;
            }
            else
            {
                _3048 = _3042;
            }
            _3049 = _3048;
        }
        else
        {
            _3049 = _3036;
        }
        bool _3063;
        if (!_3049)
        {
            bool _3056 = cell.y >= maskBandH;
            bool _3062;
            if (_3056)
            {
                _3062 = stepDir.y >= 0;
            }
            else
            {
                _3062 = _3056;
            }
            _3063 = _3062;
        }
        else
        {
            _3063 = _3049;
        }
        if (_3063)
        {
            break;
        }
        bool alongX = next.x < next.y;
        if (alongX)
        {
            _3075 = next.x;
        }
        else
        {
            _3075 = next.y;
        }
        float t = _3075;
        float segEnd = min(t, maxDist);
        int2 param_1 = cell;
        int param_2 = 1;
        int param_3 = 0;
        int2 param_4 = maskTexSize;
        int param_5 = maskBandH;
        int param_6 = stories;
        int cellCode0 = maskCatFast(param_1, param_2, param_3, param_4, param_5, param_6);
        if ((segEnd > tPrev) && (cellCode0 != 0))
        {
            float cellBase0 = ambient_contact.w + (float(cellCode0 - 1) / 8.0f);
            float zMid = startZ + ((0.5f * (tPrev + segEnd)) * rise);
            int midRow = clamp(int(floor(((zMid - cellBase0) + 0.0500000007450580596923828125f) / 2.9500000476837158203125f)), 0, stories - 1);
            int lowR = max(0, (midRow - 1));
            int highR = min((stories - 1), (midRow + 1));
            int firstPart = 0;
            int secondPart = 0;
            for (int r = lowR; r <= highR; r++)
            {
                int2 param_7 = cell;
                int param_8 = 0;
                int param_9 = r;
                int2 param_10 = maskTexSize;
                int param_11 = maskBandH;
                int param_12 = stories;
                if (maskCatFast(param_7, param_8, param_9, param_10, param_11, param_12) < 2)
                {
                    continue;
                }
                int2 param_13 = cell;
                int param_14 = 2;
                int param_15 = r;
                int2 param_16 = maskTexSize;
                int param_17 = maskBandH;
                int param_18 = stories;
                int p = maskCatFast(param_13, param_14, param_15, param_16, param_17, param_18) & 7;
                if (p == 0)
                {
                    continue;
                }
                if (firstPart == 0)
                {
                    firstPart = p;
                }
                else
                {
                    if ((p != firstPart) && (secondPart == 0))
                    {
                        secondPart = p;
                    }
                }
            }
            for (int _pass = 0; _pass < 2; _pass++)
            {
                int part = (_pass == 0) ? firstPart : secondPart;
                if (part == 0)
                {
                    continue;
                }
                if (part <= 2)
                {
                    _3232 = direction.x - direction.y;
                }
                else
                {
                    _3232 = direction.x + direction.y;
                }
                float denom = _3232;
                if (abs(denom) <= 9.9999997473787516355514526367188e-05f)
                {
                    continue;
                }
                if (part <= 2)
                {
                    _3256 = ((start.y - float(cell.y)) - (start.x - float(cell.x))) / denom;
                }
                else
                {
                    _3256 = ((1.0f - (start.x - float(cell.x))) - (start.y - float(cell.y))) / denom;
                }
                float tDiag = _3256;
                bool _3295 = tDiag <= (tPrev + 9.9999997473787516355514526367188e-05f);
                bool _3303;
                if (!_3295)
                {
                    _3303 = tDiag > (t + 9.9999997473787516355514526367188e-05f);
                }
                else
                {
                    _3303 = _3295;
                }
                if (_3303 || (tDiag > maxDist))
                {
                    continue;
                }
                float2 uDiag = (start + (direction * tDiag)) - float2(cell);
                bool _3324 = any(bool2(uDiag.x < (-0.00999999977648258209228515625f).xx.x, uDiag.y < (-0.00999999977648258209228515625f).xx.y));
                bool _3333;
                if (!_3324)
                {
                    _3333 = any(bool2(uDiag.x > 1.0099999904632568359375f.xx.x, uDiag.y > 1.0099999904632568359375f.xx.y));
                }
                else
                {
                    _3333 = _3324;
                }
                if (_3333)
                {
                    continue;
                }
                float zDiag = startZ + (tDiag * rise);
                int dRow = clamp(int(floor(((zDiag - cellBase0) + 0.0500000007450580596923828125f) / 2.9500000476837158203125f)), 0, stories - 1);
                int hitRow = -1;
                int2 param_19 = cell;
                int param_20 = 0;
                int param_21 = dRow;
                int2 param_22 = maskTexSize;
                int param_23 = maskBandH;
                int param_24 = stories;
                bool _3367 = maskCatFast(param_19, param_20, param_21, param_22, param_23, param_24) >= 2;
                bool _3385;
                if (_3367)
                {
                    int2 param_25 = cell;
                    int param_26 = 2;
                    int param_27 = dRow;
                    int2 param_28 = maskTexSize;
                    int param_29 = maskBandH;
                    int param_30 = stories;
                    _3385 = (maskCatFast(param_25, param_26, param_27, param_28, param_29, param_30) & 7) == part;
                }
                else
                {
                    _3385 = _3367;
                }
                if (_3385)
                {
                    hitRow = dRow;
                }
                else
                {
                    bool _3391 = dRow > 0;
                    bool _3408;
                    if (_3391)
                    {
                        int2 param_31 = cell;
                        int param_32 = 0;
                        int param_33 = dRow - 1;
                        int2 param_34 = maskTexSize;
                        int param_35 = maskBandH;
                        int param_36 = stories;
                        _3408 = maskCatFast(param_31, param_32, param_33, param_34, param_35, param_36) >= 2;
                    }
                    else
                    {
                        _3408 = _3391;
                    }
                    bool _3427;
                    if (_3408)
                    {
                        int2 param_37 = cell;
                        int param_38 = 2;
                        int param_39 = dRow - 1;
                        int2 param_40 = maskTexSize;
                        int param_41 = maskBandH;
                        int param_42 = stories;
                        _3427 = (maskCatFast(param_37, param_38, param_39, param_40, param_41, param_42) & 7) == part;
                    }
                    else
                    {
                        _3427 = _3408;
                    }
                    if (_3427)
                    {
                        hitRow = dRow - 1;
                    }
                    else
                    {
                        bool _3436 = (dRow + 1) < stories;
                        bool _3453;
                        if (_3436)
                        {
                            int2 param_43 = cell;
                            int param_44 = 0;
                            int param_45 = dRow + 1;
                            int2 param_46 = maskTexSize;
                            int param_47 = maskBandH;
                            int param_48 = stories;
                            _3453 = maskCatFast(param_43, param_44, param_45, param_46, param_47, param_48) >= 2;
                        }
                        else
                        {
                            _3453 = _3436;
                        }
                        bool _3472;
                        if (_3453)
                        {
                            int2 param_49 = cell;
                            int param_50 = 2;
                            int param_51 = dRow + 1;
                            int2 param_52 = maskTexSize;
                            int param_53 = maskBandH;
                            int param_54 = stories;
                            _3472 = (maskCatFast(param_49, param_50, param_51, param_52, param_53, param_54) & 7) == part;
                        }
                        else
                        {
                            _3472 = _3453;
                        }
                        if (_3472)
                        {
                            hitRow = dRow + 1;
                        }
                    }
                }
                if (hitRow < 0)
                {
                    continue;
                }
                int botRow = hitRow;
                for (;;)
                {
                    bool _3490 = botRow > 0;
                    bool _3507;
                    if (_3490)
                    {
                        int2 param_55 = cell;
                        int param_56 = 0;
                        int param_57 = botRow - 1;
                        int2 param_58 = maskTexSize;
                        int param_59 = maskBandH;
                        int param_60 = stories;
                        _3507 = maskCatFast(param_55, param_56, param_57, param_58, param_59, param_60) >= 2;
                    }
                    else
                    {
                        _3507 = _3490;
                    }
                    bool _3526;
                    if (_3507)
                    {
                        int2 param_61 = cell;
                        int param_62 = 2;
                        int param_63 = botRow - 1;
                        int2 param_64 = maskTexSize;
                        int param_65 = maskBandH;
                        int param_66 = stories;
                        _3526 = (maskCatFast(param_61, param_62, param_63, param_64, param_65, param_66) & 7) == part;
                    }
                    else
                    {
                        _3526 = _3507;
                    }
                    if (_3526)
                    {
                        botRow--;
                        continue;
                    }
                    else
                    {
                        break;
                    }
                }
                int topRow = hitRow;
                for (;;)
                {
                    bool _3539 = (topRow + 1) < stories;
                    bool _3556;
                    if (_3539)
                    {
                        int2 param_67 = cell;
                        int param_68 = 0;
                        int param_69 = topRow + 1;
                        int2 param_70 = maskTexSize;
                        int param_71 = maskBandH;
                        int param_72 = stories;
                        _3556 = maskCatFast(param_67, param_68, param_69, param_70, param_71, param_72) >= 2;
                    }
                    else
                    {
                        _3556 = _3539;
                    }
                    bool _3575;
                    if (_3556)
                    {
                        int2 param_73 = cell;
                        int param_74 = 2;
                        int param_75 = topRow + 1;
                        int2 param_76 = maskTexSize;
                        int param_77 = maskBandH;
                        int param_78 = stories;
                        _3575 = (maskCatFast(param_73, param_74, param_75, param_76, param_77, param_78) & 7) == part;
                    }
                    else
                    {
                        _3575 = _3556;
                    }
                    if (_3575)
                    {
                        topRow++;
                        continue;
                    }
                    else
                    {
                        break;
                    }
                }
                int2 param_79 = cell;
                int param_80 = botRow;
                float param_81 = cellBase0 + (float(botRow) * 2.9500000476837158203125f);
                float wallBot = floorAt(param_79, param_80, param_81);
                int2 param_82 = cell;
                int param_83 = topRow;
                float param_84 = cellBase0 + (float(topRow) * 2.9500000476837158203125f);
                float wallTop = floorAt(param_82, param_83, param_84) + 2.9500000476837158203125f;
                float topClearD = 1.0f - smoothstep(wallTop - max(topGuard, 0.1599999964237213134765625f), wallTop - 0.02999999932944774627685546875f, here.z);
                if (topClearD > 0.001000000047497451305389404296875f)
                {
                    float pen = min((0.04500000178813934326171875f * tDiag) + 0.0350000001490116119384765625f, 0.5f);
                    float wallV = (topClearD * smoothstep(wallBot - 0.039999999105930328369140625f, wallBot + 0.039999999105930328369140625f, zDiag)) * (1.0f - smoothstep(wallTop - (0.25f * pen), wallTop + (0.75f * pen), zDiag));
                    float winOpen = 0.0f;
                    int winRow = clamp(int(floor(((zDiag - cellBase0) + 0.00999999977648258209228515625f) / 2.9500000476837158203125f)), botRow, topRow);
                    int2 param_85 = cell;
                    int param_86 = 0;
                    int param_87 = winRow;
                    int2 param_88 = maskTexSize;
                    int param_89 = maskBandH;
                    int param_90 = stories;
                    int winMask = maskCatFast(param_85, param_86, param_87, param_88, param_89, param_90);
                    bool _3677 = winMask >= 2;
                    bool _3695;
                    if (_3677)
                    {
                        int2 param_91 = cell;
                        int param_92 = 2;
                        int param_93 = winRow;
                        int2 param_94 = maskTexSize;
                        int param_95 = maskBandH;
                        int param_96 = stories;
                        _3695 = (maskCatFast(param_91, param_92, param_93, param_94, param_95, param_96) & 7) == part;
                    }
                    else
                    {
                        _3695 = _3677;
                    }
                    bool _3701;
                    if (_3695)
                    {
                        _3701 = (winMask & 1) != 0;
                    }
                    else
                    {
                        _3701 = _3695;
                    }
                    if (_3701)
                    {
                        int2 param_97 = cell;
                        int param_98 = winRow;
                        float param_99 = cellBase0 + (float(winRow) * 2.9500000476837158203125f);
                        float winFloor = floorAt(param_97, param_98, param_99);
                        float relH = zDiag - winFloor;
                        float along = uDiag.x;
                        float wPen = (0.039999999105930328369140625f * tDiag) + 0.039999999105930328369140625f;
                        winOpen = ((smoothstep(0.75f - wPen, 0.75f + wPen, relH) * (1.0f - smoothstep(2.349999904632568359375f - wPen, 2.349999904632568359375f + wPen, relH))) * smoothstep(0.14000000059604644775390625f - wPen, 0.14000000059604644775390625f + wPen, along)) * smoothstep(0.14000000059604644775390625f - wPen, 0.14000000059604644775390625f + wPen, 1.0f - along);
                    }
                    float distFade = 1.0f - smoothstep(maxReachH * 0.86000001430511474609375f, maxReachH, tDiag);
                    float occ = (wallV * (1.0f - winOpen)) * distFade;
                    float prevVis = vis;
                    vis = min(vis, 1.0f - occ);
                    float dVis = max(0.0f, prevVis - vis);
                    wallOccTSum += (dVis * (tDiag * invAcross));
                    wallOccW += dVis;
                    winHit = max(winHit, (winOpen * wallV) * distFade);
                    if (vis <= 0.00999999977648258209228515625f)
                    {
                        break;
                    }
                }
            }
            if (vis <= 0.00999999977648258209228515625f)
            {
                break;
            }
        }
        if (t > maxDist)
        {
            break;
        }
        float zCross = startZ + (t * rise);
        if (alongX)
        {
            _3827 = int2(stepDir.x, 0);
        }
        else
        {
            _3827 = int2(0, stepDir.y);
        }
        int2 to = cell + _3827;
        int2 param_100 = to;
        int param_101 = 1;
        int param_102 = 0;
        int2 param_103 = maskTexSize;
        int param_104 = maskBandH;
        int param_105 = stories;
        int toCode0 = maskCatFast(param_100, param_101, param_102, param_103, param_104, param_105);
        if ((cellCode0 | toCode0) != 0)
        {
            if (cellCode0 != 0)
            {
                _3860 = ambient_contact.w + (float(cellCode0 - 1) / 8.0f);
            }
            else
            {
                _3860 = ambient_contact.w + (float(toCode0 - 1) / 8.0f);
            }
            float base0 = _3860;
            if (zCross > ((base0 + (float(stories) * 2.9500000476837158203125f)) + 0.25f))
            {
                break;
            }
            int wRow = clamp(int(floor(((zCross - base0) + 0.0500000007450580596923828125f) / 2.9500000476837158203125f)), 0, stories - 1);
            float2 crossing = start + (direction * t);
            if (alongX)
            {
                _3909 = float2(float(stepDir.x), 0.0f);
            }
            else
            {
                _3909 = float2(0.0f, float(stepDir.y));
            }
            float2 edgeStep = _3909;
            float2 localA = (crossing - float2(cell)) - (edgeStep * 0.00999999977648258209228515625f);
            float2 localB = (crossing - float2(to)) + (edgeStep * 0.00999999977648258209228515625f);
            int hitRow_1 = -1;
            for (int off = 0; off <= 2; off++)
            {
                if (off == 0)
                {
                    _3950 = wRow;
                }
                else
                {
                    if (off == 1)
                    {
                        _3957 = wRow - 1;
                    }
                    else
                    {
                        _3957 = wRow + 1;
                    }
                    _3950 = _3957;
                }
                int r_1 = _3950;
                if ((r_1 < 0) || (r_1 >= stories))
                {
                    continue;
                }
                if (cellCode0 != 0)
                {
                    int2 param_106 = cell;
                    int param_107 = r_1;
                    float2 param_108 = localA;
                    _3979 = effectiveRoomAt(param_106, param_107, param_108);
                }
                else
                {
                    _3979 = 0;
                }
                int rA = _3979;
                if (toCode0 != 0)
                {
                    int2 param_109 = to;
                    int param_110 = r_1;
                    float2 param_111 = localB;
                    _3994 = effectiveRoomAt(param_109, param_110, param_111);
                }
                else
                {
                    _3994 = 0;
                }
                int rB = _3994;
                bool _4008 = rA != rB;
                bool _4016;
                if (_4008)
                {
                    _4016 = (rA > 0) || (rB > 0);
                }
                else
                {
                    _4016 = _4008;
                }
                if (_4016)
                {
                    hitRow_1 = r_1;
                    break;
                }
            }
            if (hitRow_1 >= 0)
            {
                int botRow_1 = hitRow_1;
                while (botRow_1 > 0)
                {
                    if (cellCode0 != 0)
                    {
                        int2 param_112 = cell;
                        int param_113 = botRow_1 - 1;
                        float2 param_114 = localA;
                        _4039 = effectiveRoomAt(param_112, param_113, param_114);
                    }
                    else
                    {
                        _4039 = 0;
                    }
                    int rA_1 = _4039;
                    if (toCode0 != 0)
                    {
                        int2 param_115 = to;
                        int param_116 = botRow_1 - 1;
                        float2 param_117 = localB;
                        _4055 = effectiveRoomAt(param_115, param_116, param_117);
                    }
                    else
                    {
                        _4055 = 0;
                    }
                    int rB_1 = _4055;
                    bool _4070 = rA_1 == rB_1;
                    bool _4079;
                    if (!_4070)
                    {
                        _4079 = (rA_1 == 0) && (rB_1 == 0);
                    }
                    else
                    {
                        _4079 = _4070;
                    }
                    if (_4079)
                    {
                        break;
                    }
                    botRow_1--;
                }
                int topRow_1 = hitRow_1;
                while ((topRow_1 + 1) < stories)
                {
                    if (cellCode0 != 0)
                    {
                        int2 param_118 = cell;
                        int param_119 = topRow_1 + 1;
                        float2 param_120 = localA;
                        _4099 = effectiveRoomAt(param_118, param_119, param_120);
                    }
                    else
                    {
                        _4099 = 0;
                    }
                    int rA_2 = _4099;
                    if (toCode0 != 0)
                    {
                        int2 param_121 = to;
                        int param_122 = topRow_1 + 1;
                        float2 param_123 = localB;
                        _4115 = effectiveRoomAt(param_121, param_122, param_123);
                    }
                    else
                    {
                        _4115 = 0;
                    }
                    int rB_2 = _4115;
                    bool _4130 = rA_2 == rB_2;
                    bool _4139;
                    if (!_4130)
                    {
                        _4139 = (rA_2 == 0) && (rB_2 == 0);
                    }
                    else
                    {
                        _4139 = _4130;
                    }
                    if (_4139)
                    {
                        break;
                    }
                    topRow_1++;
                }
                int2 param_124 = to;
                int param_125 = botRow_1;
                float param_126 = base0 + (float(botRow_1) * 2.9500000476837158203125f);
                int2 param_127 = cell;
                int param_128 = botRow_1;
                float param_129 = floorAt(param_124, param_125, param_126);
                float wallBot_1 = floorAt(param_127, param_128, param_129);
                int2 param_130 = to;
                int param_131 = topRow_1;
                float param_132 = base0 + (float(topRow_1) * 2.9500000476837158203125f);
                int2 param_133 = cell;
                int param_134 = topRow_1;
                float param_135 = floorAt(param_130, param_131, param_132);
                float wallTop_1 = floorAt(param_133, param_134, param_135) + 2.9500000476837158203125f;
                float topClearO = 1.0f - smoothstep(wallTop_1 - max(topGuard, 0.1599999964237213134765625f), wallTop_1 - 0.02999999932944774627685546875f, here.z);
                if (topClearO > 0.001000000047497451305389404296875f)
                {
                    float pen_1 = min((0.04500000178813934326171875f * t) + 0.0350000001490116119384765625f, 0.5f);
                    float wallV_1 = (topClearO * smoothstep(wallBot_1 - 0.039999999105930328369140625f, wallBot_1 + 0.039999999105930328369140625f, zCross)) * (1.0f - smoothstep(wallTop_1 - (0.25f * pen_1), wallTop_1 + (0.75f * pen_1), zCross));
                    float winOpen_1 = 0.0f;
                    int winRow_1 = clamp(int(floor(((zCross - base0) + 0.00999999977648258209228515625f) / 2.9500000476837158203125f)), botRow_1, topRow_1);
                    int2 param_136 = cell;
                    int param_137 = 0;
                    int param_138 = winRow_1;
                    int2 param_139 = maskTexSize;
                    int param_140 = maskBandH;
                    int param_141 = stories;
                    int cM = maskCatFast(param_136, param_137, param_138, param_139, param_140, param_141);
                    int2 param_142 = to;
                    int param_143 = 0;
                    int param_144 = winRow_1;
                    int2 param_145 = maskTexSize;
                    int param_146 = maskBandH;
                    int param_147 = stories;
                    int nM = maskCatFast(param_142, param_143, param_144, param_145, param_146, param_147);
                    if (cellCode0 != 0)
                    {
                        int2 param_148 = cell;
                        int param_149 = winRow_1;
                        float2 param_150 = localA;
                        _4264 = effectiveRoomAt(param_148, param_149, param_150);
                    }
                    else
                    {
                        _4264 = 0;
                    }
                    int wRA = _4264;
                    if (toCode0 != 0)
                    {
                        int2 param_151 = to;
                        int param_152 = winRow_1;
                        float2 param_153 = localB;
                        _4279 = effectiveRoomAt(param_151, param_152, param_153);
                    }
                    else
                    {
                        _4279 = 0;
                    }
                    int wRB = _4279;
                    bool _4293 = wRA != wRB;
                    bool _4301;
                    if (_4293)
                    {
                        _4301 = (wRA > 0) || (wRB > 0);
                    }
                    else
                    {
                        _4301 = _4293;
                    }
                    bool _4307;
                    if (_4301)
                    {
                        _4307 = (cM & 1) != 0;
                    }
                    else
                    {
                        _4307 = _4301;
                    }
                    bool _4313;
                    if (_4307)
                    {
                        _4313 = (nM & 1) != 0;
                    }
                    else
                    {
                        _4313 = _4307;
                    }
                    if (_4313)
                    {
                        int2 param_154 = to;
                        int param_155 = winRow_1;
                        float param_156 = base0 + (float(winRow_1) * 2.9500000476837158203125f);
                        int2 param_157 = cell;
                        int param_158 = winRow_1;
                        float param_159 = floorAt(param_154, param_155, param_156);
                        float winFloor_1 = floorAt(param_157, param_158, param_159);
                        float relH_1 = zCross - winFloor_1;
                        if (alongX)
                        {
                            _4340 = crossing.y;
                        }
                        else
                        {
                            _4340 = crossing.x;
                        }
                        float along_1 = frac(_4340);
                        float wPen_1 = (0.039999999105930328369140625f * t) + 0.039999999105930328369140625f;
                        winOpen_1 = ((smoothstep(0.75f - wPen_1, 0.75f + wPen_1, relH_1) * (1.0f - smoothstep(2.349999904632568359375f - wPen_1, 2.349999904632568359375f + wPen_1, relH_1))) * smoothstep(0.100000001490116119384765625f - wPen_1, 0.100000001490116119384765625f + wPen_1, along_1)) * smoothstep(0.100000001490116119384765625f - wPen_1, 0.100000001490116119384765625f + wPen_1, 1.0f - along_1);
                    }
                    float distFade_1 = 1.0f - smoothstep(maxReachH * 0.86000001430511474609375f, maxReachH, t);
                    float occ_1 = (wallV_1 * (1.0f - winOpen_1)) * distFade_1;
                    float prevVis_1 = vis;
                    vis = min(vis, 1.0f - occ_1);
                    float dVis_1 = max(0.0f, prevVis_1 - vis);
                    wallOccTSum += (dVis_1 * (t * invAcross));
                    wallOccW += dVis_1;
                    winHit = max(winHit, (winOpen_1 * wallV_1) * distFade_1);
                    if (vis <= 0.00999999977648258209228515625f)
                    {
                        break;
                    }
                }
            }
        }
        cell = to;
        tPrev = t;
        if (alongX)
        {
            next.x += delta.x;
        }
        else
        {
            next.y += delta.y;
        }
    }
    float _4456;
    if (wallOccW > 9.9999997473787516355514526367188e-05f)
    {
        _4456 = wallOccTSum / wallOccW;
    }
    else
    {
        _4456 = 0.0f;
    }
    return float3(vis, winHit * vis, _4456);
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

float2 sceneOf(float3 q)
{
    return float2(32.0f * (q.x - q.y), (16.0f * (q.x + q.y)) - (40.0f * q.z)) + ambient_frame.xy;
}

float rayStepOf(float relT, float dtBase, float sCap, float relTCap)
{
    if (relT <= 0.0f)
    {
        return 0.0f;
    }
    float _7845;
    if (relT <= relTCap)
    {
        _7845 = log(1.0f + ((0.0199999995529651641845703125f * relT) / dtBase)) / 0.0199999995529651641845703125f;
    }
    else
    {
        _7845 = sCap + ((relT - relTCap) / 0.20000000298023223876953125f);
    }
    return _7845;
}

float rayRelT(float s, float dtBase, float sCap, float relTCap)
{
    float _7817;
    if (s <= sCap)
    {
        _7817 = (dtBase / 0.0199999995529651641845703125f) * (exp(0.0199999995529651641845703125f * s) - 1.0f);
    }
    else
    {
        _7817 = relTCap + (0.20000000298023223876953125f * (s - sCap));
    }
    return _7817;
}

float canopyBlockedTexel(int4 data, int slabMask16, bool hasBand1, float canopyClearZ, float qPrevZ, float qZ, float pen, float smoothRoofTop)
{
    bool _1229 = data.w == 0;
    bool _1237;
    if (!_1229)
    {
        _1237 = data.w == 255;
    }
    else
    {
        _1237 = _1229;
    }
    if (_1237)
    {
        return 0.0f;
    }
    bool hasCeil1 = (data.x & 32) != 0;
    bool hasAnyUpper = (data.x & 64) != 0;
    bool _1257 = (!hasCeil1) && (!hasAnyUpper);
    bool _1263;
    if (_1257)
    {
        _1263 = data.w <= 1;
    }
    else
    {
        _1263 = _1257;
    }
    if (_1263)
    {
        return 0.0f;
    }
    float qBase = float(((data.y * 256) + data.z) - 32768) / 256.0f;
    float prevRel = qPrevZ - qBase;
    float curRel = qZ - qBase;
    float topScale = hasBand1 ? 4.0f : 8.0f;
    float _1293;
    if (data.w >= 2)
    {
        float _1298;
        if (smoothRoofTop >= 0.0f)
        {
            _1298 = smoothRoofTop;
        }
        else
        {
            _1298 = float(data.w - 2) / topScale;
        }
        _1293 = _1298;
    }
    else
    {
        _1293 = -1.0f;
    }
    float canopyTop = _1293;
    float botPen = min(pen, 0.14000000059604644775390625f);
    float topPen = min(pen, 0.62000000476837158203125f);
    if (prevRel > ((max(canopyTop, 2.9500000476837158203125f) + 0.3499999940395355224609375f) + (0.64999997615814208984375f * topPen)))
    {
        return 0.0f;
    }
    float occ = 0.0f;
    float clear1 = 1.0f - smoothstep(2.730000019073486328125f, 2.8900001049041748046875f, canopyClearZ);
    if (hasCeil1 && (clear1 > 0.001000000047497451305389404296875f))
    {
        float top1 = max(canopyTop, 3.13000011444091796875f);
        occ = max(occ, (clear1 * smoothstep(2.849999904632568359375f - botPen, 2.849999904632568359375f + botPen, curRel)) * (1.0f - smoothstep(top1 - (0.3499999940395355224609375f * topPen), top1 + (0.64999997615814208984375f * topPen), prevRel)));
    }
    int topUpperStory = 1;
    int upperBits = slabMask16 & 65534;
    if (hasBand1 && (upperBits != 0))
    {
        int _1388;
        if ((upperBits & 65280) != 0)
        {
            _1388 = 16;
        }
        else
        {
            _1388 = ((upperBits & 240) != 0) ? 8 : 4;
        }
        int maxK = _1388;
        for (int k = 2; k <= maxK; k++)
        {
            if ((upperBits & (1 << (k - 1))) == 0)
            {
                continue;
            }
            topUpperStory = k;
            float slabH = float(k) * 2.9500000476837158203125f;
            float clearK = 1.0f - smoothstep(slabH - 0.2199999988079071044921875f, slabH - 0.0599999986588954925537109375f, canopyClearZ);
            if (clearK > 0.001000000047497451305389404296875f)
            {
                float prevH = float(k - 1) * 2.9500000476837158203125f;
                float botK = lerp(prevH - 0.100000001490116119384765625f, slabH - 0.100000001490116119384765625f, smoothstep(prevH - 0.2199999988079071044921875f, prevH - 0.0599999986588954925537109375f, canopyClearZ));
                float topK = max(canopyTop, slabH + 0.180000007152557373046875f);
                occ = max(occ, (clearK * smoothstep(botK - botPen, botK + botPen, curRel)) * (1.0f - smoothstep(topK - (0.3499999940395355224609375f * topPen), topK + (0.64999997615814208984375f * topPen), prevRel)));
            }
        }
    }
    else
    {
        if ((!hasBand1) && hasAnyUpper)
        {
            topUpperStory = 2;
            for (int k_1 = 3; k_1 <= 5; k_1++)
            {
                if ((data.x & (1 << (k_1 - 1))) != 0)
                {
                    topUpperStory = k_1;
                }
            }
            for (int k_2 = 2; k_2 <= topUpperStory; k_2++)
            {
                bool _1521 = k_2 > 2;
                bool _1531;
                if (_1521)
                {
                    _1531 = (data.x & (1 << (k_2 - 1))) == 0;
                }
                else
                {
                    _1531 = _1521;
                }
                if (_1531)
                {
                    continue;
                }
                float slabH_1 = float(k_2) * 2.9500000476837158203125f;
                float clearK_1 = 1.0f - smoothstep(slabH_1 - 0.2199999988079071044921875f, slabH_1 - 0.0599999986588954925537109375f, canopyClearZ);
                if (clearK_1 > 0.001000000047497451305389404296875f)
                {
                    float prevH_1 = float(k_2 - 1) * 2.9500000476837158203125f;
                    float botK_1 = lerp(prevH_1 - 0.100000001490116119384765625f, slabH_1 - 0.100000001490116119384765625f, smoothstep(prevH_1 - 0.2199999988079071044921875f, prevH_1 - 0.0599999986588954925537109375f, canopyClearZ));
                    float topK_1 = max(canopyTop, slabH_1 + 0.180000007152557373046875f);
                    occ = max(occ, (clearK_1 * smoothstep(botK_1 - botPen, botK_1 + botPen, curRel)) * (1.0f - smoothstep(topK_1 - (0.3499999940395355224609375f * topPen), topK_1 + (0.64999997615814208984375f * topPen), prevRel)));
                }
            }
        }
    }
    if (canopyTop >= 2.900000095367431640625f)
    {
        float eaveStories = clamp(floor((canopyTop + 0.0500000007450580596923828125f) / 2.9500000476837158203125f), 1.0f, float(topUpperStory));
        float eaveBase = eaveStories * 2.9500000476837158203125f;
        float clearE = 1.0f - smoothstep(eaveBase - 0.2199999988079071044921875f, eaveBase - 0.0599999986588954925537109375f, canopyClearZ);
        if (clearE > 0.001000000047497451305389404296875f)
        {
            float topR = max(canopyTop, eaveBase + 0.180000007152557373046875f);
            occ = max(occ, (clearE * smoothstep((eaveBase - 0.14000000059604644775390625f) - botPen, (eaveBase - 0.14000000059604644775390625f) + botPen, curRel)) * (1.0f - smoothstep(topR - (0.3499999940395355224609375f * topPen), topR + (0.64999997615814208984375f * topPen), prevRel)));
        }
    }
    return occ;
}

float canopyOcclusionAt(float2 _point, float canopyClearZ, float qPrevZ, float qZ, float pen)
{
    float2 size = ambient_drift.zw;
    int orientation = int(ambient_clouds.z + 0.5f);
    float2 _1674;
    if (orientation == 1)
    {
        _1674 = float2(_point.y, size.y - _point.x);
    }
    else
    {
        float2 _1688;
        if (orientation == 2)
        {
            _1688 = size - _point;
        }
        else
        {
            float2 _1697;
            if (orientation == 3)
            {
                _1697 = float2(size.x - _point.y, _point.x);
            }
            else
            {
                _1697 = _point;
            }
            _1688 = _1697;
        }
        _1674 = _1688;
    }
    float2 source = _1674;
    bool _1715 = any(bool2(source.x < 0.0f.xx.x, source.y < 0.0f.xx.y));
    bool _1723;
    if (!_1715)
    {
        _1723 = any(bool2(source.x >= size.x, source.y >= size.y));
    }
    else
    {
        _1723 = _1715;
    }
    if (_1723)
    {
        return 0.0f;
    }
    uint _1730_dummy_parameter;
    int2 mapSize = int2(spvTextureSize(overheadMap, uint(0), _1730_dummy_parameter));
    bool _1737 = mapSize.y >= (mapSize.x * 2);
    bool _1743;
    if (_1737)
    {
        _1743 = mapSize.x > 1;
    }
    else
    {
        _1743 = _1737;
    }
    bool hasBand1 = _1743;
    int2 _1746;
    if (hasBand1)
    {
        _1746 = int2(mapSize.x, mapSize.x);
    }
    else
    {
        _1746 = mapSize;
    }
    int2 baseSize = _1746;
    float2 fPos = (source * (float2(baseSize) / max(size, 1.0f.xx))) - 0.5f.xx;
    int2 i0 = int2(floor(fPos));
    float2 f = frac(fPos);
    int2 maxIdx = baseSize - int2(1, 1);
    int2 gi = clamp(i0, int2(0, 0), max((maxIdx - int2(1, 1)), int2(0, 0)));
    float2 gUv = (float2(gi) + 1.0f.xx) / float2(max(mapSize, int2(1, 1)));
    float4 gR = overheadMap.GatherRed(_overheadMap_sampler, gUv);
    float4 gA = overheadMap.GatherAlpha(_overheadMap_sampler, gUv);
    bool _1815 = max(max(gR.x, gR.y), max(gR.z, gR.w)) < 0.123529411852359771728515625f;
    bool _1831;
    if (_1815)
    {
        _1831 = max(max(gA.x, gA.y), max(gA.z, gA.w)) < 0.0058823530562222003936767578125f;
    }
    else
    {
        _1831 = _1815;
    }
    if (_1831)
    {
        return 0.0f;
    }
    int2 p00 = clamp(i0, int2(0, 0), maxIdx);
    int2 p10 = clamp(i0 + int2(1, 0), int2(0, 0), maxIdx);
    int2 p01 = clamp(i0 + int2(0, 1), int2(0, 0), maxIdx);
    int2 p11 = clamp(i0 + int2(1, 1), int2(0, 0), maxIdx);
    int4 c00 = int4((overheadMap.Load(int3(p00, 0)) * 255.0f) + 0.5f.xxxx);
    int4 c10 = int4((overheadMap.Load(int3(p10, 0)) * 255.0f) + 0.5f.xxxx);
    int4 c01 = int4((overheadMap.Load(int3(p01, 0)) * 255.0f) + 0.5f.xxxx);
    int4 c11 = int4((overheadMap.Load(int3(p11, 0)) * 255.0f) + 0.5f.xxxx);
    int rUnion = ((c00.x | c10.x) | c01.x) | c11.x;
    int aMax = max(max(c00.w, c10.w), max(c01.w, c11.w));
    if (((rUnion & 96) == 0) && (aMax <= 1))
    {
        return 0.0f;
    }
    bool _1929 = c00.w != 0;
    bool _1935;
    if (_1929)
    {
        _1935 = c00.w != 255;
    }
    else
    {
        _1935 = _1929;
    }
    bool v00 = _1935;
    bool _1939 = c10.w != 0;
    bool _1945;
    if (_1939)
    {
        _1945 = c10.w != 255;
    }
    else
    {
        _1945 = _1939;
    }
    bool v10 = _1945;
    bool _1949 = c01.w != 0;
    bool _1955;
    if (_1949)
    {
        _1955 = c01.w != 255;
    }
    else
    {
        _1955 = _1949;
    }
    bool v01 = _1955;
    bool _1959 = c11.w != 0;
    bool _1965;
    if (_1959)
    {
        _1965 = c11.w != 255;
    }
    else
    {
        _1965 = _1959;
    }
    bool v11 = _1965;
    if ((((!v00) && (!v10)) && (!v01)) && (!v11))
    {
        return 0.0f;
    }
    float _1982;
    if (v00)
    {
        _1982 = float(((c00.y * 256) + c00.z) - 32768) / 256.0f;
    }
    else
    {
        float _1996;
        if (v10)
        {
            _1996 = float(((c10.y * 256) + c10.z) - 32768) / 256.0f;
        }
        else
        {
            float _2010;
            if (v01)
            {
                _2010 = float(((c01.y * 256) + c01.z) - 32768) / 256.0f;
            }
            else
            {
                _2010 = float(((c11.y * 256) + c11.z) - 32768) / 256.0f;
            }
            _1996 = _2010;
        }
        _1982 = _1996;
    }
    float refBase = _1982;
    if ((qZ - refBase) < 2.5299999713897705078125f)
    {
        return 0.0f;
    }
    float roofOcc = 0.0f;
    if (aMax >= 2)
    {
        float topScale = hasBand1 ? 4.0f : 8.0f;
        if ((qPrevZ - refBase) <= (((float(aMax - 2) / topScale) + 0.60000002384185791015625f) + min(pen, 0.62000000476837158203125f)))
        {
            float2 um = 1.0f.xx - f;
            float4 wx = float4(((um.x * um.x) * um.x) / 6.0f, (((((3.0f * f.x) * f.x) * f.x) - ((6.0f * f.x) * f.x)) + 4.0f) / 6.0f, (((((((-3.0f) * f.x) * f.x) * f.x) + ((3.0f * f.x) * f.x)) + (3.0f * f.x)) + 1.0f) / 6.0f, ((f.x * f.x) * f.x) / 6.0f);
            float4 wy = float4(((um.y * um.y) * um.y) / 6.0f, (((((3.0f * f.y) * f.y) * f.y) - ((6.0f * f.y) * f.y)) + 4.0f) / 6.0f, (((((((-3.0f) * f.y) * f.y) * f.y) + ((3.0f * f.y) * f.y)) + (3.0f * f.y)) + 1.0f) / 6.0f, ((f.y * f.y) * f.y) / 6.0f);
            float2 invM = 1.0f.xx / float2(max(mapSize, int2(1, 1)));
            int2 gTL = clamp(i0 - int2(1, 1), int2(0, 0), max((maxIdx - int2(1, 1)), int2(0, 0)));
            int2 gTR = clamp(i0 + int2(1, -1), int2(0, 0), max((maxIdx - int2(1, 1)), int2(0, 0)));
            int2 gBL = clamp(i0 + int2(-1, 1), int2(0, 0), max((maxIdx - int2(1, 1)), int2(0, 0)));
            int2 gBR = clamp(i0 + int2(1, 1), int2(0, 0), max((maxIdx - int2(1, 1)), int2(0, 0)));
            float4 qTL = floor((overheadMap.GatherAlpha(_overheadMap_sampler, (float2(gTL) + 1.0f.xx) * invM) * 255.0f) + 0.5f.xxxx);
            float4 qTR = floor((overheadMap.GatherAlpha(_overheadMap_sampler, (float2(gTR) + 1.0f.xx) * invM) * 255.0f) + 0.5f.xxxx);
            float4 qBL = floor((overheadMap.GatherAlpha(_overheadMap_sampler, (float2(gBL) + 1.0f.xx) * invM) * 255.0f) + 0.5f.xxxx);
            float4 qBR = floor((overheadMap.GatherAlpha(_overheadMap_sampler, (float2(gBR) + 1.0f.xx) * invM) * 255.0f) + 0.5f.xxxx);
            float4 vTL = step(1.5f.xxxx, qTL) * step(qTL, 254.5f.xxxx);
            float4 vTR = step(1.5f.xxxx, qTR) * step(qTR, 254.5f.xxxx);
            float4 vBL = step(1.5f.xxxx, qBL) * step(qBL, 254.5f.xxxx);
            float4 vBR = step(1.5f.xxxx, qBR) * step(qBR, 254.5f.xxxx);
            float4 wTL = vTL * float4(wx.x * wy.y, wx.y * wy.y, wx.y * wy.x, wx.x * wy.x);
            float4 wTR = vTR * float4(wx.z * wy.y, wx.w * wy.y, wx.w * wy.x, wx.z * wy.x);
            float4 wBL = vBL * float4(wx.x * wy.w, wx.y * wy.w, wx.y * wy.z, wx.x * wy.z);
            float4 wBR = vBR * float4(wx.z * wy.w, wx.w * wy.w, wx.w * wy.z, wx.z * wy.z);
            float roofW = ((dot(wTL, 1.0f.xxxx) + dot(wTR, 1.0f.xxxx)) + dot(wBL, 1.0f.xxxx)) + dot(wBR, 1.0f.xxxx);
            if (roofW > 9.9999997473787516355514526367188e-05f)
            {
                float sumTop = (((dot(wTL, qTL - 2.0f.xxxx) + dot(wTR, qTR - 2.0f.xxxx)) + dot(wBL, qBL - 2.0f.xxxx)) + dot(wBR, qBR - 2.0f.xxxx)) / topScale;
                float smoothRoofTop = sumTop / roofW;
                bool _2463 = c00.w >= 2;
                bool _2469;
                if (_2463)
                {
                    _2469 = c00.w != 255;
                }
                else
                {
                    _2469 = _2463;
                }
                int4 _2470;
                if (_2469)
                {
                    _2470 = c00;
                }
                else
                {
                    bool _2477 = c10.w >= 2;
                    bool _2483;
                    if (_2477)
                    {
                        _2483 = c10.w != 255;
                    }
                    else
                    {
                        _2483 = _2477;
                    }
                    int4 _2484;
                    if (_2483)
                    {
                        _2484 = c10;
                    }
                    else
                    {
                        bool _2491 = c01.w >= 2;
                        bool _2497;
                        if (_2491)
                        {
                            _2497 = c01.w != 255;
                        }
                        else
                        {
                            _2497 = _2491;
                        }
                        bool4 _2501 = _2497.xxxx;
                        _2484 = int4(_2501.x ? c01.x : c11.x, _2501.y ? c01.y : c11.y, _2501.z ? c01.z : c11.z, _2501.w ? c01.w : c11.w);
                    }
                    _2470 = _2484;
                }
                int4 cRef = _2470;
                int4 param = cRef;
                int param_1 = 0;
                bool param_2 = hasBand1;
                float param_3 = canopyClearZ;
                float param_4 = qPrevZ;
                float param_5 = qZ;
                float param_6 = pen;
                float param_7 = smoothRoofTop;
                roofOcc = clamp(roofW, 0.0f, 1.0f) * canopyBlockedTexel(param, param_1, param_2, param_3, param_4, param_5, param_6, param_7);
            }
        }
    }
    if ((rUnion & 96) == 0)
    {
        return roofOcc;
    }
    int s00 = 0;
    int s10 = 0;
    int s01 = 0;
    int s11 = 0;
    bool _2541;
    if (hasBand1)
    {
        _2541 = (rUnion & 64) != 0;
    }
    else
    {
        _2541 = hasBand1;
    }
    if (_2541)
    {
        int2 bOff = int2(0, baseSize.y);
        if ((c00.x & 64) != 0)
        {
            int4 d = int4((overheadMap.Load(int3(p00 + bOff, 0)) * 255.0f) + 0.5f.xxxx);
            s00 = d.z | (d.w << 8);
        }
        if ((c10.x & 64) != 0)
        {
            int4 d_1 = int4((overheadMap.Load(int3(p10 + bOff, 0)) * 255.0f) + 0.5f.xxxx);
            s10 = d_1.z | (d_1.w << 8);
        }
        if ((c01.x & 64) != 0)
        {
            int4 d_2 = int4((overheadMap.Load(int3(p01 + bOff, 0)) * 255.0f) + 0.5f.xxxx);
            s01 = d_2.z | (d_2.w << 8);
        }
        if ((c11.x & 64) != 0)
        {
            int4 d_3 = int4((overheadMap.Load(int3(p11 + bOff, 0)) * 255.0f) + 0.5f.xxxx);
            s11 = d_3.z | (d_3.w << 8);
        }
    }
    float _2645;
    if ((c00.x & 96) != 0)
    {
        int4 param_8 = int4(c00.xyz, 1);
        int param_9 = s00;
        bool param_10 = hasBand1;
        float param_11 = canopyClearZ;
        float param_12 = qPrevZ;
        float param_13 = qZ;
        float param_14 = pen;
        float param_15 = -1.0f;
        _2645 = canopyBlockedTexel(param_8, param_9, param_10, param_11, param_12, param_13, param_14, param_15);
    }
    else
    {
        _2645 = 0.0f;
    }
    float b00 = _2645;
    float _2677;
    if ((c10.x & 96) != 0)
    {
        int4 param_16 = int4(c10.xyz, 1);
        int param_17 = s10;
        bool param_18 = hasBand1;
        float param_19 = canopyClearZ;
        float param_20 = qPrevZ;
        float param_21 = qZ;
        float param_22 = pen;
        float param_23 = -1.0f;
        _2677 = canopyBlockedTexel(param_16, param_17, param_18, param_19, param_20, param_21, param_22, param_23);
    }
    else
    {
        _2677 = 0.0f;
    }
    float b10 = _2677;
    float _2708;
    if ((c01.x & 96) != 0)
    {
        int4 param_24 = int4(c01.xyz, 1);
        int param_25 = s01;
        bool param_26 = hasBand1;
        float param_27 = canopyClearZ;
        float param_28 = qPrevZ;
        float param_29 = qZ;
        float param_30 = pen;
        float param_31 = -1.0f;
        _2708 = canopyBlockedTexel(param_24, param_25, param_26, param_27, param_28, param_29, param_30, param_31);
    }
    else
    {
        _2708 = 0.0f;
    }
    float b01 = _2708;
    float _2739;
    if ((c11.x & 96) != 0)
    {
        int4 param_32 = int4(c11.xyz, 1);
        int param_33 = s11;
        bool param_34 = hasBand1;
        float param_35 = canopyClearZ;
        float param_36 = qPrevZ;
        float param_37 = qZ;
        float param_38 = pen;
        float param_39 = -1.0f;
        _2739 = canopyBlockedTexel(param_32, param_33, param_34, param_35, param_36, param_37, param_38, param_39);
    }
    else
    {
        _2739 = 0.0f;
    }
    float b11 = _2739;
    return max(roofOcc, lerp(lerp(b00, b10, f.x), lerp(b01, b11, f.x), f.y));
}

bool voxelColumnOverlap(float2 xy, float qMinZ, float qMaxZ, int vAoSize, int vAoYBase, float2 lotSz)
{
    bool _7243 = xy.x < (-0.449999988079071044921875f);
    bool _7250;
    if (!_7243)
    {
        _7250 = xy.y < (-0.449999988079071044921875f);
    }
    else
    {
        _7250 = _7243;
    }
    bool _7260;
    if (!_7250)
    {
        _7260 = xy.x > (lotSz.x + 0.449999988079071044921875f);
    }
    else
    {
        _7260 = _7250;
    }
    bool _7270;
    if (!_7260)
    {
        _7270 = xy.y > (lotSz.y + 0.449999988079071044921875f);
    }
    else
    {
        _7270 = _7260;
    }
    if (_7270)
    {
        return false;
    }
    int2 cg = clamp(int2(floor(xy * 8.0f)), int2(0, 0), (vAoSize - 1).xx);
    int y = vAoYBase + cg.y;
    int allMaxB = int((voxelMap.Load(int3(int2(cg.x, y), 0)).w * 255.0f) + 0.5f);
    bool _7301 = allMaxB == 0;
    bool _7314;
    if (!_7301)
    {
        _7314 = qMinZ > ((float(allMaxB - 1) * 0.125f) - 3.61999988555908203125f);
    }
    else
    {
        _7314 = _7301;
    }
    if (_7314)
    {
        return false;
    }
    int allMinB = int((voxelMap.Load(int3(int2(vAoSize + cg.x, y), 0)).w * 255.0f) + 0.5f);
    bool _7333 = allMinB > 0;
    bool _7344;
    if (_7333)
    {
        _7344 = qMaxZ < ((float(allMinB - 1) * 0.125f) - 4.38000011444091796875f);
    }
    else
    {
        _7344 = _7333;
    }
    if (_7344)
    {
        return false;
    }
    int s1MaxB = int((voxelMap.Load(int3(int2((2 * vAoSize) + cg.x, y), 0)).w * 255.0f) + 0.5f);
    bool _7364 = s1MaxB == 0;
    bool _7375;
    if (!_7364)
    {
        _7375 = qMinZ > ((float(s1MaxB - 1) * 0.125f) - 3.61999988555908203125f);
    }
    else
    {
        _7375 = _7364;
    }
    if (_7375)
    {
        int upMinB = int((voxelMap.Load(int3(int2((3 * vAoSize) + cg.x, y), 0)).w * 255.0f) + 0.5f);
        bool _7394 = upMinB == 0;
        bool _7405;
        if (!_7394)
        {
            _7405 = qMaxZ < ((float(upMinB - 1) * 0.125f) - 4.38000011444091796875f);
        }
        else
        {
            _7405 = _7394;
        }
        if (_7405)
        {
            return false;
        }
    }
    return true;
}

float sampleHullIntervalSlice(float2 op, float kMin, float kMax, float pad, float kTop, int yOffset, int2 sliceMax, float2 invVSize)
{
    float2 p = op - 0.5f.xx;
    int2 i0 = int2(floor(p));
    int2 gi = clamp(i0, int2(0, 0), max((sliceMax - int2(1, 1)), int2(0, 0)));
    float2 gUv = (float2(gi) + float2(1.0f, float(yOffset) + 1.0f)) * invVSize;
    float4 gR = voxelMap.GatherRed(_voxelMap_sampler, gUv) * 255.0f;
    float maxR = max(max(gR.x, gR.y), max(gR.z, gR.w));
    bool _6542 = maxR < 0.5f;
    bool _6553;
    if (!_6542)
    {
        _6553 = (maxR - 14.8999996185302734375f) < (kMin - pad);
    }
    else
    {
        _6553 = _6542;
    }
    if (_6553)
    {
        return 0.0f;
    }
    float4 gB = voxelMap.GatherBlue(_voxelMap_sampler, gUv) * 255.0f;
    bool _6566 = gR.x > 0.5f;
    bool _6576;
    if (_6566)
    {
        _6576 = (gR.x - 14.8999996185302734375f) >= (kMin - pad);
    }
    else
    {
        _6576 = _6566;
    }
    bool _6587;
    if (_6576)
    {
        _6587 = (gB.x - 16.1000003814697265625f) <= (kMax + pad);
    }
    else
    {
        _6587 = _6576;
    }
    bool _6590 = gR.y > 0.5f;
    bool _6600;
    if (_6590)
    {
        _6600 = (gR.y - 14.8999996185302734375f) >= (kMin - pad);
    }
    else
    {
        _6600 = _6590;
    }
    bool _6610;
    if (_6600)
    {
        _6610 = (gB.y - 16.1000003814697265625f) <= (kMax + pad);
    }
    else
    {
        _6610 = _6600;
    }
    bool _6613 = gR.z > 0.5f;
    bool _6623;
    if (_6613)
    {
        _6623 = (gR.z - 14.8999996185302734375f) >= (kMin - pad);
    }
    else
    {
        _6623 = _6613;
    }
    bool _6633;
    if (_6623)
    {
        _6633 = (gB.z - 16.1000003814697265625f) <= (kMax + pad);
    }
    else
    {
        _6633 = _6623;
    }
    bool _6636 = gR.w > 0.5f;
    bool _6646;
    if (_6636)
    {
        _6646 = (gR.w - 14.8999996185302734375f) >= (kMin - pad);
    }
    else
    {
        _6646 = _6636;
    }
    bool _6656;
    if (_6646)
    {
        _6656 = (gB.w - 16.1000003814697265625f) <= (kMax + pad);
    }
    else
    {
        _6656 = _6646;
    }
    bool4 cand = bool4(_6587, _6610, _6633, _6656);
    if (!any(cand))
    {
        return 0.0f;
    }
    float2 f = clamp(p - float2(i0), 0.0f.xx, 1.0f.xx);
    if (all(bool2(gi.x == i0.x, gi.y == i0.y)))
    {
        float4 gG = voxelMap.GatherGreen(_voxelMap_sampler, gUv) * 255.0f;
        float4 gA = voxelMap.GatherAlpha(_voxelMap_sampler, gUv) * 255.0f;
        float4 fCode = (floor(gR + 0.5f.xxxx) * 256.0f) + floor(gG + 0.5f.xxxx);
        float4 bCode = (floor(gB + 0.5f.xxxx) * 256.0f) + floor(gA + 0.5f.xxxx);
        float4 fk = (fCode * 0.00390625f) - 16.0f.xxxx;
        float4 bk = (bCode * 0.00390625f) - 16.0f.xxxx;
        float4 nz = step(0.5f.xxxx, fCode);
        float4 vv = (nz * smoothstep((-pad).xxxx, kTop.xxxx, fk - kMin.xxxx)) * smoothstep((-pad).xxxx, kTop.xxxx, kMax.xxxx - bk);
        return lerp(lerp(vv.w, vv.z, f.x), lerp(vv.x, vv.y, f.x), f.y);
    }
    int2 c00 = clamp(i0, int2(0, 0), sliceMax);
    int2 c10 = clamp(i0 + int2(1, 0), int2(0, 0), sliceMax);
    int2 c01 = clamp(i0 + int2(0, 1), int2(0, 0), sliceMax);
    int2 c11 = clamp(i0 + int2(1, 1), int2(0, 0), sliceMax);
    int4 r00 = int4((voxelMap.Load(int3(int2(c00.x, c00.y + yOffset), 0)) * 255.0f) + 0.5f.xxxx);
    int4 r10 = int4((voxelMap.Load(int3(int2(c10.x, c10.y + yOffset), 0)) * 255.0f) + 0.5f.xxxx);
    int4 r01 = int4((voxelMap.Load(int3(int2(c01.x, c01.y + yOffset), 0)) * 255.0f) + 0.5f.xxxx);
    int4 r11 = int4((voxelMap.Load(int3(int2(c11.x, c11.y + yOffset), 0)) * 255.0f) + 0.5f.xxxx);
    int f00 = (r00.x * 256) + r00.y;
    int f10 = (r10.x * 256) + r10.y;
    int f01 = (r01.x * 256) + r01.y;
    int f11 = (r11.x * 256) + r11.y;
    if ((((f00 | f10) | f01) | f11) == 0)
    {
        return 0.0f;
    }
    float _6888;
    if (f00 == 0)
    {
        _6888 = 0.0f;
    }
    else
    {
        _6888 = smoothstep(-pad, kTop, ((float(f00) / 256.0f) - 16.0f) - kMin) * smoothstep(-pad, kTop, kMax - ((float((r00.z * 256) + r00.w) / 256.0f) - 16.0f));
    }
    float v00 = _6888;
    float _6922;
    if (f10 == 0)
    {
        _6922 = 0.0f;
    }
    else
    {
        _6922 = smoothstep(-pad, kTop, ((float(f10) / 256.0f) - 16.0f) - kMin) * smoothstep(-pad, kTop, kMax - ((float((r10.z * 256) + r10.w) / 256.0f) - 16.0f));
    }
    float v10 = _6922;
    float _6956;
    if (f01 == 0)
    {
        _6956 = 0.0f;
    }
    else
    {
        _6956 = smoothstep(-pad, kTop, ((float(f01) / 256.0f) - 16.0f) - kMin) * smoothstep(-pad, kTop, kMax - ((float((r01.z * 256) + r01.w) / 256.0f) - 16.0f));
    }
    float v01 = _6956;
    float _6990;
    if (f11 == 0)
    {
        _6990 = 0.0f;
    }
    else
    {
        _6990 = smoothstep(-pad, kTop, ((float(f11) / 256.0f) - 16.0f) - kMin) * smoothstep(-pad, kTop, kMax - ((float((r11.z * 256) + r11.w) / 256.0f) - 16.0f));
    }
    float v11 = _6990;
    return lerp(lerp(v00, v10, f.x), lerp(v01, v11, f.x), f.y);
}

float evalHullInterval3D(float3 qSub, float3 halfStepQ, float pad, float kTop, int2 oSize, int halfH, float topMarginHalf, int2 sliceMax, float2 lotSz, float2 invVSize)
{
    float2 op0 = float2(((qSub.x - qSub.y) + lotSz.x) * 16.0f, (((qSub.x + qSub.y) * 8.0f) - (qSub.z * 20.0f)) + topMarginHalf);
    bool _7061 = any(bool2(op0.x < 0.0f.xx.x, op0.y < 0.0f.xx.y));
    bool _7071;
    if (!_7061)
    {
        _7071 = op0.x >= float(oSize.x);
    }
    else
    {
        _7071 = _7061;
    }
    bool _7080;
    if (!_7071)
    {
        _7080 = op0.y >= float(halfH);
    }
    else
    {
        _7080 = _7071;
    }
    if (_7080)
    {
        return 0.0f;
    }
    float k0Mid = (qSub.x + qSub.y) + (0.800000011920928955078125f * qSub.z);
    float dk0 = abs((halfStepQ.x + halfStepQ.y) + (0.800000011920928955078125f * halfStepQ.z));
    float2 param = op0;
    float param_1 = k0Mid - dk0;
    float param_2 = k0Mid + dk0;
    float param_3 = pad;
    float param_4 = kTop;
    int param_5 = 0;
    int2 param_6 = sliceMax;
    float2 param_7 = invVSize;
    float in0 = sampleHullIntervalSlice(param, param_1, param_2, param_3, param_4, param_5, param_6, param_7);
    if (in0 <= 0.004999999888241291046142578125f)
    {
        return 0.0f;
    }
    float3 qB = float3(lotSz.y - qSub.y, qSub.x, qSub.z);
    float2 op1 = float2(((qB.x - qB.y) + lotSz.x) * 16.0f, (((qB.x + qB.y) * 8.0f) - (qB.z * 20.0f)) + topMarginHalf);
    bool _7168 = any(bool2(op1.x < 0.0f.xx.x, op1.y < 0.0f.xx.y));
    bool _7178;
    if (!_7168)
    {
        _7178 = op1.x >= float(oSize.x);
    }
    else
    {
        _7178 = _7168;
    }
    bool _7187;
    if (!_7178)
    {
        _7187 = op1.y >= float(halfH);
    }
    else
    {
        _7187 = _7178;
    }
    if (_7187)
    {
        return 0.0f;
    }
    float k1Mid = (qB.x + qB.y) + (0.800000011920928955078125f * qB.z);
    float dk1 = abs(((-halfStepQ.y) + halfStepQ.x) + (0.800000011920928955078125f * halfStepQ.z));
    float2 param_8 = op1;
    float param_9 = k1Mid - dk1;
    float param_10 = k1Mid + dk1;
    float param_11 = pad;
    float param_12 = kTop;
    int param_13 = halfH;
    int2 param_14 = sliceMax;
    float2 param_15 = invVSize;
    float in1 = sampleHullIntervalSlice(param_8, param_9, param_10, param_11, param_12, param_13, param_14, param_15);
    return min(in0, in1);
}

void stepHullCone4(float3 qMid, float3 dQ, float3 coneU, float3 coneV, float rTiles, float pad, float kTop, float distFade, int2 oSize, int halfH, float topMarginHalf, int2 sliceMax, float2 lotSz, float2 invVSize, inout float4 laneLit)
{
    float marginPx = (rTiles * 24.0f) + 3.0f;
    float2 op0Mid = float2(((qMid.x - qMid.y) + lotSz.x) * 16.0f, (((qMid.x + qMid.y) * 8.0f) - (qMid.z * 20.0f)) + topMarginHalf);
    float2 _7443 = (-marginPx).xx;
    bool _7445 = any(bool2(op0Mid.x < _7443.x, op0Mid.y < _7443.y));
    bool _7457;
    if (!_7445)
    {
        _7457 = op0Mid.x >= (float(oSize.x) + marginPx);
    }
    else
    {
        _7457 = _7445;
    }
    bool _7468;
    if (!_7457)
    {
        _7468 = op0Mid.y >= (float(halfH) + marginPx);
    }
    else
    {
        _7468 = _7457;
    }
    if (_7468)
    {
        return;
    }
    float3 qBMid = float3(lotSz.y - qMid.y, qMid.x, qMid.z);
    float2 op1Mid = float2(((qBMid.x - qBMid.y) + lotSz.x) * 16.0f, (((qBMid.x + qBMid.y) * 8.0f) - (qBMid.z * 20.0f)) + topMarginHalf);
    float2 _7509 = (-marginPx).xx;
    bool _7511 = any(bool2(op1Mid.x < _7509.x, op1Mid.y < _7509.y));
    bool _7523;
    if (!_7511)
    {
        _7523 = op1Mid.x >= (float(oSize.x) + marginPx);
    }
    else
    {
        _7523 = _7511;
    }
    bool _7534;
    if (!_7523)
    {
        _7534 = op1Mid.y >= (float(halfH) + marginPx);
    }
    else
    {
        _7534 = _7523;
    }
    if (_7534)
    {
        return;
    }
    float3 halfStepQ = dQ * 0.5f;
    if (rTiles <= 0.02199999988079071044921875f)
    {
        if (max(max(laneLit.x, laneLit.y), max(laneLit.z, laneLit.w)) > 0.006000000052154064178466796875f)
        {
            float3 param = qMid;
            float3 param_1 = halfStepQ;
            float param_2 = pad;
            float param_3 = kTop;
            int2 param_4 = oSize;
            int param_5 = halfH;
            float param_6 = topMarginHalf;
            int2 param_7 = sliceMax;
            float2 param_8 = lotSz;
            float2 param_9 = invVSize;
            float occC = evalHullInterval3D(param, param_1, param_2, param_3, param_4, param_5, param_6, param_7, param_8, param_9) * distFade;
            laneLit = min(laneLit, (1.0f - occC).xxxx);
        }
        return;
    }
    float3 uScaled = coneU * rTiles;
    float3 vScaled = coneV * rTiles;
    float3 off0 = (uScaled * 0.1599999964237213134765625f) + (vScaled * 0.36000001430511474609375f);
    float3 off1 = ((-uScaled) * 0.579999983310699462890625f) + (vScaled * 0.300000011920928955078125f);
    float3 off2 = ((-uScaled) * 0.439999997615814208984375f) - (vScaled * 0.680000007152557373046875f);
    float3 off3 = (uScaled * 0.86000001430511474609375f) + (vScaled * 0.0199999995529651641845703125f);
    if (laneLit.x > 0.006000000052154064178466796875f)
    {
        float3 param_10 = qMid + off0;
        float3 param_11 = halfStepQ;
        float param_12 = pad;
        float param_13 = kTop;
        int2 param_14 = oSize;
        int param_15 = halfH;
        float param_16 = topMarginHalf;
        int2 param_17 = sliceMax;
        float2 param_18 = lotSz;
        float2 param_19 = invVSize;
        float occ0 = evalHullInterval3D(param_10, param_11, param_12, param_13, param_14, param_15, param_16, param_17, param_18, param_19) * distFade;
        laneLit.x = min(laneLit.x, 1.0f - occ0);
    }
    if (laneLit.y > 0.006000000052154064178466796875f)
    {
        float3 param_20 = qMid + off1;
        float3 param_21 = halfStepQ;
        float param_22 = pad;
        float param_23 = kTop;
        int2 param_24 = oSize;
        int param_25 = halfH;
        float param_26 = topMarginHalf;
        int2 param_27 = sliceMax;
        float2 param_28 = lotSz;
        float2 param_29 = invVSize;
        float occ1 = evalHullInterval3D(param_20, param_21, param_22, param_23, param_24, param_25, param_26, param_27, param_28, param_29) * distFade;
        laneLit.y = min(laneLit.y, 1.0f - occ1);
    }
    if (laneLit.z > 0.006000000052154064178466796875f)
    {
        float3 param_30 = qMid + off2;
        float3 param_31 = halfStepQ;
        float param_32 = pad;
        float param_33 = kTop;
        int2 param_34 = oSize;
        int param_35 = halfH;
        float param_36 = topMarginHalf;
        int2 param_37 = sliceMax;
        float2 param_38 = lotSz;
        float2 param_39 = invVSize;
        float occ2 = evalHullInterval3D(param_30, param_31, param_32, param_33, param_34, param_35, param_36, param_37, param_38, param_39) * distFade;
        laneLit.z = min(laneLit.z, 1.0f - occ2);
    }
    if (laneLit.w > 0.006000000052154064178466796875f)
    {
        float3 param_40 = qMid + off3;
        float3 param_41 = halfStepQ;
        float param_42 = pad;
        float param_43 = kTop;
        int2 param_44 = oSize;
        int param_45 = halfH;
        float param_46 = topMarginHalf;
        int2 param_47 = sliceMax;
        float2 param_48 = lotSz;
        float2 param_49 = invVSize;
        float occ3 = evalHullInterval3D(param_40, param_41, param_42, param_43, param_44, param_45, param_46, param_47, param_48, param_49) * distFade;
        laneLit.w = min(laneLit.w, 1.0f - occ3);
    }
}

float sceneryShellOcc(float2 sp, float2 scSize, float key, float shellDepth, float frontSoft)
{
    bool _6019 = any(bool2(sp.x < 1.0f.xx.x, sp.y < 1.0f.xx.y));
    bool _6029;
    if (!_6019)
    {
        float2 _6026 = scSize - 1.0f.xx;
        _6029 = any(bool2(sp.x >= _6026.x, sp.y >= _6026.y));
    }
    else
    {
        _6029 = _6019;
    }
    if (_6029)
    {
        return 0.0f;
    }
    float4 wFront = sceneryDepthMap.GatherRed(_sceneryDepthMap_sampler, sp / scSize);
    if (min(min(wFront.x, wFront.y), min(wFront.z, wFront.w)) >= 0.99989998340606689453125f)
    {
        return 0.0f;
    }
    float2 f = frac(sp - 0.5f.xx);
    float backSoft = max(0.180000007152557373046875f, 0.449999988079071044921875f * shellDepth);
    float4 vFront = step(wFront, 0.99989998340606689453125f.xxxx);
    float4 bFront = ((0.62000000476837158203125f.xxxx - wFront) / 0.0030000000260770320892333984375f.xxxx) - key.xxxx;
    float4 shl = (vFront * clamp((bFront + (0.550000011920928955078125f * frontSoft).xxxx) / frontSoft.xxxx, 0.0f.xxxx, 1.0f.xxxx)) * clamp((shellDepth.xxxx - bFront) / backSoft.xxxx, 0.0f.xxxx, 1.0f.xxxx);
    return lerp(lerp(shl.w, shl.z, f.x), lerp(shl.x, shl.y, f.x), f.y);
}

void stepSceneryCone4(float3 qMid, float3 dQ, float3 rotU, float3 rotV, float rTiles, float shellDepth, float frontSoft, float distFade, float2 scSize, inout float4 laneLit)
{
    float scScale = ambient_sceneryShadowView.z;
    float3 param = qMid;
    float2 spMid = ambient_sceneryShadowView.xy + (sceneOf(param) * scScale);
    float marginPx = (((rTiles * 42.0f) + 3.0f) * scScale) + 2.0f;
    float2 _6146 = (-marginPx).xx;
    bool _6148 = any(bool2(spMid.x < _6146.x, spMid.y < _6146.y));
    bool _6159;
    if (!_6148)
    {
        float2 _6156 = scSize + marginPx.xx;
        _6159 = any(bool2(spMid.x >= _6156.x, spMid.y >= _6156.y));
    }
    else
    {
        _6159 = _6148;
    }
    if (_6159)
    {
        return;
    }
    float kMid = (qMid.x + qMid.y) + (0.800000011920928955078125f * qMid.z);
    float dkHalf = 0.5f * abs((dQ.x + dQ.y) + (0.800000011920928955078125f * dQ.z));
    float effFront = frontSoft + dkHalf;
    float effShell = shellDepth + dkHalf;
    if (rTiles <= 0.02199999988079071044921875f)
    {
        if (max(max(laneLit.x, laneLit.y), max(laneLit.z, laneLit.w)) > 0.006000000052154064178466796875f)
        {
            float2 param_1 = spMid;
            float2 param_2 = scSize;
            float param_3 = kMid;
            float param_4 = effShell;
            float param_5 = effFront;
            float occC = sceneryShellOcc(param_1, param_2, param_3, param_4, param_5) * distFade;
            laneLit = min(laneLit, (1.0f - occC).xxxx);
        }
        return;
    }
    float3 uScaled = rotU * rTiles;
    float3 vScaled = rotV * rTiles;
    float3 off0 = (uScaled * 0.1599999964237213134765625f) + (vScaled * 0.36000001430511474609375f);
    float3 off1 = ((-uScaled) * 0.579999983310699462890625f) + (vScaled * 0.300000011920928955078125f);
    float3 off2 = ((-uScaled) * 0.439999997615814208984375f) - (vScaled * 0.680000007152557373046875f);
    float3 off3 = (uScaled * 0.86000001430511474609375f) + (vScaled * 0.0199999995529651641845703125f);
    if (laneLit.x > 0.006000000052154064178466796875f)
    {
        float2 sp0 = spMid + (float2(32.0f * (off0.x - off0.y), (16.0f * (off0.x + off0.y)) - (40.0f * off0.z)) * scScale);
        float2 param_6 = sp0;
        float2 param_7 = scSize;
        float param_8 = ((kMid + off0.x) + off0.y) + (0.800000011920928955078125f * off0.z);
        float param_9 = effShell;
        float param_10 = effFront;
        float occ0 = sceneryShellOcc(param_6, param_7, param_8, param_9, param_10) * distFade;
        laneLit.x = min(laneLit.x, 1.0f - occ0);
    }
    if (laneLit.y > 0.006000000052154064178466796875f)
    {
        float2 sp1 = spMid + (float2(32.0f * (off1.x - off1.y), (16.0f * (off1.x + off1.y)) - (40.0f * off1.z)) * scScale);
        float2 param_11 = sp1;
        float2 param_12 = scSize;
        float param_13 = ((kMid + off1.x) + off1.y) + (0.800000011920928955078125f * off1.z);
        float param_14 = effShell;
        float param_15 = effFront;
        float occ1 = sceneryShellOcc(param_11, param_12, param_13, param_14, param_15) * distFade;
        laneLit.y = min(laneLit.y, 1.0f - occ1);
    }
    if (laneLit.z > 0.006000000052154064178466796875f)
    {
        float2 sp2 = spMid + (float2(32.0f * (off2.x - off2.y), (16.0f * (off2.x + off2.y)) - (40.0f * off2.z)) * scScale);
        float2 param_16 = sp2;
        float2 param_17 = scSize;
        float param_18 = ((kMid + off2.x) + off2.y) + (0.800000011920928955078125f * off2.z);
        float param_19 = effShell;
        float param_20 = effFront;
        float occ2 = sceneryShellOcc(param_16, param_17, param_18, param_19, param_20) * distFade;
        laneLit.z = min(laneLit.z, 1.0f - occ2);
    }
    if (laneLit.w > 0.006000000052154064178466796875f)
    {
        float2 sp3 = spMid + (float2(32.0f * (off3.x - off3.y), (16.0f * (off3.x + off3.y)) - (40.0f * off3.z)) * scScale);
        float2 param_21 = sp3;
        float2 param_22 = scSize;
        float param_23 = ((kMid + off3.x) + off3.y) + (0.800000011920928955078125f * off3.z);
        float param_24 = effShell;
        float param_25 = effFront;
        float occ3 = sceneryShellOcc(param_21, param_22, param_23, param_24, param_25) * distFade;
        laneLit.w = min(laneLit.w, 1.0f - occ3);
    }
}

float dynamicSimOccInterval(float2 wp, float2 wSize, float kMin, float kMax, float pad)
{
    bool _5681 = any(bool2(wp.x < 0.5f.xx.x, wp.y < 0.5f.xx.y));
    bool _5691;
    if (!_5681)
    {
        float2 _5688 = wSize - 0.5f.xx;
        _5691 = any(bool2(wp.x >= _5688.x, wp.y >= _5688.y));
    }
    else
    {
        _5691 = _5681;
    }
    if (_5691)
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
    float4 valid = step(wFront, 0.99989998340606689453125f.xxxx) * step(9.9999997473787516355514526367188e-05f.xxxx, wBack);
    float4 fKey = (0.62000000476837158203125f.xxxx - wFront) / 0.0030000000260770320892333984375f.xxxx;
    float4 bKey = (0.62000000476837158203125f.xxxx - wBack) / 0.0030000000260770320892333984375f.xxxx;
    float4 inSim = (valid * smoothstep((-pad).xxxx, 0.0500000007450580596923828125f.xxxx, fKey - kMin.xxxx)) * smoothstep((-pad).xxxx, 0.0500000007450580596923828125f.xxxx, kMax.xxxx - bKey);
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
    bool _5840 = wpMid.x < (ambient_dynShadowBounds.x - rBound);
    bool _5851;
    if (!_5840)
    {
        _5851 = wpMid.y < (ambient_dynShadowBounds.y - rBound);
    }
    else
    {
        _5851 = _5840;
    }
    bool _5862;
    if (!_5851)
    {
        _5862 = wpMid.x > (ambient_dynShadowBounds.z + rBound);
    }
    else
    {
        _5862 = _5851;
    }
    bool _5873;
    if (!_5862)
    {
        _5873 = wpMid.y > (ambient_dynShadowBounds.w + rBound);
    }
    else
    {
        _5873 = _5862;
    }
    if (_5873)
    {
        return;
    }
    bool _5880 = any(bool2(wpMid.x < (-3.0f).xx.x, wpMid.y < (-3.0f).xx.y));
    bool _5890;
    if (!_5880)
    {
        float2 _5887 = wSize + 3.0f.xx;
        _5890 = any(bool2(wpMid.x >= _5887.x, wpMid.y >= _5887.y));
    }
    else
    {
        _5890 = _5880;
    }
    if (_5890)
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
            float2 param = wpMid;
            float2 param_1 = wSize;
            float param_2 = kMin;
            float param_3 = kMax;
            float param_4 = pad;
            float occ = dynamicSimOccInterval(param, param_1, param_2, param_3, param_4) * distFade;
            simLaneLit = min(simLaneLit, (1.0f - occ).xx);
        }
        return;
    }
    float2 off = simOffUnit * (0.579999983310699462890625f * rPx);
    if (simLaneLit.x > 0.006000000052154064178466796875f)
    {
        float2 param_5 = wpMid - off;
        float2 param_6 = wSize;
        float param_7 = kMin;
        float param_8 = kMax;
        float param_9 = pad;
        float occ0 = dynamicSimOccInterval(param_5, param_6, param_7, param_8, param_9) * distFade;
        simLaneLit.x = min(simLaneLit.x, 1.0f - occ0);
    }
    if (simLaneLit.y > 0.006000000052154064178466796875f)
    {
        float2 param_10 = wpMid + off;
        float2 param_11 = wSize;
        float param_12 = kMin;
        float param_13 = kMax;
        float param_14 = pad;
        float occ1 = dynamicSimOccInterval(param_10, param_11, param_12, param_13, param_14) * distFade;
        simLaneLit.y = min(simLaneLit.y, 1.0f - occ1);
    }
}

float3 sunMarchFast(float3 here, float start, float canopyClearZ, float selfSimGuard, float scenerySelfGuard, float ignPhase, float ignAngle, int2 vSize, int stories)
{
    bool hasVoxels = vSize.x > 1;
    float2 invVSize = 1.0f.xx / float2(max(vSize, int2(1, 1)));
    uint _7878_dummy_parameter;
    float2 wSize = float2(int2(spvTextureSize(worldDepthMap, uint(0), _7878_dummy_parameter)));
    uint _7883_dummy_parameter;
    float2 scSize = float2(int2(spvTextureSize(sceneryDepthMap, uint(0), _7883_dummy_parameter)));
    bool _7888 = ambient_sceneryShadowView.w > 0.5f;
    bool _7894;
    if (_7888)
    {
        _7894 = scSize.x > 1.5f;
    }
    else
    {
        _7894 = _7888;
    }
    bool hasScenery = _7894;
    uint _7898_dummy_parameter;
    bool hasOverhead = int2(spvTextureSize(overheadMap, uint(0), _7898_dummy_parameter)).x > 1;
    int _7903;
    if (hasVoxels)
    {
        int2 param = vSize;
        _7903 = voxelAoRows(param);
    }
    else
    {
        _7903 = 1;
    }
    int vAoRows = _7903;
    int vHalfH = ((vSize.x / 2) + 128) + (256 * vAoRows);
    int vAoSize = vSize.x / 4;
    int vAoYBase = vHalfH * 2;
    bool _7930 = hasVoxels && (vAoSize > 0);
    bool _7939;
    if (_7930)
    {
        _7939 = vSize.y >= (vAoYBase + vAoSize);
    }
    else
    {
        _7939 = _7930;
    }
    bool hasColBounds = _7939;
    float vTopMarginHalf = float(64 + (256 * vAoRows));
    int2 vSliceMax = int2(vSize.x - 1, vHalfH - 1);
    float2 sLotSz = max(ambient_drift.zw, 1.0f.xx);
    int orient = int(ambient_clouds.z + 0.5f);
    float2 _7966;
    if ((orient & 1) == 0)
    {
        _7966 = ambient_drift.zw;
    }
    else
    {
        _7966 = ambient_drift.wz;
    }
    float2 camLotSz = max(_7966, 1.0f.xx);
    uint _7981_dummy_parameter;
    int2 mSize = int2(spvTextureSize(indoorMap, uint(0), _7981_dummy_parameter));
    int2 param_1 = mSize;
    int mBandH = indoorBandH(param_1);
    float3 sunDir = ambient_sunLot.xyz;
    float2 sunProj = float2(32.0f * (sunDir.x - sunDir.y), (16.0f * (sunDir.x + sunDir.y)) - (40.0f * sunDir.z));
    float projLen = length(sunProj);
    float2 _8014;
    if (projLen > 0.001000000047497451305389404296875f)
    {
        _8014 = sunProj / projLen.xx;
    }
    else
    {
        _8014 = float2(1.0f, 0.0f);
    }
    float2 sunDirPx = _8014;
    float2 sunPerp = float2(-sunDirPx.y, sunDirPx.x);
    float maxCasterH = max(10.5f, (float(stories) * 2.9500000476837158203125f) + 4.599999904632568359375f);
    float maxVoxelH = (float(stories) * 2.9500000476837158203125f) + 3.7999999523162841796875f;
    float maxSimH = (float(stories) * 2.9500000476837158203125f) + 2.400000095367431640625f;
    float minCanopyZ = (ambient_contact.w + 2.9500000476837158203125f) - 0.449999988079071044921875f;
    float maxReach = ambient_sunLot.w + 0.20000000298023223876953125f;
    float maxT = min(maxReach, maxCasterH / max(sunDir.z, 0.14000000059604644775390625f));
    if (maxT <= (start + 0.00999999977648258209228515625f))
    {
        return float3(1.0f, 1.0f, 0.0f);
    }
    float marginLo = (-ambient_frame.w) + (1.0f / max(ambient_frame.z, 1.0f));
    float2 marginHi = (camLotSz + ambient_frame.w.xx) - (1.0f / max(ambient_frame.z, 1.0f)).xx;
    float lotEnter = start;
    float lotExit = maxT;
    float param_2 = here.x;
    float param_3 = sunDir.x;
    float param_4 = marginLo;
    float param_5 = marginHi.x;
    float param_6 = lotEnter;
    float param_7 = lotExit;
    clipAxisSlab(param_2, param_3, param_4, param_5, param_6, param_7);
    lotEnter = param_6;
    lotExit = param_7;
    float param_8 = here.y;
    float param_9 = sunDir.y;
    float param_10 = marginLo;
    float param_11 = marginHi.y;
    float param_12 = lotEnter;
    float param_13 = lotExit;
    clipAxisSlab(param_8, param_9, param_10, param_11, param_12, param_13);
    lotEnter = param_12;
    lotExit = param_13;
    bool hitsLotRegion = lotEnter < (lotExit - 0.00999999977648258209228515625f);
    float2 tVox = float2(1000000.0f, -1000000.0f);
    bool _8145 = hitsLotRegion && hasVoxels;
    bool _8153;
    if (_8145)
    {
        _8153 = ambient_voxShadowBounds.x <= ambient_voxShadowBounds.z;
    }
    else
    {
        _8153 = _8145;
    }
    bool _8162;
    if (_8153)
    {
        _8162 = ambient_casterZBounds.x <= ambient_casterZBounds.y;
    }
    else
    {
        _8162 = _8153;
    }
    if (_8162)
    {
        float ve = lotEnter;
        float vx = min(lotExit, (maxVoxelH + 0.25f) / max(sunDir.z, 9.9999997473787516355514526367188e-05f));
        float param_14 = here.x;
        float param_15 = sunDir.x;
        float param_16 = ambient_voxShadowBounds.x;
        float param_17 = ambient_voxShadowBounds.z;
        float param_18 = ve;
        float param_19 = vx;
        clipAxisSlab(param_14, param_15, param_16, param_17, param_18, param_19);
        ve = param_18;
        vx = param_19;
        float param_20 = here.y;
        float param_21 = sunDir.y;
        float param_22 = ambient_voxShadowBounds.y;
        float param_23 = ambient_voxShadowBounds.w;
        float param_24 = ve;
        float param_25 = vx;
        clipAxisSlab(param_20, param_21, param_22, param_23, param_24, param_25);
        ve = param_24;
        vx = param_25;
        float param_26 = here.z;
        float param_27 = sunDir.z;
        float param_28 = ambient_casterZBounds.x;
        float param_29 = ambient_casterZBounds.y;
        float param_30 = ve;
        float param_31 = vx;
        clipAxisSlab(param_26, param_27, param_28, param_29, param_30, param_31);
        ve = param_30;
        vx = param_31;
        if (ve <= vx)
        {
            tVox = float2(ve, vx);
        }
    }
    float2 tRoof = float2(1000000.0f, -1000000.0f);
    bool _8244 = hitsLotRegion && hasOverhead;
    bool _8253;
    if (_8244)
    {
        _8253 = ambient_roofShadowBounds.x <= ambient_roofShadowBounds.z;
    }
    else
    {
        _8253 = _8244;
    }
    bool _8261;
    if (_8253)
    {
        _8261 = ambient_casterZBounds.z <= ambient_casterZBounds.w;
    }
    else
    {
        _8261 = _8253;
    }
    if (_8261)
    {
        float re = lotEnter;
        float rx = lotExit;
        float param_32 = here.x;
        float param_33 = sunDir.x;
        float param_34 = ambient_roofShadowBounds.x;
        float param_35 = ambient_roofShadowBounds.z;
        float param_36 = re;
        float param_37 = rx;
        clipAxisSlab(param_32, param_33, param_34, param_35, param_36, param_37);
        re = param_36;
        rx = param_37;
        float param_38 = here.y;
        float param_39 = sunDir.y;
        float param_40 = ambient_roofShadowBounds.y;
        float param_41 = ambient_roofShadowBounds.w;
        float param_42 = re;
        float param_43 = rx;
        clipAxisSlab(param_38, param_39, param_40, param_41, param_42, param_43);
        re = param_42;
        rx = param_43;
        float param_44 = here.z;
        float param_45 = sunDir.z;
        float param_46 = max(minCanopyZ, ambient_casterZBounds.z);
        float param_47 = ambient_casterZBounds.w;
        float param_48 = re;
        float param_49 = rx;
        clipAxisSlab(param_44, param_45, param_46, param_47, param_48, param_49);
        re = param_48;
        rx = param_49;
        if (re <= rx)
        {
            tRoof = float2(re, rx);
        }
    }
    float wScale = max(ambient_shadowView.z, 0.5f);
    bool _8346;
    if (hitsLotRegion)
    {
        _8346 = ambient_shadowView.w > 0.5f;
    }
    else
    {
        _8346 = hitsLotRegion;
    }
    bool _8354;
    if (_8346)
    {
        _8354 = ambient_dynShadowBounds.x <= ambient_dynShadowBounds.z;
    }
    else
    {
        _8354 = _8346;
    }
    bool hasAnyDynSims = _8354;
    float2 tSim = float2(1000000.0f, -1000000.0f);
    if (hasAnyDynSims)
    {
        float se = max(lotEnter, selfSimGuard - 0.180000007152557373046875f);
        float sx = min(lotExit, (maxSimH + 0.25f) / max(sunDir.z, 9.9999997473787516355514526367188e-05f));
        float3 param_50 = here;
        float2 wpOrig = ambient_shadowView.xy + (sceneOf(param_50) * ambient_shadowView.z);
        float2 wpDir = sunProj * ambient_shadowView.z;
        float simPad = ((1.60000002384185791015625f * wScale) + (0.25f * length(wpDir))) + 4.0f;
        float param_51 = wpOrig.x;
        float param_52 = wpDir.x;
        float param_53 = ambient_dynShadowBounds.x - simPad;
        float param_54 = ambient_dynShadowBounds.z + simPad;
        float param_55 = se;
        float param_56 = sx;
        clipAxisSlab(param_51, param_52, param_53, param_54, param_55, param_56);
        se = param_55;
        sx = param_56;
        float param_57 = wpOrig.y;
        float param_58 = wpDir.y;
        float param_59 = ambient_dynShadowBounds.y - simPad;
        float param_60 = ambient_dynShadowBounds.w + simPad;
        float param_61 = se;
        float param_62 = sx;
        clipAxisSlab(param_57, param_58, param_59, param_60, param_61, param_62);
        se = param_61;
        sx = param_62;
        if (se <= sx)
        {
            tSim = float2(se, sx);
        }
    }
    float2 tScn = float2(1000000.0f, -1000000.0f);
    float2 tCore = float2(1000000.0f, -1000000.0f);
    if (hasScenery)
    {
        float sce = max(start, scenerySelfGuard);
        float scx = min(maxT, 7.19999980926513671875f / max(sunDir.z, 9.9999997473787516355514526367188e-05f));
        float3 param_63 = here;
        float2 scOrig = ambient_sceneryShadowView.xy + (sceneOf(param_63) * ambient_sceneryShadowView.z);
        float2 scDir = sunProj * ambient_sceneryShadowView.z;
        float scPad = 14.0f;
        float param_64 = scOrig.x;
        float param_65 = scDir.x;
        float param_66 = -scPad;
        float param_67 = scSize.x + scPad;
        float param_68 = sce;
        float param_69 = scx;
        clipAxisSlab(param_64, param_65, param_66, param_67, param_68, param_69);
        sce = param_68;
        scx = param_69;
        float param_70 = scOrig.y;
        float param_71 = scDir.y;
        float param_72 = -scPad;
        float param_73 = scSize.y + scPad;
        float param_74 = sce;
        float param_75 = scx;
        clipAxisSlab(param_70, param_71, param_72, param_73, param_74, param_75);
        sce = param_74;
        scx = param_75;
        if (sce <= scx)
        {
            tScn = float2(sce, scx);
        }
        bool _8540 = camLotSz.x > 4.5f;
        bool _8546;
        if (_8540)
        {
            _8546 = camLotSz.y > 4.5f;
        }
        else
        {
            _8546 = _8540;
        }
        if (_8546)
        {
            float ce = start;
            float cx = maxT;
            float param_76 = here.x;
            float param_77 = sunDir.x;
            float param_78 = 2.2000000476837158203125f;
            float param_79 = camLotSz.x - 2.2000000476837158203125f;
            float param_80 = ce;
            float param_81 = cx;
            clipAxisSlab(param_76, param_77, param_78, param_79, param_80, param_81);
            ce = param_80;
            cx = param_81;
            float param_82 = here.y;
            float param_83 = sunDir.y;
            float param_84 = 2.2000000476837158203125f;
            float param_85 = camLotSz.y - 2.2000000476837158203125f;
            float param_86 = ce;
            float param_87 = cx;
            clipAxisSlab(param_82, param_83, param_84, param_85, param_86, param_87);
            ce = param_86;
            cx = param_87;
            if (ce <= cx)
            {
                tCore = float2(ce, cx);
            }
        }
    }
    float _8604;
    if (tVox.x <= tVox.y)
    {
        _8604 = tVox.x;
    }
    else
    {
        _8604 = 1000000.0f;
    }
    float _8616;
    if (tRoof.x <= tRoof.y)
    {
        _8616 = tRoof.x;
    }
    else
    {
        _8616 = 1000000.0f;
    }
    float _8629;
    if (tSim.x <= tSim.y)
    {
        _8629 = tSim.x;
    }
    else
    {
        _8629 = 1000000.0f;
    }
    float _8641;
    if (tScn.x <= tScn.y)
    {
        _8641 = tScn.x;
    }
    else
    {
        _8641 = 1000000.0f;
    }
    float tEnter = min(min(_8604, _8616), min(_8629, _8641));
    float _8656;
    if (tVox.x <= tVox.y)
    {
        _8656 = tVox.y;
    }
    else
    {
        _8656 = -1000000.0f;
    }
    float _8668;
    if (tRoof.x <= tRoof.y)
    {
        _8668 = tRoof.y;
    }
    else
    {
        _8668 = -1000000.0f;
    }
    float _8681;
    if (tSim.x <= tSim.y)
    {
        _8681 = tSim.y;
    }
    else
    {
        _8681 = -1000000.0f;
    }
    float _8693;
    if (tScn.x <= tScn.y)
    {
        _8693 = tScn.y;
    }
    else
    {
        _8693 = -1000000.0f;
    }
    float tExit = max(max(_8656, _8668), max(_8681, _8693));
    if (tEnter > tExit)
    {
        return float3(1.0f, 1.0f, 0.0f);
    }
    float dtBase = clamp(1.32000005245208740234375f / max(projLen, 20.0f), 0.048000000417232513427734375f, 0.0579999983310699462890625f);
    float sCap = log(0.20000000298023223876953125f / dtBase) / 0.0199999995529651641845703125f;
    float relTCap = (0.20000000298023223876953125f - dtBase) / 0.0199999995529651641845703125f;
    float param_88 = tEnter - start;
    float param_89 = dtBase;
    float param_90 = sCap;
    float param_91 = relTCap;
    int iStart = max(0, int(floor(rayStepOf(param_88, param_89, param_90, param_91))));
    float param_92 = tExit - start;
    float param_93 = dtBase;
    float param_94 = sCap;
    float param_95 = relTCap;
    int iEnd = min(168, (int(ceil(rayStepOf(param_92, param_93, param_94, param_95))) + 1));
    if (iStart >= iEnd)
    {
        return float3(1.0f, 1.0f, 0.0f);
    }
    float sunChebRate = max(max(abs(sunDir.x), abs(sunDir.y)), 9.9999997473787516355514526367188e-05f);
    float3 sunDir3 = normalize(sunDir);
    bool3 _8783 = (abs(sunDir3.z) < 0.920000016689300537109375f).xxx;
    float3 refAxis = float3(_8783.x ? float3(0.0f, 0.0f, 1.0f).x : float3(1.0f, 0.0f, 0.0f).x, _8783.y ? float3(0.0f, 0.0f, 1.0f).y : float3(1.0f, 0.0f, 0.0f).y, _8783.z ? float3(0.0f, 0.0f, 1.0f).z : float3(1.0f, 0.0f, 0.0f).z);
    float3 baseU = normalize(cross(sunDir3, refAxis));
    float3 baseV = cross(sunDir3, baseU);
    float phi = ignAngle * 6.283185482025146484375f;
    float cPhi = cos(phi);
    float sPhi = sin(phi);
    float3 rotU = (baseU * cPhi) + (baseV * sPhi);
    float3 rotV = ((-baseU) * sPhi) + (baseV * cPhi);
    float2 simOffUnit = normalize((sunPerp * cPhi) + (sunDirPx * (0.3499999940395355224609375f * sPhi)));
    float4 laneLit = 1.0f.xxxx;
    float2 simLaneLit = 1.0f.xx;
    float roofLit = 1.0f;
    float blockerTSum = 0.0f;
    float blockerW = 0.0f;
    int2 prevWinCell = int2(-99999, -99999);
    int cachedBaseCode0 = 0;
    int _9607;
    float _9628;
    for (int i = iStart; i < iEnd; i++)
    {
        float param_96 = float(i);
        float param_97 = dtBase;
        float param_98 = sCap;
        float param_99 = relTCap;
        float t = start + rayRelT(param_96, param_97, param_98, param_99);
        if (t >= tExit)
        {
            break;
        }
        float param_100 = float(i + 1);
        float param_101 = dtBase;
        float param_102 = sCap;
        float param_103 = relTCap;
        float tNext = min(start + rayRelT(param_100, param_101, param_102, param_103), tExit);
        float stepLen = tNext - t;
        if (stepLen <= 9.9999997473787516355514526367188e-05f)
        {
            break;
        }
        float param_104 = float(i) + ignPhase;
        float param_105 = dtBase;
        float param_106 = sCap;
        float param_107 = relTCap;
        float tMid = min(start + rayRelT(param_104, param_105, param_106, param_107), tExit);
        bool _8916 = tRoof.x <= tRoof.y;
        bool _8923;
        if (_8916)
        {
            _8923 = tNext >= tRoof.x;
        }
        else
        {
            _8923 = _8916;
        }
        bool _8930;
        if (_8923)
        {
            _8930 = t <= tRoof.y;
        }
        else
        {
            _8930 = _8923;
        }
        bool inRoof = _8930;
        bool _8936 = tVox.x <= tVox.y;
        bool _8943;
        if (_8936)
        {
            _8943 = tNext >= tVox.x;
        }
        else
        {
            _8943 = _8936;
        }
        bool _8950;
        if (_8943)
        {
            _8950 = t <= tVox.y;
        }
        else
        {
            _8950 = _8943;
        }
        bool inVox = _8950;
        bool _8956 = tSim.x <= tSim.y;
        bool _8963;
        if (_8956)
        {
            _8963 = tNext >= tSim.x;
        }
        else
        {
            _8963 = _8956;
        }
        bool _8970;
        if (_8963)
        {
            _8970 = t <= tSim.y;
        }
        else
        {
            _8970 = _8963;
        }
        bool inSim = _8970;
        bool _8976 = tCore.x <= tCore.y;
        bool _8983;
        if (_8976)
        {
            _8983 = t >= tCore.x;
        }
        else
        {
            _8983 = _8976;
        }
        bool _8990;
        if (_8983)
        {
            _8990 = tNext <= tCore.y;
        }
        else
        {
            _8990 = _8983;
        }
        bool insideCore = _8990;
        bool _8996 = tScn.x <= tScn.y;
        bool _9003;
        if (_8996)
        {
            _9003 = tNext >= tScn.x;
        }
        else
        {
            _9003 = _8996;
        }
        bool _9010;
        if (_9003)
        {
            _9010 = t <= tScn.y;
        }
        else
        {
            _9010 = _9003;
        }
        bool inScn = _9010 && (!insideCore);
        if ((((!inRoof) && (!inVox)) && (!inSim)) && (!inScn))
        {
            float nextEnter = 1000000.0f;
            bool _9032 = tVox.x <= tVox.y;
            bool _9039;
            if (_9032)
            {
                _9039 = tVox.x > tNext;
            }
            else
            {
                _9039 = _9032;
            }
            if (_9039)
            {
                nextEnter = min(nextEnter, tVox.x);
            }
            bool _9050 = tRoof.x <= tRoof.y;
            bool _9057;
            if (_9050)
            {
                _9057 = tRoof.x > tNext;
            }
            else
            {
                _9057 = _9050;
            }
            if (_9057)
            {
                nextEnter = min(nextEnter, tRoof.x);
            }
            bool _9068 = tSim.x <= tSim.y;
            bool _9075;
            if (_9068)
            {
                _9075 = tSim.x > tNext;
            }
            else
            {
                _9075 = _9068;
            }
            if (_9075)
            {
                nextEnter = min(nextEnter, tSim.x);
            }
            if (tScn.x <= tScn.y)
            {
                if (tScn.x > tNext)
                {
                    nextEnter = min(nextEnter, tScn.x);
                }
                else
                {
                    bool _9108;
                    if (insideCore)
                    {
                        _9108 = tCore.y <= tScn.y;
                    }
                    else
                    {
                        _9108 = insideCore;
                    }
                    bool _9115;
                    if (_9108)
                    {
                        _9115 = tCore.y > tNext;
                    }
                    else
                    {
                        _9115 = _9108;
                    }
                    if (_9115)
                    {
                        nextEnter = min(nextEnter, tCore.y);
                    }
                }
            }
            if (nextEnter >= 100000.0f)
            {
                break;
            }
            float param_108 = nextEnter - start;
            float param_109 = dtBase;
            float param_110 = sCap;
            float param_111 = relTCap;
            int jumpIdx = int(floor(rayStepOf(param_108, param_109, param_110, param_111))) - 1;
            if (jumpIdx > i)
            {
                i = jumpIdx;
            }
            continue;
        }
        float3 qPrev = here + (sunDir * t);
        float3 q = here + (sunDir * tNext);
        bool _9173;
        if (inRoof)
        {
            _9173 = max(qPrev.z, q.z) >= minCanopyZ;
        }
        else
        {
            _9173 = inRoof;
        }
        bool activeRoof = _9173;
        bool _9183 = (((!activeRoof) && (!inSim)) && (!inScn)) && hasColBounds;
        bool _9189;
        if (_9183)
        {
            _9189 = qPrev.x >= 0.0f;
        }
        else
        {
            _9189 = _9183;
        }
        bool _9195;
        if (_9189)
        {
            _9195 = qPrev.y >= 0.0f;
        }
        else
        {
            _9195 = _9189;
        }
        bool _9203;
        if (_9195)
        {
            _9203 = qPrev.x < sLotSz.x;
        }
        else
        {
            _9203 = _9195;
        }
        bool _9211;
        if (_9203)
        {
            _9211 = qPrev.y < sLotSz.y;
        }
        else
        {
            _9211 = _9203;
        }
        if (_9211)
        {
            int2 cg0 = clamp(int2(floor(qPrev.xy * 8.0f)), int2(0, 0), (vAoSize - 1).xx);
            int y0 = vAoYBase + cg0.y;
            int m0 = int((voxelMap.Load(int3(int2(cg0.x, y0), 0)).w * 255.0f) + 0.5f);
            if (m0 == 0)
            {
                int dCheb = int((voxelMap.Load(int3(int2(vAoSize + cg0.x, y0), 0)).w * 255.0f) + 0.5f);
                if (dCheb >= 2)
                {
                    float tTarget = min(t + ((float(dCheb - 1) * 0.125f) / sunChebRate), tExit);
                    bool _9278 = tRoof.x <= tRoof.y;
                    bool _9285;
                    if (_9278)
                    {
                        _9285 = tRoof.y > t;
                    }
                    else
                    {
                        _9285 = _9278;
                    }
                    if (_9285)
                    {
                        float tRoofActive = max(tRoof.x, (minCanopyZ - here.z) / max(sunDir.z, 9.9999997473787516355514526367188e-05f));
                        if (tRoofActive > t)
                        {
                            tTarget = min(tTarget, tRoofActive);
                        }
                    }
                    bool _9312 = tSim.x <= tSim.y;
                    bool _9319;
                    if (_9312)
                    {
                        _9319 = tSim.x > t;
                    }
                    else
                    {
                        _9319 = _9312;
                    }
                    if (_9319)
                    {
                        tTarget = min(tTarget, tSim.x);
                    }
                    if (tScn.x <= tScn.y)
                    {
                        if (tScn.x > t)
                        {
                            tTarget = min(tTarget, tScn.x);
                        }
                        bool _9350;
                        if (insideCore)
                        {
                            _9350 = tCore.y > t;
                        }
                        else
                        {
                            _9350 = insideCore;
                        }
                        if (_9350)
                        {
                            tTarget = min(tTarget, tCore.y);
                        }
                    }
                    float param_112 = tTarget - start;
                    float param_113 = dtBase;
                    float param_114 = sCap;
                    float param_115 = relTCap;
                    int jumpIdx_1 = int(floor(rayStepOf(param_112, param_113, param_114, param_115))) - 1;
                    if (jumpIdx_1 > i)
                    {
                        i = jumpIdx_1;
                        continue;
                    }
                }
                continue;
            }
        }
        float3 qMid = here + (sunDir * tMid);
        float relZPrev = qPrev.z - here.z;
        if ((qMid.z - here.z) > maxCasterH)
        {
            break;
        }
        float startFade = smoothstep(0.0f, dtBase * 1.14999997615814208984375f, tMid - start);
        float distFade = (1.0f - smoothstep(maxReach * 0.86000001430511474609375f, maxReach, tMid)) * startFade;
        float prevVis = min(roofLit, min(dot(laneLit, 0.25f.xxxx), 0.5f * (simLaneLit.x + simLaneLit.y)));
        bool _9442;
        if (inRoof)
        {
            _9442 = max(qPrev.z, q.z) >= minCanopyZ;
        }
        else
        {
            _9442 = inRoof;
        }
        if (_9442)
        {
            float roofPen = (0.08200000226497650146484375f * tMid) + 0.054999999701976776123046875f;
            float2 param_116 = qMid.xy;
            float param_117 = canopyClearZ;
            float param_118 = qPrev.z;
            float param_119 = q.z;
            float param_120 = roofPen;
            float cOcc = canopyOcclusionAt(param_116, param_117, param_118, param_119, param_120) * distFade;
            roofLit = min(roofLit, 1.0f - cOcc);
        }
        bool _9473 = roofLit > 0.004999999888241291046142578125f;
        bool _9481;
        if (_9473)
        {
            _9481 = (inVox || inSim) || inScn;
        }
        else
        {
            _9481 = _9473;
        }
        if (_9481 && (relZPrev <= maxVoxelH))
        {
            float3 dQ = sunDir * stepLen;
            float rTiles = clamp(0.017999999225139617919921875f + (0.026000000536441802978515625f * tMid), 0.017999999225139617919921875f, 0.25f);
            if (inVox)
            {
                bool _9504 = !hasColBounds;
                bool _9530;
                if (!_9504)
                {
                    float2 param_121 = qMid.xy;
                    float param_122 = min(qPrev.z, q.z);
                    float param_123 = max(qPrev.z, q.z);
                    int param_124 = vAoSize;
                    int param_125 = vAoYBase;
                    float2 param_126 = sLotSz;
                    _9530 = voxelColumnOverlap(param_121, param_122, param_123, param_124, param_125, param_126);
                }
                else
                {
                    _9530 = _9504;
                }
                bool checkHull = _9530;
                if (checkHull)
                {
                    bool skipWindow = false;
                    int2 qCell = int2(floor(qMid.xy + ambient_frame.w.xx));
                    if (any(bool2(qCell.x != prevWinCell.x, qCell.y != prevWinCell.y)))
                    {
                        prevWinCell = qCell;
                        int2 param_127 = qCell;
                        int param_128 = 1;
                        int param_129 = 0;
                        int2 param_130 = mSize;
                        int param_131 = mBandH;
                        int param_132 = stories;
                        cachedBaseCode0 = maskCatFast(param_127, param_128, param_129, param_130, param_131, param_132);
                    }
                    int qBaseCode0 = cachedBaseCode0;
                    if (qBaseCode0 != 0)
                    {
                        float qBase0 = ambient_contact.w + (float(qBaseCode0 - 1) / 8.0f);
                        int qRow = clamp(int(floor(((qMid.z - qBase0) + 0.0500000007450580596923828125f) / 2.9500000476837158203125f)), 0, stories - 1);
                        int2 param_133 = qCell;
                        int param_134 = 0;
                        int param_135 = qRow;
                        int2 param_136 = mSize;
                        int param_137 = mBandH;
                        int param_138 = stories;
                        if ((maskCatFast(param_133, param_134, param_135, param_136, param_137, param_138) & 1) != 0)
                        {
                            if (qRow == 0)
                            {
                                _9607 = qBaseCode0;
                            }
                            else
                            {
                                int2 param_139 = qCell;
                                int param_140 = 1;
                                int param_141 = qRow;
                                int2 param_142 = mSize;
                                int param_143 = mBandH;
                                int param_144 = stories;
                                _9607 = maskCatFast(param_139, param_140, param_141, param_142, param_143, param_144);
                            }
                            int rCode = _9607;
                            if (rCode != 0)
                            {
                                _9628 = (ambient_contact.w + (float(qRow) * 2.9500000476837158203125f)) + (float(rCode - 1) / 8.0f);
                            }
                            else
                            {
                                _9628 = qBase0 + (float(qRow) * 2.9500000476837158203125f);
                            }
                            float qFloorH = _9628;
                            float qRelH = qMid.z - qFloorH;
                            if ((qRelH > 0.670000016689300537109375f) && (qRelH < 2.4300000667572021484375f))
                            {
                                float2 qFrac = frac(qMid.xy + ambient_frame.w.xx);
                                float edgeDist = min(min(qFrac.x, 1.0f - qFrac.x), min(qFrac.y, 1.0f - qFrac.y));
                                skipWindow = edgeDist < 0.2199999988079071044921875f;
                            }
                        }
                    }
                    if (!skipWindow)
                    {
                        float pad = 0.2199999988079071044921875f + (1.0499999523162841796875f * rTiles);
                        float kTop = 0.100000001490116119384765625f + (0.550000011920928955078125f * rTiles);
                        float3 param_145 = qMid;
                        float3 param_146 = dQ;
                        float3 param_147 = rotU;
                        float3 param_148 = rotV;
                        float param_149 = rTiles;
                        float param_150 = pad;
                        float param_151 = kTop;
                        float param_152 = distFade;
                        int2 param_153 = vSize;
                        int param_154 = vHalfH;
                        float param_155 = vTopMarginHalf;
                        int2 param_156 = vSliceMax;
                        float2 param_157 = sLotSz;
                        float2 param_158 = invVSize;
                        float4 param_159 = laneLit;
                        stepHullCone4(param_145, param_146, param_147, param_148, param_149, param_150, param_151, param_152, param_153, param_154, param_155, param_156, param_157, param_158, param_159);
                        laneLit = param_159;
                    }
                }
            }
            if ((inScn && (tMid >= scenerySelfGuard)) && (relZPrev <= 7.0f))
            {
                float scnGate = smoothstep(scenerySelfGuard, scenerySelfGuard + 0.180000007152557373046875f, tMid) * distFade;
                float canopyLift = smoothstep(0.85000002384185791015625f, 2.349999904632568359375f, qMid.z - here.z);
                float shellDepth = lerp(0.579999983310699462890625f, 1.4500000476837158203125f, canopyLift);
                float frontSoft = 0.2199999988079071044921875f + (0.04500000178813934326171875f * tMid);
                float3 param_160 = qMid;
                float3 param_161 = dQ;
                float3 param_162 = rotU;
                float3 param_163 = rotV;
                float param_164 = rTiles;
                float param_165 = shellDepth;
                float param_166 = frontSoft;
                float param_167 = scnGate;
                float2 param_168 = scSize;
                float4 param_169 = laneLit;
                stepSceneryCone4(param_160, param_161, param_162, param_163, param_164, param_165, param_166, param_167, param_168, param_169);
                laneLit = param_169;
            }
            if ((inSim && (tMid >= selfSimGuard)) && (relZPrev <= maxSimH))
            {
                float simGate = smoothstep(selfSimGuard, selfSimGuard + 0.2199999988079071044921875f, tMid) * distFade;
                float rSimPx = clamp(0.3499999940395355224609375f + (0.4799999892711639404296875f * tMid), 0.3499999940395355224609375f, 2.599999904632568359375f) * wScale;
                float3 param_170 = qMid;
                float3 param_171 = dQ;
                float param_172 = 0.180000007152557373046875f + (0.0199999995529651641845703125f * rSimPx);
                float param_173 = rSimPx;
                float2 param_174 = simOffUnit;
                float param_175 = simGate;
                float2 param_176 = wSize;
                float2 param_177 = simLaneLit;
                stepSimCone2(param_170, param_171, param_172, param_173, param_174, param_175, param_176, param_177);
                simLaneLit = param_177;
            }
        }
        float curVis = min(roofLit, min(dot(laneLit, 0.25f.xxxx), 0.5f * (simLaneLit.x + simLaneLit.y)));
        float dOcc = max(0.0f, prevVis - curVis);
        if (dOcc > 9.9999997473787516355514526367188e-05f)
        {
            blockerTSum += (dOcc * tMid);
            blockerW += dOcc;
        }
        if (roofLit <= 0.004999999888241291046142578125f)
        {
            break;
        }
        float maxLane = max(max(laneLit.x, laneLit.y), max(laneLit.z, laneLit.w));
        float maxSim = max(simLaneLit.x, simLaneLit.y);
        if (min(maxLane, maxSim) <= 0.004999999888241291046142578125f)
        {
            roofLit = 0.0f;
            break;
        }
    }
    float hullVis = dot(laneLit, 0.25f.xxxx);
    float simVis = 0.5f * (simLaneLit.x + simLaneLit.y);
    float combined = min(roofLit, min(hullVis, simVis));
    float _9916;
    if (blockerW > 9.9999997473787516355514526367188e-05f)
    {
        _9916 = blockerTSum / blockerW;
    }
    else
    {
        _9916 = 0.0f;
    }
    float avgBlockerT = _9916;
    return float3(combined, combined, avgBlockerT);
}

void frag_main()
{
    float _9933;
    if (ambient_extent.w > 0.5f)
    {
        _9933 = ambient_extent.w;
    }
    else
    {
        _9933 = 1.0f;
    }
    float ambScale = _9933;
    float2 rawPx = (floor(gl_FragCoord.xy) + 0.5f.xx) * ambScale;
    bool _9954 = rawPx.x >= ambient_extent.x;
    bool _9963;
    if (!_9954)
    {
        _9963 = rawPx.y >= ambient_extent.y;
    }
    else
    {
        _9963 = _9954;
    }
    bool _9970;
    if (!_9963)
    {
        _9970 = ambient_sunLot.w <= 0.0f;
    }
    else
    {
        _9970 = _9963;
    }
    bool _9977;
    if (!_9970)
    {
        _9977 = ambient_params.z <= 0.001000000047497451305389404296875f;
    }
    else
    {
        _9977 = _9970;
    }
    if (_9977)
    {
        color = float4(1.0f, 0.0f, 1.0f, 0.0f);
        return;
    }
    int2 limitPx = max((int2(ambient_extent.xy) - int2(1, 1)), int2(0, 0));
    int2 fullPx = clamp(int2(floor(rawPx)), int2(0, 0), limitPx);
    float2 pixel = float2(fullPx) + 0.5f.xx;
    float2 param = pixel;
    float4 centre = positionAt(param);
    if (centre.w > 0.75f)
    {
        color = float4(1.0f, 0.0f, 1.0f, 0.0f);
        return;
    }
    float3 p = centre.xyz;
    float scale = ambient_view.z;
    uint _10022_dummy_parameter;
    int2 vSize = int2(spvTextureSize(voxelMap, uint(0), _10022_dummy_parameter));
    bool hasVoxels = vSize.x > 1;
    int storiesCount = indoorStories();
    uint _10033_dummy_parameter;
    float4 _10036;
    if (int2(spvTextureSize(liftMap, uint(0), _10033_dummy_parameter)).x > 1)
    {
        _10036 = liftMap.Load(int3(fullPx, 0));
    }
    else
    {
        _10036 = 0.0f.xxxx;
    }
    float4 lift = _10036;
    bool onSnow = lift.z > 0.5f;
    float2 horizN = 0.0f.xx;
    float3 nLot = float3(0.0f, 0.0f, 1.0f);
    float onFlatFloor = 1.0f;
    float isVertical = 0.0f;
    float roofCalm = 0.0f;
    float onDynamicSim = 0.0f;
    float surfFaceLit = 1.0f;
    float selfShadow = 1.0f;
    bool _10060 = centre.w > 0.25f;
    bool _10066;
    if (_10060)
    {
        _10066 = lift.w <= 0.001000000047497451305389404296875f;
    }
    else
    {
        _10066 = _10060;
    }
    float3 hereSurf;
    if (_10066)
    {
        float gKey = ((0.62000000476837158203125f - groundMap.Load(int3(fullPx, 0)).x) / 0.0030000000260770320892333984375f) + ambient_view.w;
        float2 param_1 = p.xy;
        float param_2 = gKey;
        bool param_3 = true;
        float2 param_4 = ambient_frame.xy;
        hereSurf = lotPoint(param_1, param_2, param_3, param_4);
        if (onSnow)
        {
            hereSurf += float3(0.5f * lift.x, 0.5f * lift.x, lift.y);
        }
    }
    else
    {
        bool hasVertGrad = true;
        bool isSprite = centre.w < 0.25f;
        float _10114;
        if (isSprite)
        {
            _10114 = clamp(2.599999904632568359375f * scale, max(2.599999904632568359375f, ambScale * 1.35000002384185791015625f), max(5.5f, 2.599999904632568359375f * scale));
        }
        else
        {
            _10114 = clamp(1.75f * scale, max(1.75f, ambScale), max(4.0f, 1.75f * scale));
        }
        float _step = _10114;
        float maxCont = max(3.5f, (1.35000002384185791015625f * _step) / max(scale, 0.25f));
        float2 param_5 = pixel - float2(_step, 0.0f);
        float4 leftP = positionAt(param_5);
        float2 param_6 = pixel + float2(_step, 0.0f);
        float4 rightP = positionAt(param_6);
        float2 param_7 = pixel - float2(0.0f, _step);
        float4 upP = positionAt(param_7);
        float2 param_8 = pixel + float2(0.0f, _step);
        float4 downP = positionAt(param_8);
        float3 left = leftP.xyz;
        float3 right = rightP.xyz;
        float3 up = upP.xyz;
        float3 down = downP.xyz;
        bool _10190 = leftP.w < 0.75f;
        bool _10198;
        if (_10190)
        {
            _10198 = (leftP.w < 0.25f) == isSprite;
        }
        else
        {
            _10198 = _10190;
        }
        bool _10209;
        if (_10198)
        {
            _10209 = abs(p.z - left.z) < maxCont;
        }
        else
        {
            _10209 = _10198;
        }
        bool lOk = _10209;
        bool _10213 = rightP.w < 0.75f;
        bool _10221;
        if (_10213)
        {
            _10221 = (rightP.w < 0.25f) == isSprite;
        }
        else
        {
            _10221 = _10213;
        }
        bool _10232;
        if (_10221)
        {
            _10232 = abs(right.z - p.z) < maxCont;
        }
        else
        {
            _10232 = _10221;
        }
        bool rOk = _10232;
        bool _10236 = upP.w < 0.75f;
        bool _10244;
        if (_10236)
        {
            _10244 = (upP.w < 0.25f) == isSprite;
        }
        else
        {
            _10244 = _10236;
        }
        bool _10255;
        if (_10244)
        {
            _10255 = abs(p.z - up.z) < maxCont;
        }
        else
        {
            _10255 = _10244;
        }
        bool uOk = _10255;
        bool _10259 = downP.w < 0.75f;
        bool _10267;
        if (_10259)
        {
            _10267 = (downP.w < 0.25f) == isSprite;
        }
        else
        {
            _10267 = _10259;
        }
        bool _10278;
        if (_10267)
        {
            _10278 = abs(down.z - p.z) < maxCont;
        }
        else
        {
            _10278 = _10267;
        }
        bool dOk = _10278;
        float creaseTol = max(2.2000000476837158203125f, (0.550000011920928955078125f * _step) / max(scale, 0.25f));
        float dLx = p.z - left.z;
        float dRx = right.z - p.z;
        float dUy = p.z - up.z;
        float dDy = down.z - p.z;
        bool _10313 = lOk && rOk;
        bool _10322;
        if (_10313)
        {
            _10322 = abs(dRx - dLx) < creaseTol;
        }
        else
        {
            _10322 = _10313;
        }
        bool _10330;
        if (_10322)
        {
            _10330 = (dRx * dLx) >= (-0.0500000007450580596923828125f);
        }
        else
        {
            _10330 = _10322;
        }
        bool xSmooth = _10330;
        bool _10334 = uOk && dOk;
        bool _10343;
        if (_10334)
        {
            _10343 = abs(dDy - dUy) < creaseTol;
        }
        else
        {
            _10343 = _10334;
        }
        bool _10350;
        if (_10343)
        {
            _10350 = (dDy * dUy) >= (-0.0500000007450580596923828125f);
        }
        else
        {
            _10350 = _10343;
        }
        bool ySmooth = _10350;
        float3 _10353;
        if (xSmooth)
        {
            _10353 = (right - left) * 0.5f;
        }
        else
        {
            float3 _10362;
            if (lOk)
            {
                _10362 = p - left;
            }
            else
            {
                float3 _10370;
                if (rOk)
                {
                    _10370 = right - p;
                }
                else
                {
                    _10370 = float3(_step / max(scale, 0.25f), 0.0f, 0.0f);
                }
                _10362 = _10370;
            }
            _10353 = _10362;
        }
        float3 dx = _10353;
        float3 _10387;
        if (ySmooth)
        {
            _10387 = (down - up) * 0.5f;
        }
        else
        {
            float3 _10396;
            if (uOk)
            {
                _10396 = p - up;
            }
            else
            {
                float3 _10404;
                if (dOk)
                {
                    _10404 = down - p;
                }
                else
                {
                    _10404 = float3(0.0f, _step / max(scale, 0.25f), 0.0f);
                }
                _10396 = _10404;
            }
            _10387 = _10396;
        }
        float3 dy = _10387;
        float fineStep = max(1.0f, ambScale);
        bool _10426 = (!lOk) && (!rOk);
        bool _10433;
        if (_10426)
        {
            _10433 = _step > (fineStep + 0.5f);
        }
        else
        {
            _10433 = _10426;
        }
        if (_10433)
        {
            float fineMaxCont = max(1.7999999523162841796875f, (1.35000002384185791015625f * fineStep) / max(scale, 0.25f));
            float2 param_9 = pixel - float2(fineStep, 0.0f);
            float4 lfP = positionAt(param_9);
            float2 param_10 = pixel + float2(fineStep, 0.0f);
            float4 rfP = positionAt(param_10);
            bool _10461 = lfP.w < 0.75f;
            bool _10469;
            if (_10461)
            {
                _10469 = (lfP.w < 0.25f) == isSprite;
            }
            else
            {
                _10469 = _10461;
            }
            bool _10480;
            if (_10469)
            {
                _10480 = abs(p.z - lfP.z) < fineMaxCont;
            }
            else
            {
                _10480 = _10469;
            }
            bool lfOk = _10480;
            bool _10484 = rfP.w < 0.75f;
            bool _10492;
            if (_10484)
            {
                _10492 = (rfP.w < 0.25f) == isSprite;
            }
            else
            {
                _10492 = _10484;
            }
            bool _10503;
            if (_10492)
            {
                _10503 = abs(rfP.z - p.z) < fineMaxCont;
            }
            else
            {
                _10503 = _10492;
            }
            bool rfOk = _10503;
            if (lfOk || rfOk)
            {
                float3 _10512;
                if (lfOk && rfOk)
                {
                    _10512 = (rfP.xyz - lfP.xyz) * 0.5f;
                }
                else
                {
                    float3 _10523;
                    if (lfOk)
                    {
                        _10523 = p - lfP.xyz;
                    }
                    else
                    {
                        _10523 = rfP.xyz - p;
                    }
                    _10512 = _10523;
                }
                dx = _10512;
            }
        }
        hasVertGrad = uOk || dOk;
        bool _10544 = (!uOk) && (!dOk);
        bool _10551;
        if (_10544)
        {
            _10551 = _step > (fineStep + 0.5f);
        }
        else
        {
            _10551 = _10544;
        }
        if (_10551)
        {
            float fineMaxCont_1 = max(1.7999999523162841796875f, (1.35000002384185791015625f * fineStep) / max(scale, 0.25f));
            float2 param_11 = pixel - float2(0.0f, fineStep);
            float4 ufP = positionAt(param_11);
            float2 param_12 = pixel + float2(0.0f, fineStep);
            float4 dfP = positionAt(param_12);
            bool _10578 = ufP.w < 0.75f;
            bool _10592;
            if (_10578)
            {
                bool _10583 = ufP.w < 0.75f;
                bool _10589;
                if (_10583)
                {
                    _10589 = ufP.w < 0.25f;
                }
                else
                {
                    _10589 = _10583;
                }
                _10592 = _10589 == isSprite;
            }
            else
            {
                _10592 = _10578;
            }
            bool _10603;
            if (_10592)
            {
                _10603 = abs(p.z - ufP.z) < fineMaxCont_1;
            }
            else
            {
                _10603 = _10592;
            }
            bool ufOk = _10603;
            bool _10607 = dfP.w < 0.75f;
            bool _10621;
            if (_10607)
            {
                bool _10612 = dfP.w < 0.75f;
                bool _10618;
                if (_10612)
                {
                    _10618 = dfP.w < 0.25f;
                }
                else
                {
                    _10618 = _10612;
                }
                _10621 = _10618 == isSprite;
            }
            else
            {
                _10621 = _10607;
            }
            bool _10632;
            if (_10621)
            {
                _10632 = abs(dfP.z - p.z) < fineMaxCont_1;
            }
            else
            {
                _10632 = _10621;
            }
            bool dfOk = _10632;
            hasVertGrad = ufOk || dfOk;
            if (hasVertGrad)
            {
                float3 _10642;
                if (ufOk && dfOk)
                {
                    _10642 = (dfP.xyz - ufP.xyz) * 0.5f;
                }
                else
                {
                    float3 _10653;
                    if (ufOk)
                    {
                        _10653 = p - ufP.xyz;
                    }
                    else
                    {
                        _10653 = dfP.xyz - p;
                    }
                    _10642 = _10653;
                }
                dy = _10642;
            }
        }
        if (isSprite)
        {
            float step2 = _step * 2.0f;
            float maxCont2 = max(6.0f, (1.5499999523162841796875f * step2) / max(scale, 0.25f));
            float2 param_13 = pixel - float2(step2, 0.0f);
            float4 l2P = positionAt(param_13);
            float2 param_14 = pixel + float2(step2, 0.0f);
            float4 r2P = positionAt(param_14);
            float2 param_15 = pixel - float2(0.0f, step2);
            float4 u2P = positionAt(param_15);
            float2 param_16 = pixel + float2(0.0f, step2);
            float4 d2P = positionAt(param_16);
            float3 l2 = l2P.xyz;
            float3 r2 = r2P.xyz;
            float3 u2 = u2P.xyz;
            float3 d2 = d2P.xyz;
            bool _10728;
            if (lOk)
            {
                _10728 = l2P.w < 0.25f;
            }
            else
            {
                _10728 = lOk;
            }
            bool _10739;
            if (_10728)
            {
                _10739 = abs(left.z - l2.z) < maxCont;
            }
            else
            {
                _10739 = _10728;
            }
            bool _10750;
            if (_10739)
            {
                _10750 = abs(p.z - l2.z) < maxCont2;
            }
            else
            {
                _10750 = _10739;
            }
            bool _10767;
            if (_10750)
            {
                _10767 = abs((p.z - left.z) - (left.z - l2.z)) < creaseTol;
            }
            else
            {
                _10767 = _10750;
            }
            bool l2Ok = _10767;
            bool _10775;
            if (rOk)
            {
                _10775 = r2P.w < 0.25f;
            }
            else
            {
                _10775 = rOk;
            }
            bool _10786;
            if (_10775)
            {
                _10786 = abs(r2.z - right.z) < maxCont;
            }
            else
            {
                _10786 = _10775;
            }
            bool _10797;
            if (_10786)
            {
                _10797 = abs(r2.z - p.z) < maxCont2;
            }
            else
            {
                _10797 = _10786;
            }
            bool _10814;
            if (_10797)
            {
                _10814 = abs((r2.z - right.z) - (right.z - p.z)) < creaseTol;
            }
            else
            {
                _10814 = _10797;
            }
            bool r2Ok = _10814;
            bool _10822;
            if (uOk)
            {
                _10822 = u2P.w < 0.25f;
            }
            else
            {
                _10822 = uOk;
            }
            bool _10833;
            if (_10822)
            {
                _10833 = abs(up.z - u2.z) < maxCont;
            }
            else
            {
                _10833 = _10822;
            }
            bool _10844;
            if (_10833)
            {
                _10844 = abs(p.z - u2.z) < maxCont2;
            }
            else
            {
                _10844 = _10833;
            }
            bool _10861;
            if (_10844)
            {
                _10861 = abs((p.z - up.z) - (up.z - u2.z)) < creaseTol;
            }
            else
            {
                _10861 = _10844;
            }
            bool u2Ok = _10861;
            bool _10869;
            if (dOk)
            {
                _10869 = d2P.w < 0.25f;
            }
            else
            {
                _10869 = dOk;
            }
            bool _10880;
            if (_10869)
            {
                _10880 = abs(d2.z - down.z) < maxCont;
            }
            else
            {
                _10880 = _10869;
            }
            bool _10891;
            if (_10880)
            {
                _10891 = abs(d2.z - p.z) < maxCont2;
            }
            else
            {
                _10891 = _10880;
            }
            bool _10908;
            if (_10891)
            {
                _10908 = abs((d2.z - down.z) - (down.z - p.z)) < creaseTol;
            }
            else
            {
                _10908 = _10891;
            }
            bool d2Ok = _10908;
            if ((xSmooth && l2Ok) && r2Ok)
            {
                dx = (r2 - l2) * 0.25f;
            }
            else
            {
                if (((!xSmooth) && lOk) && rOk)
                {
                    float _10931;
                    if (l2Ok)
                    {
                        _10931 = abs((p.z - left.z) - (left.z - l2.z));
                    }
                    else
                    {
                        _10931 = 10000.0f;
                    }
                    float errL = _10931;
                    float _10951;
                    if (r2Ok)
                    {
                        _10951 = abs((r2.z - right.z) - (right.z - p.z));
                    }
                    else
                    {
                        _10951 = 10000.0f;
                    }
                    float errR = _10951;
                    float3 _10971;
                    if (errR < errL)
                    {
                        float3 _10975;
                        if (r2Ok)
                        {
                            _10975 = (r2 - p) * 0.5f;
                        }
                        else
                        {
                            _10975 = right - p;
                        }
                        _10971 = _10975;
                    }
                    else
                    {
                        float3 _10989;
                        if (l2Ok)
                        {
                            _10989 = (p - l2) * 0.5f;
                        }
                        else
                        {
                            _10989 = p - left;
                        }
                        _10971 = _10989;
                    }
                    dx = _10971;
                }
            }
            if ((ySmooth && u2Ok) && d2Ok)
            {
                dy = (d2 - u2) * 0.25f;
            }
            else
            {
                if (((!ySmooth) && uOk) && dOk)
                {
                    float _11024;
                    if (u2Ok)
                    {
                        _11024 = abs((p.z - up.z) - (up.z - u2.z));
                    }
                    else
                    {
                        _11024 = 10000.0f;
                    }
                    float errU = _11024;
                    float _11043;
                    if (d2Ok)
                    {
                        _11043 = abs((d2.z - down.z) - (down.z - p.z));
                    }
                    else
                    {
                        _11043 = 10000.0f;
                    }
                    float errD = _11043;
                    float3 _11063;
                    if (errD < errU)
                    {
                        float3 _11067;
                        if (d2Ok)
                        {
                            _11067 = (d2 - p) * 0.5f;
                        }
                        else
                        {
                            _11067 = down - p;
                        }
                        _11063 = _11067;
                    }
                    else
                    {
                        float3 _11081;
                        if (u2Ok)
                        {
                            _11081 = (p - u2) * 0.5f;
                        }
                        else
                        {
                            _11081 = p - up;
                        }
                        _11063 = _11081;
                    }
                    dy = _11063;
                }
            }
        }
        float3 rawCross = cross(dy, dx);
        float rawLen = length(rawCross);
        float3 _11104;
        if (rawLen > 9.9999997473787516355514526367188e-06f)
        {
            _11104 = rawCross / rawLen.xxx;
        }
        else
        {
            _11104 = float3(0.0f, 0.0f, 1.0f);
        }
        float3 n = _11104;
        if (n.z < 0.0f)
        {
            n = -n;
        }
        float3 nSurf = n;
        float3 _11126;
        if (centre.w > 0.25f)
        {
            _11126 = n;
        }
        else
        {
            _11126 = normalize(lerp(n, float3(0.0f, 0.0f, 1.0f), 0.25f.xxx));
        }
        float3 normal = _11126;
        float _11140;
        if (centre.w < 0.25f)
        {
            _11140 = (0.62000000476837158203125f - depthMap.Load(int3(fullPx, 0)).x) / 0.0030000000260770320892333984375f;
        }
        else
        {
            _11140 = ((0.62000000476837158203125f - groundMap.Load(int3(fullPx, 0)).x) / 0.0030000000260770320892333984375f) + ambient_view.w;
        }
        float key = _11140;
        float2 param_17 = p.xy;
        float param_18 = key;
        bool param_19 = centre.w > 0.25f;
        float2 param_20 = ambient_frame.xy;
        float3 here = lotPoint(param_17, param_18, param_19, param_20);
        float riseHere;
        if (centre.w > 0.25f)
        {
            riseHere = 0.0f;
        }
        else
        {
            uint _11186_dummy_parameter;
            if (int2(spvTextureSize(overheadMap, uint(0), _11186_dummy_parameter)).x > 1)
            {
                float2 param_21 = pixel;
                float gAtHere = groundAt(param_21);
                float _11198;
                if (gAtHere > (-10000.0f))
                {
                    float2 param_22 = p.xy;
                    float param_23 = gAtHere / 27.7128124237060546875f;
                    bool param_24 = true;
                    float2 param_25 = ambient_frame.xy;
                    _11198 = lotPoint(param_22, param_23, param_24, param_25).z;
                }
                else
                {
                    float2 param_26 = here.xy;
                    float param_27 = ambient_contact.w;
                    _11198 = terrainBaseClamped(param_26, param_27);
                }
                float fallbackBaseZ = _11198;
                float2 param_28 = here.xy;
                float param_29 = fallbackBaseZ;
                float groundBaseZ = terrainBaseAt(param_28, param_29);
                riseHere = max(0.0f, here.z - groundBaseZ) * 40.0f;
            }
            else
            {
                float2 param_30 = pixel;
                bool _11240 = groundAt(param_30) < (-10000.0f);
                bool _11249;
                if (!_11240)
                {
                    float2 param_31 = pixel + float2(0.0f, 4.0f);
                    _11249 = groundAt(param_31) < (-10000.0f);
                }
                else
                {
                    _11249 = _11240;
                }
                float _11250;
                if (_11249)
                {
                    _11250 = max(20.0f, (here.z - ambient_contact.w) * 40.0f);
                }
                else
                {
                    float2 param_32 = pixel;
                    float param_33 = p.z;
                    _11250 = riseAt(param_32, param_33);
                }
                riseHere = _11250;
            }
        }
        float _11275;
        if (centre.w > 0.25f)
        {
            _11275 = 1.0f;
        }
        else
        {
            _11275 = smoothstep(0.449999988079071044921875f, 0.75f, dot(nSurf, float3(0.0f, -0.866025388240814208984375f, 0.5f)));
        }
        float onGround = (1.0f - smoothstep(2.0f, 6.0f, riseHere)) * _11275;
        if (onSnow)
        {
            here += float3(0.5f * lift.x, 0.5f * lift.x, lift.y);
            onGround = 1.0f;
        }
        int2 hereCell = int2(floor(here.xy + ambient_frame.w.xx));
        int2 param_34 = hereCell;
        int param_35 = 0;
        float param_36 = here.z;
        float hereBase0 = floorAt(param_34, param_35, param_36);
        int candUpperRow = clamp(int(floor(((here.z - hereBase0) / 2.9500000476837158203125f) + 0.5f)), 1, max(1, (storiesCount - 1)));
        float _11334;
        if (candUpperRow < storiesCount)
        {
            int2 param_37 = hereCell;
            int param_38 = candUpperRow;
            float param_39 = -100.0f;
            _11334 = floorAt(param_37, param_38, param_39);
        }
        else
        {
            _11334 = -100.0f;
        }
        float floor2Z = _11334;
        float _11350;
        if (floor2Z > (-50.0f))
        {
            _11350 = (1.0f - smoothstep(0.07999999821186065673828125f, 0.2199999988079071044921875f, abs(here.z - floor2Z))) * smoothstep(0.550000011920928955078125f, 0.819999992847442626953125f, dot(nSurf, float3(0.0f, -0.866025388240814208984375f, 0.5f)));
        }
        else
        {
            _11350 = 0.0f;
        }
        float onLevel2Floor = _11350;
        onFlatFloor = max(onGround, onLevel2Floor);
        bool _11373 = centre.w < 0.25f;
        bool _11382;
        if (_11373)
        {
            uint _11379_dummy_parameter;
            _11382 = int2(spvTextureSize(simMaskMap, uint(0), _11379_dummy_parameter)).x > 1;
        }
        else
        {
            _11382 = _11373;
        }
        float _11383;
        if (_11382)
        {
            _11383 = simMaskMap.Sample(_simMaskMap_sampler, pixel / ambient_extent.xy).x;
        }
        else
        {
            _11383 = 0.0f;
        }
        float simMaskVal = _11383;
        onDynamicSim = smoothstep(0.100000001490116119384765625f, 0.449999988079071044921875f, simMaskVal);
        bool _11402 = (onDynamicSim < 0.9900000095367431640625f) && hasVoxels;
        bool _11408;
        if (_11402)
        {
            _11408 = ambient_shadowView.w > 0.5f;
        }
        else
        {
            _11408 = _11402;
        }
        bool _11414;
        if (_11408)
        {
            _11414 = centre.w < 0.25f;
        }
        else
        {
            _11414 = _11408;
        }
        if (_11414)
        {
            float2 wpSelf = ambient_shadowView.xy + (p.xy * ambient_shadowView.z);
            bool _11431 = wpSelf.x >= ambient_dynShadowBounds.x;
            bool _11439;
            if (_11431)
            {
                _11439 = wpSelf.y >= ambient_dynShadowBounds.y;
            }
            else
            {
                _11439 = _11431;
            }
            bool _11447;
            if (_11439)
            {
                _11447 = wpSelf.x <= ambient_dynShadowBounds.z;
            }
            else
            {
                _11447 = _11439;
            }
            bool _11455;
            if (_11447)
            {
                _11455 = wpSelf.y <= ambient_dynShadowBounds.w;
            }
            else
            {
                _11455 = _11447;
            }
            if (_11455)
            {
                uint _11461_dummy_parameter;
                float2 wSize = float2(int2(spvTextureSize(worldDepthMap, uint(0), _11461_dummy_parameter)));
                bool _11465 = all(bool2(wpSelf.x >= 0.0f.xx.x, wpSelf.y >= 0.0f.xx.y));
                bool _11472;
                if (_11465)
                {
                    _11472 = all(bool2(wpSelf.x < wSize.x, wpSelf.y < wSize.y));
                }
                else
                {
                    _11472 = _11465;
                }
                if (_11472)
                {
                    float wSelf = worldDepthMap.Load(int3(clamp(int2(floor(wpSelf)), int2(0, 0), int2(wSize) - int2(1, 1)), 0)).x;
                    bool _11489 = wSelf < 0.99989998340606689453125f;
                    bool _11499;
                    if (_11489)
                    {
                        _11499 = abs(((0.62000000476837158203125f - wSelf) / 0.0030000000260770320892333984375f) - key) < 0.550000011920928955078125f;
                    }
                    else
                    {
                        _11499 = _11489;
                    }
                    if (_11499)
                    {
                        onDynamicSim = 1.0f;
                    }
                }
            }
        }
        float roofSnow = lift.w;
        float3 matchedWallPos = here;
        float2 matchedWallN = 0.0f.xx;
        float archWallMatch = 0.0f;
        bool _11510 = !onSnow;
        bool _11516;
        if (_11510)
        {
            _11516 = centre.w < 0.25f;
        }
        else
        {
            _11516 = _11510;
        }
        if (((_11516 && (onFlatFloor < 0.5f)) && (onDynamicSim < 0.5f)) && (roofSnow < 0.5f))
        {
            float _11530;
            if (hasVertGrad)
            {
                _11530 = dot(nSurf, float3(0.0f, -0.866025388240814208984375f, 0.5f));
            }
            else
            {
                _11530 = 0.0f;
            }
            float upCheck = _11530;
            float wallStoryRel = max(0.0f, (here.z - hereBase0) - (floor(max(0.0f, (here.z - hereBase0) + 0.0500000007450580596923828125f) / 2.9500000476837158203125f) * 2.9500000476837158203125f));
            float midWallBand = smoothstep(0.4600000083446502685546875f, 0.60000002384185791015625f, wallStoryRel) * (1.0f - smoothstep(2.6700000762939453125f, 2.809999942779541015625f, wallStoryRel));
            float upLo = lerp(0.2800000011920928955078125f, 0.560000002384185791015625f, midWallBand);
            float upHi = lerp(0.439999997615814208984375f, 0.7200000286102294921875f, midWallBand);
            if (upCheck < upHi)
            {
                float3 param_40 = here;
                float2 param_41 = p.xy;
                float param_42 = key;
                float param_43 = nSurf.x;
                float3 param_44;
                float2 param_45;
                float _11589 = matchArchWall(param_40, param_41, param_42, param_43, param_44, param_45);
                matchedWallPos = param_44;
                matchedWallN = param_45;
                archWallMatch = _11589;
                if (archWallMatch > 0.001000000047497451305389404296875f)
                {
                    archWallMatch *= (1.0f - smoothstep(upLo, upHi, upCheck));
                    float2 wallPlaneXY = matchedWallPos.xy - (matchedWallN * 0.0350000001490116119384765625f);
                    float frontOfWall = smoothstep(-0.300000011920928955078125f, -0.1599999964237213134765625f, dot(here.xy - wallPlaneXY, matchedWallN));
                    if (hasVoxels && (frontOfWall > 0.001000000047497451305389404296875f))
                    {
                        int2 param_46 = vSize;
                        int vAoRows = voxelAoRows(param_46);
                        int vHalfH = ((vSize.x / 2) + 128) + (256 * vAoRows);
                        float vTopMarginHalf = float(64 + (256 * vAoRows));
                        int2 vSliceMax = int2(vSize.x - 1, vHalfH - 1);
                        float2 lotSz = max(ambient_drift.zw, 1.0f.xx);
                        float3 param_47 = float3(wallPlaneXY + (matchedWallN * 0.0500000007450580596923828125f), here.z);
                        int2 param_48 = vSize;
                        int param_49 = vHalfH;
                        float param_50 = vTopMarginHalf;
                        int2 param_51 = vSliceMax;
                        float2 param_52 = lotSz;
                        float param_53 = 0.1599999964237213134765625f;
                        float h0 = dualViewHullSolid(param_47, param_48, param_49, param_50, param_51, param_52, param_53);
                        float3 param_54 = float3(wallPlaneXY + (matchedWallN * 0.1599999964237213134765625f), here.z);
                        int2 param_55 = vSize;
                        int param_56 = vHalfH;
                        float param_57 = vTopMarginHalf;
                        int2 param_58 = vSliceMax;
                        float2 param_59 = lotSz;
                        float param_60 = 0.14000000059604644775390625f;
                        float hA = dualViewHullSolid(param_54, param_55, param_56, param_57, param_58, param_59, param_60);
                        float3 param_61 = here + float3(matchedWallN * 0.07999999821186065673828125f, 0.0f);
                        int2 param_62 = vSize;
                        int param_63 = vHalfH;
                        float param_64 = vTopMarginHalf;
                        int2 param_65 = vSliceMax;
                        float2 param_66 = lotSz;
                        float param_67 = 0.1599999964237213134765625f;
                        float hB = dualViewHullSolid(param_61, param_62, param_63, param_64, param_65, param_66, param_67);
                        float selfHull = frontOfWall * max(h0, max(hA, hB));
                        archWallMatch *= (1.0f - smoothstep(0.180000007152557373046875f, 0.579999983310699462890625f, selfHull));
                    }
                }
            }
        }
        bool _11741 = ((!onSnow) && hasVertGrad) && (archWallMatch < 0.5f);
        bool _11747;
        if (_11741)
        {
            _11747 = centre.w < 0.25f;
        }
        else
        {
            _11747 = _11741;
        }
        bool _11754 = (_11747 && (onLevel2Floor < 0.25f)) && (riseHere > 115.0f);
        bool _11761;
        if (_11754)
        {
            float3 param_68 = here;
            _11761 = indoors(param_68) < 0.20000000298023223876953125f;
        }
        else
        {
            _11761 = _11754;
        }
        float _11762;
        if (_11761)
        {
            _11762 = (smoothstep(115.0f, 124.0f, riseHere) * smoothstep(0.319999992847442626953125f, 0.60000002384185791015625f, dot(normal, float3(0.0f, -0.866025388240814208984375f, 0.5f)))) * (1.0f - archWallMatch);
        }
        else
        {
            _11762 = 0.0f;
        }
        float highRoof = _11762;
        roofCalm = clamp(max(roofSnow, highRoof), 0.0f, 1.0f);
        float nUp = dot(nSurf, float3(0.0f, -0.866025388240814208984375f, 0.5f));
        float nToward = dot(nSurf, float3(0.0f, 0.5f, 0.866025388240814208984375f));
        float nRight = nSurf.x;
        nLot = float3((nToward + nRight) * 0.707106769084930419921875f, (nToward - nRight) * 0.707106769084930419921875f, nUp);
        float2 _11806;
        if (length(nLot.xy) > 0.1500000059604644775390625f)
        {
            _11806 = normalize(nLot.xy);
        }
        else
        {
            _11806 = 0.0f.xx;
        }
        horizN = _11806;
        hereSurf = here;
        if (archWallMatch > 0.001000000047497451305389404296875f)
        {
            isVertical = ((archWallMatch * (1.0f - onFlatFloor)) * (1.0f - roofCalm)) * (1.0f - onDynamicSim);
            hereSurf = lerp(here, matchedWallPos, archWallMatch.xxx);
            horizN = matchedWallN;
            float3 wallViewN = normalize((float3(0.0f, 0.5f, 0.866025388240814208984375f) * ((matchedWallN.x + matchedWallN.y) * 0.707106769084930419921875f)) + float3((matchedWallN.x - matchedWallN.y) * 0.707106769084930419921875f, 0.0f, 0.0f));
            nSurf = normalize(lerp(nSurf, wallViewN, archWallMatch.xxx));
            nLot = float3(matchedWallN, 0.0f);
        }
        float3 sunView = normalize(ambient_light.xyz + float3(0.0f, 0.0f, 9.9999997473787516355514526367188e-05f));
        float faceLit = smoothstep(-0.07999999821186065673828125f, 0.2199999988079071044921875f, dot(nSurf, sunView));
        float sunHorizLen = length(ambient_sunLot.xy);
        float2 _11883;
        if (sunHorizLen > 9.9999997473787516355514526367188e-05f)
        {
            _11883 = ambient_sunLot.xy / sunHorizLen.xx;
        }
        else
        {
            _11883 = float2(1.0f, 0.0f);
        }
        float2 sunDirXY = _11883;
        float _11898;
        if (length(horizN) > 0.5f)
        {
            _11898 = smoothstep(0.0f, 0.20000000298023223876953125f, dot(horizN, sunDirXY));
        }
        else
        {
            _11898 = faceLit;
        }
        float vertFaceLit = _11898;
        surfFaceLit = lerp(faceLit, vertFaceLit, isVertical);
        selfShadow = lerp(1.0f, surfFaceLit, max(isVertical, roofCalm));
        if (selfShadow <= 0.00999999977648258209228515625f)
        {
            color = float4(0.0f, 0.0f, 0.0f, 0.039999999105930328369140625f);
            return;
        }
    }
    float3 param_69 = hereSurf;
    float param_70 = onFlatFloor;
    float2 param_71 = lerp(horizN, 0.0f.xx, onDynamicSim.xx);
    float3 wall = wallRay(param_69, param_70, param_71);
    if (wall.x <= 0.00999999977648258209228515625f)
    {
        color = float4(0.0f, 0.0f, 0.0f, clamp(wall.z / 7.5f, 0.039999999105930328369140625f, 1.0f));
        return;
    }
    int orient = int(ambient_clouds.z + 0.5f);
    float2 _11955;
    if ((orient & 1) == 0)
    {
        _11955 = ambient_drift.zw;
    }
    else
    {
        _11955 = ambient_drift.wz;
    }
    float2 camLotSz = max(_11955, 1.0f.xx);
    bool _11973 = (centre.w < 0.25f) && (onFlatFloor < 0.5f);
    bool _12006;
    if (_11973)
    {
        bool _11978 = hereSurf.x < 0.25f;
        bool _11985;
        if (!_11978)
        {
            _11985 = hereSurf.y < 0.25f;
        }
        else
        {
            _11985 = _11978;
        }
        bool _11995;
        if (!_11985)
        {
            _11995 = hereSurf.x > (camLotSz.x - 0.25f);
        }
        else
        {
            _11995 = _11985;
        }
        bool _12005;
        if (!_11995)
        {
            _12005 = hereSurf.y > (camLotSz.y - 0.25f);
        }
        else
        {
            _12005 = _11995;
        }
        _12006 = _12005;
    }
    else
    {
        _12006 = _11973;
    }
    bool onOffLotSprite = _12006;
    float scenerySelfGuard = onOffLotSprite ? 1.0499999523162841796875f : 0.0500000007450580596923828125f;
    float2 ignCoord = floor(gl_FragCoord.xy - floor((ambient_view.xy / ambScale.xx) + 0.5f.xx));
    float ignPhase = frac(52.98291778564453125f * frac(dot(ignCoord, float2(0.067110560834407806396484375f, 0.005837149918079376220703125f))));
    float ignAngle = frac(52.98291778564453125f * frac(dot(ignCoord + float2(17.0f, 31.0f), float2(0.067110560834407806396484375f, 0.005837149918079376220703125f))));
    float2 param_72 = hereSurf.xy;
    float param_73 = hereSurf.z;
    float hereRelZ = hereSurf.z - terrainBaseAt(param_72, param_73);
    float3 marchOrigin = (hereSurf + float3(horizN * (0.20000000298023223876953125f * isVertical), 0.0f)) + (nLot * (0.180000007152557373046875f * roofCalm));
    float marchStart = lerp(lerp(0.64999997615814208984375f, 0.180000007152557373046875f, roofCalm), 0.1599999964237213134765625f, isVertical);
    marchStart = lerp(marchStart, 0.0599999986588954925537109375f, onFlatFloor);
    float selfSimGuard = lerp(0.100000001490116119384765625f, 0.62000000476837158203125f, onDynamicSim);
    float canopyClearZ = hereRelZ + lerp(0.20000000298023223876953125f, -0.0500000007450580596923828125f, isVertical);
    float3 param_74 = marchOrigin;
    float param_75 = marchStart;
    float param_76 = canopyClearZ;
    float param_77 = selfSimGuard;
    float param_78 = scenerySelfGuard;
    float param_79 = ignPhase;
    float param_80 = ignAngle;
    int2 param_81 = vSize;
    int param_82 = storiesCount;
    float3 march = sunMarchFast(param_74, param_75, param_76, param_77, param_78, param_79, param_80, param_81, param_82);
    float lit = min(min(wall.x, march.x), selfShadow);
    float window = 0.0f;
    bool _12117 = wall.y > 0.001000000047497451305389404296875f;
    bool _12123;
    if (_12117)
    {
        _12123 = march.x > 0.001000000047497451305389404296875f;
    }
    else
    {
        _12123 = _12117;
    }
    if (_12123)
    {
        float2 insideOffset = horizN * (0.25f * isVertical);
        float3 param_83 = hereSurf + float3(insideOffset, 0.0f);
        float inside = indoors(param_83);
        window = ((inside * max(onFlatFloor, isVertical * surfFaceLit)) * wall.y) * march.x;
    }
    float wallOcc = 1.0f - wall.x;
    float marchOcc = 1.0f - march.x;
    float selfOcc = 1.0f - selfShadow;
    float bSum = (wallOcc * wall.z) + (marchOcc * march.z);
    float bW = (wallOcc + marchOcc) + selfOcc;
    float _12183;
    if (bW > 9.9999997473787516355514526367188e-05f)
    {
        _12183 = clamp((bSum / bW) / 7.5f, 0.039999999105930328369140625f, 1.0f);
    }
    else
    {
        _12183 = 0.0f;
    }
    float penumbra = _12183;
    color = float4(lit, window, min(min(wall.x, march.y), selfShadow), penumbra);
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
