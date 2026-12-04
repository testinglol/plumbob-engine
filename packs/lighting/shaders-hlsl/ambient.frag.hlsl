static const float _10674[5] = { 0.0625f, 0.25f, 0.375f, 0.25f, 0.0625f };
static const float _10768[3] = { -8.5f, -3.5f, 2.0f };
static const float3 _11118[8] = { float3(0.2199999988079071044921875f, -0.100000001490116119384765625f, 0.039999999105930328369140625f), float3(0.23000000417232513427734375f, 0.100000001490116119384765625f, 0.039999999105930328369140625f), float3(0.25f, 0.0f, 0.14000000059604644775390625f), float3(0.319999992847442626953125f, 0.0f, 0.07999999821186065673828125f), float3(0.2800000011920928955078125f, 0.0f, 0.3400000035762786865234375f), float3(0.449999988079071044921875f, 0.0f, 0.5f), float3(0.300000011920928955078125f, -0.14000000059604644775390625f, -0.2199999988079071044921875f), float3(0.300000011920928955078125f, 0.14000000059604644775390625f, -0.2199999988079071044921875f) };
static const float _11215[8] = { 1.0f, 1.0f, 0.85000002384185791015625f, 0.60000002384185791015625f, 0.7200000286102294921875f, 0.5f, 0.62000000476837158203125f, 0.62000000476837158203125f };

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
Texture2D<float4> indoorMap : register(t3, space2);
SamplerState _indoorMap_sampler : register(s3, space2);
Texture2D<float4> overheadMap : register(t6, space2);
SamplerState _overheadMap_sampler : register(s6, space2);
Texture2D<float4> worldDepthMap : register(t7, space2);
SamplerState _worldDepthMap_sampler : register(s7, space2);
Texture2D<float4> worldBackDepthMap : register(t8, space2);
SamplerState _worldBackDepthMap_sampler : register(s8, space2);
Texture2D<float4> heightMap : register(t2, space2);
SamplerState _heightMap_sampler : register(s2, space2);
Texture2D<float4> voxelMap : register(t9, space2);
SamplerState _voxelMap_sampler : register(s9, space2);
Texture2D<float4> bounceMap : register(t12, space2);
SamplerState _bounceMap_sampler : register(s12, space2);
Texture2D<float4> simMaskMap : register(t10, space2);
SamplerState _simMaskMap_sampler : register(s10, space2);
Texture2D<float4> liftMap : register(t5, space2);
SamplerState _liftMap_sampler : register(s5, space2);
Texture2D<float4> footMap : register(t4, space2);
SamplerState _footMap_sampler : register(s4, space2);
Texture2D<float4> objectAoMap : register(t14, space2);
SamplerState _objectAoMap_sampler : register(s14, space2);
Texture2D<float4> sunShadowMap : register(t13, space2);
SamplerState _sunShadowMap_sampler : register(s13, space2);
Texture2D<float4> sceneColorMap : register(t11, space2);
SamplerState _sceneColorMap_sampler : register(s11, space2);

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

float closeSpritePinholesDepth(int2 fullPx, float rawDepth, float scale, int2 limitPx)
{
    int s1 = max(1, int(round(scale * 0.550000011920928955078125f)));
    int s2 = max(2, int(round(scale * 1.14999997615814208984375f)));
    float dL2 = min(depthMap.Load(int3(clamp(fullPx - int2(s1, 0), int2(0, 0), limitPx), 0)).x, depthMap.Load(int3(clamp(fullPx - int2(s2, 0), int2(0, 0), limitPx), 0)).x);
    float dR2 = min(depthMap.Load(int3(clamp(fullPx + int2(s1, 0), int2(0, 0), limitPx), 0)).x, depthMap.Load(int3(clamp(fullPx + int2(s2, 0), int2(0, 0), limitPx), 0)).x);
    float dU2 = min(depthMap.Load(int3(clamp(fullPx - int2(0, s1), int2(0, 0), limitPx), 0)).x, depthMap.Load(int3(clamp(fullPx - int2(0, s2), int2(0, 0), limitPx), 0)).x);
    float dD2 = min(depthMap.Load(int3(clamp(fullPx + int2(0, s1), int2(0, 0), limitPx), 0)).x, depthMap.Load(int3(clamp(fullPx + int2(0, s2), int2(0, 0), limitPx), 0)).x);
    if (rawDepth >= 1.0f)
    {
        float hMax = max(dL2, dR2);
        float vMax = max(dU2, dD2);
        bool _12003 = (hMax < 1.0f) && (vMax < 1.0f);
        bool _12012;
        if (_12003)
        {
            _12012 = abs(dL2 - dR2) < 0.00179999996908009052276611328125f;
        }
        else
        {
            _12012 = _12003;
        }
        bool _12020;
        if (_12012)
        {
            _12020 = abs(dU2 - dD2) < 0.00179999996908009052276611328125f;
        }
        else
        {
            _12020 = _12012;
        }
        if (_12020)
        {
            return 0.25f * (((dL2 + dR2) + dU2) + dD2);
        }
        return rawDepth;
    }
    float dNW = depthMap.Load(int3(clamp(fullPx + int2(-s1, -s1), int2(0, 0), limitPx), 0)).x;
    float dSE = depthMap.Load(int3(clamp(fullPx + s1.xx, int2(0, 0), limitPx), 0)).x;
    float dNE = depthMap.Load(int3(clamp(fullPx + int2(s1, -s1), int2(0, 0), limitPx), 0)).x;
    float dSW = depthMap.Load(int3(clamp(fullPx + int2(-s1, s1), int2(0, 0), limitPx), 0)).x;
    float bridge = min(min(max(dL2, dR2), max(dU2, dD2)), min(max(dNW, dSE), max(dNE, dSW)));
    bool _12102 = bridge < 1.0f;
    bool _12110;
    if (_12102)
    {
        _12110 = (rawDepth - bridge) > 0.000349999987520277500152587890625f;
    }
    else
    {
        _12110 = _12102;
    }
    return _12110 ? bridge : rawDepth;
}

int voxelAoRows(int2 oSize)
{
    int aoSize = max(1, (oSize.x / 4));
    return max(1, (((oSize.y - oSize.x) - 256) / (512 + aoSize)));
}

float3 lotPoint(float2 scene, float key, bool terrain, float2 frame)
{
    float2 local = scene - frame;
    float _394;
    if (terrain)
    {
        _394 = ((16.0f * key) - local.y) / 40.0f;
    }
    else
    {
        _394 = ((16.0f * key) - local.y) / 52.799999237060546875f;
    }
    float h = _394;
    float _418;
    if (terrain)
    {
        _418 = key;
    }
    else
    {
        _418 = key - (0.800000011920928955078125f * h);
    }
    float s = _418;
    float u = local.x / 32.0f;
    return float3(0.5f * (s + u), 0.5f * (s - u), h);
}

float groundAt(float2 pixel)
{
    int2 ip = clamp(int2(floor(pixel)), int2(0, 0), max((int2(ambient_extent.xy) - int2(1, 1)), int2(0, 0)));
    float ground = groundMap.Load(int3(ip, 0)).x;
    float _615;
    if (ground < 1.0f)
    {
        _615 = (((0.62000000476837158203125f - ground) / 0.0030000000260770320892333984375f) + ambient_view.w) * 27.7128124237060546875f;
    }
    else
    {
        _615 = -100000.0f;
    }
    return _615;
}

float terrainBaseClamped(float2 _point, float fallback)
{
    float2 size = ambient_drift.zw;
    bool _1558 = size.x <= 0.0f;
    bool _1565;
    if (!_1558)
    {
        _1565 = size.y <= 0.0f;
    }
    else
    {
        _1565 = _1558;
    }
    if (_1565)
    {
        return fallback;
    }
    int orientation = int(ambient_clouds.z + 0.5f);
    float2 _1578;
    if (orientation == 1)
    {
        _1578 = float2(_point.y, size.y - _point.x);
    }
    else
    {
        float2 _1592;
        if (orientation == 2)
        {
            _1592 = size - _point;
        }
        else
        {
            float2 _1601;
            if (orientation == 3)
            {
                _1601 = float2(size.x - _point.y, _point.x);
            }
            else
            {
                _1601 = _point;
            }
            _1592 = _1601;
        }
        _1578 = _1592;
    }
    float2 source = _1578;
    uint _1620_dummy_parameter;
    int2 mapSize = int2(spvTextureSize(overheadMap, uint(0), _1620_dummy_parameter));
    bool _1627 = mapSize.y >= (mapSize.x * 2);
    bool _1633;
    if (_1627)
    {
        _1633 = mapSize.x > 1;
    }
    else
    {
        _1633 = _1627;
    }
    int2 _1634;
    if (_1633)
    {
        _1634 = int2(mapSize.x, mapSize.x);
    }
    else
    {
        _1634 = mapSize;
    }
    int2 baseSize = _1634;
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
    float2 _1423;
    if (orientation == 1)
    {
        _1423 = float2(_point.y, size.y - _point.x);
    }
    else
    {
        float2 _1437;
        if (orientation == 2)
        {
            _1437 = size - _point;
        }
        else
        {
            float2 _1446;
            if (orientation == 3)
            {
                _1446 = float2(size.x - _point.y, _point.x);
            }
            else
            {
                _1446 = _point;
            }
            _1437 = _1446;
        }
        _1423 = _1437;
    }
    float2 source = _1423;
    bool _1464 = any(bool2(source.x < 0.0f.xx.x, source.y < 0.0f.xx.y));
    bool _1472;
    if (!_1464)
    {
        _1472 = any(bool2(source.x >= size.x, source.y >= size.y));
    }
    else
    {
        _1472 = _1464;
    }
    if (_1472)
    {
        return fallback;
    }
    uint _1480_dummy_parameter;
    int2 mapSize = int2(spvTextureSize(overheadMap, uint(0), _1480_dummy_parameter));
    bool _1487 = mapSize.y >= (mapSize.x * 2);
    bool _1493;
    if (_1487)
    {
        _1493 = mapSize.x > 1;
    }
    else
    {
        _1493 = _1487;
    }
    int2 _1494;
    if (_1493)
    {
        _1494 = int2(mapSize.x, mapSize.x);
    }
    else
    {
        _1494 = mapSize;
    }
    int2 baseSize = _1494;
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
    float _1733;
    if (slope > 0.100000001490116119384765625f)
    {
        _1733 = max(0.0f, (z - ground) / ((slope * 4.0f) / 3.0f));
    }
    else
    {
        _1733 = 0.0f;
    }
    return _1733;
}

int indoorBandH(int2 size)
{
    if (size.x <= 1)
    {
        return max(1, (size.y / 10));
    }
    int orient = int(ambient_clouds.z + 0.5f);
    int _650;
    if ((orient & 1) == 0)
    {
        _650 = int(ambient_drift.w + 0.5f);
    }
    else
    {
        _650 = int(ambient_drift.z + 0.5f);
    }
    int hTiles = _650;
    int margin = int(ambient_frame.w + 0.5f);
    int _671;
    if (hTiles > 0)
    {
        _671 = hTiles + (2 * margin);
    }
    else
    {
        _671 = size.x;
    }
    return _671;
}

int indoorStories()
{
    uint _689_dummy_parameter;
    int2 size = int2(spvTextureSize(indoorMap, uint(0), _689_dummy_parameter));
    int2 param = size;
    int bandH = indoorBandH(param);
    return max(1, (size.y / max(1, (5 * bandH))));
}

int maskCatFast(int2 at, int cat, int row, int2 size, int bandH, int stories)
{
    bool _780 = (row < 0) || (row >= stories);
    bool _787;
    if (!_780)
    {
        _787 = at.x < 0;
    }
    else
    {
        _787 = _780;
    }
    bool _794;
    if (!_787)
    {
        _794 = at.y < 0;
    }
    else
    {
        _794 = _787;
    }
    bool _803;
    if (!_794)
    {
        _803 = at.x >= size.x;
    }
    else
    {
        _803 = _794;
    }
    bool _811;
    if (!_803)
    {
        _811 = at.y >= bandH;
    }
    else
    {
        _811 = _803;
    }
    if (_811)
    {
        return 0;
    }
    int band = (cat * stories) + row;
    bool _822 = band < 0;
    bool _833;
    if (!_822)
    {
        _833 = ((band + 1) * bandH) > size.y;
    }
    else
    {
        _833 = _822;
    }
    if (_833)
    {
        return 0;
    }
    return int((indoorMap.Load(int3(int2(at.x, at.y + (band * bandH)), 0)).x * 255.0f) + 0.5f);
}

int maskCatAt(int2 at, int cat, int row)
{
    uint _858_dummy_parameter;
    int2 size = int2(spvTextureSize(indoorMap, uint(0), _858_dummy_parameter));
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
    float _895;
    if (code == 0)
    {
        _895 = fallback;
    }
    else
    {
        _895 = (ambient_contact.w + (float(row) * 2.9500000476837158203125f)) + (float(code - 1) / 8.0f);
    }
    return _895;
}

float matchArchWall(float3 rawHere, float2 sceneXY, float rawKey, float nSurfX, out float3 outWallPos, out float2 outWallN)
{
    outWallPos = rawHere;
    outWallN = 0.0f.xx;
    uint _8735_dummy_parameter;
    int2 mSize = int2(spvTextureSize(indoorMap, uint(0), _8735_dummy_parameter));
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
    float _8867;
    int _8915;
    int _8922;
    int _8944;
    float _8965;
    float _9081;
    float _9101;
    float2 _9121;
    float2 _9128;
    float2 _9139;
    float2 _9155;
    float2 _9166;
    float2 _9173;
    float _9269;
    float _9445;
    float _9611;
    for (int cy = 0; cy <= 1; cy++)
    {
        for (int cx = 0; cx <= 1; cx++)
        {
            int2 cell = baseCell + int2(cx, cy);
            bool _8824 = cell.x < 0;
            bool _8831;
            if (!_8824)
            {
                _8831 = cell.y < 0;
            }
            else
            {
                _8831 = _8824;
            }
            bool _8840;
            if (!_8831)
            {
                _8840 = cell.x >= mSize.x;
            }
            else
            {
                _8840 = _8831;
            }
            bool _8848;
            if (!_8840)
            {
                _8848 = cell.y >= bandH;
            }
            else
            {
                _8848 = _8840;
            }
            if (_8848)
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
                _8867 = terrainBaseAt(param_11, param_12);
            }
            else
            {
                _8867 = ambient_contact.w + (float(baseCode - 1) / 8.0f);
            }
            float base0 = _8867;
            int rBase = clamp(int(floor((shifted.z - base0) / 2.9500000476837158203125f)), 0, stories - 1);
            int wBits = 0;
            for (int rOff = 0; rOff <= 2; rOff++)
            {
                if (rOff == 0)
                {
                    _8915 = rBase;
                }
                else
                {
                    if (rOff == 1)
                    {
                        _8922 = rBase - 1;
                    }
                    else
                    {
                        _8922 = rBase + 1;
                    }
                    _8915 = _8922;
                }
                int r = _8915;
                if ((r < 0) || (r >= stories))
                {
                    continue;
                }
                if (r == 0)
                {
                    _8944 = baseCode;
                }
                else
                {
                    int2 param_13 = cell;
                    int param_14 = 1;
                    int param_15 = r;
                    int2 param_16 = mSize;
                    int param_17 = bandH;
                    int param_18 = stories;
                    _8944 = maskCatFast(param_13, param_14, param_15, param_16, param_17, param_18);
                }
                int rowCode = _8944;
                if (rowCode == 0)
                {
                    _8965 = base0 + (float(r) * 2.9500000476837158203125f);
                }
                else
                {
                    _8965 = (ambient_contact.w + (float(r) * 2.9500000476837158203125f)) + (float(rowCode - 1) / 8.0f);
                }
                float floorZ = _8965;
                bool _8990 = shifted.z < (floorZ - 0.1599999964237213134765625f);
                bool _9000;
                if (!_8990)
                {
                    _9000 = shifted.z > ((floorZ + 2.9500000476837158203125f) + 0.07999999821186065673828125f);
                }
                else
                {
                    _9000 = _8990;
                }
                if (_9000)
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
                bool2 _9076 = (d <= 1).xx;
                float2 wn = float2(_9076.x ? float2(1.0f, 0.0f).x : float2(0.0f, 1.0f).x, _9076.y ? float2(1.0f, 0.0f).y : float2(0.0f, 1.0f).y);
                if (d <= 1)
                {
                    _9081 = clamp(atS.y - cMin.y, 0.0f, 1.0f);
                }
                else
                {
                    _9081 = clamp(atS.x - cMin.x, 0.0f, 1.0f);
                }
                float pS = _9081;
                if (d <= 1)
                {
                    _9101 = clamp(atR.y - cMin.y, 0.0f, 1.0f);
                }
                else
                {
                    _9101 = clamp(atR.x - cMin.x, 0.0f, 1.0f);
                }
                float pR = _9101;
                if (d == 0)
                {
                    _9121 = cMin;
                }
                else
                {
                    if (d == 1)
                    {
                        _9128 = float2(cMax.x, cMin.y);
                    }
                    else
                    {
                        if (d == 2)
                        {
                            _9139 = cMin;
                        }
                        else
                        {
                            _9139 = float2(cMin.x, cMax.y);
                        }
                        _9128 = _9139;
                    }
                    _9121 = _9128;
                }
                float2 segA = _9121;
                if (d == 0)
                {
                    _9155 = float2(cMin.x, cMax.y);
                }
                else
                {
                    if (d == 1)
                    {
                        _9166 = cMax;
                    }
                    else
                    {
                        if (d == 2)
                        {
                            _9173 = float2(cMax.x, cMin.y);
                        }
                        else
                        {
                            _9173 = cMax;
                        }
                        _9166 = _9173;
                    }
                    _9155 = _9166;
                }
                float2 segB = _9155;
                float2 clS = lerp(segA, segB, pS.xx);
                float2 clR = lerp(segA, segB, pR.xx);
                float dS = length(atS - clS);
                float dR = length(atR - clR);
                bool useR = (dot(atR - clR, wn) >= (-0.0199999995529651641845703125f)) && (dR < dS);
                float dist = useR ? dR : dS;
                float w = 1.0f - smoothstep(0.07999999821186065673828125f, 0.1599999964237213134765625f, dist);
                if (w > 0.0f)
                {
                    bool2 _9237 = useR.xx;
                    float2 closest = float2(_9237.x ? clR.x : clS.x, _9237.y ? clR.y : clS.y);
                    float pSeg = useR ? pR : pS;
                    float2 segMid = (segA + segB) * 0.5f;
                    float camDelta = (segMid.x + segMid.y) - (closest.x + closest.y);
                    if ((pSeg <= 0.00200000009499490261077880859375f) || (pSeg >= 0.99800002574920654296875f))
                    {
                        _9269 = (camDelta < (-0.20000000298023223876953125f)) ? 0.449999988079071044921875f : 0.14000000059604644775390625f;
                    }
                    else
                    {
                        _9269 = 0.0f;
                    }
                    float endPen = _9269;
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
                    bool2 _9415 = useR_1.xx;
                    float2 closest_1 = float2(_9415.x ? clR_1.x : clS_1.x, _9415.y ? clR_1.y : clS_1.y);
                    float pSeg_1 = useR_1 ? pR_1 : pS_1;
                    float2 segMid_1 = (segA_1 + segB_1) * 0.5f;
                    float camDelta_1 = (segMid_1.x + segMid_1.y) - (closest_1.x + closest_1.y);
                    if ((pSeg_1 <= 0.00200000009499490261077880859375f) || (pSeg_1 >= 0.99800002574920654296875f))
                    {
                        _9445 = (camDelta_1 < (-0.20000000298023223876953125f)) ? 0.449999988079071044921875f : 0.14000000059604644775390625f;
                    }
                    else
                    {
                        _9445 = 0.0f;
                    }
                    float endPen_1 = _9445;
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
                    bool2 _9583 = useR_2.xx;
                    float2 closest_2 = float2(_9583.x ? clR_2.x : clS_2.x, _9583.y ? clR_2.y : clS_2.y);
                    float pSeg_2 = useR_2 ? pR_2 : pS_2;
                    float2 segMid_2 = cMin + 0.5f.xx;
                    float camDelta_2 = (segMid_2.x + segMid_2.y) - (closest_2.x + closest_2.y);
                    if ((pSeg_2 <= 0.00200000009499490261077880859375f) || (pSeg_2 >= 0.99800002574920654296875f))
                    {
                        _9611 = (camDelta_2 < (-0.20000000298023223876953125f)) ? 0.449999988079071044921875f : 0.14000000059604644775390625f;
                    }
                    else
                    {
                        _9611 = 0.0f;
                    }
                    float endPen_2 = _9611;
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
    bool _3509 = any(bool2(op0.x < 0.0f.xx.x, op0.y < 0.0f.xx.y));
    bool _3519;
    if (!_3509)
    {
        _3519 = op0.x >= float(oSize.x);
    }
    else
    {
        _3519 = _3509;
    }
    bool _3528;
    if (!_3519)
    {
        _3528 = op0.y >= float(halfH);
    }
    else
    {
        _3528 = _3519;
    }
    if (_3528)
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
    bool _3592 = any(bool2(op1.x < 0.0f.xx.x, op1.y < 0.0f.xx.y));
    bool _3602;
    if (!_3592)
    {
        _3602 = op1.x >= float(oSize.x);
    }
    else
    {
        _3602 = _3592;
    }
    bool _3611;
    if (!_3602)
    {
        _3611 = op1.y >= float(halfH);
    }
    else
    {
        _3611 = _3602;
    }
    if (_3611)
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
    uint _919_dummy_parameter;
    int2 mSize = int2(spvTextureSize(indoorMap, uint(0), _919_dummy_parameter));
    int2 param = mSize;
    int bandH = indoorBandH(param);
    int stories = max(1, (mSize.y / max(1, (5 * bandH))));
    float2 cell = (lot.xy + ambient_frame.w.xx) - 0.5f.xx;
    int2 base = int2(floor(cell));
    float2 f = clamp(((frac(cell) - 0.5f.xx) / 0.20000000298023223876953125f.xx) + 0.5f.xx, 0.0f.xx, 1.0f.xx);
    float sum = 0.0f;
    float _972;
    float _985;
    float2 _1097;
    float2 _1105;
    for (int i = 0; i < 4; i++)
    {
        if ((i & 1) == 1)
        {
            _972 = f.x;
        }
        else
        {
            _972 = 1.0f - f.x;
        }
        if ((i >> 1) == 1)
        {
            _985 = f.y;
        }
        else
        {
            _985 = 1.0f - f.y;
        }
        float weight = _972 * _985;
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
            _1097 = float2(1.0f, -1.0f);
        }
        else
        {
            if (part == 2)
            {
                _1105 = float2(-1.0f, 1.0f);
            }
            else
            {
                bool2 _1115 = (part == 3).xx;
                _1105 = float2(_1115.x ? (-1.0f).xx.x : 1.0f.xx.x, _1115.y ? (-1.0f).xx.y : 1.0f.xx.y);
            }
            _1097 = _1105;
        }
        float2 toward = _1097;
        sum += (weight * smoothstep(-0.0599999986588954925537109375f, 0.0599999986588954925537109375f, dot(((lot.xy + ambient_frame.w.xx) - float2(at)) - 0.5f.xx, toward)));
    }
    return sum;
}

int storyRowAt(int2 cell, float z, float fallbackBase, float margin)
{
    int stories = indoorStories();
    int2 param = cell;
    int param_1 = 0;
    float param_2 = fallbackBase;
    float base0 = floorAt(param, param_1, param_2);
    return clamp(int(floor(((z - base0) + margin) / 2.9500000476837158203125f)), 0, stories - 1);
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
    float2 _2276;
    if (part == 1)
    {
        _2276 = float2(1.0f, -1.0f);
    }
    else
    {
        float2 _2282;
        if (part == 2)
        {
            _2282 = float2(-1.0f, 1.0f);
        }
        else
        {
            bool2 _2288 = (part == 3).xx;
            _2282 = float2(_2288.x ? (-1.0f).xx.x : 1.0f.xx.x, _2288.y ? (-1.0f).xx.y : 1.0f.xx.y);
        }
        _2276 = _2282;
    }
    float2 toward = _2276;
    return (dot(localU - 0.5f.xx, toward) >= 0.0f) ? room : 0;
}

float floorWallAO(float3 here)
{
    float2 at = here.xy + ambient_frame.w.xx;
    int2 cell = int2(floor(at));
    float2 u = frac(at);
    int2 param = cell;
    float param_1 = here.z;
    float param_2 = here.z;
    float param_3 = 0.1500000059604644775390625f;
    int row = storyRowAt(param, param_1, param_2, param_3);
    int2 param_4 = cell;
    int param_5 = 3;
    int param_6 = row;
    int wallEdges = maskCatAt(param_4, param_5, param_6);
    int2 param_7 = cell;
    int param_8 = 4;
    int param_9 = row;
    int fenceEdges = maskCatAt(param_7, param_8, param_9);
    int2 param_10 = cell;
    int param_11 = row;
    float2 param_12 = u;
    int rHere = effectiveRoomAt(param_10, param_11, param_12);
    uint _8123_dummy_parameter;
    float2 gridSize = float2(int2(spvTextureSize(heightMap, uint(0), _8123_dummy_parameter)));
    float occ = 0.0f;
    float _8137;
    float _8145;
    float _8154;
    int2 _8252;
    int2 _8258;
    float2 _8271;
    float2 _8280;
    float2 _8289;
    float2 _8330;
    float2 _8339;
    float2 _8348;
    for (int d = 0; d < 4; d++)
    {
        if (d == 0)
        {
            _8137 = u.x;
        }
        else
        {
            if (d == 1)
            {
                _8145 = 1.0f - u.x;
            }
            else
            {
                if (d == 2)
                {
                    _8154 = u.y;
                }
                else
                {
                    _8154 = 1.0f - u.y;
                }
                _8145 = _8154;
            }
            _8137 = _8145;
        }
        float dist = _8137;
        if (dist >= 0.560000002384185791015625f)
        {
            continue;
        }
        int bit = 1 << d;
        if ((wallEdges & bit) != 0)
        {
            float crease = exp((-dist) / 0.0949999988079071044921875f) * (1.0f - smoothstep(0.2800000011920928955078125f, 0.560000002384185791015625f, dist));
            float soft = 1.0f - (dist / 0.560000002384185791015625f);
            soft *= soft;
            occ += ((0.579999983310699462890625f * crease) + (0.519999980926513671875f * soft));
            continue;
        }
        if ((fenceEdges & bit) != 0)
        {
            if (dist < 0.300000011920928955078125f)
            {
                float crease_1 = exp((-dist) / 0.07500000298023223876953125f) * (1.0f - smoothstep(0.1599999964237213134765625f, 0.300000011920928955078125f, dist));
                float soft_1 = 1.0f - (dist / 0.300000011920928955078125f);
                soft_1 *= soft_1;
                occ += (0.680000007152557373046875f * ((0.60000002384185791015625f * crease_1) + (0.4799999892711639404296875f * soft_1)));
            }
            continue;
        }
        if ((wallEdges == 0) && (fenceEdges == 0))
        {
            if (d == 0)
            {
                _8252 = int2(-1, 0);
            }
            else
            {
                if (d == 1)
                {
                    _8258 = int2(1, 0);
                }
                else
                {
                    bool2 _8264 = (d == 2).xx;
                    _8258 = int2(_8264.x ? int2(0, -1).x : int2(0, 1).x, _8264.y ? int2(0, -1).y : int2(0, 1).y);
                }
                _8252 = _8258;
            }
            int2 _step = _8252;
            if (d == 0)
            {
                _8271 = float2(0.9900000095367431640625f, u.y);
            }
            else
            {
                if (d == 1)
                {
                    _8280 = float2(0.00999999977648258209228515625f, u.y);
                }
                else
                {
                    if (d == 2)
                    {
                        _8289 = float2(u.x, 0.9900000095367431640625f);
                    }
                    else
                    {
                        _8289 = float2(u.x, 0.00999999977648258209228515625f);
                    }
                    _8280 = _8289;
                }
                _8271 = _8280;
            }
            float2 nbrU = _8271;
            int2 param_13 = cell + _step;
            int param_14 = row;
            float2 param_15 = nbrU;
            int rNbr = effectiveRoomAt(param_13, param_14, param_15);
            bool _8314 = rHere == rNbr;
            bool _8323;
            if (!_8314)
            {
                _8323 = (rHere == 0) && (rNbr == 0);
            }
            else
            {
                _8323 = _8314;
            }
            if (_8323)
            {
                continue;
            }
            if (d == 0)
            {
                _8330 = float2(0.0f, u.y);
            }
            else
            {
                if (d == 1)
                {
                    _8339 = float2(1.0f, u.y);
                }
                else
                {
                    if (d == 2)
                    {
                        _8348 = float2(u.x, 0.0f);
                    }
                    else
                    {
                        _8348 = float2(u.x, 1.0f);
                    }
                    _8339 = _8348;
                }
                _8330 = _8339;
            }
            float2 edgeLocal = _8330;
            float2 edgePos = float2(cell) + edgeLocal;
            float2 dirF = float2(_step);
            float hA = ((0.5f - heightMap.Sample(_heightMap_sampler, ((edgePos + (dirF * 0.0500000007450580596923828125f)) * ambient_frame.z) / gridSize).x) * 128.0f) - here.z;
            float hB = ((0.5f - heightMap.Sample(_heightMap_sampler, ((edgePos - (dirF * 0.0500000007450580596923828125f)) * ambient_frame.z) / gridSize).x) * 128.0f) - here.z;
            float wallPresent = smoothstep(0.07999999821186065673828125f, 0.2800000011920928955078125f, max(hA, hB));
            float crease_2 = exp((-dist) / 0.0949999988079071044921875f) * (1.0f - smoothstep(0.2800000011920928955078125f, 0.560000002384185791015625f, dist));
            float soft_2 = 1.0f - (dist / 0.560000002384185791015625f);
            soft_2 *= soft_2;
            occ += (((0.579999983310699462890625f * crease_2) + (0.519999980926513671875f * soft_2)) * wallPresent);
        }
    }
    if ((wallEdges & 48) != 0)
    {
        if ((wallEdges & 16) != 0)
        {
            float dist_1 = abs(u.x - u.y) * 0.707106769084930419921875f;
            if (dist_1 < 0.560000002384185791015625f)
            {
                float crease_3 = exp((-dist_1) / 0.0949999988079071044921875f) * (1.0f - smoothstep(0.2800000011920928955078125f, 0.560000002384185791015625f, dist_1));
                float soft_3 = 1.0f - (dist_1 / 0.560000002384185791015625f);
                occ += ((0.579999983310699462890625f * crease_3) + ((0.519999980926513671875f * soft_3) * soft_3));
            }
        }
        if ((wallEdges & 32) != 0)
        {
            float dist_2 = abs((u.x + u.y) - 1.0f) * 0.707106769084930419921875f;
            if (dist_2 < 0.560000002384185791015625f)
            {
                float crease_4 = exp((-dist_2) / 0.0949999988079071044921875f) * (1.0f - smoothstep(0.2800000011920928955078125f, 0.560000002384185791015625f, dist_2));
                float soft_4 = 1.0f - (dist_2 / 0.560000002384185791015625f);
                occ += ((0.579999983310699462890625f * crease_4) + ((0.519999980926513671875f * soft_4) * soft_4));
            }
        }
    }
    else
    {
        if ((fenceEdges & 48) != 0)
        {
            if ((fenceEdges & 16) != 0)
            {
                float dist_3 = abs(u.x - u.y) * 0.707106769084930419921875f;
                if (dist_3 < 0.300000011920928955078125f)
                {
                    float crease_5 = exp((-dist_3) / 0.07500000298023223876953125f) * (1.0f - smoothstep(0.1599999964237213134765625f, 0.300000011920928955078125f, dist_3));
                    float soft_5 = 1.0f - (dist_3 / 0.300000011920928955078125f);
                    occ += (0.680000007152557373046875f * ((0.60000002384185791015625f * crease_5) + ((0.4799999892711639404296875f * soft_5) * soft_5)));
                }
            }
            if ((fenceEdges & 32) != 0)
            {
                float dist_4 = abs((u.x + u.y) - 1.0f) * 0.707106769084930419921875f;
                if (dist_4 < 0.300000011920928955078125f)
                {
                    float crease_6 = exp((-dist_4) / 0.07500000298023223876953125f) * (1.0f - smoothstep(0.1599999964237213134765625f, 0.300000011920928955078125f, dist_4));
                    float soft_6 = 1.0f - (dist_4 / 0.300000011920928955078125f);
                    occ += (0.680000007152557373046875f * ((0.60000002384185791015625f * crease_6) + ((0.4799999892711639404296875f * soft_6) * soft_6)));
                }
            }
        }
        else
        {
            int2 param_16 = cell;
            int param_17 = 2;
            int param_18 = row;
            int part = maskCatAt(param_16, param_17, param_18) & 7;
            if (part != 0)
            {
                float _8626;
                if (part <= 2)
                {
                    _8626 = abs(u.x - u.y) * 0.707106769084930419921875f;
                }
                else
                {
                    _8626 = abs((u.x + u.y) - 1.0f) * 0.707106769084930419921875f;
                }
                float dist_5 = _8626;
                if (dist_5 < 0.560000002384185791015625f)
                {
                    float2 _8653;
                    if (part <= 2)
                    {
                        _8653 = (0.5f * (u.x + u.y)).xx;
                    }
                    else
                    {
                        _8653 = float2(0.5f * ((u.x - u.y) + 1.0f), 0.5f * ((u.y - u.x) + 1.0f));
                    }
                    float2 edgeLocal_1 = _8653;
                    float2 edgePos_1 = float2(cell) + edgeLocal_1;
                    float hD = ((0.5f - heightMap.Sample(_heightMap_sampler, (edgePos_1 * ambient_frame.z) / gridSize).x) * 128.0f) - here.z;
                    float wallPresent_1 = smoothstep(0.07999999821186065673828125f, 0.2800000011920928955078125f, hD);
                    float crease_7 = exp((-dist_5) / 0.0949999988079071044921875f) * (1.0f - smoothstep(0.2800000011920928955078125f, 0.560000002384185791015625f, dist_5));
                    float soft_7 = 1.0f - (dist_5 / 0.560000002384185791015625f);
                    occ += (((0.579999983310699462890625f * crease_7) + ((0.519999980926513671875f * soft_7) * soft_7)) * wallPresent_1);
                }
            }
        }
    }
    return clamp(occ, 0.0f, 1.4500000476837158203125f);
}

float3 sampleBakedGroundAO(float2 lotXY, int levelRow, int2 oSize)
{
    int aoSize = oSize.x / 4;
    if ((aoSize <= 0) || (levelRow < 0))
    {
        return 0.0f.xxx;
    }
    int2 param = oSize;
    int aoRows = voxelAoRows(param);
    if ((levelRow >> 2) >= aoRows)
    {
        return 0.0f.xxx;
    }
    int halfH = ((oSize.x / 2) + 128) + (256 * aoRows);
    int yBase = (halfH * 2) + ((levelRow >> 2) * aoSize);
    if (oSize.y < (yBase + aoSize))
    {
        return 0.0f.xxx;
    }
    float2 p = (lotXY * 8.0f) - 0.5f.xx;
    bool _10356 = p.x < (-0.5f);
    bool _10363;
    if (!_10356)
    {
        _10363 = p.y < (-0.5f);
    }
    else
    {
        _10363 = _10356;
    }
    bool _10372;
    if (!_10363)
    {
        _10372 = p.x >= float(aoSize);
    }
    else
    {
        _10372 = _10363;
    }
    bool _10381;
    if (!_10372)
    {
        _10381 = p.y >= float(aoSize);
    }
    else
    {
        _10381 = _10372;
    }
    if (_10381)
    {
        return 0.0f.xxx;
    }
    int2 i0 = int2(floor(p));
    float2 f = clamp(p - float2(i0), 0.0f.xx, 1.0f.xx);
    int2 maxC = (aoSize - 1).xx;
    int2 c00 = clamp(i0, int2(0, 0), maxC);
    int2 c10 = clamp(i0 + int2(1, 0), int2(0, 0), maxC);
    int2 c01 = clamp(i0 + int2(0, 1), int2(0, 0), maxC);
    int2 c11 = clamp(i0 + int2(1, 1), int2(0, 0), maxC);
    int xOff = (levelRow & 3) * aoSize;
    float3 v00 = voxelMap.Load(int3(int2(xOff + c00.x, yBase + c00.y), 0)).xyz;
    float3 v10 = voxelMap.Load(int3(int2(xOff + c10.x, yBase + c10.y), 0)).xyz;
    float3 v01 = voxelMap.Load(int3(int2(xOff + c01.x, yBase + c01.y), 0)).xyz;
    float3 v11 = voxelMap.Load(int3(int2(xOff + c11.x, yBase + c11.y), 0)).xyz;
    return lerp(lerp(v00, v10, f.x.xxx), lerp(v01, v11, f.x.xxx), f.y.xxx);
}

float dynamicSimOccAt(float3 q, float pad)
{
    if (ambient_shadowView.w <= 0.5f)
    {
        return 0.0f;
    }
    float2 scene = float2(32.0f * (q.x - q.y), (16.0f * (q.x + q.y)) - (40.0f * q.z)) + ambient_frame.xy;
    uint _3260_dummy_parameter;
    float2 wSize = float2(int2(spvTextureSize(worldDepthMap, uint(0), _3260_dummy_parameter)));
    float2 wp = ambient_shadowView.xy + (scene * ambient_shadowView.z);
    bool _3274 = any(bool2(wp.x < 0.5f.xx.x, wp.y < 0.5f.xx.y));
    bool _3284;
    if (!_3274)
    {
        float2 _3281 = wSize - 0.5f.xx;
        _3284 = any(bool2(wp.x >= _3281.x, wp.y >= _3281.y));
    }
    else
    {
        _3284 = _3274;
    }
    if (_3284)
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
    float key = (q.x + q.y) + (0.800000011920928955078125f * q.z);
    float4 valid = step(wFront, 0.99989998340606689453125f.xxxx) * step(9.9999997473787516355514526367188e-05f.xxxx, wBack);
    float4 fKey = (0.62000000476837158203125f.xxxx - wFront) / 0.0030000000260770320892333984375f.xxxx;
    float4 bKey = (0.62000000476837158203125f.xxxx - wBack) / 0.0030000000260770320892333984375f.xxxx;
    float4 inSim = (valid * smoothstep((-pad).xxxx, 0.039999999105930328369140625f.xxxx, fKey - key.xxxx)) * smoothstep((-pad).xxxx, 0.039999999105930328369140625f.xxxx, key.xxxx - bKey);
    float2 f = frac(wp - 0.5f.xx);
    return lerp(lerp(inSim.w, inSim.z, f.x), lerp(inSim.x, inSim.y, f.x), f.y);
}

float simFootAO(float3 here)
{
    if (ambient_shadowView.w <= 0.5f)
    {
        return 0.0f;
    }
    float3 qC = float3(here.xy, here.z + 0.054999999701976776123046875f);
    float2 sceneC = float2(32.0f * (qC.x - qC.y), (16.0f * (qC.x + qC.y)) - (40.0f * qC.z)) + ambient_frame.xy;
    float2 wpC = ambient_shadowView.xy + (sceneC * ambient_shadowView.z);
    bool _10550 = wpC.x < (ambient_dynShadowBounds.x - 8.0f);
    bool _10560;
    if (!_10550)
    {
        _10560 = wpC.y < (ambient_dynShadowBounds.y - 8.0f);
    }
    else
    {
        _10560 = _10550;
    }
    bool _10570;
    if (!_10560)
    {
        _10570 = wpC.x > (ambient_dynShadowBounds.z + 8.0f);
    }
    else
    {
        _10570 = _10560;
    }
    bool _10580;
    if (!_10570)
    {
        _10580 = wpC.y > (ambient_dynShadowBounds.w + 8.0f);
    }
    else
    {
        _10580 = _10570;
    }
    if (_10580)
    {
        return 0.0f;
    }
    uint _10587_dummy_parameter;
    float2 wSize = float2(int2(spvTextureSize(worldDepthMap, uint(0), _10587_dummy_parameter)));
    bool _10592 = any(bool2(wpC.x < 8.0f.xx.x, wpC.y < 8.0f.xx.y));
    bool _10602;
    if (!_10592)
    {
        float2 _10599 = wSize - 8.0f.xx;
        _10602 = any(bool2(wpC.x >= _10599.x, wpC.y >= _10599.y));
    }
    else
    {
        _10602 = _10592;
    }
    if (_10602)
    {
        return 0.0f;
    }
    int2 ic = int2(floor(wpC));
    float dMin = worldDepthMap.Load(int3(ic, 0)).x;
    dMin = min(dMin, worldDepthMap.Load(int3(ic + int2(-6, -4), 0)).x);
    dMin = min(dMin, worldDepthMap.Load(int3(ic + int2(6, -4), 0)).x);
    dMin = min(dMin, worldDepthMap.Load(int3(ic + int2(-6, 4), 0)).x);
    dMin = min(dMin, worldDepthMap.Load(int3(ic + int2(6, 4), 0)).x);
    if (dMin >= 0.99989998340606689453125f)
    {
        return 0.0f;
    }
    float acc = 0.0f;
    for (int iy = -2; iy <= 2; iy++)
    {
        float wy = _10674[iy + 2];
        for (int ix = -2; ix <= 2; ix++)
        {
            float3 q = float3(here.xy + (float2(float(ix), float(iy)) * 0.034000001847743988037109375f), here.z + 0.054999999701976776123046875f);
            float3 param = q;
            float param_1 = 0.100000001490116119384765625f;
            acc += (dynamicSimOccAt(param, param_1) * (_10674[ix + 2] * wy));
        }
    }
    return clamp(1.0f - exp((-acc) * 2.599999904632568359375f), 0.0f, 1.0f);
}

float voxelGroundAO(float3 here, int levelRow, int2 vSize, out float outContact)
{
    float2 param = here.xy;
    int param_1 = levelRow;
    int2 param_2 = vSize;
    float3 baked = sampleBakedGroundAO(param, param_1, param_2);
    float3 param_3 = here;
    float simContact = simFootAO(param_3);
    float staticContact = clamp(baked.x * 0.7799999713897705078125f, 0.0f, 1.0f);
    float combinedContact = max(staticContact, simContact);
    outContact = staticContact + ((combinedContact - staticContact) * lerp(1.0f, 0.519999980926513671875f, staticContact));
    float staticHemi = clamp((baked.y * 0.439999997615814208984375f) + (baked.z * 0.3400000035762786865234375f), 0.0f, 1.0f);
    float combinedHemi = max(staticHemi, clamp(staticHemi + (simContact * 0.2800000011920928955078125f), 0.0f, 1.0f));
    return staticHemi + ((combinedHemi - staticHemi) * 0.519999980926513671875f);
}

float2 sceneOf(float3 q)
{
    return float2(32.0f * (q.x - q.y), (16.0f * (q.x + q.y)) - (40.0f * q.z)) + ambient_frame.xy;
}

float offLotGroundAO(float3 here, float scale, inout float outContact)
{
    int2 limit = int2(ambient_extent.xy) - int2(1, 1);
    float3 param = here;
    float2 snapScene = (floor(sceneOf(param) * 0.5f) * 2.0f) + 1.0f.xx;
    float bestC = 0.0f;
    float sumC = 0.0f;
    float bestH = 0.0f;
    float sumH = 0.0f;
    for (int r = 0; r < 3; r++)
    {
        float sy = ambient_view.y + ((snapScene.y + _10768[r]) * scale);
        bool _10779 = sy < 0.0f;
        bool _10788;
        if (!_10779)
        {
            _10788 = sy > float(limit.y);
        }
        else
        {
            _10788 = _10779;
        }
        if (_10788)
        {
            continue;
        }
        int iy = int(floor(sy));
        for (int c = -6; c <= 6; c++)
        {
            float sx = ambient_view.x + ((snapScene.x + (float(c) * 2.5f)) * scale);
            bool _10818 = sx < 0.0f;
            bool _10827;
            if (!_10818)
            {
                _10827 = sx > float(limit.x);
            }
            else
            {
                _10827 = _10818;
            }
            if (_10827)
            {
                continue;
            }
            int2 sp = int2(int(floor(sx)), iy);
            float qDepth = depthMap.Load(int3(sp, 0)).x;
            if (qDepth >= 1.0f)
            {
                continue;
            }
            float2 qScene = ((float2(sp) + 0.5f.xx) - ambient_view.xy) / scale.xx;
            float2 param_1 = qScene;
            float param_2 = (0.62000000476837158203125f - qDepth) / 0.0030000000260770320892333984375f;
            bool param_3 = false;
            float2 param_4 = ambient_frame.xy;
            float3 qLot = lotPoint(param_1, param_2, param_3, param_4);
            float dz = qLot.z - here.z;
            if ((dz < (-0.100000001490116119384765625f)) || (dz > 0.7200000286102294921875f))
            {
                continue;
            }
            float dxy = length(qLot.xy - here.xy);
            if (dxy > 0.4799999892711639404296875f)
            {
                continue;
            }
            float zW = smoothstep(-0.100000001490116119384765625f, 0.00999999977648258209228515625f, dz) * (1.0f - smoothstep(0.4199999868869781494140625f, 0.7200000286102294921875f, dz));
            float cHit = (1.0f - smoothstep(0.039999999105930328369140625f, 0.3400000035762786865234375f, dxy)) * zW;
            float hHit = (1.0f - smoothstep(0.0599999986588954925537109375f, 0.4799999892711639404296875f, dxy)) * zW;
            bestC = max(bestC, cHit);
            sumC += cHit;
            bestH = max(bestH, hHit);
            sumH += hHit;
        }
    }
    outContact = clamp((bestC * 0.62000000476837158203125f) + min(sumC * 0.02500000037252902984619140625f, 0.1599999964237213134765625f), 0.0f, 0.7599999904632568359375f);
    return clamp((bestH * 0.37999999523162841796875f) + min(sumH * 0.02199999988079071044921875f, 0.180000007152557373046875f), 0.0f, 0.560000002384185791015625f);
}

float wallCornerAO(float3 here, float2 horizN)
{
    float2 planePos = here.xy + ambient_frame.w.xx;
    float2 at = planePos + (horizN * 0.100000001490116119384765625f);
    int2 baseCell = int2(floor(at - 0.5f.xx));
    float occ = 0.0f;
    int2 _9923;
    int2 _9929;
    float2 _9956;
    float2 _9963;
    float2 _9974;
    float2 _9990;
    float2 _10001;
    float2 _10008;
    float2 _10042;
    for (int cy = 0; cy <= 1; cy++)
    {
        for (int cx = 0; cx <= 1; cx++)
        {
            int2 cell = baseCell + int2(cx, cy);
            int2 param = cell;
            float param_1 = here.z;
            float param_2 = here.z;
            float param_3 = 0.1500000059604644775390625f;
            int row = storyRowAt(param, param_1, param_2, param_3);
            int2 param_4 = cell;
            int param_5 = 3;
            int param_6 = row;
            int wallEdges = maskCatAt(param_4, param_5, param_6);
            if (wallEdges == 0)
            {
                continue;
            }
            float2 cMin = float2(cell);
            float2 cMax = cMin + 1.0f.xx;
            for (int d = 0; d < 4; d++)
            {
                if ((wallEdges & (1 << d)) == 0)
                {
                    continue;
                }
                if (d == 0)
                {
                    _9923 = int2(-1, 0);
                }
                else
                {
                    if (d == 1)
                    {
                        _9929 = int2(1, 0);
                    }
                    else
                    {
                        bool2 _9935 = (d == 2).xx;
                        _9929 = int2(_9935.x ? int2(0, -1).x : int2(0, 1).x, _9935.y ? int2(0, -1).y : int2(0, 1).y);
                    }
                    _9923 = _9929;
                }
                int2 _step = _9923;
                float perpWeight = 1.0f - smoothstep(0.7599999904632568359375f, 0.949999988079071044921875f, -dot(float2(_step), horizN));
                if (perpWeight <= 0.001000000047497451305389404296875f)
                {
                    continue;
                }
                if (d == 0)
                {
                    _9956 = cMin;
                }
                else
                {
                    if (d == 1)
                    {
                        _9963 = float2(cMax.x, cMin.y);
                    }
                    else
                    {
                        if (d == 2)
                        {
                            _9974 = cMin;
                        }
                        else
                        {
                            _9974 = float2(cMin.x, cMax.y);
                        }
                        _9963 = _9974;
                    }
                    _9956 = _9963;
                }
                float2 segA = _9956;
                if (d == 0)
                {
                    _9990 = float2(cMin.x, cMax.y);
                }
                else
                {
                    if (d == 1)
                    {
                        _10001 = cMax;
                    }
                    else
                    {
                        if (d == 2)
                        {
                            _10008 = float2(cMax.x, cMin.y);
                        }
                        else
                        {
                            _10008 = cMax;
                        }
                        _10001 = _10008;
                    }
                    _9990 = _10001;
                }
                float2 segB = _9990;
                float frontHemi = smoothstep(0.14000000059604644775390625f, 0.449999988079071044921875f, max(dot(segA - planePos, horizN), dot(segB - planePos, horizN)));
                if (frontHemi <= 0.001000000047497451305389404296875f)
                {
                    continue;
                }
                if (d <= 1)
                {
                    _10042 = float2(segA.x, clamp(at.y, cMin.y, cMax.y));
                }
                else
                {
                    _10042 = float2(clamp(at.x, cMin.x, cMax.x), segA.y);
                }
                float2 closest = _10042;
                float dist = length(at - closest);
                if (dist >= 0.4600000083446502685546875f)
                {
                    continue;
                }
                float t = 1.0f - (dist / 0.4600000083446502685546875f);
                float term = ((0.550000011920928955078125f * exp((-dist) / 0.0900000035762786865234375f)) * (1.0f - smoothstep(0.23999999463558197021484375f, 0.4600000083446502685546875f, dist))) + ((0.449999988079071044921875f * t) * t);
                occ = max(occ, (perpWeight * frontHemi) * term);
            }
            if ((wallEdges & 16) != 0)
            {
                float2 diagN = float2(-0.707106769084930419921875f, 0.707106769084930419921875f);
                float perpWeight_1 = 1.0f - smoothstep(0.800000011920928955078125f, 0.9700000286102294921875f, abs(dot(diagN, horizN)));
                float frontHemi_1 = smoothstep(0.14000000059604644775390625f, 0.449999988079071044921875f, max(dot(cMin - planePos, horizN), dot(cMax - planePos, horizN)));
                if ((perpWeight_1 * frontHemi_1) > 0.001000000047497451305389404296875f)
                {
                    float proj = clamp(0.5f * ((at.x - cMin.x) + (at.y - cMin.y)), 0.0f, 1.0f);
                    float dist_1 = length(at - (cMin + proj.xx));
                    if (dist_1 < 0.4600000083446502685546875f)
                    {
                        float t_1 = 1.0f - (dist_1 / 0.4600000083446502685546875f);
                        float term_1 = ((0.5f * exp((-dist_1) / 0.0900000035762786865234375f)) * (1.0f - smoothstep(0.23999999463558197021484375f, 0.4600000083446502685546875f, dist_1))) + ((0.4000000059604644775390625f * t_1) * t_1);
                        occ = max(occ, (perpWeight_1 * frontHemi_1) * term_1);
                    }
                }
            }
            if ((wallEdges & 32) != 0)
            {
                float2 diagN_1 = 0.707106769084930419921875f.xx;
                float perpWeight_2 = 1.0f - smoothstep(0.800000011920928955078125f, 0.9700000286102294921875f, abs(dot(diagN_1, horizN)));
                float2 segA_1 = float2(cMin.x, cMax.y);
                float2 segB_1 = float2(cMax.x, cMin.y);
                float frontHemi_2 = smoothstep(0.14000000059604644775390625f, 0.449999988079071044921875f, max(dot(segA_1 - planePos, horizN), dot(segB_1 - planePos, horizN)));
                if ((perpWeight_2 * frontHemi_2) > 0.001000000047497451305389404296875f)
                {
                    float proj_1 = clamp(0.5f * ((at.x - cMin.x) - (at.y - cMax.y)), 0.0f, 1.0f);
                    float dist_2 = length(at - float2(cMin.x + proj_1, cMax.y - proj_1));
                    if (dist_2 < 0.4600000083446502685546875f)
                    {
                        float t_2 = 1.0f - (dist_2 / 0.4600000083446502685546875f);
                        float term_2 = ((0.5f * exp((-dist_2) / 0.0900000035762786865234375f)) * (1.0f - smoothstep(0.23999999463558197021484375f, 0.4600000083446502685546875f, dist_2))) + ((0.4000000059604644775390625f * t_2) * t_2);
                        occ = max(occ, (perpWeight_2 * frontHemi_2) * term_2);
                    }
                }
            }
        }
    }
    return clamp(occ, 0.0f, 1.0f);
}

float sampleHullSlice(float2 op, float key, int yOffset, int2 sliceMax, float pad)
{
    float2 p = op - 0.5f.xx;
    int2 i0 = int2(floor(p));
    float2 f = clamp(p - float2(i0), 0.0f.xx, 1.0f.xx);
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
    float _2903;
    if (f00 == 0)
    {
        _2903 = 0.0f;
    }
    else
    {
        _2903 = smoothstep(-pad, 0.039999999105930328369140625f, ((float(f00) / 256.0f) - 16.0f) - key) * smoothstep(-pad, 0.039999999105930328369140625f, key - ((float((r00.z * 256) + r00.w) / 256.0f) - 16.0f));
    }
    float v00 = _2903;
    float _2936;
    if (f10 == 0)
    {
        _2936 = 0.0f;
    }
    else
    {
        _2936 = smoothstep(-pad, 0.039999999105930328369140625f, ((float(f10) / 256.0f) - 16.0f) - key) * smoothstep(-pad, 0.039999999105930328369140625f, key - ((float((r10.z * 256) + r10.w) / 256.0f) - 16.0f));
    }
    float v10 = _2936;
    float _2968;
    if (f01 == 0)
    {
        _2968 = 0.0f;
    }
    else
    {
        _2968 = smoothstep(-pad, 0.039999999105930328369140625f, ((float(f01) / 256.0f) - 16.0f) - key) * smoothstep(-pad, 0.039999999105930328369140625f, key - ((float((r01.z * 256) + r01.w) / 256.0f) - 16.0f));
    }
    float v01 = _2968;
    float _3000;
    if (f11 == 0)
    {
        _3000 = 0.0f;
    }
    else
    {
        _3000 = smoothstep(-pad, 0.039999999105930328369140625f, ((float(f11) / 256.0f) - 16.0f) - key) * smoothstep(-pad, 0.039999999105930328369140625f, key - ((float((r11.z * 256) + r11.w) / 256.0f) - 16.0f));
    }
    float v11 = _3000;
    return lerp(lerp(v00, v10, f.x), lerp(v01, v11, f.x), f.y);
}

float dualViewHullAtPrecomp(float3 q, int2 oSize, int halfH, float topMarginHalf, int2 sliceMax, float2 lotSz, float spreadPx)
{
    float pad = 0.180000007152557373046875f + (0.0199999995529651641845703125f * spreadPx);
    float2 op0 = float2(((q.x - q.y) + lotSz.x) * 16.0f, (((q.x + q.y) * 8.0f) - (q.z * 20.0f)) + topMarginHalf);
    bool _3093 = any(bool2(op0.x < 0.0f.xx.x, op0.y < 0.0f.xx.y));
    bool _3103;
    if (!_3093)
    {
        _3103 = op0.x >= float(oSize.x);
    }
    else
    {
        _3103 = _3093;
    }
    bool _3112;
    if (!_3103)
    {
        _3112 = op0.y >= float(halfH);
    }
    else
    {
        _3112 = _3103;
    }
    if (_3112)
    {
        return 0.0f;
    }
    float key0 = (q.x + q.y) + (0.800000011920928955078125f * q.z);
    float2 param = op0;
    float param_1 = key0;
    int param_2 = 0;
    int2 param_3 = sliceMax;
    float param_4 = pad;
    float in0 = sampleHullSlice(param, param_1, param_2, param_3, param_4);
    if (in0 <= 0.00999999977648258209228515625f)
    {
        return 0.0f;
    }
    float3 qB = float3(lotSz.y - q.y, q.x, q.z);
    float2 op1 = float2(((qB.x - qB.y) + lotSz.x) * 16.0f, (((qB.x + qB.y) * 8.0f) - (qB.z * 20.0f)) + topMarginHalf);
    bool _3179 = any(bool2(op1.x < 0.0f.xx.x, op1.y < 0.0f.xx.y));
    bool _3189;
    if (!_3179)
    {
        _3189 = op1.x >= float(oSize.x);
    }
    else
    {
        _3189 = _3179;
    }
    bool _3198;
    if (!_3189)
    {
        _3198 = op1.y >= float(halfH);
    }
    else
    {
        _3198 = _3189;
    }
    if (_3198)
    {
        return 0.0f;
    }
    float key1 = (qB.x + qB.y) + (0.800000011920928955078125f * qB.z);
    float2 param_5 = op1;
    float param_6 = key1;
    int param_7 = halfH;
    int2 param_8 = sliceMax;
    float param_9 = pad;
    float in1 = sampleHullSlice(param_5, param_6, param_7, param_8, param_9);
    return min(in0, in1);
}

float voxelWallAO(float3 here, float2 horizN, float floorZ, int2 vSize, int vHalfH, float vTopMarginHalf, int2 vSliceMax, float2 lotSz)
{
    float2 tang = float2(-horizN.y, horizN.x);
    float2 faceAt = (here.xy + ambient_frame.w.xx) + (horizN * 0.2199999988079071044921875f);
    int2 faceCell = int2(floor(faceAt));
    int2 param = faceCell;
    float param_1 = here.z;
    float param_2 = here.z;
    float param_3 = 0.1500000059604644775390625f;
    int wallRow = storyRowAt(param, param_1, param_2, param_3);
    int2 param_4 = faceCell;
    int param_5 = wallRow;
    float2 param_6 = frac(faceAt);
    int faceRoom = effectiveRoomAt(param_4, param_5, param_6);
    float ceilLim = (floorZ + 2.9500000476837158203125f) - 0.14000000059604644775390625f;
    float floorLim = floorZ + 0.119999997317790985107421875f;
    float sum = 0.0f;
    float wSum = 0.0f;
    float _11194;
    for (int i = 0; i < 8; i++)
    {
        float3 o = _11118[i];
        float qz = here.z + o.z;
        if (((i >= 4) && (i <= 5)) && (qz > ceilLim))
        {
            continue;
        }
        if ((i >= 6) && (qz < floorLim))
        {
            continue;
        }
        float3 q = float3((here.xy + (horizN * o.x)) + (tang * o.y), qz);
        float2 qAt = q.xy + ambient_frame.w.xx;
        int2 qCell = int2(floor(qAt));
        int2 param_7 = qCell;
        int param_8 = wallRow;
        float2 param_9 = frac(qAt);
        float sameRoom = float(effectiveRoomAt(param_7, param_8, param_9) == faceRoom);
        if (sameRoom > 0.5f)
        {
            float3 param_10 = q;
            int2 param_11 = vSize;
            int param_12 = vHalfH;
            float param_13 = vTopMarginHalf;
            int2 param_14 = vSliceMax;
            float2 param_15 = lotSz;
            float param_16 = 0.75f;
            _11194 = dualViewHullAtPrecomp(param_10, param_11, param_12, param_13, param_14, param_15, param_16);
        }
        else
        {
            _11194 = 0.0f;
        }
        float occ = _11194;
        sum += (occ * _11215[i]);
        wSum += _11215[i];
    }
    float raw = sum / max(wSum, 9.9999997473787516355514526367188e-05f);
    return clamp((raw - 0.0350000001490116119384765625f) * 1.32000005245208740234375f, 0.0f, 1.0f);
}

float simWallProximityAO(float3 here, float2 horizN)
{
    if (ambient_shadowView.w <= 0.5f)
    {
        return 0.0f;
    }
    float3 probe = float3(here.xy + (horizN * 0.2199999988079071044921875f), here.z);
    float3 param = probe;
    float2 sc = sceneOf(param);
    float2 wp = ambient_shadowView.xy + (sc * ambient_shadowView.z);
    bool _11279 = wp.x < (ambient_dynShadowBounds.x - 8.0f);
    bool _11289;
    if (!_11279)
    {
        _11289 = wp.y < (ambient_dynShadowBounds.y - 8.0f);
    }
    else
    {
        _11289 = _11279;
    }
    bool _11299;
    if (!_11289)
    {
        _11299 = wp.x > (ambient_dynShadowBounds.z + 8.0f);
    }
    else
    {
        _11299 = _11289;
    }
    bool _11309;
    if (!_11299)
    {
        _11309 = wp.y > (ambient_dynShadowBounds.w + 8.0f);
    }
    else
    {
        _11309 = _11299;
    }
    if (_11309)
    {
        return 0.0f;
    }
    uint _11316_dummy_parameter;
    float2 wSize = float2(int2(spvTextureSize(worldDepthMap, uint(0), _11316_dummy_parameter)));
    bool _11321 = any(bool2(wp.x < 6.0f.xx.x, wp.y < 6.0f.xx.y));
    bool _11331;
    if (!_11321)
    {
        float2 _11328 = wSize - 6.0f.xx;
        _11331 = any(bool2(wp.x >= _11328.x, wp.y >= _11328.y));
    }
    else
    {
        _11331 = _11321;
    }
    if (_11331)
    {
        return 0.0f;
    }
    int2 ic = int2(floor(wp));
    float dMin = worldDepthMap.Load(int3(ic, 0)).x;
    dMin = min(dMin, worldDepthMap.Load(int3(ic + int2(-5, 0), 0)).x);
    dMin = min(dMin, worldDepthMap.Load(int3(ic + int2(5, 0), 0)).x);
    if (dMin >= 0.99989998340606689453125f)
    {
        return 0.0f;
    }
    float2 tang = float2(-horizN.y, horizN.x);
    float3 param_1 = float3(here.xy + (horizN * 0.14000000059604644775390625f), here.z);
    float param_2 = 0.14000000059604644775390625f;
    float o0 = dynamicSimOccAt(param_1, param_2);
    float3 param_3 = float3((here.xy + (horizN * 0.25f)) + (tang * 0.100000001490116119384765625f), here.z + 0.039999999105930328369140625f);
    float param_4 = 0.1500000059604644775390625f;
    float o1 = dynamicSimOccAt(param_3, param_4);
    float3 param_5 = float3((here.xy + (horizN * 0.25f)) - (tang * 0.100000001490116119384765625f), here.z + 0.039999999105930328369140625f);
    float param_6 = 0.1500000059604644775390625f;
    float o2 = dynamicSimOccAt(param_5, param_6);
    float3 param_7 = float3(here.xy + (horizN * 0.37999999523162841796875f), here.z - 0.0599999986588954925537109375f);
    float param_8 = 0.1599999964237213134765625f;
    float o3 = dynamicSimOccAt(param_7, param_8);
    return clamp((((0.37999999523162841796875f * o0) + (0.23999999463558197021484375f * o1)) + (0.23999999463558197021484375f * o2)) + (0.14000000059604644775390625f * o3), 0.0f, 1.0f);
}

float spriteWallProximityAO(float3 here, int row, float storySpriteZ)
{
    float2 at = here.xy + ambient_frame.w.xx;
    int2 cell = int2(floor(at));
    float2 u = frac(at);
    int2 param = cell;
    int param_1 = 3;
    int param_2 = row;
    int wEdges = maskCatAt(param, param_1, param_2);
    if (storySpriteZ > 0.319999992847442626953125f)
    {
        int upMask = (((wEdges & 64) != 0) ? 3 : 0) | (((wEdges & 128) != 0) ? 60 : 0);
        wEdges &= upMask;
    }
    wEdges &= 63;
    if (wEdges == 0)
    {
        return 0.0f;
    }
    float occ = 0.0f;
    float _9727;
    float _9735;
    float _9744;
    for (int d = 0; d < 4; d++)
    {
        if ((wEdges & (1 << d)) == 0)
        {
            continue;
        }
        if (d == 0)
        {
            _9727 = u.x;
        }
        else
        {
            if (d == 1)
            {
                _9735 = 1.0f - u.x;
            }
            else
            {
                if (d == 2)
                {
                    _9744 = u.y;
                }
                else
                {
                    _9744 = 1.0f - u.y;
                }
                _9735 = _9744;
            }
            _9727 = _9735;
        }
        float dist = _9727;
        if (dist >= 0.439999997615814208984375f)
        {
            continue;
        }
        float t = 1.0f - (dist / 0.439999997615814208984375f);
        occ += ((0.519999980926513671875f * t) * t);
    }
    if ((wEdges & 16) != 0)
    {
        float dist_1 = abs(u.x - u.y) * 0.707106769084930419921875f;
        if (dist_1 < 0.439999997615814208984375f)
        {
            float t_1 = 1.0f - (dist_1 / 0.439999997615814208984375f);
            occ += ((0.4600000083446502685546875f * t_1) * t_1);
        }
    }
    if ((wEdges & 32) != 0)
    {
        float dist_2 = abs((u.x + u.y) - 1.0f) * 0.707106769084930419921875f;
        if (dist_2 < 0.439999997615814208984375f)
        {
            float t_2 = 1.0f - (dist_2 / 0.439999997615814208984375f);
            occ += ((0.4600000083446502685546875f * t_2) * t_2);
        }
    }
    return clamp(occ, 0.0f, 1.0499999523162841796875f);
}

bool hasFloorSlabAt(int2 cell, int row, float2 localU)
{
    int2 param = cell;
    int param_1 = 1;
    int param_2 = row;
    if (maskCatAt(param, param_1, param_2) == 0)
    {
        return false;
    }
    int2 param_3 = cell;
    int param_4 = 2;
    int param_5 = row;
    int part = maskCatAt(param_3, param_4, param_5) & 7;
    if (part == 0)
    {
        return true;
    }
    float2 _5263;
    if (part == 1)
    {
        _5263 = float2(1.0f, -1.0f);
    }
    else
    {
        float2 _5269;
        if (part == 2)
        {
            _5269 = float2(-1.0f, 1.0f);
        }
        else
        {
            bool2 _5275 = (part == 3).xx;
            _5269 = float2(_5275.x ? (-1.0f).xx.x : 1.0f.xx.x, _5275.y ? (-1.0f).xx.y : 1.0f.xx.y);
        }
        _5263 = _5269;
    }
    float2 toward = _5263;
    return dot(localU - 0.5f.xx, toward) >= 0.0f;
}

float lampFloorVis(float3 here, float3 lampLot, float onFlatFloor)
{
    int stories = indoorStories();
    if (stories <= 1)
    {
        return 1.0f;
    }
    int2 hCell = int2(floor(here.xy + ambient_frame.w.xx));
    int2 lCell = int2(floor(lampLot.xy + ambient_frame.w.xx));
    int2 param = lCell;
    int param_1 = 0;
    float param_2 = min(here.z, lampLot.z);
    int2 param_3 = hCell;
    int param_4 = 0;
    float param_5 = floorAt(param, param_1, param_2);
    float base0 = floorAt(param_3, param_4, param_5);
    float zMin = min(here.z, lampLot.z);
    float zMax = max(here.z, lampLot.z);
    float dz = here.z - lampLot.z;
    int sMin = max(1, int(floor(((zMin - base0) - 0.300000011920928955078125f) / 2.9500000476837158203125f)));
    int sMax = min((stories - 1), int(ceil(((zMax - base0) + 0.300000011920928955078125f) / 2.9500000476837158203125f)));
    float _5427;
    for (int s = sMin; s <= sMax; s++)
    {
        float nomZ = base0 + (float(s) * 2.9500000476837158203125f);
        bool _5386 = nomZ > (zMin + 0.0500000007450580596923828125f);
        bool _5393;
        if (_5386)
        {
            _5393 = nomZ < (zMax - 0.0500000007450580596923828125f);
        }
        else
        {
            _5393 = _5386;
        }
        bool between = _5393;
        bool _5396 = onFlatFloor > 0.5f;
        bool _5405;
        if (_5396)
        {
            _5405 = lampLot.z < (here.z - 0.20000000298023223876953125f);
        }
        else
        {
            _5405 = _5396;
        }
        bool _5414;
        if (_5405)
        {
            _5414 = abs(here.z - nomZ) < 0.23999999463558197021484375f;
        }
        else
        {
            _5414 = _5405;
        }
        bool underReceiverFloor = _5414;
        if ((!between) && (!underReceiverFloor))
        {
            continue;
        }
        if (abs(dz) > 9.9999997473787516355514526367188e-05f)
        {
            _5427 = clamp((nomZ - lampLot.z) / dz, 0.0f, 1.0f);
        }
        else
        {
            _5427 = 1.0f;
        }
        float t = _5427;
        float2 p = lerp(lampLot.xy, here.xy, t.xx) + ambient_frame.w.xx;
        int2 c = int2(floor(p));
        int2 param_6 = c;
        int param_7 = s;
        float param_8 = nomZ;
        float slabZ = floorAt(param_6, param_7, param_8);
        bool _5467 = slabZ > (zMin + 0.0500000007450580596923828125f);
        bool _5474;
        if (_5467)
        {
            _5474 = slabZ < (zMax - 0.0500000007450580596923828125f);
        }
        else
        {
            _5474 = _5467;
        }
        bool slabBetween = _5474;
        bool _5477 = onFlatFloor > 0.5f;
        bool _5485;
        if (_5477)
        {
            _5485 = lampLot.z < (slabZ - 0.20000000298023223876953125f);
        }
        else
        {
            _5485 = _5477;
        }
        bool _5494;
        if (_5485)
        {
            _5494 = abs(here.z - slabZ) < 0.23999999463558197021484375f;
        }
        else
        {
            _5494 = _5485;
        }
        bool slabUnderFloor = _5494;
        bool _5497 = slabBetween || slabUnderFloor;
        bool _5510;
        if (_5497)
        {
            int2 param_9 = c;
            int param_10 = s;
            float2 param_11 = p - float2(c);
            _5510 = hasFloorSlabAt(param_9, param_10, param_11);
        }
        else
        {
            _5510 = _5497;
        }
        if (_5510)
        {
            return 0.0f;
        }
    }
    return 1.0f;
}

float lampWallVis(float3 here, float3 lampLot, float onFlatFloor, float2 horizN)
{
    float2 start = (here.xy + ambient_frame.w.xx) + (horizN * (0.14000000059604644775390625f * (1.0f - onFlatFloor)));
    float2 end = lampLot.xy + ambient_frame.w.xx;
    float2 deltaXY = end - start;
    float distXY = length(deltaXY);
    if (distXY < 0.07999999821186065673828125f)
    {
        return 1.0f;
    }
    uint _5554_dummy_parameter;
    int2 maskTexSize = int2(spvTextureSize(indoorMap, uint(0), _5554_dummy_parameter));
    int2 param = maskTexSize;
    int maskBandH = indoorBandH(param);
    int stories = max(1, (maskTexSize.y / max(1, (5 * maskBandH))));
    float2 direction = deltaXY / distXY.xx;
    float rise = (lampLot.z - here.z) / distXY;
    float topGuard = lerp(0.0f, 0.119999997317790985107421875f, onFlatFloor);
    int2 cell = int2(floor(start));
    int2 stepDir = int2(sign(direction));
    float2 safeDir = direction + (float2(bool2(direction.x == 0.0f.xx.x, direction.y == 0.0f.xx.y)) * 9.9999997473787516355514526367188e-06f);
    float2 stepDelta = abs(1.0f.xx / safeDir);
    float2 next = ((float2(cell) + max(float2(stepDir), 0.0f.xx)) - start) / safeDir;
    float maxT = distXY - 0.0500000007450580596923828125f;
    float vis = 1.0f;
    float tPrev = 0.0f;
    float _5693;
    float _5764;
    float _5787;
    float _5864;
    int2 _5940;
    float _5974;
    float2 _6012;
    int _6028;
    int _6049;
    float _6083;
    int2 _6149;
    for (int i = 0; i < 28; i++)
    {
        bool _5633 = cell.x < 0;
        bool _5639;
        if (_5633)
        {
            _5639 = stepDir.x <= 0;
        }
        else
        {
            _5639 = _5633;
        }
        bool _5654;
        if (!_5639)
        {
            bool _5647 = cell.x >= maskTexSize.x;
            bool _5653;
            if (_5647)
            {
                _5653 = stepDir.x >= 0;
            }
            else
            {
                _5653 = _5647;
            }
            _5654 = _5653;
        }
        else
        {
            _5654 = _5639;
        }
        bool _5667;
        if (!_5654)
        {
            bool _5660 = cell.y < 0;
            bool _5666;
            if (_5660)
            {
                _5666 = stepDir.y <= 0;
            }
            else
            {
                _5666 = _5660;
            }
            _5667 = _5666;
        }
        else
        {
            _5667 = _5654;
        }
        bool _5681;
        if (!_5667)
        {
            bool _5674 = cell.y >= maskBandH;
            bool _5680;
            if (_5674)
            {
                _5680 = stepDir.y >= 0;
            }
            else
            {
                _5680 = _5674;
            }
            _5681 = _5680;
        }
        else
        {
            _5681 = _5667;
        }
        if (_5681)
        {
            break;
        }
        bool alongX = next.x < next.y;
        if (alongX)
        {
            _5693 = next.x;
        }
        else
        {
            _5693 = next.y;
        }
        float t = _5693;
        float segEnd = min(t, maxT);
        int2 param_1 = cell;
        int param_2 = 1;
        int param_3 = 0;
        int cellCode0 = maskCatAt(param_1, param_2, param_3);
        if ((segEnd > tPrev) && (cellCode0 != 0))
        {
            float zMid = here.z + ((0.5f * (tPrev + segEnd)) * rise);
            float cellBase0 = ambient_contact.w + (float(cellCode0 - 1) / 8.0f);
            int rowCell = clamp(int(floor(((zMid - cellBase0) + 0.0500000007450580596923828125f) / 2.9500000476837158203125f)), 0, stories - 1);
            int2 param_4 = cell;
            int param_5 = 2;
            int param_6 = rowCell;
            int part = maskCatAt(param_4, param_5, param_6) & 7;
            if (part != 0)
            {
                if (part <= 2)
                {
                    _5764 = direction.x - direction.y;
                }
                else
                {
                    _5764 = direction.x + direction.y;
                }
                float denom = _5764;
                if (abs(denom) > 9.9999997473787516355514526367188e-05f)
                {
                    if (part <= 2)
                    {
                        _5787 = ((start.y - float(cell.y)) - (start.x - float(cell.x))) / denom;
                    }
                    else
                    {
                        _5787 = ((1.0f - (start.x - float(cell.x))) - (start.y - float(cell.y))) / denom;
                    }
                    float tDiag = _5787;
                    bool _5827 = tDiag > max(tPrev, 0.02999999932944774627685546875f);
                    bool _5834;
                    if (_5827)
                    {
                        _5834 = tDiag <= (segEnd + 9.9999997473787516355514526367188e-05f);
                    }
                    else
                    {
                        _5834 = _5827;
                    }
                    if (_5834)
                    {
                        float2 uDiag = (start + (direction * tDiag)) - float2(cell);
                        bool _5850 = all(bool2(uDiag.x >= (-0.00999999977648258209228515625f).xx.x, uDiag.y >= (-0.00999999977648258209228515625f).xx.y));
                        bool _5858;
                        if (_5850)
                        {
                            _5858 = all(bool2(uDiag.x <= 1.0099999904632568359375f.xx.x, uDiag.y <= 1.0099999904632568359375f.xx.y));
                        }
                        else
                        {
                            _5858 = _5850;
                        }
                        if (_5858)
                        {
                            if (rowCell == 0)
                            {
                                _5864 = cellBase0;
                            }
                            else
                            {
                                int2 param_7 = cell;
                                int param_8 = rowCell;
                                float param_9 = cellBase0 + (float(rowCell) * 2.9500000476837158203125f);
                                _5864 = floorAt(param_7, param_8, param_9);
                            }
                            float floorH = _5864;
                            if (min(here.z, lampLot.z) < ((floorH + 2.9500000476837158203125f) - topGuard))
                            {
                                float relH = (here.z + (tDiag * rise)) - floorH;
                                float pen = 0.0500000007450580596923828125f + (0.02999999932944774627685546875f * tDiag);
                                float wallV = smoothstep(-0.039999999105930328369140625f, 0.039999999105930328369140625f, relH) * (1.0f - smoothstep(2.9500000476837158203125f - pen, 2.9500000476837158203125f + pen, relH));
                                vis = min(vis, 1.0f - wallV);
                                if (vis <= 0.00999999977648258209228515625f)
                                {
                                    return 0.0f;
                                }
                            }
                        }
                    }
                }
            }
        }
        if (t > maxT)
        {
            break;
        }
        if (t > 0.02999999932944774627685546875f)
        {
            if (alongX)
            {
                _5940 = int2(stepDir.x, 0);
            }
            else
            {
                _5940 = int2(0, stepDir.y);
            }
            int2 to = cell + _5940;
            int2 param_10 = to;
            int param_11 = 1;
            int param_12 = 0;
            int toCode0 = maskCatAt(param_10, param_11, param_12);
            if ((cellCode0 | toCode0) != 0)
            {
                float zCross = here.z + (t * rise);
                if (cellCode0 != 0)
                {
                    _5974 = ambient_contact.w + (float(cellCode0 - 1) / 8.0f);
                }
                else
                {
                    _5974 = ambient_contact.w + (float(toCode0 - 1) / 8.0f);
                }
                float base0 = _5974;
                int row = clamp(int(floor(((zCross - base0) + 0.0500000007450580596923828125f) / 2.9500000476837158203125f)), 0, stories - 1);
                float2 crossing = start + (direction * t);
                if (alongX)
                {
                    _6012 = float2(float(stepDir.x), 0.0f);
                }
                else
                {
                    _6012 = float2(0.0f, float(stepDir.y));
                }
                float2 edgeStep = _6012;
                if (cellCode0 != 0)
                {
                    int2 param_13 = cell;
                    int param_14 = row;
                    float2 param_15 = (crossing - float2(cell)) - (edgeStep * 0.00999999977648258209228515625f);
                    _6028 = effectiveRoomAt(param_13, param_14, param_15);
                }
                else
                {
                    _6028 = 0;
                }
                int roomA = _6028;
                if (toCode0 != 0)
                {
                    int2 param_16 = to;
                    int param_17 = row;
                    float2 param_18 = (crossing - float2(to)) + (edgeStep * 0.00999999977648258209228515625f);
                    _6049 = effectiveRoomAt(param_16, param_17, param_18);
                }
                else
                {
                    _6049 = 0;
                }
                int roomB = _6049;
                bool _6069 = roomA != roomB;
                bool _6077;
                if (_6069)
                {
                    _6077 = (roomA > 0) || (roomB > 0);
                }
                else
                {
                    _6077 = _6069;
                }
                if (_6077)
                {
                    if (row == 0)
                    {
                        _6083 = base0;
                    }
                    else
                    {
                        int2 param_19 = to;
                        int param_20 = row;
                        float param_21 = base0 + (float(row) * 2.9500000476837158203125f);
                        int2 param_22 = cell;
                        int param_23 = row;
                        float param_24 = floorAt(param_19, param_20, param_21);
                        _6083 = floorAt(param_22, param_23, param_24);
                    }
                    float floorH_1 = _6083;
                    if (min(here.z, lampLot.z) < ((floorH_1 + 2.9500000476837158203125f) - topGuard))
                    {
                        float relH_1 = zCross - floorH_1;
                        float pen_1 = 0.0500000007450580596923828125f + (0.02999999932944774627685546875f * t);
                        float wallV_1 = smoothstep(-0.039999999105930328369140625f, 0.039999999105930328369140625f, relH_1) * (1.0f - smoothstep(2.9500000476837158203125f - pen_1, 2.9500000476837158203125f + pen_1, relH_1));
                        vis = min(vis, 1.0f - wallV_1);
                        if (vis <= 0.00999999977648258209228515625f)
                        {
                            return 0.0f;
                        }
                    }
                }
            }
            cell = to;
        }
        else
        {
            if (alongX)
            {
                _6149 = int2(stepDir.x, 0);
            }
            else
            {
                _6149 = int2(0, stepDir.y);
            }
            cell += _6149;
        }
        tPrev = t;
        if (alongX)
        {
            next.x += stepDelta.x;
        }
        else
        {
            next.y += stepDelta.y;
        }
    }
    return vis;
}

bool voxelColumnOverlap(float2 xy, float qMinZ, float qMaxZ, int vAoSize, int vAoYBase, float2 lotSz)
{
    bool _4719 = xy.x < (-0.449999988079071044921875f);
    bool _4726;
    if (!_4719)
    {
        _4726 = xy.y < (-0.449999988079071044921875f);
    }
    else
    {
        _4726 = _4719;
    }
    bool _4736;
    if (!_4726)
    {
        _4736 = xy.x > (lotSz.x + 0.449999988079071044921875f);
    }
    else
    {
        _4736 = _4726;
    }
    bool _4746;
    if (!_4736)
    {
        _4746 = xy.y > (lotSz.y + 0.449999988079071044921875f);
    }
    else
    {
        _4746 = _4736;
    }
    if (_4746)
    {
        return false;
    }
    int2 cg = clamp(int2(floor(xy * 8.0f)), int2(0, 0), (vAoSize - 1).xx);
    int y = vAoYBase + cg.y;
    int allMaxB = int((voxelMap.Load(int3(int2(cg.x, y), 0)).w * 255.0f) + 0.5f);
    bool _4778 = allMaxB == 0;
    bool _4791;
    if (!_4778)
    {
        _4791 = qMinZ > ((float(allMaxB - 1) * 0.125f) - 3.61999988555908203125f);
    }
    else
    {
        _4791 = _4778;
    }
    if (_4791)
    {
        return false;
    }
    int allMinB = int((voxelMap.Load(int3(int2(vAoSize + cg.x, y), 0)).w * 255.0f) + 0.5f);
    bool _4810 = allMinB > 0;
    bool _4821;
    if (_4810)
    {
        _4821 = qMaxZ < ((float(allMinB - 1) * 0.125f) - 4.38000011444091796875f);
    }
    else
    {
        _4821 = _4810;
    }
    if (_4821)
    {
        return false;
    }
    int s1MaxB = int((voxelMap.Load(int3(int2((2 * vAoSize) + cg.x, y), 0)).w * 255.0f) + 0.5f);
    bool _4841 = s1MaxB == 0;
    bool _4852;
    if (!_4841)
    {
        _4852 = qMinZ > ((float(s1MaxB - 1) * 0.125f) - 3.61999988555908203125f);
    }
    else
    {
        _4852 = _4841;
    }
    if (_4852)
    {
        int upMinB = int((voxelMap.Load(int3(int2((3 * vAoSize) + cg.x, y), 0)).w * 255.0f) + 0.5f);
        bool _4871 = upMinB == 0;
        bool _4882;
        if (!_4871)
        {
            _4882 = qMaxZ < ((float(upMinB - 1) * 0.125f) - 4.38000011444091796875f);
        }
        else
        {
            _4882 = _4871;
        }
        if (_4882)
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
    bool _4017 = maxR < 0.5f;
    bool _4028;
    if (!_4017)
    {
        _4028 = (maxR - 14.8999996185302734375f) < (kMin - pad);
    }
    else
    {
        _4028 = _4017;
    }
    if (_4028)
    {
        return 0.0f;
    }
    float4 gB = voxelMap.GatherBlue(_voxelMap_sampler, gUv) * 255.0f;
    bool _4042 = gR.x > 0.5f;
    bool _4052;
    if (_4042)
    {
        _4052 = (gR.x - 14.8999996185302734375f) >= (kMin - pad);
    }
    else
    {
        _4052 = _4042;
    }
    bool _4063;
    if (_4052)
    {
        _4063 = (gB.x - 16.1000003814697265625f) <= (kMax + pad);
    }
    else
    {
        _4063 = _4052;
    }
    bool _4066 = gR.y > 0.5f;
    bool _4076;
    if (_4066)
    {
        _4076 = (gR.y - 14.8999996185302734375f) >= (kMin - pad);
    }
    else
    {
        _4076 = _4066;
    }
    bool _4086;
    if (_4076)
    {
        _4086 = (gB.y - 16.1000003814697265625f) <= (kMax + pad);
    }
    else
    {
        _4086 = _4076;
    }
    bool _4089 = gR.z > 0.5f;
    bool _4099;
    if (_4089)
    {
        _4099 = (gR.z - 14.8999996185302734375f) >= (kMin - pad);
    }
    else
    {
        _4099 = _4089;
    }
    bool _4109;
    if (_4099)
    {
        _4109 = (gB.z - 16.1000003814697265625f) <= (kMax + pad);
    }
    else
    {
        _4109 = _4099;
    }
    bool _4112 = gR.w > 0.5f;
    bool _4122;
    if (_4112)
    {
        _4122 = (gR.w - 14.8999996185302734375f) >= (kMin - pad);
    }
    else
    {
        _4122 = _4112;
    }
    bool _4132;
    if (_4122)
    {
        _4132 = (gB.w - 16.1000003814697265625f) <= (kMax + pad);
    }
    else
    {
        _4132 = _4122;
    }
    bool4 cand = bool4(_4063, _4086, _4109, _4132);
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
    float _4364;
    if (f00 == 0)
    {
        _4364 = 0.0f;
    }
    else
    {
        _4364 = smoothstep(-pad, kTop, ((float(f00) / 256.0f) - 16.0f) - kMin) * smoothstep(-pad, kTop, kMax - ((float((r00.z * 256) + r00.w) / 256.0f) - 16.0f));
    }
    float v00 = _4364;
    float _4398;
    if (f10 == 0)
    {
        _4398 = 0.0f;
    }
    else
    {
        _4398 = smoothstep(-pad, kTop, ((float(f10) / 256.0f) - 16.0f) - kMin) * smoothstep(-pad, kTop, kMax - ((float((r10.z * 256) + r10.w) / 256.0f) - 16.0f));
    }
    float v10 = _4398;
    float _4432;
    if (f01 == 0)
    {
        _4432 = 0.0f;
    }
    else
    {
        _4432 = smoothstep(-pad, kTop, ((float(f01) / 256.0f) - 16.0f) - kMin) * smoothstep(-pad, kTop, kMax - ((float((r01.z * 256) + r01.w) / 256.0f) - 16.0f));
    }
    float v01 = _4432;
    float _4466;
    if (f11 == 0)
    {
        _4466 = 0.0f;
    }
    else
    {
        _4466 = smoothstep(-pad, kTop, ((float(f11) / 256.0f) - 16.0f) - kMin) * smoothstep(-pad, kTop, kMax - ((float((r11.z * 256) + r11.w) / 256.0f) - 16.0f));
    }
    float v11 = _4466;
    return lerp(lerp(v00, v10, f.x), lerp(v01, v11, f.x), f.y);
}

float evalHullInterval3D(float3 qSub, float3 halfStepQ, float pad, float kTop, int2 oSize, int halfH, float topMarginHalf, int2 sliceMax, float2 lotSz, float2 invVSize)
{
    float2 op0 = float2(((qSub.x - qSub.y) + lotSz.x) * 16.0f, (((qSub.x + qSub.y) * 8.0f) - (qSub.z * 20.0f)) + topMarginHalf);
    bool _4537 = any(bool2(op0.x < 0.0f.xx.x, op0.y < 0.0f.xx.y));
    bool _4547;
    if (!_4537)
    {
        _4547 = op0.x >= float(oSize.x);
    }
    else
    {
        _4547 = _4537;
    }
    bool _4556;
    if (!_4547)
    {
        _4556 = op0.y >= float(halfH);
    }
    else
    {
        _4556 = _4547;
    }
    if (_4556)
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
    bool _4644 = any(bool2(op1.x < 0.0f.xx.x, op1.y < 0.0f.xx.y));
    bool _4654;
    if (!_4644)
    {
        _4654 = op1.x >= float(oSize.x);
    }
    else
    {
        _4654 = _4644;
    }
    bool _4663;
    if (!_4654)
    {
        _4663 = op1.y >= float(halfH);
    }
    else
    {
        _4663 = _4654;
    }
    if (_4663)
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
    float2 _4919 = (-marginPx).xx;
    bool _4921 = any(bool2(op0Mid.x < _4919.x, op0Mid.y < _4919.y));
    bool _4933;
    if (!_4921)
    {
        _4933 = op0Mid.x >= (float(oSize.x) + marginPx);
    }
    else
    {
        _4933 = _4921;
    }
    bool _4944;
    if (!_4933)
    {
        _4944 = op0Mid.y >= (float(halfH) + marginPx);
    }
    else
    {
        _4944 = _4933;
    }
    if (_4944)
    {
        return;
    }
    float3 qBMid = float3(lotSz.y - qMid.y, qMid.x, qMid.z);
    float2 op1Mid = float2(((qBMid.x - qBMid.y) + lotSz.x) * 16.0f, (((qBMid.x + qBMid.y) * 8.0f) - (qBMid.z * 20.0f)) + topMarginHalf);
    float2 _4985 = (-marginPx).xx;
    bool _4987 = any(bool2(op1Mid.x < _4985.x, op1Mid.y < _4985.y));
    bool _4999;
    if (!_4987)
    {
        _4999 = op1Mid.x >= (float(oSize.x) + marginPx);
    }
    else
    {
        _4999 = _4987;
    }
    bool _5010;
    if (!_4999)
    {
        _5010 = op1Mid.y >= (float(halfH) + marginPx);
    }
    else
    {
        _5010 = _4999;
    }
    if (_5010)
    {
        return;
    }
    float3 halfStepQ = dQ * 0.5f;
    if (rTiles <= 0.048000000417232513427734375f)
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
    float3 offA = (uScaled * 0.560000002384185791015625f) + (vScaled * 0.23999999463558197021484375f);
    float3 offB = ((-uScaled) * 0.23999999463558197021484375f) + (vScaled * 0.560000002384185791015625f);
    if (laneLit.x > 0.006000000052154064178466796875f)
    {
        float3 param_10 = qMid - offA;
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
        float3 param_20 = qMid - offB;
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
        float3 param_30 = qMid + offB;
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
        float3 param_40 = qMid + offA;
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

float dynamicSimOccInterval(float2 wp, float2 wSize, float kMin, float kMax, float pad)
{
    bool _3642 = any(bool2(wp.x < 0.5f.xx.x, wp.y < 0.5f.xx.y));
    bool _3652;
    if (!_3642)
    {
        float2 _3649 = wSize - 0.5f.xx;
        _3652 = any(bool2(wp.x >= _3649.x, wp.y >= _3649.y));
    }
    else
    {
        _3652 = _3642;
    }
    if (_3652)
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

void stepSimCone2(float3 qMid, float3 dQ, float pad, float rPx, float2 sunPerp, float distFade, float2 wSize, inout float2 simLaneLit)
{
    if (ambient_shadowView.w <= 0.5f)
    {
        return;
    }
    float2 sceneMid = float2(32.0f * (qMid.x - qMid.y), (16.0f * (qMid.x + qMid.y)) - (40.0f * qMid.z)) + ambient_frame.xy;
    float2 wpMid = ambient_shadowView.xy + (sceneMid * ambient_shadowView.z);
    float rBound = (0.5f * rPx) + 2.0f;
    bool _3795 = wpMid.x < (ambient_dynShadowBounds.x - rBound);
    bool _3806;
    if (!_3795)
    {
        _3806 = wpMid.y < (ambient_dynShadowBounds.y - rBound);
    }
    else
    {
        _3806 = _3795;
    }
    bool _3817;
    if (!_3806)
    {
        _3817 = wpMid.x > (ambient_dynShadowBounds.z + rBound);
    }
    else
    {
        _3817 = _3806;
    }
    bool _3828;
    if (!_3817)
    {
        _3828 = wpMid.y > (ambient_dynShadowBounds.w + rBound);
    }
    else
    {
        _3828 = _3817;
    }
    if (_3828)
    {
        return;
    }
    bool _3836 = any(bool2(wpMid.x < (-3.0f).xx.x, wpMid.y < (-3.0f).xx.y));
    bool _3846;
    if (!_3836)
    {
        float2 _3843 = wSize + 3.0f.xx;
        _3846 = any(bool2(wpMid.x >= _3843.x, wpMid.y >= _3843.y));
    }
    else
    {
        _3846 = _3836;
    }
    if (_3846)
    {
        return;
    }
    float kMid = (qMid.x + qMid.y) + (0.800000011920928955078125f * qMid.z);
    float dkHalf = 0.5f * abs((dQ.x + dQ.y) + (0.800000011920928955078125f * dQ.z));
    float kMin = kMid - dkHalf;
    float kMax = kMid + dkHalf;
    if (rPx <= 1.25f)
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
    float2 off = sunPerp * (0.449999988079071044921875f * rPx);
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

float2 hiddenAtWorld(float2 wp, float key, float2 wSize, float shellDepth, float frontSoft)
{
    bool _1802 = any(bool2(wp.x < 1.0f.xx.x, wp.y < 1.0f.xx.y));
    bool _1812;
    if (!_1802)
    {
        float2 _1809 = wSize - 1.0f.xx;
        _1812 = any(bool2(wp.x >= _1809.x, wp.y >= _1809.y));
    }
    else
    {
        _1812 = _1802;
    }
    if (_1812)
    {
        return 0.0f.xx;
    }
    float2 uv = wp / wSize;
    float4 wFront = worldDepthMap.GatherRed(_worldDepthMap_sampler, uv);
    if (min(min(wFront.x, wFront.y), min(wFront.z, wFront.w)) >= 0.99989998340606689453125f)
    {
        return 0.0f.xx;
    }
    float2 f = frac(wp - 0.5f.xx);
    float backSoft = max(0.12999999523162841796875f, 0.4799999892711639404296875f * shellDepth);
    float4 vFront = step(wFront, 0.99989998340606689453125f.xxxx);
    float4 bFront = ((0.62000000476837158203125f.xxxx - wFront) / 0.0030000000260770320892333984375f.xxxx) - key.xxxx;
    float4 vis = (vFront * smoothstep((0.37999999523162841796875f * shellDepth).xxxx, (0.819999992847442626953125f * shellDepth).xxxx, bFront)) * (1.0f.xxxx - smoothstep(1.85000002384185791015625f.xxxx, 2.75f.xxxx, bFront));
    float4 shlF = (vFront * clamp((bFront + (0.550000011920928955078125f * frontSoft).xxxx) / frontSoft.xxxx, 0.0f.xxxx, 1.0f.xxxx)) * clamp((shellDepth.xxxx - bFront) / backSoft.xxxx, 0.0f.xxxx, 1.0f.xxxx);
    float4 shl = shlF;
    if (min(min(shlF.x, shlF.y), min(shlF.z, shlF.w)) < 0.9900000095367431640625f)
    {
        float4 wBack = worldBackDepthMap.GatherRed(_worldBackDepthMap_sampler, uv);
        float4 vBack = step(9.9999997473787516355514526367188e-05f.xxxx, wBack) * step(wBack, 0.99989998340606689453125f.xxxx);
        float4 bBack = ((0.62000000476837158203125f.xxxx - wBack) / 0.0030000000260770320892333984375f.xxxx) - key.xxxx;
        float4 shlB = (vBack * clamp((bBack + (0.550000011920928955078125f * frontSoft).xxxx) / frontSoft.xxxx, 0.0f.xxxx, 1.0f.xxxx)) * clamp((shellDepth.xxxx - bBack) / backSoft.xxxx, 0.0f.xxxx, 1.0f.xxxx);
        shl = max(shlF, shlB);
    }
    return float2(lerp(lerp(vis.w, vis.z, f.x), lerp(vis.x, vis.y, f.x), f.y), lerp(lerp(shl.w, shl.z, f.x), lerp(shl.x, shl.y, f.x), f.y));
}

float2 hiddenAtSoft(float3 q, float spreadPx, float2 rayPerp, float2 rayDirPx, float keyPerPx, float shellDepth, float frontSoft, float2 diskJitter)
{
    float2 scene = float2(32.0f * (q.x - q.y), (16.0f * (q.x + q.y)) - (40.0f * q.z)) + ambient_frame.xy;
    float key = (q.x + q.y) + (0.800000011920928955078125f * q.z);
    if (ambient_shadowView.w > 0.5f)
    {
        uint _2058_dummy_parameter;
        float2 wSize = float2(int2(spvTextureSize(worldDepthMap, uint(0), _2058_dummy_parameter)));
        float2 wp = ambient_shadowView.xy + (scene * ambient_shadowView.z);
        float w1 = smoothstep(0.25f, 1.0f, spreadPx);
        float r = spreadPx * w1;
        float2 off = (rayPerp * (diskJitter.x * r)) + (rayDirPx * ((diskJitter.y * 0.7799999713897705078125f) * r));
        float kOff = keyPerPx * ((diskJitter.y * 0.7799999713897705078125f) * r);
        float2 param = wp + off;
        float param_1 = key + kOff;
        float2 param_2 = wSize;
        float param_3 = shellDepth;
        float param_4 = frontSoft;
        return hiddenAtWorld(param, param_1, param_2, param_3, param_4);
    }
    float2 pixel = floor(ambient_view.xy + (scene * ambient_view.z)) + 0.5f.xx;
    bool _2131 = any(bool2(pixel.x < 0.0f.xx.x, pixel.y < 0.0f.xx.y));
    bool _2140;
    if (!_2131)
    {
        _2140 = pixel.x >= ambient_extent.x;
    }
    else
    {
        _2140 = _2131;
    }
    bool _2149;
    if (!_2140)
    {
        _2149 = pixel.y >= ambient_extent.y;
    }
    else
    {
        _2149 = _2140;
    }
    if (_2149)
    {
        return float2(1.0f, 0.0f);
    }
    float depth = depthMap.Load(int3(int2(pixel), 0)).x;
    if (depth < 1.0f)
    {
        float behind = ((0.62000000476837158203125f - depth) / 0.0030000000260770320892333984375f) - key;
        float backSoft = max(0.14000000059604644775390625f, 0.4799999892711639404296875f * shellDepth);
        return float2(clamp((behind + 0.0599999986588954925537109375f) / 0.180000007152557373046875f, 0.0f, 1.0f), clamp((behind + (0.550000011920928955078125f * frontSoft)) / frontSoft, 0.0f, 1.0f) * clamp((shellDepth - behind) / backSoft, 0.0f, 1.0f));
    }
    float ground = groundMap.Load(int3(int2(pixel), 0)).x;
    if (ground >= 1.0f)
    {
        return 0.0f.xx;
    }
    float2 param_5 = scene;
    float param_6 = ((0.62000000476837158203125f - ground) / 0.0030000000260770320892333984375f) + ambient_view.w;
    bool param_7 = true;
    float2 param_8 = ambient_frame.xy;
    float3 lot = lotPoint(param_5, param_6, param_7, param_8);
    return float2(clamp(((((lot.x + lot.y) + (0.800000011920928955078125f * lot.z)) - key) + 0.4000000059604644775390625f) / 0.300000011920928955078125f, 0.0f, 1.0f), 0.0f);
}

float lampMarch(float3 here, float3 lampLot, float onFlatFloor, float isVertical, float nUp, float2 horizN, bool isFire, float onSim)
{
    float3 origin = here + float3(horizN * (0.1599999964237213134765625f * isVertical), 0.0f);
    float3 toReceiver = origin - lampLot;
    float dist3D = length(toReceiver);
    float horizTop = smoothstep(0.75f, 0.920000016689300537109375f, nUp) * step(origin.z + 0.20000000298023223876953125f, lampLot.z);
    float receiverClear = lerp(lerp(0.4799999892711639404296875f, 0.14000000059604644775390625f, max(isVertical, horizTop)), 0.07999999821186065673828125f, onFlatFloor);
    receiverClear = lerp(receiverClear, 0.579999983310699462890625f, onSim);
    float rStart = isFire ? 0.519999980926513671875f : 0.4600000083446502685546875f;
    float rEnd = dist3D - receiverClear;
    if (rEnd <= (rStart + 0.02999999932944774627685546875f))
    {
        return 1.0f;
    }
    float3 outDir = toReceiver / dist3D.xxx;
    uint _6249_dummy_parameter;
    float2 gridSize = float2(int2(spvTextureSize(heightMap, uint(0), _6249_dummy_parameter)));
    int2 hMax = int2(gridSize) - int2(1, 1);
    uint _6259_dummy_parameter;
    int2 vSize = int2(spvTextureSize(voxelMap, uint(0), _6259_dummy_parameter));
    bool hasVoxels = vSize.x > 1;
    float2 invVSize = 1.0f.xx / float2(max(vSize, int2(1, 1)));
    uint _6273_dummy_parameter;
    float2 wSize = float2(int2(spvTextureSize(worldDepthMap, uint(0), _6273_dummy_parameter)));
    int _6277;
    if (hasVoxels)
    {
        int2 param = vSize;
        _6277 = voxelAoRows(param);
    }
    else
    {
        _6277 = 1;
    }
    int vAoRows = _6277;
    int vHalfH = ((vSize.x / 2) + 128) + (256 * vAoRows);
    int vAoSize = vSize.x / 4;
    int vAoYBase = vHalfH * 2;
    bool _6305 = hasVoxels && (vAoSize > 0);
    bool _6314;
    if (_6305)
    {
        _6314 = vSize.y >= (vAoYBase + vAoSize);
    }
    else
    {
        _6314 = _6305;
    }
    bool hasColBounds = _6314;
    float vTopMarginHalf = float(64 + (256 * vAoRows));
    int2 vSliceMax = int2(vSize.x - 1, vHalfH - 1);
    float2 lotSz = max(ambient_drift.zw, 1.0f.xx);
    float2 rayProj = float2(32.0f * (outDir.x - outDir.y), (16.0f * (outDir.x + outDir.y)) - (40.0f * outDir.z));
    float projLen = length(rayProj);
    float2 _6357;
    if (projLen > 0.001000000047497451305389404296875f)
    {
        _6357 = rayProj / projLen.xx;
    }
    else
    {
        _6357 = float2(1.0f, 0.0f);
    }
    float2 rayDirPx = _6357;
    float2 rayPerp = float2(-rayDirPx.y, rayDirPx.x);
    float wScale = max(ambient_shadowView.z, 0.5f);
    float drBase = clamp(1.5f / max(projLen, 20.0f), 0.05200000107288360595703125f, 0.0719999969005584716796875f);
    float spanR = rEnd - rStart;
    float farAccel = max(0.0f, (spanR - (32.0f * drBase)) / 496.0f);
    float signedKeyRate = (outDir.x + outDir.y) + (0.800000011920928955078125f * outDir.z);
    float keyRate = abs(signedKeyRate);
    float keyPerPx = signedKeyRate / max(projLen * wScale, 1.0f);
    float horizLen = length(outDir.xy);
    float2 _6423;
    if (horizLen > 9.9999997473787516355514526367188e-05f)
    {
        _6423 = (float2(-outDir.y, outDir.x) / horizLen.xx) * 1.4500000476837158203125f;
    }
    else
    {
        _6423 = float2(1.4500000476837158203125f, 0.0f);
    }
    float2 perpTexel = _6423;
    float lightRadiusScenePx = isFire ? 11.0f : 7.0f;
    float2 diskJitter = 0.0f.xx;
    bool3 _6454 = (abs(outDir.z) < 0.920000016689300537109375f).xxx;
    float3 refAxis = float3(_6454.x ? float3(0.0f, 0.0f, 1.0f).x : float3(1.0f, 0.0f, 0.0f).x, _6454.y ? float3(0.0f, 0.0f, 1.0f).y : float3(1.0f, 0.0f, 0.0f).y, _6454.z ? float3(0.0f, 0.0f, 1.0f).z : float3(1.0f, 0.0f, 0.0f).z);
    float3 coneU = normalize(cross(outDir, refAxis));
    float3 coneV = cross(outDir, coneU);
    float4 laneLit = 1.0f.xxxx;
    float2 simLaneLit = 1.0f.xx;
    bool hasSimInLampRay = false;
    bool _6471 = ambient_shadowView.w > 0.5f;
    bool _6479;
    if (_6471)
    {
        _6479 = ambient_dynShadowBounds.x <= ambient_dynShadowBounds.z;
    }
    else
    {
        _6479 = _6471;
    }
    if (_6479)
    {
        float3 param_1 = lampLot;
        float2 wpA = ambient_shadowView.xy + (sceneOf(param_1) * ambient_shadowView.z);
        float3 param_2 = origin;
        float2 wpB = ambient_shadowView.xy + (sceneOf(param_2) * ambient_shadowView.z);
        float padS = (2.599999904632568359375f * wScale) + 4.0f;
        float2 segMin = min(wpA, wpB) - padS.xx;
        float2 segMax = max(wpA, wpB) + padS.xx;
        bool _6526 = segMax.x >= ambient_dynShadowBounds.x;
        bool _6534;
        if (_6526)
        {
            _6534 = segMin.x <= ambient_dynShadowBounds.z;
        }
        else
        {
            _6534 = _6526;
        }
        bool _6542;
        if (_6534)
        {
            _6542 = segMax.y >= ambient_dynShadowBounds.y;
        }
        else
        {
            _6542 = _6534;
        }
        bool _6550;
        if (_6542)
        {
            _6550 = segMin.y <= ambient_dynShadowBounds.w;
        }
        else
        {
            _6550 = _6542;
        }
        hasSimInLampRay = _6550;
    }
    float lampChebRate = max(max(abs(outDir.x), abs(outDir.y)), 9.9999997473787516355514526367188e-05f);
    float r = rStart;
    float solidRun = 0.0f;
    float lit = 1.0f;
    float _6702;
    float _6906;
    float _7089;
    for (int i = 0; i < 32; i++)
    {
        if (r >= rEnd)
        {
            break;
        }
        float dr = drBase + (farAccel * float(i));
        float rNext = min(r + dr, rEnd);
        float stepLen = rNext - r;
        if (stepLen <= 9.9999997473787516355514526367188e-05f)
        {
            break;
        }
        if ((hasVoxels && hasColBounds) && (!hasSimInLampRay))
        {
            float3 qStart = lampLot + (outDir * r);
            bool _6624 = length(qStart.xy - lampLot.xy) >= (isFire ? 0.449999988079071044921875f : 0.4199999868869781494140625f);
            bool _6630;
            if (_6624)
            {
                _6630 = qStart.x >= 0.0f;
            }
            else
            {
                _6630 = _6624;
            }
            bool _6636;
            if (_6630)
            {
                _6636 = qStart.y >= 0.0f;
            }
            else
            {
                _6636 = _6630;
            }
            bool _6644;
            if (_6636)
            {
                _6644 = qStart.x < lotSz.x;
            }
            else
            {
                _6644 = _6636;
            }
            bool _6652;
            if (_6644)
            {
                _6652 = qStart.y < lotSz.y;
            }
            else
            {
                _6652 = _6644;
            }
            if (_6652)
            {
                int2 cg0 = clamp(int2(floor(qStart.xy * 8.0f)), int2(0, 0), (vAoSize - 1).xx);
                int y0 = vAoYBase + cg0.y;
                int m0 = int((voxelMap.Load(int3(int2(cg0.x, y0), 0)).w * 255.0f) + 0.5f);
                if (m0 == 0)
                {
                    int dCheb = int((voxelMap.Load(int3(int2(vAoSize + cg0.x, y0), 0)).w * 255.0f) + 0.5f);
                    if (dCheb >= 2)
                    {
                        _6702 = min(r + max(dr, (float(dCheb - 1) * 0.125f) / lampChebRate), rEnd);
                    }
                    else
                    {
                        _6702 = rNext;
                    }
                    r = _6702;
                    continue;
                }
            }
        }
        float rMid = r + (0.5f * stepLen);
        float3 q = lampLot + (outDir * rMid);
        float xyFromLamp = length(q.xy - lampLot.xy);
        if (xyFromLamp >= (isFire ? 0.449999988079071044921875f : 0.4199999868869781494140625f))
        {
            float2 texel = (q.xy + ambient_frame.w.xx) * ambient_frame.z;
            bool _6757 = all(bool2(texel.x >= 1.0f.xx.x, texel.y >= 1.0f.xx.y));
            bool _6766;
            if (_6757)
            {
                float2 _6763 = gridSize - 1.0f.xx;
                _6766 = all(bool2(texel.x <= _6763.x, texel.y <= _6763.y));
            }
            else
            {
                _6766 = _6757;
            }
            if (_6766)
            {
                float dToReceiver = max(rEnd - rMid, 0.0f);
                float coneFrac = clamp(dToReceiver / max(dist3D, 0.3499999940395355224609375f), 0.0f, 1.0f);
                float spreadPx = clamp(0.319999992847442626953125f + (lightRadiusScenePx * coneFrac), 0.319999992847442626953125f, 4.400000095367431640625f) * wScale;
                float sourceFade = smoothstep(0.0f, 0.180000007152557373046875f, rMid - rStart);
                float receiverFade = smoothstep(0.0f, stepLen * 1.5f, rEnd - rMid);
                float fade = sourceFade * receiverFade;
                if (hasVoxels)
                {
                    float3 dQ = outDir * stepLen;
                    float halfDz = 0.5f * abs(dQ.z);
                    bool _6820 = !hasColBounds;
                    bool _6844;
                    if (!_6820)
                    {
                        float2 param_3 = q.xy;
                        float param_4 = q.z - halfDz;
                        float param_5 = q.z + halfDz;
                        int param_6 = vAoSize;
                        int param_7 = vAoYBase;
                        float2 param_8 = lotSz;
                        _6844 = voxelColumnOverlap(param_3, param_4, param_5, param_6, param_7, param_8);
                    }
                    else
                    {
                        _6844 = _6820;
                    }
                    bool checkLampHull = _6844;
                    if (checkLampHull)
                    {
                        float rTiles = clamp(0.0170000009238719940185546875f + ((isFire ? 0.17499999701976776123046875f : 0.125f) * coneFrac), 0.0170000009238719940185546875f, 0.194999992847442626953125f);
                        float pad = 0.2199999988079071044921875f + (1.0499999523162841796875f * rTiles);
                        float kTop = 0.0599999986588954925537109375f + (0.37999999523162841796875f * rTiles);
                        float3 param_9 = q;
                        float3 param_10 = dQ;
                        float3 param_11 = coneU;
                        float3 param_12 = coneV;
                        float param_13 = rTiles;
                        float param_14 = pad;
                        float param_15 = kTop;
                        float param_16 = fade;
                        int2 param_17 = vSize;
                        int param_18 = vHalfH;
                        float param_19 = vTopMarginHalf;
                        int2 param_20 = vSliceMax;
                        float2 param_21 = lotSz;
                        float2 param_22 = invVSize;
                        float4 param_23 = laneLit;
                        stepHullCone4(param_9, param_10, param_11, param_12, param_13, param_14, param_15, param_16, param_17, param_18, param_19, param_20, param_21, param_22, param_23);
                        laneLit = param_23;
                    }
                    if (hasSimInLampRay)
                    {
                        if (onSim > 0.5f)
                        {
                            _6906 = smoothstep(0.4000000059604644775390625f, 0.64999997615814208984375f, dToReceiver);
                        }
                        else
                        {
                            _6906 = 1.0f;
                        }
                        float simLampGuard = _6906;
                        if (simLampGuard > 0.00999999977648258209228515625f)
                        {
                            float rSimPx = clamp(0.3499999940395355224609375f + ((isFire ? 2.400000095367431640625f : 1.75f) * coneFrac), 0.3499999940395355224609375f, 2.400000095367431640625f) * wScale;
                            float3 param_24 = q;
                            float3 param_25 = dQ;
                            float param_26 = 0.180000007152557373046875f;
                            float param_27 = rSimPx;
                            float2 param_28 = rayPerp;
                            float param_29 = fade * simLampGuard;
                            float2 param_30 = wSize;
                            float2 param_31 = simLaneLit;
                            stepSimCone2(param_24, param_25, param_26, param_27, param_28, param_29, param_30, param_31);
                            simLaneLit = param_31;
                        }
                    }
                    float maxLane = max(max(laneLit.x, laneLit.y), max(laneLit.z, laneLit.w));
                    float maxSim = max(simLaneLit.x, simLaneLit.y);
                    if (min(maxLane, maxSim) <= 0.008000000379979610443115234375f)
                    {
                        return 0.0f;
                    }
                }
                else
                {
                    if ((onSim < 0.5f) || (dToReceiver > 0.449999988079071044921875f))
                    {
                        float penZ = 0.07999999821186065673828125f + (0.10999999940395355224609375f * dToReceiver);
                        float4 tops = (0.5f.xxxx - heightMap.GatherRed(_heightMap_sampler, texel / gridSize)) * 128.0f;
                        float4 blocked = clamp(((tops - q.z.xxxx) - 0.0500000007450580596923828125f.xxxx) / penZ.xxxx, 0.0f.xxxx, 1.0f.xxxx);
                        float2 f = frac(texel - 0.5f.xx);
                        float rawColumn = lerp(lerp(blocked.w, blocked.z, f.x), lerp(blocked.x, blocked.y, f.x), f.y);
                        float coreColumn = 0.0f;
                        if (rawColumn > 0.550000011920928955078125f)
                        {
                            float topL = (0.5f - heightMap.Load(int3(clamp(int2(floor(texel + perpTexel)), int2(0, 0), hMax), 0)).x) * 128.0f;
                            float topR = (0.5f - heightMap.Load(int3(clamp(int2(floor(texel - perpTexel)), int2(0, 0), hMax), 0)).x) * 128.0f;
                            float sideBlocked = min(clamp(((topL - q.z) - 0.0500000007450580596923828125f) / penZ, 0.0f, 1.0f), clamp(((topR - q.z) - 0.0500000007450580596923828125f) / penZ, 0.0f, 1.0f));
                            float eroded = min(rawColumn, sideBlocked);
                            if (eroded > 0.64999997615814208984375f)
                            {
                                _7089 = solidRun + stepLen;
                            }
                            else
                            {
                                _7089 = max(0.0f, solidRun - (2.0f * stepLen));
                            }
                            solidRun = _7089;
                            coreColumn = smoothstep(0.579999983310699462890625f, 0.920000016689300537109375f, eroded) * smoothstep(0.14000000059604644775390625f, 0.2800000011920928955078125f, solidRun);
                        }
                        else
                        {
                            solidRun = max(0.0f, solidRun - (2.0f * stepLen));
                        }
                        float stepKey = keyRate * stepLen;
                        float canopyLift = smoothstep(1.5f, 3.0f, max(0.0f, q.z - origin.z));
                        float frontSoft = 0.14000000059604644775390625f + (0.054999999701976776123046875f * dToReceiver);
                        float shellDepth = (max(0.180000007152557373046875f, (stepKey * 1.60000002384185791015625f) + 0.119999997317790985107421875f) + (0.1599999964237213134765625f * coreColumn)) + (0.20000000298023223876953125f * canopyLift);
                        float3 param_32 = q;
                        float param_33 = spreadPx;
                        float2 param_34 = rayPerp;
                        float2 param_35 = rayDirPx;
                        float param_36 = keyPerPx;
                        float param_37 = shellDepth;
                        float param_38 = frontSoft;
                        float2 param_39 = diskJitter;
                        float2 seen = hiddenAtSoft(param_32, param_33, param_34, param_35, param_36, param_37, param_38, param_39);
                        float shell = seen.y * (0.939999997615814208984375f / (1.0f + (0.039999999105930328369140625f * dToReceiver)));
                        float occ = max(coreColumn * seen.x, shell);
                        lit = min(lit, 1.0f - (occ * fade));
                        if (lit <= 0.00999999977648258209228515625f)
                        {
                            return 0.0f;
                        }
                    }
                }
            }
        }
        r = rNext;
    }
    if (hasVoxels)
    {
        float hullVis = dot(laneLit, 0.25f.xxxx);
        float simVis = 0.5f * (simLaneLit.x + simLaneLit.y);
        return min(hullVis, simVis);
    }
    return lit;
}

void dayPalette(float p, inout float3 sunCol, inout float3 shadeCol, inout float3 winCol)
{
    float t1 = smoothstep(0.07999999821186065673828125f, 0.2599999904632568359375f, p);
    float t2 = smoothstep(0.2800000011920928955078125f, 0.4799999892711639404296875f, p);
    float t3 = smoothstep(0.540000021457672119140625f, 0.7599999904632568359375f, p);
    float t4 = smoothstep(0.7599999904632568359375f, 0.930000007152557373046875f, p);
    sunCol = lerp(float3(1.2599999904632568359375f, 0.930000007152557373046875f, 0.7400000095367431640625f), float3(0.939999997615814208984375f, 1.0099999904632568359375f, 1.08000004291534423828125f), t1.xxx);
    sunCol = lerp(sunCol, float3(1.019999980926513671875f, 1.0099999904632568359375f, 0.959999978542327880859375f), t2.xxx);
    sunCol = lerp(sunCol, float3(1.13999998569488525390625f, 1.0f, 0.810000002384185791015625f), t3.xxx);
    sunCol = lerp(sunCol, float3(1.2999999523162841796875f, 0.88999998569488525390625f, 0.560000002384185791015625f), t4.xxx);
    shadeCol = lerp(float3(0.75f, 0.85000002384185791015625f, 1.25f), float3(0.800000011920928955078125f, 0.939999997615814208984375f, 1.2200000286102294921875f), t1.xxx);
    shadeCol = lerp(shadeCol, float3(0.839999973773956298828125f, 0.939999997615814208984375f, 1.17999994754791259765625f), t2.xxx);
    shadeCol = lerp(shadeCol, float3(0.790000021457672119140625f, 0.88999998569488525390625f, 1.21000003814697265625f), t3.xxx);
    shadeCol = lerp(shadeCol, float3(0.7200000286102294921875f, 0.800000011920928955078125f, 1.2599999904632568359375f), t4.xxx);
    winCol = lerp(float3(1.17999994754791259765625f, 0.819999992847442626953125f, 0.579999983310699462890625f), float3(0.959999978542327880859375f, 0.9900000095367431640625f, 1.03999996185302734375f), t1.xxx);
    winCol = lerp(winCol, float3(1.019999980926513671875f, 0.9700000286102294921875f, 0.87999999523162841796875f), t2.xxx);
    winCol = lerp(winCol, float3(1.10000002384185791015625f, 0.87999999523162841796875f, 0.60000002384185791015625f), t3.xxx);
    winCol = lerp(winCol, float3(1.2000000476837158203125f, 0.699999988079071044921875f, 0.36000001430511474609375f), t4.xxx);
}

float3 multiBounceAO(float ao, float3 alb)
{
    float3 a = (alb * 2.040400028228759765625f) - 0.3323999941349029541015625f.xxx;
    float3 b = (alb * (-4.79510021209716796875f)) + 0.6417000293731689453125f.xxx;
    float3 c = (alb * 2.755199909210205078125f) + 0.69029998779296875f.xxx;
    return max(ao.xxx, ((((a * ao) + b) * ao) + c) * ao);
}

float3 sampleStoryBounce(float2 lotXY, int levelRow, int stories, float2 camLotSz, int2 bSize)
{
    if (((bSize.x <= 1) || (levelRow < 0)) || (levelRow >= stories))
    {
        return 0.0f.xxx;
    }
    int cols = min(stories, 4);
    int rows = max(1, ((stories + 3) / 4));
    float sliceW = float(bSize.x) / float(cols);
    float sliceH = float(bSize.y) / float(rows);
    int colIdx = levelRow & 3;
    int rowIdx = levelRow >> 2;
    float2 localPx = clamp((lotXY / camLotSz) * float2(sliceW, sliceH), 0.5f.xx, float2(sliceW - 0.5f, sliceH - 0.5f));
    float2 uv = (float2(float(colIdx) * sliceW, float(rowIdx) * sliceH) + localPx) / float2(bSize);
    float4 tap = bounceMap.Sample(_bounceMap_sampler, uv);
    float3 _11533;
    if (tap.w > 0.0199999995529651641845703125f)
    {
        _11533 = tap.xyz / max(tap.w, 0.0500000007450580596923828125f).xxx;
    }
    else
    {
        _11533 = 0.0f.xxx;
    }
    return _11533;
}

float3 gatherRoomBounceGI(float3 here, float2 horizN, float2 nLotXY, float isVertical, float onFlatFloor, float onDynamicSim, int storiesCount)
{
    uint _11550_dummy_parameter;
    int2 bSize = int2(spvTextureSize(bounceMap, uint(0), _11550_dummy_parameter));
    bool _11553 = bSize.x <= 1;
    bool _11561;
    if (!_11553)
    {
        _11561 = ambient_skyExtra.w <= 0.001000000047497451305389404296875f;
    }
    else
    {
        _11561 = _11553;
    }
    if (_11561)
    {
        return 0.0f.xxx;
    }
    int orient = int(ambient_clouds.z + 0.5f);
    float2 _11574;
    if ((orient & 1) == 0)
    {
        _11574 = ambient_drift.zw;
    }
    else
    {
        _11574 = ambient_drift.wz;
    }
    float2 camLotSz = max(_11574, 1.0f.xx);
    bool2 _11591 = (length(horizN) > 0.1500000059604644775390625f).xx;
    float2 surfFwd = normalize(lerp(0.707106769084930419921875f.xx, float2(_11591.x ? horizN.x : 0.707106769084930419921875f.xx.x, _11591.y ? horizN.y : 0.707106769084930419921875f.xx.y), isVertical.xx));
    float frontPush = lerp(0.300000011920928955078125f, 0.0f, max(onFlatFloor, onDynamicSim));
    float2 probeXY = here.xy + (surfFwd * frontPush);
    float2 atHere = probeXY + ambient_frame.w.xx;
    int2 cellHere = int2(floor(atHere));
    int2 param = cellHere;
    float param_1 = here.z;
    float param_2 = here.z;
    float param_3 = 0.180000007152557373046875f;
    int levelRow = storyRowAt(param, param_1, param_2, param_3);
    int2 param_4 = cellHere;
    int param_5 = levelRow;
    float2 param_6 = atHere - float2(cellHere);
    int roomHere = effectiveRoomAt(param_4, param_5, param_6);
    float2 tang = float2(-surfFwd.y, surfFwd.x);
    float2 off0;
    float2 off1;
    float2 off2;
    float2 off3;
    float2 off4;
    float w0;
    float4 w14;
    if (((onFlatFloor < 0.5f) && (onDynamicSim < 0.5f)) && (isVertical > 0.3499999940395355224609375f))
    {
        off0 = surfFwd * 0.3499999940395355224609375f;
        off1 = (surfFwd * 0.920000016689300537109375f) + (tang * 0.519999980926513671875f);
        off2 = (surfFwd * 0.920000016689300537109375f) - (tang * 0.519999980926513671875f);
        off3 = (surfFwd * 1.62000000476837158203125f) + (tang * 0.819999992847442626953125f);
        off4 = (surfFwd * 1.62000000476837158203125f) - (tang * 0.819999992847442626953125f);
        w0 = 0.2800000011920928955078125f;
        w14 = float4(0.2199999988079071044921875f, 0.2199999988079071044921875f, 0.14000000059604644775390625f, 0.14000000059604644775390625f);
    }
    else
    {
        if (onFlatFloor > 0.5f)
        {
            off0 = 0.0f.xx;
            off1 = float2(0.85000002384185791015625f, 0.3499999940395355224609375f);
            off2 = float2(-0.85000002384185791015625f, -0.3499999940395355224609375f);
            off3 = float2(-0.3499999940395355224609375f, 0.85000002384185791015625f);
            off4 = float2(0.3499999940395355224609375f, -0.85000002384185791015625f);
            w0 = 0.23999999463558197021484375f;
            w14 = 0.189999997615814208984375f.xxxx;
        }
        else
        {
            off0 = surfFwd * 0.2800000011920928955078125f;
            off1 = (surfFwd * 0.87999999523162841796875f) + (tang * 0.4799999892711639404296875f);
            off2 = (surfFwd * 0.87999999523162841796875f) - (tang * 0.4799999892711639404296875f);
            off3 = ((-surfFwd) * 0.550000011920928955078125f) + (tang * 0.550000011920928955078125f);
            off4 = ((-surfFwd) * 0.550000011920928955078125f) - (tang * 0.550000011920928955078125f);
            w0 = 0.300000011920928955078125f;
            w14 = float4(0.2199999988079071044921875f, 0.2199999988079071044921875f, 0.12999999523162841796875f, 0.12999999523162841796875f);
        }
    }
    float3 acc = 0.0f.xxx;
    float wSum = 0.0f;
    float2 _11741;
    float2 _11748;
    float2 _11755;
    float _11772;
    float _11779;
    float _11787;
    float _11795;
    for (int k = 0; k < 5; k++)
    {
        if (k == 0)
        {
            _11741 = off0;
        }
        else
        {
            if (k == 1)
            {
                _11748 = off1;
            }
            else
            {
                if (k == 2)
                {
                    _11755 = off2;
                }
                else
                {
                    bool2 _11764 = (k == 3).xx;
                    _11755 = float2(_11764.x ? off3.x : off4.x, _11764.y ? off3.y : off4.y);
                }
                _11748 = _11755;
            }
            _11741 = _11748;
        }
        float2 offK = _11741;
        if (k == 0)
        {
            _11772 = w0;
        }
        else
        {
            if (k == 1)
            {
                _11779 = w14.x;
            }
            else
            {
                if (k == 2)
                {
                    _11787 = w14.y;
                }
                else
                {
                    if (k == 3)
                    {
                        _11795 = w14.z;
                    }
                    else
                    {
                        _11795 = w14.w;
                    }
                    _11787 = _11795;
                }
                _11779 = _11787;
            }
            _11772 = _11779;
        }
        float wK = _11772;
        float2 qXY = probeXY + offK;
        bool _11813 = any(bool2(qXY.x < 0.0f.xx.x, qXY.y < 0.0f.xx.y));
        bool _11821;
        if (!_11813)
        {
            _11821 = any(bool2(qXY.x >= camLotSz.x, qXY.y >= camLotSz.y));
        }
        else
        {
            _11821 = _11813;
        }
        if (_11821)
        {
            continue;
        }
        float2 qAt = qXY + ambient_frame.w.xx;
        int2 qCell = int2(floor(qAt));
        int2 param_7 = qCell;
        int param_8 = levelRow;
        float2 param_9 = qAt - float2(qCell);
        int qRoom = effectiveRoomAt(param_7, param_8, param_9);
        if (qRoom != roomHere)
        {
            continue;
        }
        float2 param_10 = qXY;
        int param_11 = levelRow;
        int param_12 = storiesCount;
        float2 param_13 = camLotSz;
        int2 param_14 = bSize;
        float3 b = sampleStoryBounce(param_10, param_11, param_12, param_13, param_14);
        acc += (b * wK);
        wSum += wK;
    }
    float3 _11876;
    if (wSum > 0.00999999977648258209228515625f)
    {
        _11876 = acc / wSum.xxx;
    }
    else
    {
        _11876 = 0.0f.xxx;
    }
    return _11876;
}

int maskAt(int2 at, int band)
{
    uint _707_dummy_parameter;
    int2 size = int2(spvTextureSize(indoorMap, uint(0), _707_dummy_parameter));
    int2 param = size;
    int bandH = indoorBandH(param);
    bool _714 = at.x < 0;
    bool _721;
    if (!_714)
    {
        _721 = at.y < 0;
    }
    else
    {
        _721 = _714;
    }
    bool _730;
    if (!_721)
    {
        _730 = at.x >= size.x;
    }
    else
    {
        _730 = _721;
    }
    bool _738;
    if (!_730)
    {
        _738 = at.y >= bandH;
    }
    else
    {
        _738 = _730;
    }
    bool _741 = _738 || (band < 0);
    bool _752;
    if (!_741)
    {
        _752 = ((band + 1) * bandH) > size.y;
    }
    else
    {
        _752 = _741;
    }
    if (_752)
    {
        return 0;
    }
    return int((indoorMap.Load(int3(int2(at.x, at.y + (band * bandH)), 0)).x * 255.0f) + 0.5f);
}

float2 lampNearInfo(float3 q)
{
    float3 param = q;
    float2 at = sceneOf(param);
    float best = 0.0f;
    float bestFire = 0.0f;
    int lampCount = int(ambient_lamp.x);
    for (int index = 0; index < 16; index++)
    {
        if (index >= lampCount)
        {
            break;
        }
        float4 lamp = ambient_lamps[index];
        bool isFire = lamp.w < 0.0f;
        float strength = abs(lamp.w);
        float hit = strength * clamp(1.0f - (length(lamp.xy - at) / ((0.800000011920928955078125f * ambient_lamp.y) * (isFire ? 1.14999997615814208984375f : 1.0f))), 0.0f, 1.0f);
        best = max(best, hit);
        if (isFire)
        {
            bestFire = max(bestFire, hit);
        }
    }
    float _2397;
    if (best > 9.9999997473787516355514526367188e-05f)
    {
        _2397 = clamp(bestFire / best, 0.0f, 1.0f);
    }
    else
    {
        _2397 = 0.0f;
    }
    return float2(clamp(best * 2.0f, 0.0f, 1.0f), _2397);
}

float2 windowSpillInfo(float3 here, float onGround)
{
    float2 at = here.xy + ambient_frame.w.xx;
    int2 cell = int2(floor(at));
    int2 param = cell;
    int param_1 = 0;
    float param_2 = here.z;
    float ground = floorAt(param, param_1, param_2);
    bool _2429 = onGround <= 0.5f;
    bool _2439;
    if (!_2429)
    {
        _2439 = here.z > ((ground + 2.9500000476837158203125f) - 0.100000001490116119384765625f);
    }
    else
    {
        _2439 = _2429;
    }
    bool _2448;
    if (!_2439)
    {
        int2 param_3 = cell;
        int param_4 = 0;
        _2448 = maskAt(param_3, param_4) >= 2;
    }
    else
    {
        _2448 = _2439;
    }
    if (_2448)
    {
        return 0.0f.xx;
    }
    float best = 0.0f;
    float3 source = 0.0f.xxx;
    float3 glass = 0.0f.xxx;
    int2 _2507;
    int2 _2514;
    for (int y = -3; y <= 3; y++)
    {
        for (int x = -3; x <= 3; x++)
        {
            int2 room = cell + int2(x, y);
            int2 param_5 = room;
            int param_6 = 0;
            int code = maskAt(param_5, param_6);
            bool _2485 = code < 2;
            bool _2492;
            if (!_2485)
            {
                _2492 = (code & 1) == 0;
            }
            else
            {
                _2492 = _2485;
            }
            if (_2492)
            {
                continue;
            }
            for (int d = 0; d < 4; d++)
            {
                if (d == 0)
                {
                    _2507 = int2(1, 0);
                }
                else
                {
                    if (d == 1)
                    {
                        _2514 = int2(-1, 0);
                    }
                    else
                    {
                        bool2 _2524 = (d == 2).xx;
                        _2514 = int2(_2524.x ? int2(0, 1).x : int2(0, -1).x, _2524.y ? int2(0, 1).y : int2(0, -1).y);
                    }
                    _2507 = _2514;
                }
                int2 _step = _2507;
                int2 param_7 = room + _step;
                int param_8 = 0;
                int outside = maskAt(param_7, param_8);
                bool _2536 = outside >= 2;
                bool _2543;
                if (!_2536)
                {
                    _2543 = (outside & 1) == 0;
                }
                else
                {
                    _2543 = _2536;
                }
                if (_2543)
                {
                    continue;
                }
                float2 offset = at - ((float2(room) + 0.5f.xx) + (float2(_step) * 0.5f));
                float out_ = dot(offset, float2(_step));
                if (out_ < 0.0f)
                {
                    continue;
                }
                float side = max(0.0f, abs(dot(offset, float2(float(_step.y), float(_step.x)))) - 0.300000011920928955078125f);
                float fall = max(0.0f, 1.0f - (length(float2(out_, side)) / 2.599999904632568359375f));
                float clear = smoothstep(0.64999997615814208984375f, 0.89999997615814208984375f, (1.5f * out_) / (out_ + 1.0f));
                if (((fall * fall) * clear) > best)
                {
                    best = (fall * fall) * clear;
                    source = float3((float2(room) + 0.5f.xx) - ambient_frame.w.xx, ground + 1.5f);
                    glass = float3(((float2(room) + 0.5f.xx) + (float2(_step) * 0.5f)) - ambient_frame.w.xx, ground + 1.39999997615814208984375f);
                }
            }
        }
    }
    if (best <= 0.0f)
    {
        return 0.0f.xx;
    }
    uint _2660_dummy_parameter;
    float2 gridSize = float2(int2(spvTextureSize(heightMap, uint(0), _2660_dummy_parameter)));
    float2 toGlass = glass.xy - here.xy;
    float span = length(toGlass);
    if (span < 0.4000000059604644775390625f)
    {
        float3 param_9 = source;
        float2 info = lampNearInfo(param_9);
        return float2(best * info.x, info.y);
    }
    float3 end = float3(glass.xy - ((toGlass / span.xx) * 0.3499999940395355224609375f), glass.z);
    float open = 1.0f;
    for (int i = 1; i <= 6; i++)
    {
        float3 q = lerp(here, end, (float(i) / 6.0f).xxx);
        float top = (0.5f - heightMap.Sample(_heightMap_sampler, ((q.xy + ambient_frame.w.xx) * ambient_frame.z) / gridSize).x) * 128.0f;
        open = min(open, 1.0f - clamp(((top - q.z) - 0.100000001490116119384765625f) / 0.300000011920928955078125f, 0.0f, 1.0f));
    }
    float3 param_10 = source;
    float2 info_1 = lampNearInfo(param_10);
    return float2((best * open) * info_1.x, info_1.y);
}

float hash12(float2 q)
{
    float3 r = frac(q.xyx * 0.103100001811981201171875f);
    r += dot(r, r.yzx + 33.3300018310546875f.xxx).xxx;
    return frac((r.x + r.y) * r.z);
}

float architecturalExposure(float3 _point)
{
    float2 size = ambient_drift.zw;
    int orientation = int(ambient_clouds.z + 0.5f);
    float2 _1208;
    if (orientation == 1)
    {
        _1208 = float2(_point.y, size.y - _point.x);
    }
    else
    {
        float2 _1222;
        if (orientation == 2)
        {
            _1222 = size - _point.xy;
        }
        else
        {
            float2 _1232;
            if (orientation == 3)
            {
                _1232 = float2(size.x - _point.y, _point.x);
            }
            else
            {
                _1232 = _point.xy;
            }
            _1222 = _1232;
        }
        _1208 = _1222;
    }
    float2 source = _1208;
    bool _1252 = any(bool2(source.x < 0.0f.xx.x, source.y < 0.0f.xx.y));
    bool _1260;
    if (!_1252)
    {
        _1260 = any(bool2(source.x >= size.x, source.y >= size.y));
    }
    else
    {
        _1260 = _1252;
    }
    if (_1260)
    {
        return 1.0f;
    }
    uint _1268_dummy_parameter;
    int2 mapSize = int2(spvTextureSize(overheadMap, uint(0), _1268_dummy_parameter));
    bool _1275 = mapSize.y >= (mapSize.x * 2);
    bool _1281;
    if (_1275)
    {
        _1281 = mapSize.x > 1;
    }
    else
    {
        _1281 = _1275;
    }
    bool hasBand1 = _1281;
    int2 _1284;
    if (hasBand1)
    {
        _1284 = int2(mapSize.x, mapSize.x);
    }
    else
    {
        _1284 = mapSize;
    }
    int2 baseSize = _1284;
    float2 texelsPerTile = float2(baseSize) / max(size, 1.0f.xx);
    int2 at = int2(floor(source * texelsPerTile));
    if (any(bool2(at.x >= baseSize.x, at.y >= baseSize.y)))
    {
        return 1.0f;
    }
    int4 data = int4((overheadMap.Load(int3(at, 0)) * 255.0f) + 0.5f.xxxx);
    if (data.w == 0)
    {
        return 1.0f;
    }
    float base = float(((data.y * 256) + data.z) - 32768) / 256.0f;
    int story = int(floor(((_point.z - base) + 0.100000001490116119384765625f) / 2.9500000476837158203125f));
    if (story < 0)
    {
        return 1.0f;
    }
    if (hasBand1)
    {
        if (story > 15)
        {
            return 1.0f;
        }
        int4 b1 = int4((overheadMap.Load(int3(int2(at.x, at.y + baseSize.y), 0)) * 255.0f) + 0.5f.xxxx);
        int covered16 = b1.x | (b1.y << 8);
        return ((covered16 & (1 << story)) != 0) ? 0.0f : 1.0f;
    }
    if (story > 4)
    {
        return 1.0f;
    }
    return ((data.x & (1 << story)) != 0) ? 0.0f : 1.0f;
}

bool isRainRoofPixel(float2 pixel, float3 p0, float3 here, float3 nSurf)
{
    float2 param = here.xy;
    float param_1 = here.z;
    float roofBase = terrainBaseAt(param, param_1);
    if ((here.z - roofBase) <= 3.0f)
    {
        return false;
    }
    float surfFacing = dot(nSurf, float3(0.0f, -0.866025388240814208984375f, 0.5f));
    if (surfFacing <= 0.23999999463558197021484375f)
    {
        return false;
    }
    float3 param_2 = here + float3(0.0f, 0.0f, 0.449999988079071044921875f);
    if (architecturalExposure(param_2) <= 0.5f)
    {
        return false;
    }
    float2 maxPx = ambient_extent.xy - 0.5f.xx;
    float rP = max(2.0f, 6.5f * ambient_view.z);
    float wP = max(0.800000011920928955078125f, 1.5f * ambient_view.z);
    float2 dir;
    for (int i = 0; i < 12; i++)
    {
        if (i < 8)
        {
            float a = float(i) * 0.785398185253143310546875f;
            dir = float2(cos(a), sin(a));
        }
        else
        {
            float sx = ((i == 8) || (i == 9)) ? 0.89442718029022216796875f : (-0.89442718029022216796875f);
            float sy = ((i == 8) || (i == 10)) ? 0.447213590145111083984375f : (-0.447213590145111083984375f);
            dir = float2(sx, sy);
        }
        float2 perp = float2(-dir.y, dir.x);
        float2 pML = clamp((pixel + (dir * (0.5f * rP))) + (perp * (0.5f * wP)), 0.5f.xx, maxPx);
        float2 pMR = clamp((pixel + (dir * (0.5f * rP))) - (perp * (0.5f * wP)), 0.5f.xx, maxPx);
        float2 pT = clamp(pixel + (dir * rP), 0.5f.xx, maxPx);
        float2 pL = clamp((pixel + (dir * rP)) + (perp * wP), 0.5f.xx, maxPx);
        float2 pR = clamp((pixel + (dir * rP)) - (perp * wP), 0.5f.xx, maxPx);
        bool _7383 = length(pT - pixel) < (0.699999988079071044921875f * rP);
        bool _7394;
        if (!_7383)
        {
            _7394 = length(pL - pR) < (0.75f * wP);
        }
        else
        {
            _7394 = _7383;
        }
        if (_7394)
        {
            continue;
        }
        float2 param_3 = pML;
        float4 qML = positionAt(param_3);
        float2 param_4 = pMR;
        float4 qMR = positionAt(param_4);
        float2 param_5 = pT;
        float4 qT = positionAt(param_5);
        float2 param_6 = pL;
        float4 qL = positionAt(param_6);
        float2 param_7 = pR;
        float4 qR = positionAt(param_7);
        bool _7420 = qML.w < 0.25f;
        bool _7431;
        if (_7420)
        {
            _7431 = abs(qML.z - p0.z) < 14.0f;
        }
        else
        {
            _7431 = _7420;
        }
        bool _7437;
        if (_7431)
        {
            _7437 = qMR.w < 0.25f;
        }
        else
        {
            _7437 = _7431;
        }
        bool _7447;
        if (_7437)
        {
            _7447 = abs(qMR.z - p0.z) < 14.0f;
        }
        else
        {
            _7447 = _7437;
        }
        bool _7453;
        if (_7447)
        {
            _7453 = qT.w < 0.25f;
        }
        else
        {
            _7453 = _7447;
        }
        bool _7464;
        if (_7453)
        {
            _7464 = abs(qT.z - p0.z) < 22.0f;
        }
        else
        {
            _7464 = _7453;
        }
        bool _7470;
        if (_7464)
        {
            _7470 = qL.w < 0.25f;
        }
        else
        {
            _7470 = _7464;
        }
        bool _7480;
        if (_7470)
        {
            _7480 = abs(qL.z - p0.z) < 22.0f;
        }
        else
        {
            _7480 = _7470;
        }
        bool _7486;
        if (_7480)
        {
            _7486 = qR.w < 0.25f;
        }
        else
        {
            _7486 = _7480;
        }
        bool _7496;
        if (_7486)
        {
            _7496 = abs(qR.z - p0.z) < 22.0f;
        }
        else
        {
            _7496 = _7486;
        }
        bool _7507;
        if (_7496)
        {
            _7507 = abs(qL.z - qR.z) < 7.5f;
        }
        else
        {
            _7507 = _7496;
        }
        if (_7507)
        {
            float3 cr = cross(qL.xyz - p0, qR.xyz - p0);
            float crLen = length(cr);
            if (crLen > 1.0f)
            {
                float3 nW = cr / crLen.xxx;
                if (nW.z < 0.0f)
                {
                    nW = -nW;
                }
                float wFacing = dot(nW, float3(0.0f, -0.866025388240814208984375f, 0.5f));
                bool _7546 = (wFacing > 0.319999992847442626953125f) && (wFacing < 0.89999997615814208984375f);
                bool _7552;
                if (_7546)
                {
                    _7552 = nW.z > 0.3499999940395355224609375f;
                }
                else
                {
                    _7552 = _7546;
                }
                bool _7560;
                if (_7552)
                {
                    _7560 = abs(nW.x) > 0.1500000059604644775390625f;
                }
                else
                {
                    _7560 = _7552;
                }
                if (_7560)
                {
                    float errML = abs(dot(qML.xyz - p0, nW)) / nW.z;
                    float errMR = abs(dot(qMR.xyz - p0, nW)) / nW.z;
                    float errT = abs(dot(qT.xyz - p0, nW)) / nW.z;
                    if (((errML < 0.550000011920928955078125f) && (errMR < 0.550000011920928955078125f)) && (errT < 0.550000011920928955078125f))
                    {
                        return true;
                    }
                }
            }
        }
    }
    if (surfFacing >= 0.910000026226043701171875f)
    {
        float rF = max(6.0f, 22.0f * ambient_view.z);
        float wF = max(3.0f, 10.0f * ambient_view.z);
        for (int i_1 = 0; i_1 < 8; i_1++)
        {
            float a_1 = float(i_1) * 0.785398185253143310546875f;
            float2 dir_1 = float2(cos(a_1), sin(a_1));
            float2 perp_1 = float2(-dir_1.y, dir_1.x);
            float2 pML_1 = (pixel + (dir_1 * (0.5f * rF))) + (perp_1 * (0.5f * wF));
            float2 pMR_1 = (pixel + (dir_1 * (0.5f * rF))) - (perp_1 * (0.5f * wF));
            float2 pT_1 = pixel + (dir_1 * rF);
            float2 pL_1 = (pixel + (dir_1 * rF)) + (perp_1 * wF);
            float2 pR_1 = (pixel + (dir_1 * rF)) - (perp_1 * wF);
            bool _7701 = any(bool2(pML_1.x < 0.5f.xx.x, pML_1.y < 0.5f.xx.y));
            bool _7709;
            if (!_7701)
            {
                _7709 = any(bool2(pML_1.x > maxPx.x, pML_1.y > maxPx.y));
            }
            else
            {
                _7709 = _7701;
            }
            bool _7716;
            if (!_7709)
            {
                _7716 = any(bool2(pMR_1.x < 0.5f.xx.x, pMR_1.y < 0.5f.xx.y));
            }
            else
            {
                _7716 = _7709;
            }
            bool _7724;
            if (!_7716)
            {
                _7724 = any(bool2(pMR_1.x > maxPx.x, pMR_1.y > maxPx.y));
            }
            else
            {
                _7724 = _7716;
            }
            bool _7731;
            if (!_7724)
            {
                _7731 = any(bool2(pT_1.x < 0.5f.xx.x, pT_1.y < 0.5f.xx.y));
            }
            else
            {
                _7731 = _7724;
            }
            bool _7739;
            if (!_7731)
            {
                _7739 = any(bool2(pT_1.x > maxPx.x, pT_1.y > maxPx.y));
            }
            else
            {
                _7739 = _7731;
            }
            bool _7746;
            if (!_7739)
            {
                _7746 = any(bool2(pL_1.x < 0.5f.xx.x, pL_1.y < 0.5f.xx.y));
            }
            else
            {
                _7746 = _7739;
            }
            bool _7754;
            if (!_7746)
            {
                _7754 = any(bool2(pL_1.x > maxPx.x, pL_1.y > maxPx.y));
            }
            else
            {
                _7754 = _7746;
            }
            bool _7761;
            if (!_7754)
            {
                _7761 = any(bool2(pR_1.x < 0.5f.xx.x, pR_1.y < 0.5f.xx.y));
            }
            else
            {
                _7761 = _7754;
            }
            bool _7769;
            if (!_7761)
            {
                _7769 = any(bool2(pR_1.x > maxPx.x, pR_1.y > maxPx.y));
            }
            else
            {
                _7769 = _7761;
            }
            if (_7769)
            {
                continue;
            }
            float2 param_8 = pML_1;
            float4 qML_1 = positionAt(param_8);
            float2 param_9 = pMR_1;
            float4 qMR_1 = positionAt(param_9);
            float2 param_10 = pT_1;
            float4 qT_1 = positionAt(param_10);
            float2 param_11 = pL_1;
            float4 qL_1 = positionAt(param_11);
            float2 param_12 = pR_1;
            float4 qR_1 = positionAt(param_12);
            bool _7795 = qML_1.w < 0.25f;
            bool _7806;
            if (_7795)
            {
                _7806 = abs(qML_1.z - p0.z) < 28.0f;
            }
            else
            {
                _7806 = _7795;
            }
            bool _7812;
            if (_7806)
            {
                _7812 = qMR_1.w < 0.25f;
            }
            else
            {
                _7812 = _7806;
            }
            bool _7822;
            if (_7812)
            {
                _7822 = abs(qMR_1.z - p0.z) < 28.0f;
            }
            else
            {
                _7822 = _7812;
            }
            bool _7828;
            if (_7822)
            {
                _7828 = qT_1.w < 0.25f;
            }
            else
            {
                _7828 = _7822;
            }
            bool _7839;
            if (_7828)
            {
                _7839 = abs(qT_1.z - p0.z) < 48.0f;
            }
            else
            {
                _7839 = _7828;
            }
            bool _7845;
            if (_7839)
            {
                _7845 = qL_1.w < 0.25f;
            }
            else
            {
                _7845 = _7839;
            }
            bool _7855;
            if (_7845)
            {
                _7855 = abs(qL_1.z - p0.z) < 48.0f;
            }
            else
            {
                _7855 = _7845;
            }
            bool _7861;
            if (_7855)
            {
                _7861 = qR_1.w < 0.25f;
            }
            else
            {
                _7861 = _7855;
            }
            bool _7871;
            if (_7861)
            {
                _7871 = abs(qR_1.z - p0.z) < 48.0f;
            }
            else
            {
                _7871 = _7861;
            }
            bool _7881;
            if (_7871)
            {
                _7881 = abs(qL_1.z - qR_1.z) < 20.0f;
            }
            else
            {
                _7881 = _7871;
            }
            if (_7881)
            {
                float3 cr_1 = cross(qL_1.xyz - p0, qR_1.xyz - p0);
                float crLen_1 = length(cr_1);
                if (crLen_1 > 1.0f)
                {
                    float3 nW_1 = cr_1 / crLen_1.xxx;
                    if (nW_1.z < 0.0f)
                    {
                        nW_1 = -nW_1;
                    }
                    float wFacing_1 = dot(nW_1, float3(0.0f, -0.866025388240814208984375f, 0.5f));
                    bool _7917 = wFacing_1 >= 0.920000016689300537109375f;
                    bool _7923;
                    if (_7917)
                    {
                        _7923 = nW_1.z > 0.3499999940395355224609375f;
                    }
                    else
                    {
                        _7923 = _7917;
                    }
                    if (_7923)
                    {
                        float errML_1 = abs(dot(qML_1.xyz - p0, nW_1)) / nW_1.z;
                        float errMR_1 = abs(dot(qMR_1.xyz - p0, nW_1)) / nW_1.z;
                        float errT_1 = abs(dot(qT_1.xyz - p0, nW_1)) / nW_1.z;
                        if (((errML_1 < 0.800000011920928955078125f) && (errMR_1 < 0.800000011920928955078125f)) && (errT_1 < 0.800000011920928955078125f))
                        {
                            return true;
                        }
                    }
                }
            }
        }
    }
    return false;
}

float2 lotSource(float2 camera)
{
    float2 size = ambient_drift.zw;
    int orientation = int(ambient_clouds.z + 0.5f);
    float2 _1155;
    if (orientation == 1)
    {
        _1155 = float2(camera.y, size.y - camera.x);
    }
    else
    {
        float2 _1169;
        if (orientation == 2)
        {
            _1169 = size - camera;
        }
        else
        {
            float2 _1178;
            if (orientation == 3)
            {
                _1178 = float2(size.x - camera.y, camera.x);
            }
            else
            {
                _1178 = camera;
            }
            _1169 = _1178;
        }
        _1155 = _1169;
    }
    return _1155;
}

float smoothNoise(float2 q)
{
    float2 i = floor(q);
    float2 f = frac(q);
    f = ((f * f) * f) * ((f * ((f * 6.0f) - 15.0f.xx)) + 10.0f.xx);
    float2 param = i;
    float2 param_1 = i + float2(1.0f, 0.0f);
    float2 param_2 = i + float2(0.0f, 1.0f);
    float2 param_3 = i + 1.0f.xx;
    return lerp(lerp(hash12(param), hash12(param_1), f.x), lerp(hash12(param_2), hash12(param_3), f.x), f.y);
}

void frag_main()
{
    float _12120;
    if (ambient_extent.w > 0.5f)
    {
        _12120 = ambient_extent.w;
    }
    else
    {
        _12120 = 1.0f;
    }
    float ambScale = _12120;
    float2 rawPx = (floor(gl_FragCoord.xy) + 0.5f.xx) * ambScale;
    bool _12141 = rawPx.x >= ambient_extent.x;
    bool _12150;
    if (!_12141)
    {
        _12150 = rawPx.y >= ambient_extent.y;
    }
    else
    {
        _12150 = _12141;
    }
    if (_12150)
    {
        color = float4(0.5f, 0.5f, 0.5f, 1.0f);
        return;
    }
    int2 limitPx = max((int2(ambient_extent.xy) - int2(1, 1)), int2(0, 0));
    int2 fullPx = clamp(int2(floor(rawPx)), int2(0, 0), limitPx);
    float2 pixel = float2(fullPx) + 0.5f.xx;
    float2 param = pixel;
    float4 centre = positionAt(param);
    if (centre.w > 0.75f)
    {
        color = float4(0.5f, 0.5f, 0.5f, 1.0f);
        return;
    }
    float scale = ambient_view.z;
    int2 param_1 = fullPx;
    float param_2 = depthMap.Load(int3(fullPx, 0)).x;
    float param_3 = scale;
    int2 param_4 = limitPx;
    float closedCentreDepth = closeSpritePinholesDepth(param_1, param_2, param_3, param_4);
    if (closedCentreDepth < 1.0f)
    {
        centre.z = ((0.62000000476837158203125f - closedCentreDepth) / 0.0030000000260770320892333984375f) * 27.7128124237060546875f;
        centre.w = 0.0f;
    }
    float3 p = centre.xyz;
    float3 pSmooth = p;
    bool hasVertGrad = true;
    bool isSprite = centre.w < 0.25f;
    float _12225;
    if (isSprite)
    {
        _12225 = clamp(2.599999904632568359375f * scale, max(2.599999904632568359375f, ambScale * 1.35000002384185791015625f), max(5.5f, 2.599999904632568359375f * scale));
    }
    else
    {
        _12225 = clamp(1.75f * scale, max(1.75f, ambScale), max(4.0f, 1.75f * scale));
    }
    float _step = _12225;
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
    bool _12300 = leftP.w < 0.75f;
    bool _12308;
    if (_12300)
    {
        _12308 = (leftP.w < 0.25f) == isSprite;
    }
    else
    {
        _12308 = _12300;
    }
    bool _12319;
    if (_12308)
    {
        _12319 = abs(p.z - left.z) < maxCont;
    }
    else
    {
        _12319 = _12308;
    }
    bool lOk = _12319;
    bool _12323 = rightP.w < 0.75f;
    bool _12331;
    if (_12323)
    {
        _12331 = (rightP.w < 0.25f) == isSprite;
    }
    else
    {
        _12331 = _12323;
    }
    bool _12342;
    if (_12331)
    {
        _12342 = abs(right.z - p.z) < maxCont;
    }
    else
    {
        _12342 = _12331;
    }
    bool rOk = _12342;
    bool _12346 = upP.w < 0.75f;
    bool _12354;
    if (_12346)
    {
        _12354 = (upP.w < 0.25f) == isSprite;
    }
    else
    {
        _12354 = _12346;
    }
    bool _12365;
    if (_12354)
    {
        _12365 = abs(p.z - up.z) < maxCont;
    }
    else
    {
        _12365 = _12354;
    }
    bool uOk = _12365;
    bool _12369 = downP.w < 0.75f;
    bool _12377;
    if (_12369)
    {
        _12377 = (downP.w < 0.25f) == isSprite;
    }
    else
    {
        _12377 = _12369;
    }
    bool _12388;
    if (_12377)
    {
        _12388 = abs(down.z - p.z) < maxCont;
    }
    else
    {
        _12388 = _12377;
    }
    bool dOk = _12388;
    float creaseTol = max(2.2000000476837158203125f, (0.550000011920928955078125f * _step) / max(scale, 0.25f));
    float dLx = p.z - left.z;
    float dRx = right.z - p.z;
    float dUy = p.z - up.z;
    float dDy = down.z - p.z;
    bool _12424 = lOk && rOk;
    bool _12433;
    if (_12424)
    {
        _12433 = abs(dRx - dLx) < creaseTol;
    }
    else
    {
        _12433 = _12424;
    }
    bool _12441;
    if (_12433)
    {
        _12441 = (dRx * dLx) >= (-0.0500000007450580596923828125f);
    }
    else
    {
        _12441 = _12433;
    }
    bool xSmooth = _12441;
    bool _12445 = uOk && dOk;
    bool _12454;
    if (_12445)
    {
        _12454 = abs(dDy - dUy) < creaseTol;
    }
    else
    {
        _12454 = _12445;
    }
    bool _12461;
    if (_12454)
    {
        _12461 = (dDy * dUy) >= (-0.0500000007450580596923828125f);
    }
    else
    {
        _12461 = _12454;
    }
    bool ySmooth = _12461;
    float dxSpan = _step;
    float dySpan = _step;
    float3 _12468;
    if (xSmooth)
    {
        _12468 = (right - left) * 0.5f;
    }
    else
    {
        float3 _12477;
        if (lOk)
        {
            _12477 = p - left;
        }
        else
        {
            float3 _12485;
            if (rOk)
            {
                _12485 = right - p;
            }
            else
            {
                _12485 = float3(_step / max(scale, 0.25f), 0.0f, 0.0f);
            }
            _12477 = _12485;
        }
        _12468 = _12477;
    }
    float3 dx = _12468;
    float3 _12502;
    if (ySmooth)
    {
        _12502 = (down - up) * 0.5f;
    }
    else
    {
        float3 _12511;
        if (uOk)
        {
            _12511 = p - up;
        }
        else
        {
            float3 _12519;
            if (dOk)
            {
                _12519 = down - p;
            }
            else
            {
                _12519 = float3(0.0f, _step / max(scale, 0.25f), 0.0f);
            }
            _12511 = _12519;
        }
        _12502 = _12511;
    }
    float3 dy = _12502;
    float fineStep = max(1.0f, ambScale);
    bool _12541 = (!lOk) && (!rOk);
    bool _12548;
    if (_12541)
    {
        _12548 = _step > (fineStep + 0.5f);
    }
    else
    {
        _12548 = _12541;
    }
    if (_12548)
    {
        float fineMaxCont = max(1.7999999523162841796875f, (1.35000002384185791015625f * fineStep) / max(scale, 0.25f));
        float2 param_9 = pixel - float2(fineStep, 0.0f);
        float4 lfP = positionAt(param_9);
        float2 param_10 = pixel + float2(fineStep, 0.0f);
        float4 rfP = positionAt(param_10);
        bool _12576 = lfP.w < 0.75f;
        bool _12584;
        if (_12576)
        {
            _12584 = (lfP.w < 0.25f) == isSprite;
        }
        else
        {
            _12584 = _12576;
        }
        bool _12595;
        if (_12584)
        {
            _12595 = abs(p.z - lfP.z) < fineMaxCont;
        }
        else
        {
            _12595 = _12584;
        }
        bool lfOk = _12595;
        bool _12599 = rfP.w < 0.75f;
        bool _12607;
        if (_12599)
        {
            _12607 = (rfP.w < 0.25f) == isSprite;
        }
        else
        {
            _12607 = _12599;
        }
        bool _12618;
        if (_12607)
        {
            _12618 = abs(rfP.z - p.z) < fineMaxCont;
        }
        else
        {
            _12618 = _12607;
        }
        bool rfOk = _12618;
        if (lfOk || rfOk)
        {
            dxSpan = fineStep;
            float3 _12628;
            if (lfOk && rfOk)
            {
                _12628 = (rfP.xyz - lfP.xyz) * 0.5f;
            }
            else
            {
                float3 _12639;
                if (lfOk)
                {
                    _12639 = p - lfP.xyz;
                }
                else
                {
                    _12639 = rfP.xyz - p;
                }
                _12628 = _12639;
            }
            dx = _12628;
        }
    }
    hasVertGrad = uOk || dOk;
    bool _12660 = (!uOk) && (!dOk);
    bool _12667;
    if (_12660)
    {
        _12667 = _step > (fineStep + 0.5f);
    }
    else
    {
        _12667 = _12660;
    }
    if (_12667)
    {
        float fineMaxCont_1 = max(1.7999999523162841796875f, (1.35000002384185791015625f * fineStep) / max(scale, 0.25f));
        float2 param_11 = pixel - float2(0.0f, fineStep);
        float4 ufP = positionAt(param_11);
        float2 param_12 = pixel + float2(0.0f, fineStep);
        float4 dfP = positionAt(param_12);
        bool _12694 = ufP.w < 0.75f;
        bool _12702;
        if (_12694)
        {
            _12702 = (ufP.w < 0.25f) == isSprite;
        }
        else
        {
            _12702 = _12694;
        }
        bool _12713;
        if (_12702)
        {
            _12713 = abs(p.z - ufP.z) < fineMaxCont_1;
        }
        else
        {
            _12713 = _12702;
        }
        bool ufOk = _12713;
        bool _12717 = dfP.w < 0.75f;
        bool _12725;
        if (_12717)
        {
            _12725 = (dfP.w < 0.25f) == isSprite;
        }
        else
        {
            _12725 = _12717;
        }
        bool _12736;
        if (_12725)
        {
            _12736 = abs(dfP.z - p.z) < fineMaxCont_1;
        }
        else
        {
            _12736 = _12725;
        }
        bool dfOk = _12736;
        hasVertGrad = ufOk || dfOk;
        if (hasVertGrad)
        {
            dySpan = fineStep;
            float3 _12747;
            if (ufOk && dfOk)
            {
                _12747 = (dfP.xyz - ufP.xyz) * 0.5f;
            }
            else
            {
                float3 _12758;
                if (ufOk)
                {
                    _12758 = p - ufP.xyz;
                }
                else
                {
                    _12758 = dfP.xyz - p;
                }
                _12747 = _12758;
            }
            dy = _12747;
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
        bool _12833;
        if (lOk)
        {
            _12833 = l2P.w < 0.25f;
        }
        else
        {
            _12833 = lOk;
        }
        bool _12844;
        if (_12833)
        {
            _12844 = abs(left.z - l2.z) < maxCont;
        }
        else
        {
            _12844 = _12833;
        }
        bool _12855;
        if (_12844)
        {
            _12855 = abs(p.z - l2.z) < maxCont2;
        }
        else
        {
            _12855 = _12844;
        }
        bool _12872;
        if (_12855)
        {
            _12872 = abs((p.z - left.z) - (left.z - l2.z)) < creaseTol;
        }
        else
        {
            _12872 = _12855;
        }
        bool l2Ok = _12872;
        bool _12880;
        if (rOk)
        {
            _12880 = r2P.w < 0.25f;
        }
        else
        {
            _12880 = rOk;
        }
        bool _12891;
        if (_12880)
        {
            _12891 = abs(r2.z - right.z) < maxCont;
        }
        else
        {
            _12891 = _12880;
        }
        bool _12902;
        if (_12891)
        {
            _12902 = abs(r2.z - p.z) < maxCont2;
        }
        else
        {
            _12902 = _12891;
        }
        bool _12919;
        if (_12902)
        {
            _12919 = abs((r2.z - right.z) - (right.z - p.z)) < creaseTol;
        }
        else
        {
            _12919 = _12902;
        }
        bool r2Ok = _12919;
        bool _12927;
        if (uOk)
        {
            _12927 = u2P.w < 0.25f;
        }
        else
        {
            _12927 = uOk;
        }
        bool _12938;
        if (_12927)
        {
            _12938 = abs(up.z - u2.z) < maxCont;
        }
        else
        {
            _12938 = _12927;
        }
        bool _12949;
        if (_12938)
        {
            _12949 = abs(p.z - u2.z) < maxCont2;
        }
        else
        {
            _12949 = _12938;
        }
        bool _12966;
        if (_12949)
        {
            _12966 = abs((p.z - up.z) - (up.z - u2.z)) < creaseTol;
        }
        else
        {
            _12966 = _12949;
        }
        bool u2Ok = _12966;
        bool _12974;
        if (dOk)
        {
            _12974 = d2P.w < 0.25f;
        }
        else
        {
            _12974 = dOk;
        }
        bool _12985;
        if (_12974)
        {
            _12985 = abs(d2.z - down.z) < maxCont;
        }
        else
        {
            _12985 = _12974;
        }
        bool _12996;
        if (_12985)
        {
            _12996 = abs(d2.z - p.z) < maxCont2;
        }
        else
        {
            _12996 = _12985;
        }
        bool _13013;
        if (_12996)
        {
            _13013 = abs((d2.z - down.z) - (down.z - p.z)) < creaseTol;
        }
        else
        {
            _13013 = _12996;
        }
        bool d2Ok = _13013;
        if ((xSmooth && l2Ok) && r2Ok)
        {
            dx = (r2 - l2) * 0.25f;
        }
        else
        {
            if (((!xSmooth) && lOk) && rOk)
            {
                float _13036;
                if (l2Ok)
                {
                    _13036 = abs((p.z - left.z) - (left.z - l2.z));
                }
                else
                {
                    _13036 = 10000.0f;
                }
                float errL = _13036;
                float _13056;
                if (r2Ok)
                {
                    _13056 = abs((r2.z - right.z) - (right.z - p.z));
                }
                else
                {
                    _13056 = 10000.0f;
                }
                float errR = _13056;
                float3 _13076;
                if (errR < errL)
                {
                    float3 _13080;
                    if (r2Ok)
                    {
                        _13080 = (r2 - p) * 0.5f;
                    }
                    else
                    {
                        _13080 = right - p;
                    }
                    _13076 = _13080;
                }
                else
                {
                    float3 _13094;
                    if (l2Ok)
                    {
                        _13094 = (p - l2) * 0.5f;
                    }
                    else
                    {
                        _13094 = p - left;
                    }
                    _13076 = _13094;
                }
                dx = _13076;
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
                float _13129;
                if (u2Ok)
                {
                    _13129 = abs((p.z - up.z) - (up.z - u2.z));
                }
                else
                {
                    _13129 = 10000.0f;
                }
                float errU = _13129;
                float _13148;
                if (d2Ok)
                {
                    _13148 = abs((d2.z - down.z) - (down.z - p.z));
                }
                else
                {
                    _13148 = 10000.0f;
                }
                float errD = _13148;
                float3 _13168;
                if (errD < errU)
                {
                    float3 _13172;
                    if (d2Ok)
                    {
                        _13172 = (d2 - p) * 0.5f;
                    }
                    else
                    {
                        _13172 = down - p;
                    }
                    _13168 = _13172;
                }
                else
                {
                    float3 _13186;
                    if (u2Ok)
                    {
                        _13186 = (p - u2) * 0.5f;
                    }
                    else
                    {
                        _13186 = p - up;
                    }
                    _13168 = _13186;
                }
                dy = _13168;
            }
        }
        float zSum = p.z * 2.0f;
        float zW = 2.0f;
        bool _13211;
        if (lOk)
        {
            _13211 = xSmooth || (!rOk);
        }
        else
        {
            _13211 = lOk;
        }
        bool _13221;
        if (_13211)
        {
            _13221 = abs(left.z - p.z) < 2.2000000476837158203125f;
        }
        else
        {
            _13221 = _13211;
        }
        if (_13221)
        {
            zSum += left.z;
            zW += 1.0f;
        }
        bool _13237;
        if (rOk)
        {
            _13237 = xSmooth || (!lOk);
        }
        else
        {
            _13237 = rOk;
        }
        bool _13247;
        if (_13237)
        {
            _13247 = abs(right.z - p.z) < 2.2000000476837158203125f;
        }
        else
        {
            _13247 = _13237;
        }
        if (_13247)
        {
            zSum += right.z;
            zW += 1.0f;
        }
        bool _13263;
        if (uOk)
        {
            _13263 = ySmooth || (!dOk);
        }
        else
        {
            _13263 = uOk;
        }
        bool _13273;
        if (_13263)
        {
            _13273 = abs(up.z - p.z) < 2.2000000476837158203125f;
        }
        else
        {
            _13273 = _13263;
        }
        if (_13273)
        {
            zSum += up.z;
            zW += 1.0f;
        }
        bool _13289;
        if (dOk)
        {
            _13289 = ySmooth || (!uOk);
        }
        else
        {
            _13289 = dOk;
        }
        bool _13299;
        if (_13289)
        {
            _13299 = abs(down.z - p.z) < 2.2000000476837158203125f;
        }
        else
        {
            _13299 = _13289;
        }
        if (_13299)
        {
            zSum += down.z;
            zW += 1.0f;
        }
        bool _13310 = xSmooth && l2Ok;
        bool _13321;
        if (_13310)
        {
            _13321 = abs(l2.z - p.z) < 3.0799999237060546875f;
        }
        else
        {
            _13321 = _13310;
        }
        if (_13321)
        {
            zSum += (l2.z * 0.5f);
            zW += 0.5f;
        }
        bool _13333 = xSmooth && r2Ok;
        bool _13343;
        if (_13333)
        {
            _13343 = abs(r2.z - p.z) < 3.0799999237060546875f;
        }
        else
        {
            _13343 = _13333;
        }
        if (_13343)
        {
            zSum += (r2.z * 0.5f);
            zW += 0.5f;
        }
        bool _13355 = ySmooth && u2Ok;
        bool _13365;
        if (_13355)
        {
            _13365 = abs(u2.z - p.z) < 3.0799999237060546875f;
        }
        else
        {
            _13365 = _13355;
        }
        if (_13365)
        {
            zSum += (u2.z * 0.5f);
            zW += 0.5f;
        }
        bool _13377 = ySmooth && d2Ok;
        bool _13387;
        if (_13377)
        {
            _13387 = abs(d2.z - p.z) < 3.0799999237060546875f;
        }
        else
        {
            _13387 = _13377;
        }
        if (_13387)
        {
            zSum += (d2.z * 0.5f);
            zW += 0.5f;
        }
        pSmooth.z = zSum / zW;
    }
    float3 rawCross = cross(dy, dx);
    float rawLen = length(rawCross);
    float3 _13411;
    if (rawLen > 9.9999997473787516355514526367188e-06f)
    {
        _13411 = rawCross / rawLen.xxx;
    }
    else
    {
        _13411 = float3(0.0f, 0.0f, 1.0f);
    }
    float3 n = _13411;
    if (n.z < 0.0f)
    {
        n = -n;
    }
    float3 nSurf = n;
    float gradJump = max(abs(dx.z) / max(dxSpan / scale, 0.5f), abs(dy.z) / max(dySpan / scale, 0.5f));
    float3 _13451;
    if (centre.w > 0.25f)
    {
        _13451 = n;
    }
    else
    {
        _13451 = normalize(lerp(n, float3(0.0f, 0.0f, 1.0f), 0.25f.xxx));
    }
    float3 normal = _13451;
    uint _13464_dummy_parameter;
    int2 vSize = int2(spvTextureSize(voxelMap, uint(0), _13464_dummy_parameter));
    bool hasVoxels = vSize.x > 1;
    int _13471;
    if (hasVoxels)
    {
        int2 param_17 = vSize;
        _13471 = voxelAoRows(param_17);
    }
    else
    {
        _13471 = 1;
    }
    int vAoRows = _13471;
    int vHalfH = ((vSize.x / 2) + 128) + (256 * vAoRows);
    int vAoSize = vSize.x / 4;
    int vAoYBase = vHalfH * 2;
    bool _13498 = hasVoxels && (vAoSize > 0);
    bool _13507;
    if (_13498)
    {
        _13507 = vSize.y >= (vAoYBase + vAoSize);
    }
    else
    {
        _13507 = _13498;
    }
    bool hasColBounds = _13507;
    float vTopMarginHalf = float(64 + (256 * vAoRows));
    int2 vSliceMax = int2(vSize.x - 1, vHalfH - 1);
    float2 lotSz = max(ambient_drift.zw, 1.0f.xx);
    bool _13528 = centre.w < 0.25f;
    bool _13537;
    if (_13528)
    {
        uint _13534_dummy_parameter;
        _13537 = int2(spvTextureSize(simMaskMap, uint(0), _13534_dummy_parameter)).x > 1;
    }
    else
    {
        _13537 = _13528;
    }
    float _13538;
    if (_13537)
    {
        _13538 = simMaskMap.Sample(_simMaskMap_sampler, pixel / ambient_extent.xy).x;
    }
    else
    {
        _13538 = 0.0f;
    }
    float simMaskVal = _13538;
    float onAvatarMask = smoothstep(0.100000001490116119384765625f, 0.449999988079071044921875f, simMaskVal);
    float occlusion = 1.0f;
    float3 bentNormal = normal;
    bool hasObjectGTAO = false;
    bool worldSpaceAO = true;
    float _13563;
    if (centre.w < 0.25f)
    {
        _13563 = (0.62000000476837158203125f - closedCentreDepth) / 0.0030000000260770320892333984375f;
    }
    else
    {
        _13563 = ((0.62000000476837158203125f - groundMap.Load(int3(fullPx, 0)).x) / 0.0030000000260770320892333984375f) + ambient_view.w;
    }
    float key = _13563;
    float2 param_18 = p.xy;
    float param_19 = key;
    bool param_20 = centre.w > 0.25f;
    float2 param_21 = ambient_frame.xy;
    float3 here = lotPoint(param_18, param_19, param_20, param_21);
    float riseHere;
    if (centre.w > 0.25f)
    {
        riseHere = 0.0f;
    }
    else
    {
        bool _13605 = ambient_sunLot.w > 0.0f;
        bool _13613;
        if (_13605)
        {
            uint _13610_dummy_parameter;
            _13613 = int2(spvTextureSize(overheadMap, uint(0), _13610_dummy_parameter)).x > 1;
        }
        else
        {
            _13613 = _13605;
        }
        if (_13613)
        {
            float2 param_22 = pixel;
            float gAtHere = groundAt(param_22);
            float _13623;
            if (gAtHere > (-10000.0f))
            {
                float2 param_23 = p.xy;
                float param_24 = gAtHere / 27.7128124237060546875f;
                bool param_25 = true;
                float2 param_26 = ambient_frame.xy;
                _13623 = lotPoint(param_23, param_24, param_25, param_26).z;
            }
            else
            {
                float2 param_27 = here.xy;
                float param_28 = ambient_contact.w;
                _13623 = terrainBaseClamped(param_27, param_28);
            }
            float fallbackBaseZ = _13623;
            float2 param_29 = here.xy;
            float param_30 = fallbackBaseZ;
            float groundBaseZ = terrainBaseAt(param_29, param_30);
            riseHere = max(0.0f, here.z - groundBaseZ) * 40.0f;
        }
        else
        {
            float2 param_31 = pixel;
            bool _13665 = groundAt(param_31) < (-10000.0f);
            bool _13674;
            if (!_13665)
            {
                float2 param_32 = pixel + float2(0.0f, 4.0f);
                _13674 = groundAt(param_32) < (-10000.0f);
            }
            else
            {
                _13674 = _13665;
            }
            float _13675;
            if (_13674)
            {
                _13675 = max(20.0f, (here.z - ambient_contact.w) * 40.0f);
            }
            else
            {
                float2 param_33 = pixel;
                float param_34 = p.z;
                _13675 = riseAt(param_33, param_34);
            }
            riseHere = _13675;
        }
    }
    float _13700;
    if (centre.w > 0.25f)
    {
        _13700 = 1.0f;
    }
    else
    {
        _13700 = smoothstep(0.449999988079071044921875f, 0.75f, dot(nSurf, float3(0.0f, -0.866025388240814208984375f, 0.5f)));
    }
    float onGround = (1.0f - smoothstep(2.0f, 6.0f, riseHere)) * _13700;
    uint _13713_dummy_parameter;
    float4 _13716;
    if (int2(spvTextureSize(liftMap, uint(0), _13713_dummy_parameter)).x > 1)
    {
        _13716 = liftMap.Load(int3(fullPx, 0));
    }
    else
    {
        _13716 = 0.0f.xxxx;
    }
    float4 lift = _13716;
    bool onSnow = lift.z > 0.5f;
    if (onSnow)
    {
        here += float3(0.5f * lift.x, 0.5f * lift.x, lift.y);
        onGround = 1.0f;
        occlusion = 1.0f;
    }
    int2 hereCell = int2(floor(here.xy + ambient_frame.w.xx));
    int storiesCount = indoorStories();
    int2 param_35 = hereCell;
    int param_36 = 0;
    float param_37 = here.z;
    float hereBase0 = floorAt(param_35, param_36, param_37);
    int candUpperRow = clamp(int(floor(((here.z - hereBase0) / 2.9500000476837158203125f) + 0.5f)), 1, max(1, (storiesCount - 1)));
    float _13780;
    if (candUpperRow < storiesCount)
    {
        int2 param_38 = hereCell;
        int param_39 = candUpperRow;
        float param_40 = -100.0f;
        _13780 = floorAt(param_38, param_39, param_40);
    }
    else
    {
        _13780 = -100.0f;
    }
    float floor2Z = _13780;
    float _13796;
    if (floor2Z > (-50.0f))
    {
        _13796 = (1.0f - smoothstep(0.07999999821186065673828125f, 0.2199999988079071044921875f, abs(here.z - floor2Z))) * smoothstep(0.550000011920928955078125f, 0.819999992847442626953125f, dot(nSurf, float3(0.0f, -0.866025388240814208984375f, 0.5f)));
    }
    else
    {
        _13796 = 0.0f;
    }
    float onLevel2Floor = _13796;
    float onFlatFloor = max(onGround, onLevel2Floor);
    float onDynamicSim = onAvatarMask;
    bool _13821 = (onDynamicSim < 0.9900000095367431640625f) && hasVoxels;
    bool _13827;
    if (_13821)
    {
        _13827 = ambient_shadowView.w > 0.5f;
    }
    else
    {
        _13827 = _13821;
    }
    bool _13833;
    if (_13827)
    {
        _13833 = centre.w < 0.25f;
    }
    else
    {
        _13833 = _13827;
    }
    if (_13833)
    {
        float2 wpSelf = ambient_shadowView.xy + (p.xy * ambient_shadowView.z);
        bool _13850 = wpSelf.x >= ambient_dynShadowBounds.x;
        bool _13858;
        if (_13850)
        {
            _13858 = wpSelf.y >= ambient_dynShadowBounds.y;
        }
        else
        {
            _13858 = _13850;
        }
        bool _13866;
        if (_13858)
        {
            _13866 = wpSelf.x <= ambient_dynShadowBounds.z;
        }
        else
        {
            _13866 = _13858;
        }
        bool _13874;
        if (_13866)
        {
            _13874 = wpSelf.y <= ambient_dynShadowBounds.w;
        }
        else
        {
            _13874 = _13866;
        }
        if (_13874)
        {
            uint _13880_dummy_parameter;
            float2 wSize = float2(int2(spvTextureSize(worldDepthMap, uint(0), _13880_dummy_parameter)));
            bool _13884 = all(bool2(wpSelf.x >= 0.0f.xx.x, wpSelf.y >= 0.0f.xx.y));
            bool _13891;
            if (_13884)
            {
                _13891 = all(bool2(wpSelf.x < wSize.x, wpSelf.y < wSize.y));
            }
            else
            {
                _13891 = _13884;
            }
            if (_13891)
            {
                float wSelf = worldDepthMap.Load(int3(clamp(int2(floor(wpSelf)), int2(0, 0), int2(wSize) - int2(1, 1)), 0)).x;
                bool _13908 = wSelf < 0.99989998340606689453125f;
                bool _13918;
                if (_13908)
                {
                    _13918 = abs(((0.62000000476837158203125f - wSelf) / 0.0030000000260770320892333984375f) - key) < 0.550000011920928955078125f;
                }
                else
                {
                    _13918 = _13908;
                }
                if (_13918)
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
    bool _13931 = worldSpaceAO && (!onSnow);
    bool _13937;
    if (_13931)
    {
        _13937 = centre.w < 0.25f;
    }
    else
    {
        _13937 = _13931;
    }
    if (((_13937 && (onFlatFloor < 0.5f)) && (onDynamicSim < 0.5f)) && (roofSnow < 0.5f))
    {
        float _13951;
        if (hasVertGrad)
        {
            _13951 = dot(nSurf, float3(0.0f, -0.866025388240814208984375f, 0.5f));
        }
        else
        {
            _13951 = 0.0f;
        }
        float upCheck = _13951;
        float wallStoryRel = max(0.0f, (here.z - hereBase0) - (floor(max(0.0f, (here.z - hereBase0) + 0.0500000007450580596923828125f) / 2.9500000476837158203125f) * 2.9500000476837158203125f));
        float midWallBand = smoothstep(0.4600000083446502685546875f, 0.60000002384185791015625f, wallStoryRel) * (1.0f - smoothstep(2.6700000762939453125f, 2.809999942779541015625f, wallStoryRel));
        float upLo = lerp(0.2800000011920928955078125f, 0.560000002384185791015625f, midWallBand);
        float upHi = lerp(0.439999997615814208984375f, 0.7200000286102294921875f, midWallBand);
        if (upCheck < upHi)
        {
            float3 param_41 = here;
            float2 param_42 = p.xy;
            float param_43 = key;
            float param_44 = nSurf.x;
            float3 param_45;
            float2 param_46;
            float _14006 = matchArchWall(param_41, param_42, param_43, param_44, param_45, param_46);
            matchedWallPos = param_45;
            matchedWallN = param_46;
            archWallMatch = _14006;
            if (archWallMatch > 0.001000000047497451305389404296875f)
            {
                archWallMatch *= (1.0f - smoothstep(upLo, upHi, upCheck));
                float2 wallPlaneXY = matchedWallPos.xy - (matchedWallN * 0.0350000001490116119384765625f);
                float frontOfWall = smoothstep(-0.300000011920928955078125f, -0.1599999964237213134765625f, dot(here.xy - wallPlaneXY, matchedWallN));
                if (hasVoxels && (frontOfWall > 0.001000000047497451305389404296875f))
                {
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
    bool _14129 = ((!onSnow) && hasVertGrad) && (archWallMatch < 0.5f);
    bool _14135;
    if (_14129)
    {
        _14135 = centre.w < 0.25f;
    }
    else
    {
        _14135 = _14129;
    }
    bool _14138 = _14135 && (onLevel2Floor < 0.25f);
    bool _14144;
    if (_14138)
    {
        _14144 = ambient_sunLot.w > 0.0f;
    }
    else
    {
        _14144 = _14138;
    }
    bool _14148 = _14144 && (riseHere > 115.0f);
    bool _14155;
    if (_14148)
    {
        float3 param_68 = here;
        _14155 = indoors(param_68) < 0.20000000298023223876953125f;
    }
    else
    {
        _14155 = _14148;
    }
    float _14156;
    if (_14155)
    {
        _14156 = (smoothstep(115.0f, 124.0f, riseHere) * smoothstep(0.319999992847442626953125f, 0.60000002384185791015625f, dot(normal, float3(0.0f, -0.866025388240814208984375f, 0.5f)))) * (1.0f - archWallMatch);
    }
    else
    {
        _14156 = 0.0f;
    }
    float highRoof = _14156;
    float roofCalm = clamp(max(roofSnow, highRoof), 0.0f, 1.0f);
    if (roofCalm > 0.00999999977648258209228515625f)
    {
        occlusion = lerp(occlusion, 1.0f - ((1.0f - occlusion) * 0.14000000059604644775390625f), roofCalm);
    }
    if (worldSpaceAO && (onLevel2Floor > 0.00999999977648258209228515625f))
    {
        occlusion = lerp(occlusion, 1.0f, onLevel2Floor);
    }
    float wallFloor = 0.0f;
    bool _14200 = (onFlatFloor > 0.5f) && worldSpaceAO;
    bool _14217;
    if (_14200)
    {
        bool _14205 = ambient_params.y > 0.001000000047497451305389404296875f;
        bool _14216;
        if (!_14205)
        {
            bool _14215;
            if (onSnow)
            {
                _14215 = ambient_contact.y > 0.0f;
            }
            else
            {
                _14215 = onSnow;
            }
            _14216 = _14215;
        }
        else
        {
            _14216 = _14205;
        }
        _14217 = _14216;
    }
    else
    {
        _14217 = _14200;
    }
    if (_14217)
    {
        float3 param_69 = here;
        wallFloor = floorWallAO(param_69);
        bool _14224 = !onSnow;
        bool _14230;
        if (_14224)
        {
            _14230 = ambient_params.y > 0.001000000047497451305389404296875f;
        }
        else
        {
            _14230 = _14224;
        }
        if (_14230)
        {
            occlusion *= (1.0f - ((0.4199999868869781494140625f * clamp(ambient_params.y, 0.0f, 1.0f)) * clamp(wallFloor, 0.0f, 1.35000002384185791015625f)));
        }
    }
    float contact = 1.0f;
    if (worldSpaceAO)
    {
        bool _14254 = ((centre.w > 0.25f) || onSnow) || (onLevel2Floor > 0.5f);
        bool _14274;
        if (_14254)
        {
            bool _14259 = ambient_contact.y > 0.0f;
            bool _14273;
            if (!_14259)
            {
                bool _14266 = (!onSnow) && hasVoxels;
                bool _14272;
                if (_14266)
                {
                    _14272 = ambient_params.y > 0.001000000047497451305389404296875f;
                }
                else
                {
                    _14272 = _14266;
                }
                _14273 = _14272;
            }
            else
            {
                _14273 = _14259;
            }
            _14274 = _14273;
        }
        else
        {
            _14274 = _14254;
        }
        if (_14274)
        {
            if (hasVoxels)
            {
                int levelRow = (onLevel2Floor > 0.5f) ? candUpperRow : 0;
                float voxelContact = 0.0f;
                float3 param_70 = here;
                int param_71 = levelRow;
                int2 param_72 = vSize;
                float param_73;
                float _14294 = voxelGroundAO(param_70, param_71, param_72, param_73);
                voxelContact = param_73;
                float voxelHemi = _14294;
                float borderDist = min(min(here.x, lotSz.x - here.x), min(here.y, lotSz.y - here.y));
                if ((onLevel2Floor <= 0.5f) && (borderDist < 0.3499999940395355224609375f))
                {
                    float wOff = 1.0f - smoothstep(-0.0500000007450580596923828125f, 0.3499999940395355224609375f, borderDist);
                    float offContact = 0.0f;
                    float3 param_74 = here;
                    float param_75 = scale;
                    float param_76;
                    float _14332 = offLotGroundAO(param_74, param_75, param_76);
                    offContact = param_76;
                    float offHemi = _14332;
                    voxelContact = max(voxelContact, offContact * wOff);
                    voxelHemi = max(voxelHemi, offHemi * wOff);
                }
                bool _14345 = !onSnow;
                bool _14351;
                if (_14345)
                {
                    _14351 = ambient_params.y > 0.001000000047497451305389404296875f;
                }
                else
                {
                    _14351 = _14345;
                }
                if (_14351)
                {
                    float voxelVis = 1.0f - ((0.36000001430511474609375f * clamp(ambient_params.y, 0.0f, 1.0f)) * voxelHemi);
                    occlusion = max(occlusion * voxelVis, 0.300000011920928955078125f);
                }
                if (ambient_contact.y > 0.0f)
                {
                    float combinedContact = voxelContact;
                    if (onSnow)
                    {
                        combinedContact = max(combinedContact, 0.550000011920928955078125f * clamp(wallFloor, 0.0f, 1.0f));
                    }
                    contact = 1.0f - (ambient_contact.y * clamp(combinedContact, 0.0f, 1.0f));
                }
            }
            else
            {
                if (ambient_contact.y > 0.0f)
                {
                    float detail = ambient_frame.z;
                    uint _14400_dummy_parameter;
                    int2 footSize = int2(spvTextureSize(footMap, uint(0), _14400_dummy_parameter));
                    float2 invFootSize = 1.0f.xx / float2(footSize);
                    float2 at = (here.xy + ambient_frame.w.xx) * detail;
                    float best = 0.0f;
                    float sum = 0.0f;
                    int2 base = int2(floor(at - 1.5f.xx));
                    float _14513;
                    float _14521;
                    float _14529;
                    int2 _14548;
                    int2 _14554;
                    for (int qy = 0; qy < 4; qy += 2)
                    {
                        for (int qx = 0; qx < 4; qx += 2)
                        {
                            int2 qb = base + int2(qx, qy);
                            bool _14448 = (qb.x + 1) < 0;
                            bool _14456;
                            if (!_14448)
                            {
                                _14456 = (qb.y + 1) < 0;
                            }
                            else
                            {
                                _14456 = _14448;
                            }
                            bool _14465;
                            if (!_14456)
                            {
                                _14465 = qb.x >= footSize.x;
                            }
                            else
                            {
                                _14465 = _14456;
                            }
                            bool _14474;
                            if (!_14465)
                            {
                                _14474 = qb.y >= footSize.y;
                            }
                            else
                            {
                                _14474 = _14465;
                            }
                            if (_14474)
                            {
                                continue;
                            }
                            float4 g = footMap.GatherRed(_footMap_sampler, (float2(qb) + 1.0f.xx) * invFootSize);
                            if (min(min(g.x, g.y), min(g.z, g.w)) >= 1.0f)
                            {
                                continue;
                            }
                            for (int k = 0; k < 4; k++)
                            {
                                if (k == 0)
                                {
                                    _14513 = g.x;
                                }
                                else
                                {
                                    if (k == 1)
                                    {
                                        _14521 = g.y;
                                    }
                                    else
                                    {
                                        if (k == 2)
                                        {
                                            _14529 = g.z;
                                        }
                                        else
                                        {
                                            _14529 = g.w;
                                        }
                                        _14521 = _14529;
                                    }
                                    _14513 = _14521;
                                }
                                float stored = _14513;
                                if (stored >= 1.0f)
                                {
                                    continue;
                                }
                                if (k == 0)
                                {
                                    _14548 = int2(0, 1);
                                }
                                else
                                {
                                    if (k == 1)
                                    {
                                        _14554 = int2(1, 1);
                                    }
                                    else
                                    {
                                        bool2 _14560 = (k == 2).xx;
                                        _14554 = int2(_14560.x ? int2(1, 0).x : int2(0, 0).x, _14560.y ? int2(1, 0).y : int2(0, 0).y);
                                    }
                                    _14548 = _14554;
                                }
                                int2 qo = _14548;
                                int2 texel = qb + qo;
                                bool _14570 = any(bool2(texel.x < int2(0, 0).x, texel.y < int2(0, 0).y));
                                bool _14578;
                                if (!_14570)
                                {
                                    _14578 = any(bool2(texel.x >= footSize.x, texel.y >= footSize.y));
                                }
                                else
                                {
                                    _14578 = _14570;
                                }
                                if (_14578)
                                {
                                    continue;
                                }
                                float footZ = (0.5f - stored) * 128.0f;
                                if (abs(footZ - here.z) > 0.25f)
                                {
                                    continue;
                                }
                                float near = max(0.0f, 1.0f - (length(((float2(texel) + 0.5f.xx) - at) / detail.xx) / 0.2199999988079071044921875f));
                                float w = pow(near, 1.35000002384185791015625f);
                                best = max(best, w);
                                sum += w;
                            }
                        }
                    }
                    float3 param_77 = here;
                    float feet = max(clamp((0.819999992847442626953125f * best) + (0.0350000001490116119384765625f * sum), 0.0f, 1.0f), simFootAO(param_77));
                    uint _14638_dummy_parameter;
                    float2 gridSize = float2(int2(spvTextureSize(heightMap, uint(0), _14638_dummy_parameter)));
                    float2 hCenter = (here.xy + ambient_frame.w.xx) * ambient_frame.z;
                    float over = ((0.5f - heightMap.Sample(_heightMap_sampler, hCenter / gridSize).x) * 128.0f) - here.z;
                    float under = smoothstep(0.20000000298023223876953125f, 0.4000000059604644775390625f, over) * (1.0f - smoothstep(2.0f, 2.599999904632568359375f, over));
                    contact = 1.0f - (ambient_contact.y * clamp(feet + (0.3499999940395355224609375f * under), 0.0f, 1.0f));
                }
            }
        }
    }
    else
    {
        bool _14680 = onGround > 0.0f;
        bool _14686;
        if (_14680)
        {
            _14686 = ambient_contact.y > 0.0f;
        }
        else
        {
            _14686 = _14680;
        }
        if (_14686)
        {
            float contactRadius = ambient_contact.x;
            float2 footHere = p.xy + float2(0.0f, riseHere);
            float covered = 0.0f;
            for (int d = 0; d < 8; d++)
            {
                float phi = (((float(d) + 0.5f) * 2.0f) * 3.1415927410125732421875f) / 8.0f;
                float2 direction = float2(cos(phi), sin(phi));
                float dirShift = 0.20000000298023223876953125f + (0.25f * float(d & 1));
                float best_1 = 0.0f;
                for (int i = 1; i <= 3; i++)
                {
                    float t = (float(i) - dirShift) / 3.0f;
                    float2 samplePixel = pixel + (((direction * contactRadius) * t) * scale);
                    bool _14754 = any(bool2(samplePixel.x < 0.0f.xx.x, samplePixel.y < 0.0f.xx.y));
                    bool _14763;
                    if (!_14754)
                    {
                        _14763 = samplePixel.x >= ambient_extent.x;
                    }
                    else
                    {
                        _14763 = _14754;
                    }
                    bool _14772;
                    if (!_14763)
                    {
                        _14772 = samplePixel.y >= ambient_extent.y;
                    }
                    else
                    {
                        _14772 = _14763;
                    }
                    if (_14772)
                    {
                        break;
                    }
                    float2 param_78 = samplePixel;
                    float4 q = positionAt(param_78);
                    if (q.w > 0.75f)
                    {
                        continue;
                    }
                    float2 param_79 = samplePixel;
                    float param_80 = q.z;
                    float rise = riseAt(param_79, param_80);
                    float height = (rise - riseHere) / 0.866025388240814208984375f;
                    float along = length(((q.xy + float2(0.0f, rise)) - footHere) * float2(1.0f, 2.0f));
                    if ((height < 1.0f) || (along > contactRadius))
                    {
                        continue;
                    }
                    float near_1 = 1.0f - (along / contactRadius);
                    best_1 = max(best_1, (height / ((height + (0.5f * along)) + 2.0f)) * near_1);
                }
                covered += best_1;
            }
            contact = 1.0f - ((ambient_contact.y * onGround) * clamp((covered / 8.0f) * 4.0f, 0.0f, 1.0f));
        }
    }
    float nUp = dot(nSurf, float3(0.0f, -0.866025388240814208984375f, 0.5f));
    float nToward = dot(nSurf, float3(0.0f, 0.5f, 0.866025388240814208984375f));
    float nRight = nSurf.x;
    float3 nLot = float3((nToward + nRight) * 0.707106769084930419921875f, (nToward - nRight) * 0.707106769084930419921875f, nUp);
    float2 _14878;
    if (length(nLot.xy) > 0.1500000059604644775390625f)
    {
        _14878 = normalize(nLot.xy);
    }
    else
    {
        _14878 = 0.0f.xx;
    }
    float2 horizN = _14878;
    float isVertical = 0.0f;
    float3 hereSurf = here;
    if (worldSpaceAO)
    {
        if (archWallMatch > 0.001000000047497451305389404296875f)
        {
            isVertical = ((archWallMatch * (1.0f - onFlatFloor)) * (1.0f - roofCalm)) * (1.0f - onDynamicSim);
            hereSurf = lerp(here, matchedWallPos, archWallMatch.xxx);
            horizN = matchedWallN;
            float3 wallViewN = normalize((float3(0.0f, 0.5f, 0.866025388240814208984375f) * ((matchedWallN.x + matchedWallN.y) * 0.707106769084930419921875f)) + float3((matchedWallN.x - matchedWallN.y) * 0.707106769084930419921875f, 0.0f, 0.0f));
            nSurf = normalize(lerp(nSurf, wallViewN, archWallMatch.xxx));
            normal = normalize(lerp(normal, normalize(lerp(wallViewN, float3(0.0f, 0.0f, 1.0f), 0.25f.xxx)), archWallMatch.xxx));
            nUp = dot(nSurf, float3(0.0f, -0.866025388240814208984375f, 0.5f));
            nLot = float3(matchedWallN, 0.0f);
        }
    }
    else
    {
        isVertical = ((((1.0f - onFlatFloor) * (1.0f - smoothstep(0.2199999988079071044921875f, 0.4199999868869781494140625f, abs(nUp)))) * (1.0f - roofCalm)) * (1.0f - smoothstep(2.5f, 4.5f, gradJump))) * (1.0f - onDynamicSim);
    }
    if (onDynamicSim > 0.00999999977648258209228515625f)
    {
        occlusion = lerp(occlusion, 1.0f - ((1.0f - occlusion) * 0.20000000298023223876953125f), onDynamicSim);
    }
    float inside = 0.0f;
    if (ambient_sunLot.w > 0.0f)
    {
        float2 insideOffset = horizN * (0.25f * isVertical);
        float3 param_81 = hereSurf + float3(insideOffset, 0.0f);
        inside = indoors(param_81);
    }
    float2 param_82 = hereSurf.xy;
    float param_83 = hereSurf.z;
    float hereRelZ = hereSurf.z - terrainBaseAt(param_82, param_83);
    float vertSkyLift = 1.0f;
    bool _15018 = ((isVertical > 0.00999999977648258209228515625f) && (!onSnow)) && (onDynamicSim < 0.5f);
    bool _15024;
    if (_15018)
    {
        _15024 = ambient_params.y > 0.001000000047497451305389404296875f;
    }
    else
    {
        _15024 = _15018;
    }
    if (_15024)
    {
        float3 _15034;
        if ((centre.w < 0.25f) && (!worldSpaceAO))
        {
            float2 param_84 = p.xy;
            float param_85 = pSmooth.z / 27.7128124237060546875f;
            bool param_86 = false;
            float2 param_87 = ambient_frame.xy;
            _15034 = lotPoint(param_84, param_85, param_86, param_87);
        }
        else
        {
            _15034 = hereSurf;
        }
        float3 hereWall = _15034;
        float2 param_88 = hereWall.xy;
        float param_89 = hereWall.z;
        float wallRelZ = hereWall.z - terrainBaseAt(param_88, param_89);
        float aoStr = clamp(ambient_params.y, 0.0f, 1.0f) * isVertical;
        float zWall = max(0.0f, wallRelZ);
        float storyIdx = floor(max(0.0f, wallRelZ + 0.0500000007450580596923828125f) / 2.9500000476837158203125f);
        float storyRelZ = max(0.0f, wallRelZ - (storyIdx * 2.9500000476837158203125f));
        float zNorm = zWall / 2.9500000476837158203125f;
        float ramp = zNorm / (0.699999988079071044921875f + zNorm);
        float rawVertGrad = lerp(0.540000021457672119140625f, 1.2000000476837158203125f, ramp);
        vertSkyLift = lerp(1.0f, rawVertGrad, aoStr);
        float groundCrease = exp((-zWall) / 0.10999999940395355224609375f) * (1.0f - smoothstep(0.2599999904632568359375f, 0.519999980926513671875f, zWall));
        float upperFloorCrease = ((step(0.5f, storyIdx) * inside) * exp((-storyRelZ) / 0.0900000035762786865234375f)) * (1.0f - smoothstep(0.20000000298023223876953125f, 0.4199999868869781494140625f, storyRelZ));
        float baseAO = 1.0f - (aoStr * clamp((0.2199999988079071044921875f * groundCrease) + (0.14000000059604644775390625f * upperFloorCrease), 0.0f, 0.319999992847442626953125f));
        float _15134;
        if (worldSpaceAO)
        {
            float3 param_90 = hereWall;
            float2 param_91 = horizN;
            _15134 = wallCornerAO(param_90, param_91);
        }
        else
        {
            _15134 = 0.0f;
        }
        float cornerOcc = _15134;
        float cornerAO = 1.0f - ((0.3400000035762786865234375f * aoStr) * cornerOcc);
        float wallFloorZ = (hereWall.z - wallRelZ) + (storyIdx * 2.9500000476837158203125f);
        float _15162;
        if (hasVoxels && worldSpaceAO)
        {
            float3 param_92 = hereWall;
            float2 param_93 = horizN;
            float param_94 = wallFloorZ;
            int2 param_95 = vSize;
            int param_96 = vHalfH;
            float param_97 = vTopMarginHalf;
            int2 param_98 = vSliceMax;
            float2 param_99 = lotSz;
            _15162 = voxelWallAO(param_92, param_93, param_94, param_95, param_96, param_97, param_98, param_99) * (1.0f - (0.7200000286102294921875f * cornerOcc));
        }
        else
        {
            _15162 = 0.0f;
        }
        float staticWallOcc = _15162;
        float _15190;
        if (worldSpaceAO)
        {
            float3 param_100 = hereWall;
            float2 param_101 = horizN;
            _15190 = simWallProximityAO(param_100, param_101) * (1.0f - (0.64999997615814208984375f * cornerOcc));
        }
        else
        {
            _15190 = 0.0f;
        }
        float simWallOcc = _15190;
        float combinedWallOcc = max(staticWallOcc, simWallOcc);
        float vWallOcc = staticWallOcc + ((combinedWallOcc - staticWallOcc) * 0.5f);
        float vWallAO = 1.0f - ((0.439999997615814208984375f * aoStr) * vWallOcc);
        occlusion = lerp(occlusion, 1.0f, (0.7200000286102294921875f * isVertical) * cornerOcc);
        occlusion = max(((occlusion * baseAO) * cornerAO) * vWallAO, 0.2199999988079071044921875f);
    }
    float isObjectSprite = (((float(centre.w < 0.25f) * (1.0f - onFlatFloor)) * (1.0f - isVertical)) * (1.0f - roofCalm)) * (1.0f - onDynamicSim);
    bool _15258 = ((!onSnow) && (isObjectSprite > 0.00999999977648258209228515625f)) && worldSpaceAO;
    bool _15264;
    if (_15258)
    {
        _15264 = ambient_params.y > 0.001000000047497451305389404296875f;
    }
    else
    {
        _15264 = _15258;
    }
    if (_15264)
    {
        float aoParam = clamp(ambient_params.y, 0.0f, 1.0f);
        uint _15275_dummy_parameter;
        float _15278;
        if (int2(spvTextureSize(objectAoMap, uint(0), _15275_dummy_parameter)).x > 1)
        {
            _15278 = (1.0f - objectAoMap.Load(int3(int2(gl_FragCoord.xy), 0)).x) * isObjectSprite;
        }
        else
        {
            _15278 = 0.0f;
        }
        float creviceOcc = _15278;
        float2 fineScene = (pixel - ambient_view.xy) / max(scale, 0.25f).xx;
        float2 param_102 = fineScene;
        float param_103 = pSmooth.z / 27.7128124237060546875f;
        bool param_104 = false;
        float2 param_105 = ambient_frame.xy;
        float3 hereObj = lotPoint(param_102, param_103, param_104, param_105);
        float2 param_106 = hereObj.xy;
        float param_107 = hereObj.z;
        float hereObjRelZ = hereObj.z - terrainBaseAt(param_106, param_107);
        float zProp = max(0.0f, hereObjRelZ);
        float propNorm = zProp / 2.9500000476837158203125f;
        float propGrad = lerp(0.939999997615814208984375f, 1.019999980926513671875f, propNorm / (0.550000011920928955078125f + propNorm));
        vertSkyLift *= lerp(1.0f, propGrad, aoParam * isObjectSprite);
        float storySpriteZ = max(0.0f, hereObjRelZ - (floor(max(0.0f, hereObjRelZ + 0.0500000007450580596923828125f) / 2.9500000476837158203125f) * 2.9500000476837158203125f));
        int spriteRow = clamp(int(floor((hereObjRelZ + 0.1500000059604644775390625f) / 2.9500000476837158203125f)), 0, storiesCount - 1);
        float worldSpriteOcc = 0.0f;
        if (storySpriteZ < 0.2800000011920928955078125f)
        {
            float selfBase = 0.60000002384185791015625f;
            bool _15378;
            if (hasVoxels)
            {
                _15378 = all(bool2(hereObj.xy.x >= 0.0f.xx.x, hereObj.xy.y >= 0.0f.xx.y));
            }
            else
            {
                _15378 = hasVoxels;
            }
            bool _15386;
            if (_15378)
            {
                _15386 = all(bool2(hereObj.xy.x < lotSz.x, hereObj.xy.y < lotSz.y));
            }
            else
            {
                _15386 = _15378;
            }
            if (_15386)
            {
                float2 param_108 = hereObj.xy;
                int param_109 = spriteRow;
                int2 param_110 = vSize;
                float3 selfGround = sampleBakedGroundAO(param_108, param_109, param_110);
                selfBase = clamp((0.23999999463558197021484375f + (selfGround.x * 0.579999983310699462890625f)) + (selfGround.y * 0.36000001430511474609375f), 0.0f, 1.0f);
            }
            float rootFade = 1.0f - smoothstep(0.0199999995529651641845703125f, 0.2599999904632568359375f, storySpriteZ);
            worldSpriteOcc += ((0.25f * selfBase) * rootFade);
        }
        float3 param_111 = hereObj;
        int param_112 = spriteRow;
        float param_113 = storySpriteZ;
        float wallCrevice = spriteWallProximityAO(param_111, param_112, param_113) * (1.0f - smoothstep(2.599999904632568359375f, 2.9500000476837158203125f, storySpriteZ));
        worldSpriteOcc += (0.25f * wallCrevice);
        worldSpriteOcc = clamp(worldSpriteOcc, 0.0f, 0.439999997615814208984375f) * isObjectSprite;
        float combinedObjOcc = 1.0f - ((1.0f - creviceOcc) * (1.0f - (worldSpriteOcc * (1.0f - (0.449999988079071044921875f * creviceOcc)))));
        occlusion = max(occlusion * (1.0f - (aoParam * combinedObjOcc)), 0.2199999988079071044921875f);
    }
    float lit = 1.0f;
    float litColumn = 1.0f;
    float litShell = 1.0f;
    float window = 0.0f;
    bool _15461 = ambient_sunLot.w > 0.0f;
    bool _15467;
    if (_15461)
    {
        _15467 = ambient_params.z > 0.001000000047497451305389404296875f;
    }
    else
    {
        _15467 = _15461;
    }
    bool _15476;
    if (_15467)
    {
        uint _15473_dummy_parameter;
        _15476 = int2(spvTextureSize(sunShadowMap, uint(0), _15473_dummy_parameter)).x > 1;
    }
    else
    {
        _15476 = _15467;
    }
    if (_15476)
    {
        float4 sunTap = sunShadowMap.Load(int3(int2(gl_FragCoord.xy), 0));
        lit = sunTap.x;
        window = sunTap.y;
        litColumn = sunTap.z;
        litShell = sunTap.w;
    }
    float shadowStr = clamp(((ambient_params.z * lerp(1.0f, 0.680000007152557373046875f, inside)) * (1.0f + ((0.2800000011920928955078125f * isVertical) * (1.0f - (0.550000011920928955078125f * inside))))) * lerp(1.0f, 0.7200000286102294921875f, roofCalm), 0.0f, 0.85000002384185791015625f);
    float shadow = lerp(1.0f, lit, shadowStr);
    float3 lampLight = 0.0f.xxx;
    float3 fireLight = 0.0f.xxx;
    float maxNearBulb = 0.0f;
    int lampCount = int(ambient_lamp.x);
    float reach = ambient_lamp.y;
    bool sides = ambient_sunLot.w > 0.0f;
    float tFire = ambient_weather.z;
    float3 pLamp = float3(p.xy, ((here.x + here.y) + (0.800000011920928955078125f * here.z)) * 27.7128124237060546875f);
    float3 spriteLampNormal = normalize(lerp(nSurf, float3(0.0f, 0.0f, 1.0f), max(lerp(0.36000001430511474609375f, 0.85000002384185791015625f, onDynamicSim), 0.7799999713897705078125f * isObjectSprite).xxx));
    float3 _15563;
    if (centre.w > 0.25f)
    {
        _15563 = nSurf;
    }
    else
    {
        _15563 = normalize(lerp(spriteLampNormal, nSurf, onLevel2Floor.xxx));
    }
    float3 lampNormal = _15563;
    float fireGainEst = ambient_lamp.z * lerp(2.349999904632568359375f, 1.14999997615814208984375f, smoothstep(0.3499999940395355224609375f, 1.35000002384185791015625f, ambient_lamp.z));
    bool _15585 = lampCount > 0;
    bool _15598;
    if (_15585)
    {
        bool _15590 = ambient_lamp.z > 0.001000000047497451305389404296875f;
        bool _15597;
        if (!_15590)
        {
            _15597 = ambient_extent.z > 5.5f;
        }
        else
        {
            _15597 = _15590;
        }
        _15598 = _15597;
    }
    else
    {
        _15598 = _15585;
    }
    if (_15598)
    {
        float _15692;
        float _15748;
        float _15789;
        for (int index = 0; index < 16; index++)
        {
            if (index >= lampCount)
            {
                break;
            }
            float4 lamp = ambient_lamps[index];
            bool isFire = lamp.w < 0.0f;
            float strength = abs(lamp.w);
            float3 toLamp = float3(lamp.xy, lamp.z * 27.7128124237060546875f) - pLamp;
            float _distance = length(toLamp);
            float flicker01 = 0.5f;
            float flicker = 1.0f;
            if (isFire)
            {
                float phase = dot(lamp.xy, float2(0.037000000476837158203125f, 0.0529999993741512298583984375f));
                float wave = ((0.5f * sin((tFire * 5.69999980926513671875f) + phase)) + (0.319999992847442626953125f * sin(((tFire * 11.30000019073486328125f) + (phase * 1.7000000476837158203125f)) + 1.10000002384185791015625f))) + (0.180000007152557373046875f * sin(((tFire * 19.1000003814697265625f) + (phase * 2.2999999523162841796875f)) + 2.400000095367431640625f));
                flicker01 = clamp(0.5f + (0.5f * wave), 0.0f, 1.0f);
                flicker = 0.839999973773956298828125f + (0.300000011920928955078125f * flicker01);
            }
            if (isFire)
            {
                _15692 = reach * (1.41999995708465576171875f + (0.07999999821186065673828125f * flicker01));
            }
            else
            {
                _15692 = reach * 1.35000002384185791015625f;
            }
            float lampReach = _15692;
            if (_distance >= lampReach)
            {
                continue;
            }
            float3 direction_1 = toLamp / max(_distance, 9.9999997473787516355514526367188e-05f).xxx;
            float normD = clamp(_distance / max(lampReach, 9.9999997473787516355514526367188e-05f), 0.0f, 1.0f);
            float win = clamp(1.0f - (normD * normD), 0.0f, 1.0f);
            float falloff = (1.12000000476837158203125f * (win * win)) / (1.0f + ((11.0f * normD) * normD));
            float nearBulb = 1.0f - smoothstep(14.0f, 34.0f, _distance);
            if (isFire)
            {
                _15748 = clamp((dot(lampNormal, direction_1) * 0.64999997615814208984375f) + 0.3499999940395355224609375f, 0.0f, 1.0f);
            }
            else
            {
                _15748 = clamp((dot(lampNormal, direction_1) * 0.7200000286102294921875f) + 0.2800000011920928955078125f, 0.0f, 1.0f);
            }
            float facing = _15748;
            facing = lerp(facing, 1.0f, nearBulb);
            float rawContrib = ((strength * flicker) * falloff) * facing;
            if (rawContrib < 0.00120000005699694156646728515625f)
            {
                continue;
            }
            bool _15784 = ambient_extent.z < 0.5f;
            bool _15800;
            if (_15784)
            {
                if (isFire)
                {
                    _15789 = fireGainEst;
                }
                else
                {
                    _15789 = ambient_lamp.z;
                }
                _15800 = (rawContrib * _15789) < 0.0005000000237487256526947021484375f;
            }
            else
            {
                _15800 = _15784;
            }
            if (_15800)
            {
                continue;
            }
            float3 lampLot = 0.0f.xxx;
            float sameSide = 1.0f;
            if (sides)
            {
                float2 param_114 = lamp.xy;
                float param_115 = lamp.z;
                bool param_116 = false;
                float2 param_117 = ambient_frame.xy;
                lampLot = lotPoint(param_114, param_115, param_116, param_117);
                float3 param_118 = lampLot;
                bool _15824 = indoors(param_118) > 0.25f;
                bool _15844;
                if (_15824)
                {
                    bool _15828 = roofCalm > 0.20000000298023223876953125f;
                    bool _15843;
                    if (!_15828)
                    {
                        bool _15833 = inside < 0.25f;
                        bool _15842;
                        if (_15833)
                        {
                            _15842 = hereSurf.z > (lampLot.z + 1.0f);
                        }
                        else
                        {
                            _15842 = _15833;
                        }
                        _15843 = _15842;
                    }
                    else
                    {
                        _15843 = _15828;
                    }
                    _15844 = _15843;
                }
                else
                {
                    _15844 = _15824;
                }
                if (_15844)
                {
                    continue;
                }
                float3 param_119 = hereSurf;
                float3 param_120 = lampLot;
                float param_121 = onFlatFloor;
                sameSide = lampFloorVis(param_119, param_120, param_121);
                if (sameSide <= 0.00999999977648258209228515625f)
                {
                    continue;
                }
                float3 param_122 = hereSurf;
                float3 param_123 = lampLot;
                float param_124 = onFlatFloor;
                float2 param_125 = horizN;
                sameSide *= lampWallVis(param_122, param_123, param_124, param_125);
                if (sameSide <= 0.00999999977648258209228515625f)
                {
                    continue;
                }
            }
            float contrib = rawContrib * sameSide;
            if (contrib < 0.00120000005699694156646728515625f)
            {
                continue;
            }
            falloff *= smoothstep(0.00120000005699694156646728515625f, 0.0035000001080334186553955078125f, contrib);
            maxNearBulb = max(maxNearBulb, nearBulb * clamp((strength * falloff) * sameSide, 0.0f, 1.0f));
            float3 param_126 = hereSurf;
            float3 param_127 = lampLot;
            float param_128 = onFlatFloor;
            float param_129 = isVertical;
            float param_130 = nUp;
            float2 param_131 = lerp(horizN, 0.0f.xx, onDynamicSim.xx);
            bool param_132 = isFire;
            float param_133 = onDynamicSim;
            float open = lampMarch(param_126, param_127, param_128, param_129, param_130, param_131, param_132, param_133);
            if (isFire)
            {
                float3 fireTint = lerp(float3(1.0f, 0.23999999463558197021484375f, 0.02999999932944774627685546875f), float3(1.0f, 0.4199999868869781494140625f, 0.07999999821186065673828125f), flicker01.xxx);
                fireLight += (fireTint * (((((strength * flicker) * falloff) * facing) * open) * sameSide));
            }
            else
            {
                float3 coreLampCol = lerp(float3(1.08000004291534423828125f, 0.980000019073486328125f, 0.86000001430511474609375f), float3(1.0f, 0.819999992847442626953125f, 0.579999983310699462890625f), smoothstep(0.07999999821186065673828125f, 0.64999997615814208984375f, normD).xxx);
                lampLight += (coreLampCol * ((((strength * falloff) * facing) * open) * sameSide));
            }
        }
    }
    float nightFactor = clamp(ambient_weather.w, 0.0f, 1.0f);
    float lowSun = 1.0f - smoothstep(0.119999997317790985107421875f, 0.519999980926513671875f, ambient_sunLot.z);
    float _15984;
    if (ambient_tone.w >= 0.0f)
    {
        _15984 = clamp(ambient_tone.w, 0.0f, 1.0f);
    }
    else
    {
        _15984 = 0.5f + (0.449999988079071044921875f * lowSun);
    }
    float dayProgress = _15984;
    float param_134 = dayProgress;
    float3 param_135;
    float3 param_136;
    float3 param_137;
    dayPalette(param_134, param_135, param_136, param_137);
    float3 warmSun = param_135;
    float3 coolShade = param_136;
    float3 dayWindowColor = param_137;
    float3 moonWindowColor = float3(0.680000007152557373046875f, 0.819999992847442626953125f, 1.17999994754791259765625f);
    float3 windowColor = lerp(dayWindowColor, moonWindowColor, smoothstep(0.550000011920928955078125f, 0.89999997615814208984375f, nightFactor).xxx);
    float fireBoost = lerp(2.349999904632568359375f, 1.14999997615814208984375f, smoothstep(0.3499999940395355224609375f, 1.35000002384185791015625f, ambient_lamp.z));
    float3 lamps = lampLight * ambient_lamp.z;
    float3 fires = fireLight * (ambient_lamp.z * fireBoost);
    float firePeak = max(fires.x, max(fires.y, fires.z));
    if (firePeak > 1.35000002384185791015625f)
    {
        float compressed = 1.35000002384185791015625f + ((firePeak - 1.35000002384185791015625f) / (1.0f + ((firePeak - 1.35000002384185791015625f) * 1.60000002384185791015625f)));
        fires *= (compressed / firePeak);
    }
    float3 totalLamps = lamps + fires;
    float outdoor = 1.0f - inside;
    float sunWeight = lerp(1.0f, 0.699999988079071044921875f, inside);
    float3 sunViewDir = normalize(ambient_light.xyz + float3(0.0f, 0.0f, 9.9999997473787516355514526367188e-05f));
    float keyWrap = dot(normal, sunViewDir);
    float _16083;
    if (hasObjectGTAO)
    {
        _16083 = lerp(1.0f, smoothstep(-0.4199999868869781494140625f, 0.519999980926513671875f, dot(bentNormal, sunViewDir)), 0.4199999868869781494140625f * isObjectSprite);
    }
    else
    {
        _16083 = 1.0f;
    }
    float bentSunOcc = _16083;
    float shadowActive = clamp(ambient_params.z * 1.7999999523162841796875f, 0.0f, 1.0f) * (1.0f - (0.800000011920928955078125f * nightFactor));
    float dirShade = 1.0f + ((((((((keyWrap * 0.20000000298023223876953125f) - 0.039999999105930328369140625f) * lerp(1.0f, 0.550000011920928955078125f, inside)) * lit) * shadowActive) * (1.0f - (0.449999988079071044921875f * onFlatFloor))) * (1.0f - onDynamicSim)) * (1.0f - (0.87999999523162841796875f * isObjectSprite)));
    dirShade *= lerp(1.0f, bentSunOcc, shadowActive * lit);
    float deBakeWeight = smoothstep(0.0199999995529651641845703125f, 0.100000001490116119384765625f, ambient_params.z) * (1.0f - (0.85000002384185791015625f * nightFactor));
    float wallDeBake = exp((((-0.4199999868869781494140625f) * clamp(nSurf.x, -0.699999988079071044921875f, 0.699999988079071044921875f)) * isVertical) * deBakeWeight);
    dirShade *= wallDeBake;
    float sunBloom = 1.0f + ((((0.119999997317790985107421875f * (1.0f - nightFactor)) * lit) * sunWeight) * shadowActive);
    float bentUp = clamp((dot(lerp(bentNormal, float3(0.0f, -0.866025388240814208984375f, 0.5f), (0.5f * isObjectSprite).xxx), float3(0.0f, -0.866025388240814208984375f, 0.5f)) * 0.5f) + 0.5f, 0.0f, 1.0f);
    float3 skyFill = float3(0.839999973773956298828125f, 0.930000007152557373046875f, 1.13999998569488525390625f);
    float3 groundBounce = float3(1.12000000476837158203125f, 1.0299999713897705078125f, 0.86000001430511474609375f);
    float3 hemiGI = lerp(groundBounce, skyFill, bentUp.xxx);
    hemiGI /= dot(hemiGI, float3(0.2125999927520751953125f, 0.715200006961822509765625f, 0.072200000286102294921875f)).xxx;
    float giStrength = (((((1.0f - nightFactor) * (1.0f - (lit * 0.550000011920928955078125f))) * lerp(0.319999992847442626953125f, 0.1599999964237213134765625f, inside)) * (1.0f - (0.64999997615814208984375f * onFlatFloor))) * (1.0f - (0.75f * isVertical))) * (1.0f - (0.699999988079071044921875f * isObjectSprite));
    float3 bounceAlbedo = 0.2800000011920928955078125f.xxx;
    bool hasSceneAlbedo = false;
    bool _16224 = !onSnow;
    bool _16233;
    if (_16224)
    {
        uint _16230_dummy_parameter;
        _16233 = int2(spvTextureSize(sceneColorMap, uint(0), _16230_dummy_parameter)).x > 1;
    }
    else
    {
        _16233 = _16224;
    }
    if (_16233)
    {
        float4 baseCol = sceneColorMap.Load(int3(fullPx, 0));
        if (baseCol.w > 0.0199999995529651641845703125f)
        {
            float3 rawAlb = clamp(baseCol.xyz, 0.02999999932944774627685546875f.xxx, 0.87999999523162841796875f.xxx);
            float rawLum = max(dot(rawAlb, float3(0.2125999927520751953125f, 0.715200006961822509765625f, 0.072200000286102294921875f)), 9.9999997473787516355514526367188e-05f);
            bounceAlbedo = clamp(rawAlb * (lerp(0.3400000035762786865234375f, rawLum, 0.4600000083446502685546875f) / rawLum), 0.0500000007450580596923828125f.xxx, 0.7599999904632568359375f.xxx);
            hasSceneAlbedo = true;
        }
    }
    float3 _16274;
    if (((!onSnow) && hasSceneAlbedo) && (occlusion < 0.999000012874603271484375f))
    {
        float param_138 = occlusion;
        float3 param_139 = bounceAlbedo;
        _16274 = lerp(occlusion.xxx, multiBounceAO(param_138, param_139), lerp(0.63999998569488525390625f, 0.2599999904632568359375f, isObjectSprite).xxx);
    }
    else
    {
        _16274 = occlusion.xxx;
    }
    float3 mbOcc = _16274;
    bool _16297 = (!onSnow) && worldSpaceAO;
    bool _16303;
    if (_16297)
    {
        _16303 = ambient_params.y > 0.001000000047497451305389404296875f;
    }
    else
    {
        _16303 = _16297;
    }
    float3 _16304;
    if (_16303)
    {
        float3 param_140 = hereSurf;
        float2 param_141 = horizN;
        float2 param_142 = nLot.xy;
        float param_143 = isVertical;
        float param_144 = onFlatFloor;
        float param_145 = onDynamicSim;
        int param_146 = storiesCount;
        _16304 = gatherRoomBounceGI(param_140, param_141, param_142, param_143, param_144, param_145, param_146);
    }
    else
    {
        _16304 = 0.0f.xxx;
    }
    float3 roomBounceGI = _16304;
    float bounceShadeMask = (1.0f - ((0.680000007152557373046875f * lit) * clamp(shadowStr * 1.60000002384185791015625f, 0.0f, 1.0f))) * lerp(0.2199999988079071044921875f, 1.0f, inside);
    float3 giTerm = (roomBounceGI * ((0.300000011920928955078125f * clamp(ambient_params.y, 0.0f, 1.2000000476837158203125f)) * bounceShadeMask)) * lerp(1.0f.xxx, mbOcc, 0.449999988079071044921875f.xxx);
    float effVertGrad = lerp(lerp(vertSkyLift, lerp(vertSkyLift, 1.0299999713897705078125f, 0.2199999988079071044921875f), lit * shadowActive), 1.0f, 0.64999997615814208984375f * maxNearBulb);
    float3 envBase = lerp(1.0f.xxx, hemiGI, giStrength.xxx) * (((dirShade * effVertGrad) * sunBloom) * ambient_lamp.w);
    float3 skyTerm = envBase * (1.0f - shadowStr);
    float3 sunTerm = (envBase * (shadowStr * lit)) + (windowColor * ((0.2199999988079071044921875f * ambient_contact.z) * window));
    float3 ambOcc = lerp(mbOcc * contact, 1.0f.xxx, maxNearBulb.xxx);
    float sunOccCouple = max(lerp(0.07999999821186065673828125f, 0.37999999523162841796875f, isVertical), 0.680000007152557373046875f * isObjectSprite);
    float3 sunMicroOcc = lerp(lerp(1.0f.xxx, mbOcc, sunOccCouple.xxx) * lerp(1.0f, contact, 0.2599999904632568359375f), 1.0f.xxx, maxNearBulb.xxx);
    float3 lampOcc = lerp(lerp(1.0f.xxx, mbOcc, 0.519999980926513671875f.xxx) * lerp(1.0f, contact, 0.579999983310699462890625f), 1.0f.xxx, maxNearBulb.xxx);
    float3 light = (((ambOcc * skyTerm) + (sunMicroOcc * sunTerm)) + (lampOcc * totalLamps)) + giTerm;
    float daylight = 1.0f - nightFactor;
    float3 sunTint = lerp(coolShade, warmSun, lit.xxx);
    sunTint /= dot(sunTint, float3(0.2125999927520751953125f, 0.715200006961822509765625f, 0.072200000286102294921875f)).xxx;
    float fireShare = dot(fires, float3(0.2125999927520751953125f, 0.715200006961822509765625f, 0.072200000286102294921875f)) / ((ambient_lamp.w + dot(fires, float3(0.2125999927520751953125f, 0.715200006961822509765625f, 0.072200000286102294921875f))) + 9.9999997473787516355514526367188e-05f);
    float3 tint = lerp(1.0f.xxx, sunTint, (((clamp(ambient_tone.x, 0.0f, 1.35000002384185791015625f) * daylight) * lerp(1.0f, 0.64999997615814208984375f, inside)) * (1.0f - (0.85000002384185791015625f * fireShare))).xxx);
    float _16485;
    if (dayProgress < 0.5f)
    {
        _16485 = smoothstep(0.550000011920928955078125f, 0.800000011920928955078125f, nightFactor) * (1.0f - smoothstep(0.85000002384185791015625f, 0.980000019073486328125f, nightFactor));
    }
    else
    {
        _16485 = smoothstep(0.2800000011920928955078125f, 0.579999983310699462890625f, nightFactor) * (1.0f - smoothstep(0.7200000286102294921875f, 0.959999978542327880859375f, nightFactor));
    }
    float twilight = _16485;
    float3 blueHour = float3(0.863165557384490966796875f, 0.99945485591888427734375f, 1.40832269191741943359375f);
    float lampShare = dot(totalLamps, float3(0.2125999927520751953125f, 0.715200006961822509765625f, 0.072200000286102294921875f)) / ((ambient_lamp.w + dot(totalLamps, float3(0.2125999927520751953125f, 0.715200006961822509765625f, 0.072200000286102294921875f))) + 9.9999997473787516355514526367188e-05f);
    tint = lerp(tint, blueHour, ((((twilight * lerp(1.0f, 0.3499999940395355224609375f, inside)) * ambient_tone.x) * 0.699999988079071044921875f) * (1.0f - lampShare)).xxx);
    float3 moonLit = float3(0.63999998569488525390625f, 0.819999992847442626953125f, 1.37999999523162841796875f);
    float3 moonShade = float3(0.540000021457672119140625f, 0.7200000286102294921875f, 1.440000057220458984375f);
    float3 moon = lerp(moonShade, moonLit, lit.xxx);
    tint = lerp(tint, moon, (((nightFactor * lerp(1.0f, 0.4199999868869781494140625f, inside)) * 0.87999999523162841796875f) * (1.0f - lampShare)).xxx);
    light *= tint;
    bool _16560 = nightFactor > 0.0500000007450580596923828125f;
    bool _16566;
    if (_16560)
    {
        _16566 = ambient_sunLot.w > 0.0f;
    }
    else
    {
        _16566 = _16560;
    }
    bool _16572;
    if (_16566)
    {
        _16572 = centre.w > 0.25f;
    }
    else
    {
        _16572 = _16566;
    }
    if (_16572)
    {
        float3 param_147 = here;
        float param_148 = onGround;
        float2 spill = windowSpillInfo(param_147, param_148);
        float3 spillColor = lerp(float3(1.0f, 0.819999992847442626953125f, 0.579999983310699462890625f), float3(1.0f, 0.3400000035762786865234375f, 0.0500000007450580596923828125f), spill.y.xxx);
        light += (spillColor * (((occlusion * 0.699999988079071044921875f) * nightFactor) * spill.x));
    }
    bool _16600 = ambient_weather.x > 0.60000002384185791015625f;
    bool _16607;
    if (!_16600)
    {
        _16607 = ambient_skyExtra.z > 0.5f;
    }
    else
    {
        _16607 = _16600;
    }
    bool _16613;
    if (_16607)
    {
        _16613 = ambient_skyExtra.y < 0.5f;
    }
    else
    {
        _16613 = _16607;
    }
    if (_16613)
    {
        float lSlot = floor(ambient_weather.z / 7.0f);
        float _16625;
        if (ambient_skyExtra.z > 0.5f)
        {
            _16625 = 0.550000011920928955078125f;
        }
        else
        {
            _16625 = (ambient_weather.x - 0.60000002384185791015625f) * 1.60000002384185791015625f;
        }
        float lChance = _16625;
        float2 param_149 = float2(lSlot, 3.0f);
        float lStrikes = step(hash12(param_149), lChance);
        float2 param_150 = float2(lSlot, 7.0f);
        float lDt = ((ambient_weather.z - (lSlot * 7.0f)) - 1.0f) - (4.0f * hash12(param_150));
        float _16657;
        if (lDt < 0.0f)
        {
            _16657 = 0.0f;
        }
        else
        {
            float _16667;
            if (lDt < 0.180000007152557373046875f)
            {
                _16667 = 0.0f;
            }
            else
            {
                _16667 = 0.699999988079071044921875f * exp((-(lDt - 0.180000007152557373046875f)) * 9.0f);
            }
            _16657 = exp((-lDt) * 10.0f) + _16667;
        }
        float lFlash = _16657;
        lFlash = clamp(lFlash * lStrikes, 0.0f, 1.0f);
        light += ((float3(0.85000002384185791015625f, 0.949999988079071044921875f, 1.25f) * occlusion) * ((lFlash * 0.75f) * outdoor));
    }
    float _16699;
    if (ambient_skyExtra.x > 0.5f)
    {
        _16699 = 0.0f;
    }
    else
    {
        _16699 = ambient_weather.y * outdoor;
    }
    float rawWet = _16699;
    float3 param_151 = here;
    float wet = rawWet * architecturalExposure(param_151);
    float standing = 0.0f;
    if (rawWet > 0.0f)
    {
        bool _16722 = centre.w < 0.25f;
        bool _16728;
        if (_16722)
        {
            _16728 = ambient_sunLot.w > 0.0f;
        }
        else
        {
            _16728 = _16722;
        }
        bool _16740;
        if (_16728)
        {
            float2 param_152 = pixel;
            float3 param_153 = p;
            float3 param_154 = here;
            float3 param_155 = nSurf;
            _16740 = isRainRoofPixel(param_152, param_153, param_154, param_155);
        }
        else
        {
            _16740 = _16728;
        }
        bool onRoof = _16740;
        if (onRoof)
        {
            float3 param_156 = here + float3(0.0f, 0.0f, 0.449999988079071044921875f);
            float roofWet = rawWet * architecturalExposure(param_156);
            float2 param_157 = here.xy;
            float2 source = lotSource(param_157);
            float2 a = mul(source, float2x2(float2(0.800000011920928955078125f, 0.60000002384185791015625f), float2(-0.60000002384185791015625f, 0.800000011920928955078125f)));
            float2 b = mul(source, float2x2(float2(0.2800000011920928955078125f, -0.959999978542327880859375f), float2(0.959999978542327880859375f, 0.2800000011920928955078125f)));
            float2 param_158 = (a / 1.89999997615814208984375f.xx) + 5.30000019073486328125f.xx;
            float2 param_159 = (b / 0.85000002384185791015625f.xx) + 19.700000762939453125f.xx;
            float2 param_160 = float2((source.x * 2.599999904632568359375f) + (here.z * 0.4000000059604644775390625f), (source.y * 2.599999904632568359375f) - (here.z * 0.4000000059604644775390625f));
            float roofField = ((0.550000011920928955078125f * smoothNoise(param_158)) + (0.300000011920928955078125f * smoothNoise(param_159))) + (0.1500000059604644775390625f * smoothNoise(param_160));
            float spread = smoothstep(0.07999999821186065673828125f, 0.819999992847442626953125f, roofWet);
            float roofPatch = smoothstep(lerp(0.62000000476837158203125f, 0.07999999821186065673828125f, spread), lerp(0.800000011920928955078125f, 0.3400000035762786865234375f, spread), roofField) * smoothstep(0.0500000007450580596923828125f, 0.2599999904632568359375f, roofWet);
            float roofFull = smoothstep(0.449999988079071044921875f, 0.87999999523162841796875f, roofWet);
            float roofSoak = max(roofPatch, roofFull * (0.800000011920928955078125f + (0.20000000298023223876953125f * smoothstep(0.20000000298023223876953125f, 0.800000011920928955078125f, roofField))));
            float3 roofTint = lerp(float3(0.62000000476837158203125f, 0.64999997615814208984375f, 0.699999988079071044921875f), float3(0.5f, 0.540000021457672119140625f, 0.60000002384185791015625f), ((roofFull * 0.64999997615814208984375f) + (smoothstep(0.449999988079071044921875f, 0.85000002384185791015625f, roofField) * 0.3499999940395355224609375f)).xxx);
            light *= lerp(1.0f.xxx, roofTint, roofSoak.xxx);
            standing = clamp(roofSoak * lerp(0.3499999940395355224609375f, 0.7200000286102294921875f, smoothstep(0.3499999940395355224609375f, 0.800000011920928955078125f, roofField)), 0.0f, 0.7799999713897705078125f);
            if ((ambient_weather.x > 0.0f) && (roofSoak > 0.20000000298023223876953125f))
            {
                float2 rg = (source * 4.19999980926513671875f) + float2(here.z * 0.699999988079071044921875f, (-here.z) * 0.5f);
                float2 rid = floor(rg);
                float2 param_161 = rid + 11.30000019073486328125f.xx;
                float2 param_162 = rid + 23.700000762939453125f.xx;
                float2 rdrop = (rid + 0.25f.xx) + (float2(hash12(param_161), hash12(param_162)) * 0.5f);
                float2 param_163 = rid + 5.099999904632568359375f.xx;
                float rage = frac((ambient_weather.z * (1.10000002384185791015625f + (0.64999997615814208984375f * ambient_weather.x))) + hash12(param_163));
                float ring = (1.0f - smoothstep(0.0f, 0.07999999821186065673828125f, abs(length(rg - rdrop) - (rage * 0.319999992847442626953125f)))) * (1.0f - rage);
                light *= (1.0f + (((0.1599999964237213134765625f * ring) * roofSoak) * ambient_weather.x));
            }
            else
            {
                light *= (1.0f + (((0.0599999986588954925537109375f * roofSoak) * (1.0f - smoothstep(0.20000000298023223876953125f, 0.60000002384185791015625f, ambient_weather.w))) * (1.0f - clamp(ambient_clouds.x, 0.0f, 1.0f))));
            }
        }
        else
        {
            if (wet > 0.0f)
            {
                light *= lerp(1.0f.xxx, float3(0.819999992847442626953125f, 0.839999973773956298828125f, 0.87000000476837158203125f), (wet * lerp(0.449999988079071044921875f, 0.64999997615814208984375f, onGround)).xxx);
                if ((centre.w > 0.25f) && (onGround > 0.5f))
                {
                    float2 param_164 = here.xy;
                    float2 source_1 = lotSource(param_164);
                    float2 a_1 = mul(source_1, float2x2(float2(0.800000011920928955078125f, 0.60000002384185791015625f), float2(-0.60000002384185791015625f, 0.800000011920928955078125f)));
                    float2 b_1 = mul(source_1, float2x2(float2(0.2800000011920928955078125f, -0.959999978542327880859375f), float2(0.959999978542327880859375f, 0.2800000011920928955078125f)));
                    float2 c = mul(source_1, float2x2(float2(-0.60000002384185791015625f, 0.800000011920928955078125f), float2(-0.800000011920928955078125f, -0.60000002384185791015625f)));
                    float2 param_165 = a_1 / 2.400000095367431640625f.xx;
                    float2 param_166 = (b_1 / 1.14999997615814208984375f.xx) + 13.0f.xx;
                    float2 param_167 = (c / 0.550000011920928955078125f.xx) + 29.0f.xx;
                    float field = ((0.519999980926513671875f * smoothNoise(param_165)) + (0.3300000131130218505859375f * smoothNoise(param_166))) + (0.1500000059604644775390625f * smoothNoise(param_167));
                    float spread_1 = smoothstep(0.119999997317790985107421875f, 0.920000016689300537109375f, wet);
                    float level = lerp(0.680000007152557373046875f, 0.100000001490116119384765625f, spread_1);
                    float edge = lerp(0.1599999964237213134765625f, 0.23999999463558197021484375f, spread_1);
                    float patchWet = smoothstep(level, level + edge, field) * smoothstep(0.07999999821186065673828125f, 0.300000011920928955078125f, wet);
                    float fullSheet = smoothstep(0.680000007152557373046875f, 0.949999988079071044921875f, wet);
                    float soaked = max(patchWet, fullSheet * (0.7200000286102294921875f + (0.2800000011920928955078125f * smoothstep(0.25f, 0.7799999713897705078125f, field))));
                    float poolLevel = lerp(0.7200000286102294921875f, 0.4199999868869781494140625f, spread_1);
                    float pool = smoothstep(poolLevel, poolLevel + 0.1599999964237213134765625f, field) * smoothstep(0.2199999988079071044921875f, 0.550000011920928955078125f, wet);
                    float3 soakTint = lerp(float3(0.7200000286102294921875f, 0.7400000095367431640625f, 0.7799999713897705078125f), float3(0.62000000476837158203125f, 0.660000026226043701171875f, 0.730000019073486328125f), (pool * 0.75f).xxx);
                    light *= lerp(1.0f.xxx, soakTint, soaked.xxx);
                    standing = clamp((pool * 0.699999988079071044921875f) + ((soaked * fullSheet) * 0.3499999940395355224609375f), 0.0f, 0.89999997615814208984375f);
                    bool _17093 = ambient_weather.x > 0.0f;
                    bool _17101;
                    if (_17093)
                    {
                        _17101 = (pool > 0.0199999995529651641845703125f) || (soaked > 0.3499999940395355224609375f);
                    }
                    else
                    {
                        _17101 = _17093;
                    }
                    if (_17101)
                    {
                        float2 g_1 = source_1 * 3.2000000476837158203125f;
                        float2 id = floor(g_1);
                        float2 param_168 = id;
                        float2 param_169 = id + 7.099999904632568359375f.xx;
                        float2 drop = (id + 0.25f.xx) + (float2(hash12(param_168), hash12(param_169)) * 0.5f);
                        float2 param_170 = id + 3.7000000476837158203125f.xx;
                        float age = frac((ambient_weather.z * (0.85000002384185791015625f + (0.550000011920928955078125f * ambient_weather.x))) + hash12(param_170));
                        float r1 = (1.0f - smoothstep(0.0f, 0.064999997615814208984375f, abs(length(g_1 - drop) - (age * 0.439999997615814208984375f)))) * (1.0f - age);
                        float age2 = frac(age + 0.5f);
                        float r2_1 = ((1.0f - smoothstep(0.0f, 0.054999999701976776123046875f, abs(length(g_1 - drop) - (age2 * 0.4000000059604644775390625f)))) * (1.0f - age2)) * 0.5f;
                        float rippleMask = clamp((pool * 0.85000002384185791015625f) + ((soaked * fullSheet) * 0.4000000059604644775390625f), 0.0f, 1.0f);
                        light *= (1.0f + (((0.319999992847442626953125f * (r1 + r2_1)) * rippleMask) * ambient_weather.x));
                    }
                    else
                    {
                        light *= (1.0f + (((0.039999999105930328369140625f * soaked) * (1.0f - smoothstep(0.20000000298023223876953125f, 0.60000002384185791015625f, ambient_weather.w))) * (1.0f - clamp(ambient_clouds.x, 0.0f, 1.0f))));
                    }
                }
            }
        }
    }
    float3 outHalf = clamp(light * 0.5f, 0.0f.xxx, 1.0f.xxx);
    color = float4(outHalf, 1.0f - standing);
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
