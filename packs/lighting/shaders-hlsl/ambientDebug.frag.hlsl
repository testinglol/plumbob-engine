static const float _10530[5] = { 0.0625f, 0.25f, 0.375f, 0.25f, 0.0625f };
static const float _10624[3] = { -8.5f, -3.5f, 2.0f };
static const float3 _10974[8] = { float3(0.2199999988079071044921875f, -0.100000001490116119384765625f, 0.039999999105930328369140625f), float3(0.23000000417232513427734375f, 0.100000001490116119384765625f, 0.039999999105930328369140625f), float3(0.25f, 0.0f, 0.14000000059604644775390625f), float3(0.319999992847442626953125f, 0.0f, 0.07999999821186065673828125f), float3(0.2800000011920928955078125f, 0.0f, 0.3400000035762786865234375f), float3(0.449999988079071044921875f, 0.0f, 0.5f), float3(0.300000011920928955078125f, -0.14000000059604644775390625f, -0.2199999988079071044921875f), float3(0.300000011920928955078125f, 0.14000000059604644775390625f, -0.2199999988079071044921875f) };
static const float _11071[8] = { 1.0f, 1.0f, 0.85000002384185791015625f, 0.60000002384185791015625f, 0.7200000286102294921875f, 0.5f, 0.62000000476837158203125f, 0.62000000476837158203125f };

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
        bool _11859 = (hMax < 1.0f) && (vMax < 1.0f);
        bool _11868;
        if (_11859)
        {
            _11868 = abs(dL2 - dR2) < 0.00179999996908009052276611328125f;
        }
        else
        {
            _11868 = _11859;
        }
        bool _11876;
        if (_11868)
        {
            _11876 = abs(dU2 - dD2) < 0.00179999996908009052276611328125f;
        }
        else
        {
            _11876 = _11868;
        }
        if (_11876)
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
    bool _11958 = bridge < 1.0f;
    bool _11966;
    if (_11958)
    {
        _11966 = (rawDepth - bridge) > 0.000349999987520277500152587890625f;
    }
    else
    {
        _11966 = _11958;
    }
    return _11966 ? bridge : rawDepth;
}

int voxelAoRows(int2 oSize)
{
    int aoSize = max(1, (oSize.x / 4));
    return max(1, (((oSize.y - oSize.x) - 256) / (512 + aoSize)));
}

float3 lotPoint(float2 scene, float key, bool terrain, float2 frame)
{
    float2 local = scene - frame;
    float _409;
    if (terrain)
    {
        _409 = ((16.0f * key) - local.y) / 40.0f;
    }
    else
    {
        _409 = ((16.0f * key) - local.y) / 52.799999237060546875f;
    }
    float h = _409;
    float _433;
    if (terrain)
    {
        _433 = key;
    }
    else
    {
        _433 = key - (0.800000011920928955078125f * h);
    }
    float s = _433;
    float u = local.x / 32.0f;
    return float3(0.5f * (s + u), 0.5f * (s - u), h);
}

float groundAt(float2 pixel)
{
    int2 ip = clamp(int2(floor(pixel)), int2(0, 0), max((int2(ambient_extent.xy) - int2(1, 1)), int2(0, 0)));
    float ground = groundMap.Load(int3(ip, 0)).x;
    float _630;
    if (ground < 1.0f)
    {
        _630 = (((0.62000000476837158203125f - ground) / 0.0030000000260770320892333984375f) + ambient_view.w) * 27.7128124237060546875f;
    }
    else
    {
        _630 = -100000.0f;
    }
    return _630;
}

float terrainBaseClamped(float2 _point, float fallback)
{
    float2 size = ambient_drift.zw;
    bool _1573 = size.x <= 0.0f;
    bool _1580;
    if (!_1573)
    {
        _1580 = size.y <= 0.0f;
    }
    else
    {
        _1580 = _1573;
    }
    if (_1580)
    {
        return fallback;
    }
    int orientation = int(ambient_clouds.z + 0.5f);
    float2 _1593;
    if (orientation == 1)
    {
        _1593 = float2(_point.y, size.y - _point.x);
    }
    else
    {
        float2 _1607;
        if (orientation == 2)
        {
            _1607 = size - _point;
        }
        else
        {
            float2 _1616;
            if (orientation == 3)
            {
                _1616 = float2(size.x - _point.y, _point.x);
            }
            else
            {
                _1616 = _point;
            }
            _1607 = _1616;
        }
        _1593 = _1607;
    }
    float2 source = _1593;
    uint _1635_dummy_parameter;
    int2 mapSize = int2(spvTextureSize(overheadMap, uint(0), _1635_dummy_parameter));
    bool _1642 = mapSize.y >= (mapSize.x * 2);
    bool _1648;
    if (_1642)
    {
        _1648 = mapSize.x > 1;
    }
    else
    {
        _1648 = _1642;
    }
    int2 _1649;
    if (_1648)
    {
        _1649 = int2(mapSize.x, mapSize.x);
    }
    else
    {
        _1649 = mapSize;
    }
    int2 baseSize = _1649;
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
    float2 _1438;
    if (orientation == 1)
    {
        _1438 = float2(_point.y, size.y - _point.x);
    }
    else
    {
        float2 _1452;
        if (orientation == 2)
        {
            _1452 = size - _point;
        }
        else
        {
            float2 _1461;
            if (orientation == 3)
            {
                _1461 = float2(size.x - _point.y, _point.x);
            }
            else
            {
                _1461 = _point;
            }
            _1452 = _1461;
        }
        _1438 = _1452;
    }
    float2 source = _1438;
    bool _1479 = any(bool2(source.x < 0.0f.xx.x, source.y < 0.0f.xx.y));
    bool _1487;
    if (!_1479)
    {
        _1487 = any(bool2(source.x >= size.x, source.y >= size.y));
    }
    else
    {
        _1487 = _1479;
    }
    if (_1487)
    {
        return fallback;
    }
    uint _1495_dummy_parameter;
    int2 mapSize = int2(spvTextureSize(overheadMap, uint(0), _1495_dummy_parameter));
    bool _1502 = mapSize.y >= (mapSize.x * 2);
    bool _1508;
    if (_1502)
    {
        _1508 = mapSize.x > 1;
    }
    else
    {
        _1508 = _1502;
    }
    int2 _1509;
    if (_1508)
    {
        _1509 = int2(mapSize.x, mapSize.x);
    }
    else
    {
        _1509 = mapSize;
    }
    int2 baseSize = _1509;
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
    float _1748;
    if (slope > 0.100000001490116119384765625f)
    {
        _1748 = max(0.0f, (z - ground) / ((slope * 4.0f) / 3.0f));
    }
    else
    {
        _1748 = 0.0f;
    }
    return _1748;
}

int indoorBandH(int2 size)
{
    if (size.x <= 1)
    {
        return max(1, (size.y / 10));
    }
    int orient = int(ambient_clouds.z + 0.5f);
    int _665;
    if ((orient & 1) == 0)
    {
        _665 = int(ambient_drift.w + 0.5f);
    }
    else
    {
        _665 = int(ambient_drift.z + 0.5f);
    }
    int hTiles = _665;
    int margin = int(ambient_frame.w + 0.5f);
    int _686;
    if (hTiles > 0)
    {
        _686 = hTiles + (2 * margin);
    }
    else
    {
        _686 = size.x;
    }
    return _686;
}

int indoorStories()
{
    uint _704_dummy_parameter;
    int2 size = int2(spvTextureSize(indoorMap, uint(0), _704_dummy_parameter));
    int2 param = size;
    int bandH = indoorBandH(param);
    return max(1, (size.y / max(1, (5 * bandH))));
}

int maskCatFast(int2 at, int cat, int row, int2 size, int bandH, int stories)
{
    bool _795 = (row < 0) || (row >= stories);
    bool _802;
    if (!_795)
    {
        _802 = at.x < 0;
    }
    else
    {
        _802 = _795;
    }
    bool _809;
    if (!_802)
    {
        _809 = at.y < 0;
    }
    else
    {
        _809 = _802;
    }
    bool _818;
    if (!_809)
    {
        _818 = at.x >= size.x;
    }
    else
    {
        _818 = _809;
    }
    bool _826;
    if (!_818)
    {
        _826 = at.y >= bandH;
    }
    else
    {
        _826 = _818;
    }
    if (_826)
    {
        return 0;
    }
    int band = (cat * stories) + row;
    bool _837 = band < 0;
    bool _848;
    if (!_837)
    {
        _848 = ((band + 1) * bandH) > size.y;
    }
    else
    {
        _848 = _837;
    }
    if (_848)
    {
        return 0;
    }
    return int((indoorMap.Load(int3(int2(at.x, at.y + (band * bandH)), 0)).x * 255.0f) + 0.5f);
}

int maskCatAt(int2 at, int cat, int row)
{
    uint _873_dummy_parameter;
    int2 size = int2(spvTextureSize(indoorMap, uint(0), _873_dummy_parameter));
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
    float _910;
    if (code == 0)
    {
        _910 = fallback;
    }
    else
    {
        _910 = (ambient_contact.w + (float(row) * 2.9500000476837158203125f)) + (float(code - 1) / 8.0f);
    }
    return _910;
}

float matchArchWall(float3 rawHere, float2 sceneXY, float rawKey, float nSurfX, out float3 outWallPos, out float2 outWallN)
{
    outWallPos = rawHere;
    outWallN = 0.0f.xx;
    uint _8591_dummy_parameter;
    int2 mSize = int2(spvTextureSize(indoorMap, uint(0), _8591_dummy_parameter));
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
    float _8723;
    int _8771;
    int _8778;
    int _8800;
    float _8821;
    float _8937;
    float _8957;
    float2 _8977;
    float2 _8984;
    float2 _8995;
    float2 _9011;
    float2 _9022;
    float2 _9029;
    float _9125;
    float _9301;
    float _9467;
    for (int cy = 0; cy <= 1; cy++)
    {
        for (int cx = 0; cx <= 1; cx++)
        {
            int2 cell = baseCell + int2(cx, cy);
            bool _8680 = cell.x < 0;
            bool _8687;
            if (!_8680)
            {
                _8687 = cell.y < 0;
            }
            else
            {
                _8687 = _8680;
            }
            bool _8696;
            if (!_8687)
            {
                _8696 = cell.x >= mSize.x;
            }
            else
            {
                _8696 = _8687;
            }
            bool _8704;
            if (!_8696)
            {
                _8704 = cell.y >= bandH;
            }
            else
            {
                _8704 = _8696;
            }
            if (_8704)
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
                _8723 = terrainBaseAt(param_11, param_12);
            }
            else
            {
                _8723 = ambient_contact.w + (float(baseCode - 1) / 8.0f);
            }
            float base0 = _8723;
            int rBase = clamp(int(floor((shifted.z - base0) / 2.9500000476837158203125f)), 0, stories - 1);
            int wBits = 0;
            for (int rOff = 0; rOff <= 2; rOff++)
            {
                if (rOff == 0)
                {
                    _8771 = rBase;
                }
                else
                {
                    if (rOff == 1)
                    {
                        _8778 = rBase - 1;
                    }
                    else
                    {
                        _8778 = rBase + 1;
                    }
                    _8771 = _8778;
                }
                int r = _8771;
                if ((r < 0) || (r >= stories))
                {
                    continue;
                }
                if (r == 0)
                {
                    _8800 = baseCode;
                }
                else
                {
                    int2 param_13 = cell;
                    int param_14 = 1;
                    int param_15 = r;
                    int2 param_16 = mSize;
                    int param_17 = bandH;
                    int param_18 = stories;
                    _8800 = maskCatFast(param_13, param_14, param_15, param_16, param_17, param_18);
                }
                int rowCode = _8800;
                if (rowCode == 0)
                {
                    _8821 = base0 + (float(r) * 2.9500000476837158203125f);
                }
                else
                {
                    _8821 = (ambient_contact.w + (float(r) * 2.9500000476837158203125f)) + (float(rowCode - 1) / 8.0f);
                }
                float floorZ = _8821;
                bool _8846 = shifted.z < (floorZ - 0.1599999964237213134765625f);
                bool _8856;
                if (!_8846)
                {
                    _8856 = shifted.z > ((floorZ + 2.9500000476837158203125f) + 0.07999999821186065673828125f);
                }
                else
                {
                    _8856 = _8846;
                }
                if (_8856)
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
                bool2 _8932 = (d <= 1).xx;
                float2 wn = float2(_8932.x ? float2(1.0f, 0.0f).x : float2(0.0f, 1.0f).x, _8932.y ? float2(1.0f, 0.0f).y : float2(0.0f, 1.0f).y);
                if (d <= 1)
                {
                    _8937 = clamp(atS.y - cMin.y, 0.0f, 1.0f);
                }
                else
                {
                    _8937 = clamp(atS.x - cMin.x, 0.0f, 1.0f);
                }
                float pS = _8937;
                if (d <= 1)
                {
                    _8957 = clamp(atR.y - cMin.y, 0.0f, 1.0f);
                }
                else
                {
                    _8957 = clamp(atR.x - cMin.x, 0.0f, 1.0f);
                }
                float pR = _8957;
                if (d == 0)
                {
                    _8977 = cMin;
                }
                else
                {
                    if (d == 1)
                    {
                        _8984 = float2(cMax.x, cMin.y);
                    }
                    else
                    {
                        if (d == 2)
                        {
                            _8995 = cMin;
                        }
                        else
                        {
                            _8995 = float2(cMin.x, cMax.y);
                        }
                        _8984 = _8995;
                    }
                    _8977 = _8984;
                }
                float2 segA = _8977;
                if (d == 0)
                {
                    _9011 = float2(cMin.x, cMax.y);
                }
                else
                {
                    if (d == 1)
                    {
                        _9022 = cMax;
                    }
                    else
                    {
                        if (d == 2)
                        {
                            _9029 = float2(cMax.x, cMin.y);
                        }
                        else
                        {
                            _9029 = cMax;
                        }
                        _9022 = _9029;
                    }
                    _9011 = _9022;
                }
                float2 segB = _9011;
                float2 clS = lerp(segA, segB, pS.xx);
                float2 clR = lerp(segA, segB, pR.xx);
                float dS = length(atS - clS);
                float dR = length(atR - clR);
                bool useR = (dot(atR - clR, wn) >= (-0.0199999995529651641845703125f)) && (dR < dS);
                float dist = useR ? dR : dS;
                float w = 1.0f - smoothstep(0.07999999821186065673828125f, 0.1599999964237213134765625f, dist);
                if (w > 0.0f)
                {
                    bool2 _9093 = useR.xx;
                    float2 closest = float2(_9093.x ? clR.x : clS.x, _9093.y ? clR.y : clS.y);
                    float pSeg = useR ? pR : pS;
                    float2 segMid = (segA + segB) * 0.5f;
                    float camDelta = (segMid.x + segMid.y) - (closest.x + closest.y);
                    if ((pSeg <= 0.00200000009499490261077880859375f) || (pSeg >= 0.99800002574920654296875f))
                    {
                        _9125 = (camDelta < (-0.20000000298023223876953125f)) ? 0.449999988079071044921875f : 0.14000000059604644775390625f;
                    }
                    else
                    {
                        _9125 = 0.0f;
                    }
                    float endPen = _9125;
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
                    bool2 _9271 = useR_1.xx;
                    float2 closest_1 = float2(_9271.x ? clR_1.x : clS_1.x, _9271.y ? clR_1.y : clS_1.y);
                    float pSeg_1 = useR_1 ? pR_1 : pS_1;
                    float2 segMid_1 = (segA_1 + segB_1) * 0.5f;
                    float camDelta_1 = (segMid_1.x + segMid_1.y) - (closest_1.x + closest_1.y);
                    if ((pSeg_1 <= 0.00200000009499490261077880859375f) || (pSeg_1 >= 0.99800002574920654296875f))
                    {
                        _9301 = (camDelta_1 < (-0.20000000298023223876953125f)) ? 0.449999988079071044921875f : 0.14000000059604644775390625f;
                    }
                    else
                    {
                        _9301 = 0.0f;
                    }
                    float endPen_1 = _9301;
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
                    bool2 _9439 = useR_2.xx;
                    float2 closest_2 = float2(_9439.x ? clR_2.x : clS_2.x, _9439.y ? clR_2.y : clS_2.y);
                    float pSeg_2 = useR_2 ? pR_2 : pS_2;
                    float2 segMid_2 = cMin + 0.5f.xx;
                    float camDelta_2 = (segMid_2.x + segMid_2.y) - (closest_2.x + closest_2.y);
                    if ((pSeg_2 <= 0.00200000009499490261077880859375f) || (pSeg_2 >= 0.99800002574920654296875f))
                    {
                        _9467 = (camDelta_2 < (-0.20000000298023223876953125f)) ? 0.449999988079071044921875f : 0.14000000059604644775390625f;
                    }
                    else
                    {
                        _9467 = 0.0f;
                    }
                    float endPen_2 = _9467;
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
    bool _3581 = any(bool2(op0.x < 0.0f.xx.x, op0.y < 0.0f.xx.y));
    bool _3591;
    if (!_3581)
    {
        _3591 = op0.x >= float(oSize.x);
    }
    else
    {
        _3591 = _3581;
    }
    bool _3600;
    if (!_3591)
    {
        _3600 = op0.y >= float(halfH);
    }
    else
    {
        _3600 = _3591;
    }
    if (_3600)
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
    bool _3664 = any(bool2(op1.x < 0.0f.xx.x, op1.y < 0.0f.xx.y));
    bool _3674;
    if (!_3664)
    {
        _3674 = op1.x >= float(oSize.x);
    }
    else
    {
        _3674 = _3664;
    }
    bool _3683;
    if (!_3674)
    {
        _3683 = op1.y >= float(halfH);
    }
    else
    {
        _3683 = _3674;
    }
    if (_3683)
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
    uint _934_dummy_parameter;
    int2 mSize = int2(spvTextureSize(indoorMap, uint(0), _934_dummy_parameter));
    int2 param = mSize;
    int bandH = indoorBandH(param);
    int stories = max(1, (mSize.y / max(1, (5 * bandH))));
    float2 cell = (lot.xy + ambient_frame.w.xx) - 0.5f.xx;
    int2 base = int2(floor(cell));
    float2 f = clamp(((frac(cell) - 0.5f.xx) / 0.20000000298023223876953125f.xx) + 0.5f.xx, 0.0f.xx, 1.0f.xx);
    float sum = 0.0f;
    float _987;
    float _1000;
    float2 _1112;
    float2 _1120;
    for (int i = 0; i < 4; i++)
    {
        if ((i & 1) == 1)
        {
            _987 = f.x;
        }
        else
        {
            _987 = 1.0f - f.x;
        }
        if ((i >> 1) == 1)
        {
            _1000 = f.y;
        }
        else
        {
            _1000 = 1.0f - f.y;
        }
        float weight = _987 * _1000;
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
            _1112 = float2(1.0f, -1.0f);
        }
        else
        {
            if (part == 2)
            {
                _1120 = float2(-1.0f, 1.0f);
            }
            else
            {
                bool2 _1130 = (part == 3).xx;
                _1120 = float2(_1130.x ? (-1.0f).xx.x : 1.0f.xx.x, _1130.y ? (-1.0f).xx.y : 1.0f.xx.y);
            }
            _1112 = _1120;
        }
        float2 toward = _1112;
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
    float2 _2291;
    if (part == 1)
    {
        _2291 = float2(1.0f, -1.0f);
    }
    else
    {
        float2 _2297;
        if (part == 2)
        {
            _2297 = float2(-1.0f, 1.0f);
        }
        else
        {
            bool2 _2303 = (part == 3).xx;
            _2297 = float2(_2303.x ? (-1.0f).xx.x : 1.0f.xx.x, _2303.y ? (-1.0f).xx.y : 1.0f.xx.y);
        }
        _2291 = _2297;
    }
    float2 toward = _2291;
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
    uint _7979_dummy_parameter;
    float2 gridSize = float2(int2(spvTextureSize(heightMap, uint(0), _7979_dummy_parameter)));
    float occ = 0.0f;
    float _7993;
    float _8001;
    float _8010;
    int2 _8108;
    int2 _8114;
    float2 _8127;
    float2 _8136;
    float2 _8145;
    float2 _8186;
    float2 _8195;
    float2 _8204;
    for (int d = 0; d < 4; d++)
    {
        if (d == 0)
        {
            _7993 = u.x;
        }
        else
        {
            if (d == 1)
            {
                _8001 = 1.0f - u.x;
            }
            else
            {
                if (d == 2)
                {
                    _8010 = u.y;
                }
                else
                {
                    _8010 = 1.0f - u.y;
                }
                _8001 = _8010;
            }
            _7993 = _8001;
        }
        float dist = _7993;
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
                _8108 = int2(-1, 0);
            }
            else
            {
                if (d == 1)
                {
                    _8114 = int2(1, 0);
                }
                else
                {
                    bool2 _8120 = (d == 2).xx;
                    _8114 = int2(_8120.x ? int2(0, -1).x : int2(0, 1).x, _8120.y ? int2(0, -1).y : int2(0, 1).y);
                }
                _8108 = _8114;
            }
            int2 _step = _8108;
            if (d == 0)
            {
                _8127 = float2(0.9900000095367431640625f, u.y);
            }
            else
            {
                if (d == 1)
                {
                    _8136 = float2(0.00999999977648258209228515625f, u.y);
                }
                else
                {
                    if (d == 2)
                    {
                        _8145 = float2(u.x, 0.9900000095367431640625f);
                    }
                    else
                    {
                        _8145 = float2(u.x, 0.00999999977648258209228515625f);
                    }
                    _8136 = _8145;
                }
                _8127 = _8136;
            }
            float2 nbrU = _8127;
            int2 param_13 = cell + _step;
            int param_14 = row;
            float2 param_15 = nbrU;
            int rNbr = effectiveRoomAt(param_13, param_14, param_15);
            bool _8170 = rHere == rNbr;
            bool _8179;
            if (!_8170)
            {
                _8179 = (rHere == 0) && (rNbr == 0);
            }
            else
            {
                _8179 = _8170;
            }
            if (_8179)
            {
                continue;
            }
            if (d == 0)
            {
                _8186 = float2(0.0f, u.y);
            }
            else
            {
                if (d == 1)
                {
                    _8195 = float2(1.0f, u.y);
                }
                else
                {
                    if (d == 2)
                    {
                        _8204 = float2(u.x, 0.0f);
                    }
                    else
                    {
                        _8204 = float2(u.x, 1.0f);
                    }
                    _8195 = _8204;
                }
                _8186 = _8195;
            }
            float2 edgeLocal = _8186;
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
                float _8482;
                if (part <= 2)
                {
                    _8482 = abs(u.x - u.y) * 0.707106769084930419921875f;
                }
                else
                {
                    _8482 = abs((u.x + u.y) - 1.0f) * 0.707106769084930419921875f;
                }
                float dist_5 = _8482;
                if (dist_5 < 0.560000002384185791015625f)
                {
                    float2 _8509;
                    if (part <= 2)
                    {
                        _8509 = (0.5f * (u.x + u.y)).xx;
                    }
                    else
                    {
                        _8509 = float2(0.5f * ((u.x - u.y) + 1.0f), 0.5f * ((u.y - u.x) + 1.0f));
                    }
                    float2 edgeLocal_1 = _8509;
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
    bool _10212 = p.x < (-0.5f);
    bool _10219;
    if (!_10212)
    {
        _10219 = p.y < (-0.5f);
    }
    else
    {
        _10219 = _10212;
    }
    bool _10228;
    if (!_10219)
    {
        _10228 = p.x >= float(aoSize);
    }
    else
    {
        _10228 = _10219;
    }
    bool _10237;
    if (!_10228)
    {
        _10237 = p.y >= float(aoSize);
    }
    else
    {
        _10237 = _10228;
    }
    if (_10237)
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
    uint _3332_dummy_parameter;
    float2 wSize = float2(int2(spvTextureSize(worldDepthMap, uint(0), _3332_dummy_parameter)));
    float2 wp = ambient_shadowView.xy + (scene * ambient_shadowView.z);
    bool _3346 = any(bool2(wp.x < 0.5f.xx.x, wp.y < 0.5f.xx.y));
    bool _3356;
    if (!_3346)
    {
        float2 _3353 = wSize - 0.5f.xx;
        _3356 = any(bool2(wp.x >= _3353.x, wp.y >= _3353.y));
    }
    else
    {
        _3356 = _3346;
    }
    if (_3356)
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
    bool _10406 = wpC.x < (ambient_dynShadowBounds.x - 8.0f);
    bool _10416;
    if (!_10406)
    {
        _10416 = wpC.y < (ambient_dynShadowBounds.y - 8.0f);
    }
    else
    {
        _10416 = _10406;
    }
    bool _10426;
    if (!_10416)
    {
        _10426 = wpC.x > (ambient_dynShadowBounds.z + 8.0f);
    }
    else
    {
        _10426 = _10416;
    }
    bool _10436;
    if (!_10426)
    {
        _10436 = wpC.y > (ambient_dynShadowBounds.w + 8.0f);
    }
    else
    {
        _10436 = _10426;
    }
    if (_10436)
    {
        return 0.0f;
    }
    uint _10443_dummy_parameter;
    float2 wSize = float2(int2(spvTextureSize(worldDepthMap, uint(0), _10443_dummy_parameter)));
    bool _10448 = any(bool2(wpC.x < 8.0f.xx.x, wpC.y < 8.0f.xx.y));
    bool _10458;
    if (!_10448)
    {
        float2 _10455 = wSize - 8.0f.xx;
        _10458 = any(bool2(wpC.x >= _10455.x, wpC.y >= _10455.y));
    }
    else
    {
        _10458 = _10448;
    }
    if (_10458)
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
        float wy = _10530[iy + 2];
        for (int ix = -2; ix <= 2; ix++)
        {
            float3 q = float3(here.xy + (float2(float(ix), float(iy)) * 0.034000001847743988037109375f), here.z + 0.054999999701976776123046875f);
            float3 param = q;
            float param_1 = 0.100000001490116119384765625f;
            acc += (dynamicSimOccAt(param, param_1) * (_10530[ix + 2] * wy));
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
        float sy = ambient_view.y + ((snapScene.y + _10624[r]) * scale);
        bool _10635 = sy < 0.0f;
        bool _10644;
        if (!_10635)
        {
            _10644 = sy > float(limit.y);
        }
        else
        {
            _10644 = _10635;
        }
        if (_10644)
        {
            continue;
        }
        int iy = int(floor(sy));
        for (int c = -6; c <= 6; c++)
        {
            float sx = ambient_view.x + ((snapScene.x + (float(c) * 2.5f)) * scale);
            bool _10674 = sx < 0.0f;
            bool _10683;
            if (!_10674)
            {
                _10683 = sx > float(limit.x);
            }
            else
            {
                _10683 = _10674;
            }
            if (_10683)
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
    int2 _9779;
    int2 _9785;
    float2 _9812;
    float2 _9819;
    float2 _9830;
    float2 _9846;
    float2 _9857;
    float2 _9864;
    float2 _9898;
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
                    _9779 = int2(-1, 0);
                }
                else
                {
                    if (d == 1)
                    {
                        _9785 = int2(1, 0);
                    }
                    else
                    {
                        bool2 _9791 = (d == 2).xx;
                        _9785 = int2(_9791.x ? int2(0, -1).x : int2(0, 1).x, _9791.y ? int2(0, -1).y : int2(0, 1).y);
                    }
                    _9779 = _9785;
                }
                int2 _step = _9779;
                float perpWeight = 1.0f - smoothstep(0.7599999904632568359375f, 0.949999988079071044921875f, -dot(float2(_step), horizN));
                if (perpWeight <= 0.001000000047497451305389404296875f)
                {
                    continue;
                }
                if (d == 0)
                {
                    _9812 = cMin;
                }
                else
                {
                    if (d == 1)
                    {
                        _9819 = float2(cMax.x, cMin.y);
                    }
                    else
                    {
                        if (d == 2)
                        {
                            _9830 = cMin;
                        }
                        else
                        {
                            _9830 = float2(cMin.x, cMax.y);
                        }
                        _9819 = _9830;
                    }
                    _9812 = _9819;
                }
                float2 segA = _9812;
                if (d == 0)
                {
                    _9846 = float2(cMin.x, cMax.y);
                }
                else
                {
                    if (d == 1)
                    {
                        _9857 = cMax;
                    }
                    else
                    {
                        if (d == 2)
                        {
                            _9864 = float2(cMax.x, cMin.y);
                        }
                        else
                        {
                            _9864 = cMax;
                        }
                        _9857 = _9864;
                    }
                    _9846 = _9857;
                }
                float2 segB = _9846;
                float frontHemi = smoothstep(0.14000000059604644775390625f, 0.449999988079071044921875f, max(dot(segA - planePos, horizN), dot(segB - planePos, horizN)));
                if (frontHemi <= 0.001000000047497451305389404296875f)
                {
                    continue;
                }
                if (d <= 1)
                {
                    _9898 = float2(segA.x, clamp(at.y, cMin.y, cMax.y));
                }
                else
                {
                    _9898 = float2(clamp(at.x, cMin.x, cMax.x), segA.y);
                }
                float2 closest = _9898;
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
    float _2932;
    if (f00 == 0)
    {
        _2932 = 0.0f;
    }
    else
    {
        _2932 = smoothstep(-pad, 0.039999999105930328369140625f, ((float(f00) / 256.0f) - 16.0f) - key) * smoothstep(-pad, 0.039999999105930328369140625f, key - ((float((r00.z * 256) + r00.w) / 256.0f) - 16.0f));
    }
    float v00 = _2932;
    float _2965;
    if (f10 == 0)
    {
        _2965 = 0.0f;
    }
    else
    {
        _2965 = smoothstep(-pad, 0.039999999105930328369140625f, ((float(f10) / 256.0f) - 16.0f) - key) * smoothstep(-pad, 0.039999999105930328369140625f, key - ((float((r10.z * 256) + r10.w) / 256.0f) - 16.0f));
    }
    float v10 = _2965;
    float _2997;
    if (f01 == 0)
    {
        _2997 = 0.0f;
    }
    else
    {
        _2997 = smoothstep(-pad, 0.039999999105930328369140625f, ((float(f01) / 256.0f) - 16.0f) - key) * smoothstep(-pad, 0.039999999105930328369140625f, key - ((float((r01.z * 256) + r01.w) / 256.0f) - 16.0f));
    }
    float v01 = _2997;
    float _3029;
    if (f11 == 0)
    {
        _3029 = 0.0f;
    }
    else
    {
        _3029 = smoothstep(-pad, 0.039999999105930328369140625f, ((float(f11) / 256.0f) - 16.0f) - key) * smoothstep(-pad, 0.039999999105930328369140625f, key - ((float((r11.z * 256) + r11.w) / 256.0f) - 16.0f));
    }
    float v11 = _3029;
    return lerp(lerp(v00, v10, f.x), lerp(v01, v11, f.x), f.y);
}

float dualViewHullAtPrecomp(float3 q, int2 oSize, int halfH, float topMarginHalf, int2 sliceMax, float2 lotSz, float spreadPx)
{
    float pad = 0.180000007152557373046875f + (0.0199999995529651641845703125f * spreadPx);
    float2 op0 = float2(((q.x - q.y) + lotSz.x) * 16.0f, (((q.x + q.y) * 8.0f) - (q.z * 20.0f)) + topMarginHalf);
    bool _3122 = any(bool2(op0.x < 0.0f.xx.x, op0.y < 0.0f.xx.y));
    bool _3132;
    if (!_3122)
    {
        _3132 = op0.x >= float(oSize.x);
    }
    else
    {
        _3132 = _3122;
    }
    bool _3141;
    if (!_3132)
    {
        _3141 = op0.y >= float(halfH);
    }
    else
    {
        _3141 = _3132;
    }
    if (_3141)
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
    bool _3208 = any(bool2(op1.x < 0.0f.xx.x, op1.y < 0.0f.xx.y));
    bool _3218;
    if (!_3208)
    {
        _3218 = op1.x >= float(oSize.x);
    }
    else
    {
        _3218 = _3208;
    }
    bool _3227;
    if (!_3218)
    {
        _3227 = op1.y >= float(halfH);
    }
    else
    {
        _3227 = _3218;
    }
    if (_3227)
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
    float _11050;
    for (int i = 0; i < 8; i++)
    {
        float3 o = _10974[i];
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
            _11050 = dualViewHullAtPrecomp(param_10, param_11, param_12, param_13, param_14, param_15, param_16);
        }
        else
        {
            _11050 = 0.0f;
        }
        float occ = _11050;
        sum += (occ * _11071[i]);
        wSum += _11071[i];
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
    bool _11135 = wp.x < (ambient_dynShadowBounds.x - 8.0f);
    bool _11145;
    if (!_11135)
    {
        _11145 = wp.y < (ambient_dynShadowBounds.y - 8.0f);
    }
    else
    {
        _11145 = _11135;
    }
    bool _11155;
    if (!_11145)
    {
        _11155 = wp.x > (ambient_dynShadowBounds.z + 8.0f);
    }
    else
    {
        _11155 = _11145;
    }
    bool _11165;
    if (!_11155)
    {
        _11165 = wp.y > (ambient_dynShadowBounds.w + 8.0f);
    }
    else
    {
        _11165 = _11155;
    }
    if (_11165)
    {
        return 0.0f;
    }
    uint _11172_dummy_parameter;
    float2 wSize = float2(int2(spvTextureSize(worldDepthMap, uint(0), _11172_dummy_parameter)));
    bool _11177 = any(bool2(wp.x < 6.0f.xx.x, wp.y < 6.0f.xx.y));
    bool _11187;
    if (!_11177)
    {
        float2 _11184 = wSize - 6.0f.xx;
        _11187 = any(bool2(wp.x >= _11184.x, wp.y >= _11184.y));
    }
    else
    {
        _11187 = _11177;
    }
    if (_11187)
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
    float _9583;
    float _9591;
    float _9600;
    for (int d = 0; d < 4; d++)
    {
        if ((wEdges & (1 << d)) == 0)
        {
            continue;
        }
        if (d == 0)
        {
            _9583 = u.x;
        }
        else
        {
            if (d == 1)
            {
                _9591 = 1.0f - u.x;
            }
            else
            {
                if (d == 2)
                {
                    _9600 = u.y;
                }
                else
                {
                    _9600 = 1.0f - u.y;
                }
                _9591 = _9600;
            }
            _9583 = _9591;
        }
        float dist = _9583;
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
    float2 _5335;
    if (part == 1)
    {
        _5335 = float2(1.0f, -1.0f);
    }
    else
    {
        float2 _5341;
        if (part == 2)
        {
            _5341 = float2(-1.0f, 1.0f);
        }
        else
        {
            bool2 _5347 = (part == 3).xx;
            _5341 = float2(_5347.x ? (-1.0f).xx.x : 1.0f.xx.x, _5347.y ? (-1.0f).xx.y : 1.0f.xx.y);
        }
        _5335 = _5341;
    }
    float2 toward = _5335;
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
    float _5499;
    for (int s = sMin; s <= sMax; s++)
    {
        float nomZ = base0 + (float(s) * 2.9500000476837158203125f);
        bool _5458 = nomZ > (zMin + 0.0500000007450580596923828125f);
        bool _5465;
        if (_5458)
        {
            _5465 = nomZ < (zMax - 0.0500000007450580596923828125f);
        }
        else
        {
            _5465 = _5458;
        }
        bool between = _5465;
        bool _5468 = onFlatFloor > 0.5f;
        bool _5477;
        if (_5468)
        {
            _5477 = lampLot.z < (here.z - 0.20000000298023223876953125f);
        }
        else
        {
            _5477 = _5468;
        }
        bool _5486;
        if (_5477)
        {
            _5486 = abs(here.z - nomZ) < 0.23999999463558197021484375f;
        }
        else
        {
            _5486 = _5477;
        }
        bool underReceiverFloor = _5486;
        if ((!between) && (!underReceiverFloor))
        {
            continue;
        }
        if (abs(dz) > 9.9999997473787516355514526367188e-05f)
        {
            _5499 = clamp((nomZ - lampLot.z) / dz, 0.0f, 1.0f);
        }
        else
        {
            _5499 = 1.0f;
        }
        float t = _5499;
        float2 p = lerp(lampLot.xy, here.xy, t.xx) + ambient_frame.w.xx;
        int2 c = int2(floor(p));
        int2 param_6 = c;
        int param_7 = s;
        float param_8 = nomZ;
        float slabZ = floorAt(param_6, param_7, param_8);
        bool _5539 = slabZ > (zMin + 0.0500000007450580596923828125f);
        bool _5546;
        if (_5539)
        {
            _5546 = slabZ < (zMax - 0.0500000007450580596923828125f);
        }
        else
        {
            _5546 = _5539;
        }
        bool slabBetween = _5546;
        bool _5549 = onFlatFloor > 0.5f;
        bool _5557;
        if (_5549)
        {
            _5557 = lampLot.z < (slabZ - 0.20000000298023223876953125f);
        }
        else
        {
            _5557 = _5549;
        }
        bool _5566;
        if (_5557)
        {
            _5566 = abs(here.z - slabZ) < 0.23999999463558197021484375f;
        }
        else
        {
            _5566 = _5557;
        }
        bool slabUnderFloor = _5566;
        bool _5569 = slabBetween || slabUnderFloor;
        bool _5582;
        if (_5569)
        {
            int2 param_9 = c;
            int param_10 = s;
            float2 param_11 = p - float2(c);
            _5582 = hasFloorSlabAt(param_9, param_10, param_11);
        }
        else
        {
            _5582 = _5569;
        }
        if (_5582)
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
    uint _5626_dummy_parameter;
    int2 maskTexSize = int2(spvTextureSize(indoorMap, uint(0), _5626_dummy_parameter));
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
    float _5765;
    float _5836;
    float _5859;
    float _5936;
    int2 _6012;
    float _6046;
    float2 _6084;
    int _6100;
    int _6121;
    float _6155;
    int2 _6221;
    for (int i = 0; i < 28; i++)
    {
        bool _5705 = cell.x < 0;
        bool _5711;
        if (_5705)
        {
            _5711 = stepDir.x <= 0;
        }
        else
        {
            _5711 = _5705;
        }
        bool _5726;
        if (!_5711)
        {
            bool _5719 = cell.x >= maskTexSize.x;
            bool _5725;
            if (_5719)
            {
                _5725 = stepDir.x >= 0;
            }
            else
            {
                _5725 = _5719;
            }
            _5726 = _5725;
        }
        else
        {
            _5726 = _5711;
        }
        bool _5739;
        if (!_5726)
        {
            bool _5732 = cell.y < 0;
            bool _5738;
            if (_5732)
            {
                _5738 = stepDir.y <= 0;
            }
            else
            {
                _5738 = _5732;
            }
            _5739 = _5738;
        }
        else
        {
            _5739 = _5726;
        }
        bool _5753;
        if (!_5739)
        {
            bool _5746 = cell.y >= maskBandH;
            bool _5752;
            if (_5746)
            {
                _5752 = stepDir.y >= 0;
            }
            else
            {
                _5752 = _5746;
            }
            _5753 = _5752;
        }
        else
        {
            _5753 = _5739;
        }
        if (_5753)
        {
            break;
        }
        bool alongX = next.x < next.y;
        if (alongX)
        {
            _5765 = next.x;
        }
        else
        {
            _5765 = next.y;
        }
        float t = _5765;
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
                    _5836 = direction.x - direction.y;
                }
                else
                {
                    _5836 = direction.x + direction.y;
                }
                float denom = _5836;
                if (abs(denom) > 9.9999997473787516355514526367188e-05f)
                {
                    if (part <= 2)
                    {
                        _5859 = ((start.y - float(cell.y)) - (start.x - float(cell.x))) / denom;
                    }
                    else
                    {
                        _5859 = ((1.0f - (start.x - float(cell.x))) - (start.y - float(cell.y))) / denom;
                    }
                    float tDiag = _5859;
                    bool _5899 = tDiag > max(tPrev, 0.02999999932944774627685546875f);
                    bool _5906;
                    if (_5899)
                    {
                        _5906 = tDiag <= (segEnd + 9.9999997473787516355514526367188e-05f);
                    }
                    else
                    {
                        _5906 = _5899;
                    }
                    if (_5906)
                    {
                        float2 uDiag = (start + (direction * tDiag)) - float2(cell);
                        bool _5922 = all(bool2(uDiag.x >= (-0.00999999977648258209228515625f).xx.x, uDiag.y >= (-0.00999999977648258209228515625f).xx.y));
                        bool _5930;
                        if (_5922)
                        {
                            _5930 = all(bool2(uDiag.x <= 1.0099999904632568359375f.xx.x, uDiag.y <= 1.0099999904632568359375f.xx.y));
                        }
                        else
                        {
                            _5930 = _5922;
                        }
                        if (_5930)
                        {
                            if (rowCell == 0)
                            {
                                _5936 = cellBase0;
                            }
                            else
                            {
                                int2 param_7 = cell;
                                int param_8 = rowCell;
                                float param_9 = cellBase0 + (float(rowCell) * 2.9500000476837158203125f);
                                _5936 = floorAt(param_7, param_8, param_9);
                            }
                            float floorH = _5936;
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
                _6012 = int2(stepDir.x, 0);
            }
            else
            {
                _6012 = int2(0, stepDir.y);
            }
            int2 to = cell + _6012;
            int2 param_10 = to;
            int param_11 = 1;
            int param_12 = 0;
            int toCode0 = maskCatAt(param_10, param_11, param_12);
            if ((cellCode0 | toCode0) != 0)
            {
                float zCross = here.z + (t * rise);
                if (cellCode0 != 0)
                {
                    _6046 = ambient_contact.w + (float(cellCode0 - 1) / 8.0f);
                }
                else
                {
                    _6046 = ambient_contact.w + (float(toCode0 - 1) / 8.0f);
                }
                float base0 = _6046;
                int row = clamp(int(floor(((zCross - base0) + 0.0500000007450580596923828125f) / 2.9500000476837158203125f)), 0, stories - 1);
                float2 crossing = start + (direction * t);
                if (alongX)
                {
                    _6084 = float2(float(stepDir.x), 0.0f);
                }
                else
                {
                    _6084 = float2(0.0f, float(stepDir.y));
                }
                float2 edgeStep = _6084;
                if (cellCode0 != 0)
                {
                    int2 param_13 = cell;
                    int param_14 = row;
                    float2 param_15 = (crossing - float2(cell)) - (edgeStep * 0.00999999977648258209228515625f);
                    _6100 = effectiveRoomAt(param_13, param_14, param_15);
                }
                else
                {
                    _6100 = 0;
                }
                int roomA = _6100;
                if (toCode0 != 0)
                {
                    int2 param_16 = to;
                    int param_17 = row;
                    float2 param_18 = (crossing - float2(to)) + (edgeStep * 0.00999999977648258209228515625f);
                    _6121 = effectiveRoomAt(param_16, param_17, param_18);
                }
                else
                {
                    _6121 = 0;
                }
                int roomB = _6121;
                bool _6141 = roomA != roomB;
                bool _6149;
                if (_6141)
                {
                    _6149 = (roomA > 0) || (roomB > 0);
                }
                else
                {
                    _6149 = _6141;
                }
                if (_6149)
                {
                    if (row == 0)
                    {
                        _6155 = base0;
                    }
                    else
                    {
                        int2 param_19 = to;
                        int param_20 = row;
                        float param_21 = base0 + (float(row) * 2.9500000476837158203125f);
                        int2 param_22 = cell;
                        int param_23 = row;
                        float param_24 = floorAt(param_19, param_20, param_21);
                        _6155 = floorAt(param_22, param_23, param_24);
                    }
                    float floorH_1 = _6155;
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
                _6221 = int2(stepDir.x, 0);
            }
            else
            {
                _6221 = int2(0, stepDir.y);
            }
            cell += _6221;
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
    bool _4791 = xy.x < (-0.449999988079071044921875f);
    bool _4798;
    if (!_4791)
    {
        _4798 = xy.y < (-0.449999988079071044921875f);
    }
    else
    {
        _4798 = _4791;
    }
    bool _4808;
    if (!_4798)
    {
        _4808 = xy.x > (lotSz.x + 0.449999988079071044921875f);
    }
    else
    {
        _4808 = _4798;
    }
    bool _4818;
    if (!_4808)
    {
        _4818 = xy.y > (lotSz.y + 0.449999988079071044921875f);
    }
    else
    {
        _4818 = _4808;
    }
    if (_4818)
    {
        return false;
    }
    int2 cg = clamp(int2(floor(xy * 8.0f)), int2(0, 0), (vAoSize - 1).xx);
    int y = vAoYBase + cg.y;
    int allMaxB = int((voxelMap.Load(int3(int2(cg.x, y), 0)).w * 255.0f) + 0.5f);
    bool _4850 = allMaxB == 0;
    bool _4863;
    if (!_4850)
    {
        _4863 = qMinZ > ((float(allMaxB - 1) * 0.125f) - 3.61999988555908203125f);
    }
    else
    {
        _4863 = _4850;
    }
    if (_4863)
    {
        return false;
    }
    int allMinB = int((voxelMap.Load(int3(int2(vAoSize + cg.x, y), 0)).w * 255.0f) + 0.5f);
    bool _4882 = allMinB > 0;
    bool _4893;
    if (_4882)
    {
        _4893 = qMaxZ < ((float(allMinB - 1) * 0.125f) - 4.38000011444091796875f);
    }
    else
    {
        _4893 = _4882;
    }
    if (_4893)
    {
        return false;
    }
    int s1MaxB = int((voxelMap.Load(int3(int2((2 * vAoSize) + cg.x, y), 0)).w * 255.0f) + 0.5f);
    bool _4913 = s1MaxB == 0;
    bool _4924;
    if (!_4913)
    {
        _4924 = qMinZ > ((float(s1MaxB - 1) * 0.125f) - 3.61999988555908203125f);
    }
    else
    {
        _4924 = _4913;
    }
    if (_4924)
    {
        int upMinB = int((voxelMap.Load(int3(int2((3 * vAoSize) + cg.x, y), 0)).w * 255.0f) + 0.5f);
        bool _4943 = upMinB == 0;
        bool _4954;
        if (!_4943)
        {
            _4954 = qMaxZ < ((float(upMinB - 1) * 0.125f) - 4.38000011444091796875f);
        }
        else
        {
            _4954 = _4943;
        }
        if (_4954)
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
    bool _4089 = maxR < 0.5f;
    bool _4100;
    if (!_4089)
    {
        _4100 = (maxR - 14.8999996185302734375f) < (kMin - pad);
    }
    else
    {
        _4100 = _4089;
    }
    if (_4100)
    {
        return 0.0f;
    }
    float4 gB = voxelMap.GatherBlue(_voxelMap_sampler, gUv) * 255.0f;
    bool _4114 = gR.x > 0.5f;
    bool _4124;
    if (_4114)
    {
        _4124 = (gR.x - 14.8999996185302734375f) >= (kMin - pad);
    }
    else
    {
        _4124 = _4114;
    }
    bool _4135;
    if (_4124)
    {
        _4135 = (gB.x - 16.1000003814697265625f) <= (kMax + pad);
    }
    else
    {
        _4135 = _4124;
    }
    bool _4138 = gR.y > 0.5f;
    bool _4148;
    if (_4138)
    {
        _4148 = (gR.y - 14.8999996185302734375f) >= (kMin - pad);
    }
    else
    {
        _4148 = _4138;
    }
    bool _4158;
    if (_4148)
    {
        _4158 = (gB.y - 16.1000003814697265625f) <= (kMax + pad);
    }
    else
    {
        _4158 = _4148;
    }
    bool _4161 = gR.z > 0.5f;
    bool _4171;
    if (_4161)
    {
        _4171 = (gR.z - 14.8999996185302734375f) >= (kMin - pad);
    }
    else
    {
        _4171 = _4161;
    }
    bool _4181;
    if (_4171)
    {
        _4181 = (gB.z - 16.1000003814697265625f) <= (kMax + pad);
    }
    else
    {
        _4181 = _4171;
    }
    bool _4184 = gR.w > 0.5f;
    bool _4194;
    if (_4184)
    {
        _4194 = (gR.w - 14.8999996185302734375f) >= (kMin - pad);
    }
    else
    {
        _4194 = _4184;
    }
    bool _4204;
    if (_4194)
    {
        _4204 = (gB.w - 16.1000003814697265625f) <= (kMax + pad);
    }
    else
    {
        _4204 = _4194;
    }
    bool4 cand = bool4(_4135, _4158, _4181, _4204);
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
    float _4436;
    if (f00 == 0)
    {
        _4436 = 0.0f;
    }
    else
    {
        _4436 = smoothstep(-pad, kTop, ((float(f00) / 256.0f) - 16.0f) - kMin) * smoothstep(-pad, kTop, kMax - ((float((r00.z * 256) + r00.w) / 256.0f) - 16.0f));
    }
    float v00 = _4436;
    float _4470;
    if (f10 == 0)
    {
        _4470 = 0.0f;
    }
    else
    {
        _4470 = smoothstep(-pad, kTop, ((float(f10) / 256.0f) - 16.0f) - kMin) * smoothstep(-pad, kTop, kMax - ((float((r10.z * 256) + r10.w) / 256.0f) - 16.0f));
    }
    float v10 = _4470;
    float _4504;
    if (f01 == 0)
    {
        _4504 = 0.0f;
    }
    else
    {
        _4504 = smoothstep(-pad, kTop, ((float(f01) / 256.0f) - 16.0f) - kMin) * smoothstep(-pad, kTop, kMax - ((float((r01.z * 256) + r01.w) / 256.0f) - 16.0f));
    }
    float v01 = _4504;
    float _4538;
    if (f11 == 0)
    {
        _4538 = 0.0f;
    }
    else
    {
        _4538 = smoothstep(-pad, kTop, ((float(f11) / 256.0f) - 16.0f) - kMin) * smoothstep(-pad, kTop, kMax - ((float((r11.z * 256) + r11.w) / 256.0f) - 16.0f));
    }
    float v11 = _4538;
    return lerp(lerp(v00, v10, f.x), lerp(v01, v11, f.x), f.y);
}

float evalHullInterval3D(float3 qSub, float3 halfStepQ, float pad, float kTop, int2 oSize, int halfH, float topMarginHalf, int2 sliceMax, float2 lotSz, float2 invVSize)
{
    float2 op0 = float2(((qSub.x - qSub.y) + lotSz.x) * 16.0f, (((qSub.x + qSub.y) * 8.0f) - (qSub.z * 20.0f)) + topMarginHalf);
    bool _4609 = any(bool2(op0.x < 0.0f.xx.x, op0.y < 0.0f.xx.y));
    bool _4619;
    if (!_4609)
    {
        _4619 = op0.x >= float(oSize.x);
    }
    else
    {
        _4619 = _4609;
    }
    bool _4628;
    if (!_4619)
    {
        _4628 = op0.y >= float(halfH);
    }
    else
    {
        _4628 = _4619;
    }
    if (_4628)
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
    bool _4716 = any(bool2(op1.x < 0.0f.xx.x, op1.y < 0.0f.xx.y));
    bool _4726;
    if (!_4716)
    {
        _4726 = op1.x >= float(oSize.x);
    }
    else
    {
        _4726 = _4716;
    }
    bool _4735;
    if (!_4726)
    {
        _4735 = op1.y >= float(halfH);
    }
    else
    {
        _4735 = _4726;
    }
    if (_4735)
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
    float2 _4991 = (-marginPx).xx;
    bool _4993 = any(bool2(op0Mid.x < _4991.x, op0Mid.y < _4991.y));
    bool _5005;
    if (!_4993)
    {
        _5005 = op0Mid.x >= (float(oSize.x) + marginPx);
    }
    else
    {
        _5005 = _4993;
    }
    bool _5016;
    if (!_5005)
    {
        _5016 = op0Mid.y >= (float(halfH) + marginPx);
    }
    else
    {
        _5016 = _5005;
    }
    if (_5016)
    {
        return;
    }
    float3 qBMid = float3(lotSz.y - qMid.y, qMid.x, qMid.z);
    float2 op1Mid = float2(((qBMid.x - qBMid.y) + lotSz.x) * 16.0f, (((qBMid.x + qBMid.y) * 8.0f) - (qBMid.z * 20.0f)) + topMarginHalf);
    float2 _5057 = (-marginPx).xx;
    bool _5059 = any(bool2(op1Mid.x < _5057.x, op1Mid.y < _5057.y));
    bool _5071;
    if (!_5059)
    {
        _5071 = op1Mid.x >= (float(oSize.x) + marginPx);
    }
    else
    {
        _5071 = _5059;
    }
    bool _5082;
    if (!_5071)
    {
        _5082 = op1Mid.y >= (float(halfH) + marginPx);
    }
    else
    {
        _5082 = _5071;
    }
    if (_5082)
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
    bool _3714 = any(bool2(wp.x < 0.5f.xx.x, wp.y < 0.5f.xx.y));
    bool _3724;
    if (!_3714)
    {
        float2 _3721 = wSize - 0.5f.xx;
        _3724 = any(bool2(wp.x >= _3721.x, wp.y >= _3721.y));
    }
    else
    {
        _3724 = _3714;
    }
    if (_3724)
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
    bool _3867 = wpMid.x < (ambient_dynShadowBounds.x - rBound);
    bool _3878;
    if (!_3867)
    {
        _3878 = wpMid.y < (ambient_dynShadowBounds.y - rBound);
    }
    else
    {
        _3878 = _3867;
    }
    bool _3889;
    if (!_3878)
    {
        _3889 = wpMid.x > (ambient_dynShadowBounds.z + rBound);
    }
    else
    {
        _3889 = _3878;
    }
    bool _3900;
    if (!_3889)
    {
        _3900 = wpMid.y > (ambient_dynShadowBounds.w + rBound);
    }
    else
    {
        _3900 = _3889;
    }
    if (_3900)
    {
        return;
    }
    bool _3908 = any(bool2(wpMid.x < (-3.0f).xx.x, wpMid.y < (-3.0f).xx.y));
    bool _3918;
    if (!_3908)
    {
        float2 _3915 = wSize + 3.0f.xx;
        _3918 = any(bool2(wpMid.x >= _3915.x, wpMid.y >= _3915.y));
    }
    else
    {
        _3918 = _3908;
    }
    if (_3918)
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
    bool _1817 = any(bool2(wp.x < 1.0f.xx.x, wp.y < 1.0f.xx.y));
    bool _1827;
    if (!_1817)
    {
        float2 _1824 = wSize - 1.0f.xx;
        _1827 = any(bool2(wp.x >= _1824.x, wp.y >= _1824.y));
    }
    else
    {
        _1827 = _1817;
    }
    if (_1827)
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
        uint _2073_dummy_parameter;
        float2 wSize = float2(int2(spvTextureSize(worldDepthMap, uint(0), _2073_dummy_parameter)));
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
    bool _2146 = any(bool2(pixel.x < 0.0f.xx.x, pixel.y < 0.0f.xx.y));
    bool _2155;
    if (!_2146)
    {
        _2155 = pixel.x >= ambient_extent.x;
    }
    else
    {
        _2155 = _2146;
    }
    bool _2164;
    if (!_2155)
    {
        _2164 = pixel.y >= ambient_extent.y;
    }
    else
    {
        _2164 = _2155;
    }
    if (_2164)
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
    uint _6321_dummy_parameter;
    float2 gridSize = float2(int2(spvTextureSize(heightMap, uint(0), _6321_dummy_parameter)));
    int2 hMax = int2(gridSize) - int2(1, 1);
    uint _6331_dummy_parameter;
    int2 vSize = int2(spvTextureSize(voxelMap, uint(0), _6331_dummy_parameter));
    bool hasVoxels = vSize.x > 1;
    float2 invVSize = 1.0f.xx / float2(max(vSize, int2(1, 1)));
    uint _6345_dummy_parameter;
    float2 wSize = float2(int2(spvTextureSize(worldDepthMap, uint(0), _6345_dummy_parameter)));
    int _6349;
    if (hasVoxels)
    {
        int2 param = vSize;
        _6349 = voxelAoRows(param);
    }
    else
    {
        _6349 = 1;
    }
    int vAoRows = _6349;
    int vHalfH = ((vSize.x / 2) + 128) + (256 * vAoRows);
    int vAoSize = vSize.x / 4;
    int vAoYBase = vHalfH * 2;
    bool _6376 = hasVoxels && (vAoSize > 0);
    bool _6385;
    if (_6376)
    {
        _6385 = vSize.y >= (vAoYBase + vAoSize);
    }
    else
    {
        _6385 = _6376;
    }
    bool hasColBounds = _6385;
    float vTopMarginHalf = float(64 + (256 * vAoRows));
    int2 vSliceMax = int2(vSize.x - 1, vHalfH - 1);
    float2 lotSz = max(ambient_drift.zw, 1.0f.xx);
    float2 rayProj = float2(32.0f * (outDir.x - outDir.y), (16.0f * (outDir.x + outDir.y)) - (40.0f * outDir.z));
    float projLen = length(rayProj);
    float2 _6427;
    if (projLen > 0.001000000047497451305389404296875f)
    {
        _6427 = rayProj / projLen.xx;
    }
    else
    {
        _6427 = float2(1.0f, 0.0f);
    }
    float2 rayDirPx = _6427;
    float2 rayPerp = float2(-rayDirPx.y, rayDirPx.x);
    float wScale = max(ambient_shadowView.z, 0.5f);
    float drBase = clamp(1.5f / max(projLen, 20.0f), 0.05200000107288360595703125f, 0.0719999969005584716796875f);
    float spanR = rEnd - rStart;
    float farAccel = max(0.0f, (spanR - (32.0f * drBase)) / 496.0f);
    float signedKeyRate = (outDir.x + outDir.y) + (0.800000011920928955078125f * outDir.z);
    float keyRate = abs(signedKeyRate);
    float keyPerPx = signedKeyRate / max(projLen * wScale, 1.0f);
    float horizLen = length(outDir.xy);
    float2 _6493;
    if (horizLen > 9.9999997473787516355514526367188e-05f)
    {
        _6493 = (float2(-outDir.y, outDir.x) / horizLen.xx) * 1.4500000476837158203125f;
    }
    else
    {
        _6493 = float2(1.4500000476837158203125f, 0.0f);
    }
    float2 perpTexel = _6493;
    float lightRadiusScenePx = isFire ? 11.0f : 7.0f;
    float2 diskJitter = 0.0f.xx;
    bool3 _6524 = (abs(outDir.z) < 0.920000016689300537109375f).xxx;
    float3 refAxis = float3(_6524.x ? float3(0.0f, 0.0f, 1.0f).x : float3(1.0f, 0.0f, 0.0f).x, _6524.y ? float3(0.0f, 0.0f, 1.0f).y : float3(1.0f, 0.0f, 0.0f).y, _6524.z ? float3(0.0f, 0.0f, 1.0f).z : float3(1.0f, 0.0f, 0.0f).z);
    float3 coneU = normalize(cross(outDir, refAxis));
    float3 coneV = cross(outDir, coneU);
    float4 laneLit = 1.0f.xxxx;
    float2 simLaneLit = 1.0f.xx;
    float r = rStart;
    float solidRun = 0.0f;
    float lit = 1.0f;
    float _6762;
    float _6945;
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
        float rMid = r + (0.5f * stepLen);
        float3 q = lampLot + (outDir * rMid);
        float xyFromLamp = length(q.xy - lampLot.xy);
        if (xyFromLamp >= (isFire ? 0.449999988079071044921875f : 0.4199999868869781494140625f))
        {
            float2 texel = (q.xy + ambient_frame.w.xx) * ambient_frame.z;
            bool _6616 = all(bool2(texel.x >= 1.0f.xx.x, texel.y >= 1.0f.xx.y));
            bool _6625;
            if (_6616)
            {
                float2 _6622 = gridSize - 1.0f.xx;
                _6625 = all(bool2(texel.x <= _6622.x, texel.y <= _6622.y));
            }
            else
            {
                _6625 = _6616;
            }
            if (_6625)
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
                    bool _6679 = !hasColBounds;
                    bool _6703;
                    if (!_6679)
                    {
                        float2 param_1 = q.xy;
                        float param_2 = q.z - halfDz;
                        float param_3 = q.z + halfDz;
                        int param_4 = vAoSize;
                        int param_5 = vAoYBase;
                        float2 param_6 = lotSz;
                        _6703 = voxelColumnOverlap(param_1, param_2, param_3, param_4, param_5, param_6);
                    }
                    else
                    {
                        _6703 = _6679;
                    }
                    bool checkLampHull = _6703;
                    if (checkLampHull)
                    {
                        float rTiles = clamp(0.0170000009238719940185546875f + ((isFire ? 0.17499999701976776123046875f : 0.125f) * coneFrac), 0.0170000009238719940185546875f, 0.194999992847442626953125f);
                        float pad = 0.2199999988079071044921875f + (1.0499999523162841796875f * rTiles);
                        float kTop = 0.0599999986588954925537109375f + (0.37999999523162841796875f * rTiles);
                        float3 param_7 = q;
                        float3 param_8 = dQ;
                        float3 param_9 = coneU;
                        float3 param_10 = coneV;
                        float param_11 = rTiles;
                        float param_12 = pad;
                        float param_13 = kTop;
                        float param_14 = fade;
                        int2 param_15 = vSize;
                        int param_16 = vHalfH;
                        float param_17 = vTopMarginHalf;
                        int2 param_18 = vSliceMax;
                        float2 param_19 = lotSz;
                        float2 param_20 = invVSize;
                        float4 param_21 = laneLit;
                        stepHullCone4(param_7, param_8, param_9, param_10, param_11, param_12, param_13, param_14, param_15, param_16, param_17, param_18, param_19, param_20, param_21);
                        laneLit = param_21;
                    }
                    if (onSim > 0.5f)
                    {
                        _6762 = smoothstep(0.4000000059604644775390625f, 0.64999997615814208984375f, dToReceiver);
                    }
                    else
                    {
                        _6762 = 1.0f;
                    }
                    float simLampGuard = _6762;
                    if (simLampGuard > 0.00999999977648258209228515625f)
                    {
                        float rSimPx = clamp(0.3499999940395355224609375f + ((isFire ? 2.400000095367431640625f : 1.75f) * coneFrac), 0.3499999940395355224609375f, 2.400000095367431640625f) * wScale;
                        float3 param_22 = q;
                        float3 param_23 = dQ;
                        float param_24 = 0.180000007152557373046875f;
                        float param_25 = rSimPx;
                        float2 param_26 = rayPerp;
                        float param_27 = fade * simLampGuard;
                        float2 param_28 = wSize;
                        float2 param_29 = simLaneLit;
                        stepSimCone2(param_22, param_23, param_24, param_25, param_26, param_27, param_28, param_29);
                        simLaneLit = param_29;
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
                                _6945 = solidRun + stepLen;
                            }
                            else
                            {
                                _6945 = max(0.0f, solidRun - (2.0f * stepLen));
                            }
                            solidRun = _6945;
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
                        float3 param_30 = q;
                        float param_31 = spreadPx;
                        float2 param_32 = rayPerp;
                        float2 param_33 = rayDirPx;
                        float param_34 = keyPerPx;
                        float param_35 = shellDepth;
                        float param_36 = frontSoft;
                        float2 param_37 = diskJitter;
                        float2 seen = hiddenAtSoft(param_30, param_31, param_32, param_33, param_34, param_35, param_36, param_37);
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
    float3 _11389;
    if (tap.w > 0.0199999995529651641845703125f)
    {
        _11389 = tap.xyz / max(tap.w, 0.0500000007450580596923828125f).xxx;
    }
    else
    {
        _11389 = 0.0f.xxx;
    }
    return _11389;
}

float3 gatherRoomBounceGI(float3 here, float2 horizN, float2 nLotXY, float isVertical, float onFlatFloor, float onDynamicSim, int storiesCount)
{
    uint _11406_dummy_parameter;
    int2 bSize = int2(spvTextureSize(bounceMap, uint(0), _11406_dummy_parameter));
    bool _11409 = bSize.x <= 1;
    bool _11417;
    if (!_11409)
    {
        _11417 = ambient_skyExtra.w <= 0.001000000047497451305389404296875f;
    }
    else
    {
        _11417 = _11409;
    }
    if (_11417)
    {
        return 0.0f.xxx;
    }
    int orient = int(ambient_clouds.z + 0.5f);
    float2 _11430;
    if ((orient & 1) == 0)
    {
        _11430 = ambient_drift.zw;
    }
    else
    {
        _11430 = ambient_drift.wz;
    }
    float2 camLotSz = max(_11430, 1.0f.xx);
    bool2 _11447 = (length(horizN) > 0.1500000059604644775390625f).xx;
    float2 surfFwd = normalize(lerp(0.707106769084930419921875f.xx, float2(_11447.x ? horizN.x : 0.707106769084930419921875f.xx.x, _11447.y ? horizN.y : 0.707106769084930419921875f.xx.y), isVertical.xx));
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
    float2 _11597;
    float2 _11604;
    float2 _11611;
    float _11628;
    float _11635;
    float _11643;
    float _11651;
    for (int k = 0; k < 5; k++)
    {
        if (k == 0)
        {
            _11597 = off0;
        }
        else
        {
            if (k == 1)
            {
                _11604 = off1;
            }
            else
            {
                if (k == 2)
                {
                    _11611 = off2;
                }
                else
                {
                    bool2 _11620 = (k == 3).xx;
                    _11611 = float2(_11620.x ? off3.x : off4.x, _11620.y ? off3.y : off4.y);
                }
                _11604 = _11611;
            }
            _11597 = _11604;
        }
        float2 offK = _11597;
        if (k == 0)
        {
            _11628 = w0;
        }
        else
        {
            if (k == 1)
            {
                _11635 = w14.x;
            }
            else
            {
                if (k == 2)
                {
                    _11643 = w14.y;
                }
                else
                {
                    if (k == 3)
                    {
                        _11651 = w14.z;
                    }
                    else
                    {
                        _11651 = w14.w;
                    }
                    _11643 = _11651;
                }
                _11635 = _11643;
            }
            _11628 = _11635;
        }
        float wK = _11628;
        float2 qXY = probeXY + offK;
        bool _11669 = any(bool2(qXY.x < 0.0f.xx.x, qXY.y < 0.0f.xx.y));
        bool _11677;
        if (!_11669)
        {
            _11677 = any(bool2(qXY.x >= camLotSz.x, qXY.y >= camLotSz.y));
        }
        else
        {
            _11677 = _11669;
        }
        if (_11677)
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
    float3 _11732;
    if (wSum > 0.00999999977648258209228515625f)
    {
        _11732 = acc / wSum.xxx;
    }
    else
    {
        _11732 = 0.0f.xxx;
    }
    return _11732;
}

int maskAt(int2 at, int band)
{
    uint _722_dummy_parameter;
    int2 size = int2(spvTextureSize(indoorMap, uint(0), _722_dummy_parameter));
    int2 param = size;
    int bandH = indoorBandH(param);
    bool _729 = at.x < 0;
    bool _736;
    if (!_729)
    {
        _736 = at.y < 0;
    }
    else
    {
        _736 = _729;
    }
    bool _745;
    if (!_736)
    {
        _745 = at.x >= size.x;
    }
    else
    {
        _745 = _736;
    }
    bool _753;
    if (!_745)
    {
        _753 = at.y >= bandH;
    }
    else
    {
        _753 = _745;
    }
    bool _756 = _753 || (band < 0);
    bool _767;
    if (!_756)
    {
        _767 = ((band + 1) * bandH) > size.y;
    }
    else
    {
        _767 = _756;
    }
    if (_767)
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
    float _2412;
    if (best > 9.9999997473787516355514526367188e-05f)
    {
        _2412 = clamp(bestFire / best, 0.0f, 1.0f);
    }
    else
    {
        _2412 = 0.0f;
    }
    return float2(clamp(best * 2.0f, 0.0f, 1.0f), _2412);
}

float2 windowSpillInfo(float3 here, float onGround)
{
    float2 at = here.xy + ambient_frame.w.xx;
    int2 cell = int2(floor(at));
    int2 param = cell;
    int param_1 = 0;
    float param_2 = here.z;
    float ground = floorAt(param, param_1, param_2);
    bool _2450 = onGround <= 0.5f;
    bool _2460;
    if (!_2450)
    {
        _2460 = here.z > ((ground + 2.9500000476837158203125f) - 0.100000001490116119384765625f);
    }
    else
    {
        _2460 = _2450;
    }
    bool _2469;
    if (!_2460)
    {
        int2 param_3 = cell;
        int param_4 = 0;
        _2469 = maskAt(param_3, param_4) >= 2;
    }
    else
    {
        _2469 = _2460;
    }
    if (_2469)
    {
        return 0.0f.xx;
    }
    float best = 0.0f;
    float3 source = 0.0f.xxx;
    float3 glass = 0.0f.xxx;
    int2 _2528;
    int2 _2535;
    for (int y = -3; y <= 3; y++)
    {
        for (int x = -3; x <= 3; x++)
        {
            int2 room = cell + int2(x, y);
            int2 param_5 = room;
            int param_6 = 0;
            int code = maskAt(param_5, param_6);
            bool _2506 = code < 2;
            bool _2513;
            if (!_2506)
            {
                _2513 = (code & 1) == 0;
            }
            else
            {
                _2513 = _2506;
            }
            if (_2513)
            {
                continue;
            }
            for (int d = 0; d < 4; d++)
            {
                if (d == 0)
                {
                    _2528 = int2(1, 0);
                }
                else
                {
                    if (d == 1)
                    {
                        _2535 = int2(-1, 0);
                    }
                    else
                    {
                        bool2 _2545 = (d == 2).xx;
                        _2535 = int2(_2545.x ? int2(0, 1).x : int2(0, -1).x, _2545.y ? int2(0, 1).y : int2(0, -1).y);
                    }
                    _2528 = _2535;
                }
                int2 _step = _2528;
                int2 param_7 = room + _step;
                int param_8 = 0;
                int outside = maskAt(param_7, param_8);
                bool _2557 = outside >= 2;
                bool _2564;
                if (!_2557)
                {
                    _2564 = (outside & 1) == 0;
                }
                else
                {
                    _2564 = _2557;
                }
                if (_2564)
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
    uint _2681_dummy_parameter;
    float2 gridSize = float2(int2(spvTextureSize(heightMap, uint(0), _2681_dummy_parameter)));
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
    float2 _1223;
    if (orientation == 1)
    {
        _1223 = float2(_point.y, size.y - _point.x);
    }
    else
    {
        float2 _1237;
        if (orientation == 2)
        {
            _1237 = size - _point.xy;
        }
        else
        {
            float2 _1247;
            if (orientation == 3)
            {
                _1247 = float2(size.x - _point.y, _point.x);
            }
            else
            {
                _1247 = _point.xy;
            }
            _1237 = _1247;
        }
        _1223 = _1237;
    }
    float2 source = _1223;
    bool _1267 = any(bool2(source.x < 0.0f.xx.x, source.y < 0.0f.xx.y));
    bool _1275;
    if (!_1267)
    {
        _1275 = any(bool2(source.x >= size.x, source.y >= size.y));
    }
    else
    {
        _1275 = _1267;
    }
    if (_1275)
    {
        return 1.0f;
    }
    uint _1283_dummy_parameter;
    int2 mapSize = int2(spvTextureSize(overheadMap, uint(0), _1283_dummy_parameter));
    bool _1290 = mapSize.y >= (mapSize.x * 2);
    bool _1296;
    if (_1290)
    {
        _1296 = mapSize.x > 1;
    }
    else
    {
        _1296 = _1290;
    }
    bool hasBand1 = _1296;
    int2 _1299;
    if (hasBand1)
    {
        _1299 = int2(mapSize.x, mapSize.x);
    }
    else
    {
        _1299 = mapSize;
    }
    int2 baseSize = _1299;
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
        bool _7239 = length(pT - pixel) < (0.699999988079071044921875f * rP);
        bool _7250;
        if (!_7239)
        {
            _7250 = length(pL - pR) < (0.75f * wP);
        }
        else
        {
            _7250 = _7239;
        }
        if (_7250)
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
        bool _7276 = qML.w < 0.25f;
        bool _7287;
        if (_7276)
        {
            _7287 = abs(qML.z - p0.z) < 14.0f;
        }
        else
        {
            _7287 = _7276;
        }
        bool _7293;
        if (_7287)
        {
            _7293 = qMR.w < 0.25f;
        }
        else
        {
            _7293 = _7287;
        }
        bool _7303;
        if (_7293)
        {
            _7303 = abs(qMR.z - p0.z) < 14.0f;
        }
        else
        {
            _7303 = _7293;
        }
        bool _7309;
        if (_7303)
        {
            _7309 = qT.w < 0.25f;
        }
        else
        {
            _7309 = _7303;
        }
        bool _7320;
        if (_7309)
        {
            _7320 = abs(qT.z - p0.z) < 22.0f;
        }
        else
        {
            _7320 = _7309;
        }
        bool _7326;
        if (_7320)
        {
            _7326 = qL.w < 0.25f;
        }
        else
        {
            _7326 = _7320;
        }
        bool _7336;
        if (_7326)
        {
            _7336 = abs(qL.z - p0.z) < 22.0f;
        }
        else
        {
            _7336 = _7326;
        }
        bool _7342;
        if (_7336)
        {
            _7342 = qR.w < 0.25f;
        }
        else
        {
            _7342 = _7336;
        }
        bool _7352;
        if (_7342)
        {
            _7352 = abs(qR.z - p0.z) < 22.0f;
        }
        else
        {
            _7352 = _7342;
        }
        bool _7363;
        if (_7352)
        {
            _7363 = abs(qL.z - qR.z) < 7.5f;
        }
        else
        {
            _7363 = _7352;
        }
        if (_7363)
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
                bool _7402 = (wFacing > 0.319999992847442626953125f) && (wFacing < 0.89999997615814208984375f);
                bool _7408;
                if (_7402)
                {
                    _7408 = nW.z > 0.3499999940395355224609375f;
                }
                else
                {
                    _7408 = _7402;
                }
                bool _7416;
                if (_7408)
                {
                    _7416 = abs(nW.x) > 0.1500000059604644775390625f;
                }
                else
                {
                    _7416 = _7408;
                }
                if (_7416)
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
            bool _7557 = any(bool2(pML_1.x < 0.5f.xx.x, pML_1.y < 0.5f.xx.y));
            bool _7565;
            if (!_7557)
            {
                _7565 = any(bool2(pML_1.x > maxPx.x, pML_1.y > maxPx.y));
            }
            else
            {
                _7565 = _7557;
            }
            bool _7572;
            if (!_7565)
            {
                _7572 = any(bool2(pMR_1.x < 0.5f.xx.x, pMR_1.y < 0.5f.xx.y));
            }
            else
            {
                _7572 = _7565;
            }
            bool _7580;
            if (!_7572)
            {
                _7580 = any(bool2(pMR_1.x > maxPx.x, pMR_1.y > maxPx.y));
            }
            else
            {
                _7580 = _7572;
            }
            bool _7587;
            if (!_7580)
            {
                _7587 = any(bool2(pT_1.x < 0.5f.xx.x, pT_1.y < 0.5f.xx.y));
            }
            else
            {
                _7587 = _7580;
            }
            bool _7595;
            if (!_7587)
            {
                _7595 = any(bool2(pT_1.x > maxPx.x, pT_1.y > maxPx.y));
            }
            else
            {
                _7595 = _7587;
            }
            bool _7602;
            if (!_7595)
            {
                _7602 = any(bool2(pL_1.x < 0.5f.xx.x, pL_1.y < 0.5f.xx.y));
            }
            else
            {
                _7602 = _7595;
            }
            bool _7610;
            if (!_7602)
            {
                _7610 = any(bool2(pL_1.x > maxPx.x, pL_1.y > maxPx.y));
            }
            else
            {
                _7610 = _7602;
            }
            bool _7617;
            if (!_7610)
            {
                _7617 = any(bool2(pR_1.x < 0.5f.xx.x, pR_1.y < 0.5f.xx.y));
            }
            else
            {
                _7617 = _7610;
            }
            bool _7625;
            if (!_7617)
            {
                _7625 = any(bool2(pR_1.x > maxPx.x, pR_1.y > maxPx.y));
            }
            else
            {
                _7625 = _7617;
            }
            if (_7625)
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
            bool _7651 = qML_1.w < 0.25f;
            bool _7662;
            if (_7651)
            {
                _7662 = abs(qML_1.z - p0.z) < 28.0f;
            }
            else
            {
                _7662 = _7651;
            }
            bool _7668;
            if (_7662)
            {
                _7668 = qMR_1.w < 0.25f;
            }
            else
            {
                _7668 = _7662;
            }
            bool _7678;
            if (_7668)
            {
                _7678 = abs(qMR_1.z - p0.z) < 28.0f;
            }
            else
            {
                _7678 = _7668;
            }
            bool _7684;
            if (_7678)
            {
                _7684 = qT_1.w < 0.25f;
            }
            else
            {
                _7684 = _7678;
            }
            bool _7695;
            if (_7684)
            {
                _7695 = abs(qT_1.z - p0.z) < 48.0f;
            }
            else
            {
                _7695 = _7684;
            }
            bool _7701;
            if (_7695)
            {
                _7701 = qL_1.w < 0.25f;
            }
            else
            {
                _7701 = _7695;
            }
            bool _7711;
            if (_7701)
            {
                _7711 = abs(qL_1.z - p0.z) < 48.0f;
            }
            else
            {
                _7711 = _7701;
            }
            bool _7717;
            if (_7711)
            {
                _7717 = qR_1.w < 0.25f;
            }
            else
            {
                _7717 = _7711;
            }
            bool _7727;
            if (_7717)
            {
                _7727 = abs(qR_1.z - p0.z) < 48.0f;
            }
            else
            {
                _7727 = _7717;
            }
            bool _7737;
            if (_7727)
            {
                _7737 = abs(qL_1.z - qR_1.z) < 20.0f;
            }
            else
            {
                _7737 = _7727;
            }
            if (_7737)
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
                    bool _7773 = wFacing_1 >= 0.920000016689300537109375f;
                    bool _7779;
                    if (_7773)
                    {
                        _7779 = nW_1.z > 0.3499999940395355224609375f;
                    }
                    else
                    {
                        _7779 = _7773;
                    }
                    if (_7779)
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
    float2 _1170;
    if (orientation == 1)
    {
        _1170 = float2(camera.y, size.y - camera.x);
    }
    else
    {
        float2 _1184;
        if (orientation == 2)
        {
            _1184 = size - camera;
        }
        else
        {
            float2 _1193;
            if (orientation == 3)
            {
                _1193 = float2(size.x - camera.y, camera.x);
            }
            else
            {
                _1193 = camera;
            }
            _1184 = _1193;
        }
        _1170 = _1184;
    }
    return _1170;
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

float dualViewHullAt(float3 q, int2 oSize, float2 lotSz, float2 jitter, float spreadPx)
{
    int2 param = oSize;
    int aoRows = voxelAoRows(param);
    int halfH = ((oSize.x / 2) + 128) + (256 * aoRows);
    float topMarginHalf = float(64 + (256 * aoRows));
    int2 sliceMax = int2(oSize.x - 1, halfH - 1);
    float3 param_1 = q;
    int2 param_2 = oSize;
    int param_3 = halfH;
    float param_4 = topMarginHalf;
    int2 param_5 = sliceMax;
    float2 param_6 = lotSz;
    float param_7 = spreadPx;
    return dualViewHullAtPrecomp(param_1, param_2, param_3, param_4, param_5, param_6, param_7);
}

float windowSpill(float3 here, float onGround)
{
    float3 param = here;
    float param_1 = onGround;
    return windowSpillInfo(param, param_1).x;
}

float lampNear(float3 q)
{
    float3 param = q;
    return lampNearInfo(param).x;
}

void frag_main()
{
    float _11976;
    if (ambient_extent.w > 0.5f)
    {
        _11976 = ambient_extent.w;
    }
    else
    {
        _11976 = 1.0f;
    }
    float ambScale = _11976;
    float2 rawPx = (floor(gl_FragCoord.xy) + 0.5f.xx) * ambScale;
    bool _11997 = rawPx.x >= ambient_extent.x;
    bool _12006;
    if (!_11997)
    {
        _12006 = rawPx.y >= ambient_extent.y;
    }
    else
    {
        _12006 = _11997;
    }
    if (_12006)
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
    float _12081;
    if (isSprite)
    {
        _12081 = clamp(2.599999904632568359375f * scale, max(2.599999904632568359375f, ambScale * 1.35000002384185791015625f), max(5.5f, 2.599999904632568359375f * scale));
    }
    else
    {
        _12081 = clamp(1.75f * scale, max(1.75f, ambScale), max(4.0f, 1.75f * scale));
    }
    float _step = _12081;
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
    bool _12156 = leftP.w < 0.75f;
    bool _12164;
    if (_12156)
    {
        _12164 = (leftP.w < 0.25f) == isSprite;
    }
    else
    {
        _12164 = _12156;
    }
    bool _12175;
    if (_12164)
    {
        _12175 = abs(p.z - left.z) < maxCont;
    }
    else
    {
        _12175 = _12164;
    }
    bool lOk = _12175;
    bool _12179 = rightP.w < 0.75f;
    bool _12187;
    if (_12179)
    {
        _12187 = (rightP.w < 0.25f) == isSprite;
    }
    else
    {
        _12187 = _12179;
    }
    bool _12198;
    if (_12187)
    {
        _12198 = abs(right.z - p.z) < maxCont;
    }
    else
    {
        _12198 = _12187;
    }
    bool rOk = _12198;
    bool _12202 = upP.w < 0.75f;
    bool _12210;
    if (_12202)
    {
        _12210 = (upP.w < 0.25f) == isSprite;
    }
    else
    {
        _12210 = _12202;
    }
    bool _12221;
    if (_12210)
    {
        _12221 = abs(p.z - up.z) < maxCont;
    }
    else
    {
        _12221 = _12210;
    }
    bool uOk = _12221;
    bool _12225 = downP.w < 0.75f;
    bool _12233;
    if (_12225)
    {
        _12233 = (downP.w < 0.25f) == isSprite;
    }
    else
    {
        _12233 = _12225;
    }
    bool _12244;
    if (_12233)
    {
        _12244 = abs(down.z - p.z) < maxCont;
    }
    else
    {
        _12244 = _12233;
    }
    bool dOk = _12244;
    float creaseTol = max(2.2000000476837158203125f, (0.550000011920928955078125f * _step) / max(scale, 0.25f));
    float dLx = p.z - left.z;
    float dRx = right.z - p.z;
    float dUy = p.z - up.z;
    float dDy = down.z - p.z;
    bool _12280 = lOk && rOk;
    bool _12289;
    if (_12280)
    {
        _12289 = abs(dRx - dLx) < creaseTol;
    }
    else
    {
        _12289 = _12280;
    }
    bool _12297;
    if (_12289)
    {
        _12297 = (dRx * dLx) >= (-0.0500000007450580596923828125f);
    }
    else
    {
        _12297 = _12289;
    }
    bool xSmooth = _12297;
    bool _12301 = uOk && dOk;
    bool _12310;
    if (_12301)
    {
        _12310 = abs(dDy - dUy) < creaseTol;
    }
    else
    {
        _12310 = _12301;
    }
    bool _12317;
    if (_12310)
    {
        _12317 = (dDy * dUy) >= (-0.0500000007450580596923828125f);
    }
    else
    {
        _12317 = _12310;
    }
    bool ySmooth = _12317;
    float dxSpan = _step;
    float dySpan = _step;
    float3 _12324;
    if (xSmooth)
    {
        _12324 = (right - left) * 0.5f;
    }
    else
    {
        float3 _12333;
        if (lOk)
        {
            _12333 = p - left;
        }
        else
        {
            float3 _12341;
            if (rOk)
            {
                _12341 = right - p;
            }
            else
            {
                _12341 = float3(_step / max(scale, 0.25f), 0.0f, 0.0f);
            }
            _12333 = _12341;
        }
        _12324 = _12333;
    }
    float3 dx = _12324;
    float3 _12358;
    if (ySmooth)
    {
        _12358 = (down - up) * 0.5f;
    }
    else
    {
        float3 _12367;
        if (uOk)
        {
            _12367 = p - up;
        }
        else
        {
            float3 _12375;
            if (dOk)
            {
                _12375 = down - p;
            }
            else
            {
                _12375 = float3(0.0f, _step / max(scale, 0.25f), 0.0f);
            }
            _12367 = _12375;
        }
        _12358 = _12367;
    }
    float3 dy = _12358;
    float fineStep = max(1.0f, ambScale);
    bool _12397 = (!lOk) && (!rOk);
    bool _12404;
    if (_12397)
    {
        _12404 = _step > (fineStep + 0.5f);
    }
    else
    {
        _12404 = _12397;
    }
    if (_12404)
    {
        float fineMaxCont = max(1.7999999523162841796875f, (1.35000002384185791015625f * fineStep) / max(scale, 0.25f));
        float2 param_9 = pixel - float2(fineStep, 0.0f);
        float4 lfP = positionAt(param_9);
        float2 param_10 = pixel + float2(fineStep, 0.0f);
        float4 rfP = positionAt(param_10);
        bool _12432 = lfP.w < 0.75f;
        bool _12440;
        if (_12432)
        {
            _12440 = (lfP.w < 0.25f) == isSprite;
        }
        else
        {
            _12440 = _12432;
        }
        bool _12451;
        if (_12440)
        {
            _12451 = abs(p.z - lfP.z) < fineMaxCont;
        }
        else
        {
            _12451 = _12440;
        }
        bool lfOk = _12451;
        bool _12455 = rfP.w < 0.75f;
        bool _12463;
        if (_12455)
        {
            _12463 = (rfP.w < 0.25f) == isSprite;
        }
        else
        {
            _12463 = _12455;
        }
        bool _12474;
        if (_12463)
        {
            _12474 = abs(rfP.z - p.z) < fineMaxCont;
        }
        else
        {
            _12474 = _12463;
        }
        bool rfOk = _12474;
        if (lfOk || rfOk)
        {
            dxSpan = fineStep;
            float3 _12484;
            if (lfOk && rfOk)
            {
                _12484 = (rfP.xyz - lfP.xyz) * 0.5f;
            }
            else
            {
                float3 _12495;
                if (lfOk)
                {
                    _12495 = p - lfP.xyz;
                }
                else
                {
                    _12495 = rfP.xyz - p;
                }
                _12484 = _12495;
            }
            dx = _12484;
        }
    }
    hasVertGrad = uOk || dOk;
    bool _12516 = (!uOk) && (!dOk);
    bool _12523;
    if (_12516)
    {
        _12523 = _step > (fineStep + 0.5f);
    }
    else
    {
        _12523 = _12516;
    }
    if (_12523)
    {
        float fineMaxCont_1 = max(1.7999999523162841796875f, (1.35000002384185791015625f * fineStep) / max(scale, 0.25f));
        float2 param_11 = pixel - float2(0.0f, fineStep);
        float4 ufP = positionAt(param_11);
        float2 param_12 = pixel + float2(0.0f, fineStep);
        float4 dfP = positionAt(param_12);
        bool _12550 = ufP.w < 0.75f;
        bool _12558;
        if (_12550)
        {
            _12558 = (ufP.w < 0.25f) == isSprite;
        }
        else
        {
            _12558 = _12550;
        }
        bool _12569;
        if (_12558)
        {
            _12569 = abs(p.z - ufP.z) < fineMaxCont_1;
        }
        else
        {
            _12569 = _12558;
        }
        bool ufOk = _12569;
        bool _12573 = dfP.w < 0.75f;
        bool _12581;
        if (_12573)
        {
            _12581 = (dfP.w < 0.25f) == isSprite;
        }
        else
        {
            _12581 = _12573;
        }
        bool _12592;
        if (_12581)
        {
            _12592 = abs(dfP.z - p.z) < fineMaxCont_1;
        }
        else
        {
            _12592 = _12581;
        }
        bool dfOk = _12592;
        hasVertGrad = ufOk || dfOk;
        if (hasVertGrad)
        {
            dySpan = fineStep;
            float3 _12603;
            if (ufOk && dfOk)
            {
                _12603 = (dfP.xyz - ufP.xyz) * 0.5f;
            }
            else
            {
                float3 _12614;
                if (ufOk)
                {
                    _12614 = p - ufP.xyz;
                }
                else
                {
                    _12614 = dfP.xyz - p;
                }
                _12603 = _12614;
            }
            dy = _12603;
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
        bool _12689;
        if (lOk)
        {
            _12689 = l2P.w < 0.25f;
        }
        else
        {
            _12689 = lOk;
        }
        bool _12700;
        if (_12689)
        {
            _12700 = abs(left.z - l2.z) < maxCont;
        }
        else
        {
            _12700 = _12689;
        }
        bool _12711;
        if (_12700)
        {
            _12711 = abs(p.z - l2.z) < maxCont2;
        }
        else
        {
            _12711 = _12700;
        }
        bool _12728;
        if (_12711)
        {
            _12728 = abs((p.z - left.z) - (left.z - l2.z)) < creaseTol;
        }
        else
        {
            _12728 = _12711;
        }
        bool l2Ok = _12728;
        bool _12736;
        if (rOk)
        {
            _12736 = r2P.w < 0.25f;
        }
        else
        {
            _12736 = rOk;
        }
        bool _12747;
        if (_12736)
        {
            _12747 = abs(r2.z - right.z) < maxCont;
        }
        else
        {
            _12747 = _12736;
        }
        bool _12758;
        if (_12747)
        {
            _12758 = abs(r2.z - p.z) < maxCont2;
        }
        else
        {
            _12758 = _12747;
        }
        bool _12775;
        if (_12758)
        {
            _12775 = abs((r2.z - right.z) - (right.z - p.z)) < creaseTol;
        }
        else
        {
            _12775 = _12758;
        }
        bool r2Ok = _12775;
        bool _12783;
        if (uOk)
        {
            _12783 = u2P.w < 0.25f;
        }
        else
        {
            _12783 = uOk;
        }
        bool _12794;
        if (_12783)
        {
            _12794 = abs(up.z - u2.z) < maxCont;
        }
        else
        {
            _12794 = _12783;
        }
        bool _12805;
        if (_12794)
        {
            _12805 = abs(p.z - u2.z) < maxCont2;
        }
        else
        {
            _12805 = _12794;
        }
        bool _12822;
        if (_12805)
        {
            _12822 = abs((p.z - up.z) - (up.z - u2.z)) < creaseTol;
        }
        else
        {
            _12822 = _12805;
        }
        bool u2Ok = _12822;
        bool _12830;
        if (dOk)
        {
            _12830 = d2P.w < 0.25f;
        }
        else
        {
            _12830 = dOk;
        }
        bool _12841;
        if (_12830)
        {
            _12841 = abs(d2.z - down.z) < maxCont;
        }
        else
        {
            _12841 = _12830;
        }
        bool _12852;
        if (_12841)
        {
            _12852 = abs(d2.z - p.z) < maxCont2;
        }
        else
        {
            _12852 = _12841;
        }
        bool _12869;
        if (_12852)
        {
            _12869 = abs((d2.z - down.z) - (down.z - p.z)) < creaseTol;
        }
        else
        {
            _12869 = _12852;
        }
        bool d2Ok = _12869;
        if ((xSmooth && l2Ok) && r2Ok)
        {
            dx = (r2 - l2) * 0.25f;
        }
        else
        {
            if (((!xSmooth) && lOk) && rOk)
            {
                float _12892;
                if (l2Ok)
                {
                    _12892 = abs((p.z - left.z) - (left.z - l2.z));
                }
                else
                {
                    _12892 = 10000.0f;
                }
                float errL = _12892;
                float _12912;
                if (r2Ok)
                {
                    _12912 = abs((r2.z - right.z) - (right.z - p.z));
                }
                else
                {
                    _12912 = 10000.0f;
                }
                float errR = _12912;
                float3 _12932;
                if (errR < errL)
                {
                    float3 _12936;
                    if (r2Ok)
                    {
                        _12936 = (r2 - p) * 0.5f;
                    }
                    else
                    {
                        _12936 = right - p;
                    }
                    _12932 = _12936;
                }
                else
                {
                    float3 _12950;
                    if (l2Ok)
                    {
                        _12950 = (p - l2) * 0.5f;
                    }
                    else
                    {
                        _12950 = p - left;
                    }
                    _12932 = _12950;
                }
                dx = _12932;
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
                float _12985;
                if (u2Ok)
                {
                    _12985 = abs((p.z - up.z) - (up.z - u2.z));
                }
                else
                {
                    _12985 = 10000.0f;
                }
                float errU = _12985;
                float _13004;
                if (d2Ok)
                {
                    _13004 = abs((d2.z - down.z) - (down.z - p.z));
                }
                else
                {
                    _13004 = 10000.0f;
                }
                float errD = _13004;
                float3 _13024;
                if (errD < errU)
                {
                    float3 _13028;
                    if (d2Ok)
                    {
                        _13028 = (d2 - p) * 0.5f;
                    }
                    else
                    {
                        _13028 = down - p;
                    }
                    _13024 = _13028;
                }
                else
                {
                    float3 _13042;
                    if (u2Ok)
                    {
                        _13042 = (p - u2) * 0.5f;
                    }
                    else
                    {
                        _13042 = p - up;
                    }
                    _13024 = _13042;
                }
                dy = _13024;
            }
        }
        float zSum = p.z * 2.0f;
        float zW = 2.0f;
        bool _13067;
        if (lOk)
        {
            _13067 = xSmooth || (!rOk);
        }
        else
        {
            _13067 = lOk;
        }
        bool _13077;
        if (_13067)
        {
            _13077 = abs(left.z - p.z) < 2.2000000476837158203125f;
        }
        else
        {
            _13077 = _13067;
        }
        if (_13077)
        {
            zSum += left.z;
            zW += 1.0f;
        }
        bool _13093;
        if (rOk)
        {
            _13093 = xSmooth || (!lOk);
        }
        else
        {
            _13093 = rOk;
        }
        bool _13103;
        if (_13093)
        {
            _13103 = abs(right.z - p.z) < 2.2000000476837158203125f;
        }
        else
        {
            _13103 = _13093;
        }
        if (_13103)
        {
            zSum += right.z;
            zW += 1.0f;
        }
        bool _13119;
        if (uOk)
        {
            _13119 = ySmooth || (!dOk);
        }
        else
        {
            _13119 = uOk;
        }
        bool _13129;
        if (_13119)
        {
            _13129 = abs(up.z - p.z) < 2.2000000476837158203125f;
        }
        else
        {
            _13129 = _13119;
        }
        if (_13129)
        {
            zSum += up.z;
            zW += 1.0f;
        }
        bool _13145;
        if (dOk)
        {
            _13145 = ySmooth || (!uOk);
        }
        else
        {
            _13145 = dOk;
        }
        bool _13155;
        if (_13145)
        {
            _13155 = abs(down.z - p.z) < 2.2000000476837158203125f;
        }
        else
        {
            _13155 = _13145;
        }
        if (_13155)
        {
            zSum += down.z;
            zW += 1.0f;
        }
        bool _13166 = xSmooth && l2Ok;
        bool _13177;
        if (_13166)
        {
            _13177 = abs(l2.z - p.z) < 3.0799999237060546875f;
        }
        else
        {
            _13177 = _13166;
        }
        if (_13177)
        {
            zSum += (l2.z * 0.5f);
            zW += 0.5f;
        }
        bool _13189 = xSmooth && r2Ok;
        bool _13199;
        if (_13189)
        {
            _13199 = abs(r2.z - p.z) < 3.0799999237060546875f;
        }
        else
        {
            _13199 = _13189;
        }
        if (_13199)
        {
            zSum += (r2.z * 0.5f);
            zW += 0.5f;
        }
        bool _13211 = ySmooth && u2Ok;
        bool _13221;
        if (_13211)
        {
            _13221 = abs(u2.z - p.z) < 3.0799999237060546875f;
        }
        else
        {
            _13221 = _13211;
        }
        if (_13221)
        {
            zSum += (u2.z * 0.5f);
            zW += 0.5f;
        }
        bool _13233 = ySmooth && d2Ok;
        bool _13243;
        if (_13233)
        {
            _13243 = abs(d2.z - p.z) < 3.0799999237060546875f;
        }
        else
        {
            _13243 = _13233;
        }
        if (_13243)
        {
            zSum += (d2.z * 0.5f);
            zW += 0.5f;
        }
        pSmooth.z = zSum / zW;
    }
    float3 rawCross = cross(dy, dx);
    float rawLen = length(rawCross);
    float3 _13267;
    if (rawLen > 9.9999997473787516355514526367188e-06f)
    {
        _13267 = rawCross / rawLen.xxx;
    }
    else
    {
        _13267 = float3(0.0f, 0.0f, 1.0f);
    }
    float3 n = _13267;
    if (n.z < 0.0f)
    {
        n = -n;
    }
    float3 nSurf = n;
    float gradJump = max(abs(dx.z) / max(dxSpan / scale, 0.5f), abs(dy.z) / max(dySpan / scale, 0.5f));
    float3 _13307;
    if (centre.w > 0.25f)
    {
        _13307 = n;
    }
    else
    {
        _13307 = normalize(lerp(n, float3(0.0f, 0.0f, 1.0f), 0.25f.xxx));
    }
    float3 normal = _13307;
    uint _13320_dummy_parameter;
    int2 vSize = int2(spvTextureSize(voxelMap, uint(0), _13320_dummy_parameter));
    bool hasVoxels = vSize.x > 1;
    int _13327;
    if (hasVoxels)
    {
        int2 param_17 = vSize;
        _13327 = voxelAoRows(param_17);
    }
    else
    {
        _13327 = 1;
    }
    int vAoRows = _13327;
    int vHalfH = ((vSize.x / 2) + 128) + (256 * vAoRows);
    int vAoSize = vSize.x / 4;
    int vAoYBase = vHalfH * 2;
    bool _13354 = hasVoxels && (vAoSize > 0);
    bool _13363;
    if (_13354)
    {
        _13363 = vSize.y >= (vAoYBase + vAoSize);
    }
    else
    {
        _13363 = _13354;
    }
    bool hasColBounds = _13363;
    float vTopMarginHalf = float(64 + (256 * vAoRows));
    int2 vSliceMax = int2(vSize.x - 1, vHalfH - 1);
    float2 lotSz = max(ambient_drift.zw, 1.0f.xx);
    bool _13384 = centre.w < 0.25f;
    bool _13393;
    if (_13384)
    {
        uint _13390_dummy_parameter;
        _13393 = int2(spvTextureSize(simMaskMap, uint(0), _13390_dummy_parameter)).x > 1;
    }
    else
    {
        _13393 = _13384;
    }
    float _13394;
    if (_13393)
    {
        _13394 = simMaskMap.Sample(_simMaskMap_sampler, pixel / ambient_extent.xy).x;
    }
    else
    {
        _13394 = 0.0f;
    }
    float simMaskVal = _13394;
    float onAvatarMask = smoothstep(0.100000001490116119384765625f, 0.449999988079071044921875f, simMaskVal);
    float radius = ambient_params.x;
    float thickness = ambient_params.w;
    float visibility = 1.0f;
    float3 bentNormal = normal;
    bool hasObjectGTAO = false;
    bool worldSpaceAO = ambient_sunLot.w > 0.0f;
    bool _13426 = !worldSpaceAO;
    bool _13432;
    if (_13426)
    {
        _13432 = ambient_params.y > 0.001000000047497451305389404296875f;
    }
    else
    {
        _13432 = _13426;
    }
    bool runScreenGTAO = _13432 && (onAvatarMask < 0.5f);
    if (runScreenGTAO)
    {
        visibility = 0.0f;
        float3 bentAccum = 0.0f.xxx;
        float3 _13444;
        if (centre.w < 0.25f)
        {
            _13444 = pSmooth + (normal * 0.949999988079071044921875f);
        }
        else
        {
            _13444 = p;
        }
        float3 pAO = _13444;
        float _13458;
        if (centre.w > 0.25f)
        {
            _13458 = radius * 1.85000002384185791015625f;
        }
        else
        {
            _13458 = radius;
        }
        float aoDistLimit = _13458;
        float2 _13538;
        for (int slice = 0; slice < 4; slice++)
        {
            float phi = ((float(slice) + 0.5f) * 3.1415927410125732421875f) / 4.0f;
            float2 direction = float2(cos(phi), sin(phi));
            float3 axis = float3(direction.y, -direction.x, 0.0f);
            float3 projected = normal - (axis * dot(normal, axis));
            float projectedLength = max(length(projected), 9.9999997473787516355514526367188e-05f);
            float cosN = clamp(projected.z / projectedLength, -1.0f, 1.0f);
            float n_1 = sign(dot(projected.xy, direction)) * acos(cosN);
            float sliceRadialShift = (float(slice) + 0.5f) / 4.0f;
            float2 horizons = 0.0f.xx;
            for (int side = 0; side < 2; side++)
            {
                if (side == 0)
                {
                    _13538 = direction;
                }
                else
                {
                    _13538 = -direction;
                }
                float2 sideDirection = _13538;
                float best = -1.0f;
                for (int i = 0; i < 4; i++)
                {
                    float t = (float(i) + sliceRadialShift) / 4.0f;
                    float2 offset = (sideDirection * (((radius * t) * t) + 1.5f)) * scale;
                    float2 samplePixel = pixel + offset;
                    bool _13578 = any(bool2(samplePixel.x < 0.0f.xx.x, samplePixel.y < 0.0f.xx.y));
                    bool _13587;
                    if (!_13578)
                    {
                        _13587 = samplePixel.x >= ambient_extent.x;
                    }
                    else
                    {
                        _13587 = _13578;
                    }
                    bool _13596;
                    if (!_13587)
                    {
                        _13596 = samplePixel.y >= ambient_extent.y;
                    }
                    else
                    {
                        _13596 = _13587;
                    }
                    if (_13596)
                    {
                        break;
                    }
                    float2 param_18 = samplePixel;
                    float4 samplePos = positionAt(param_18);
                    bool _13606 = samplePos.w > 0.75f;
                    bool _13619;
                    if (!_13606)
                    {
                        bool _13612 = centre.w < 0.25f;
                        bool _13618;
                        if (_13612)
                        {
                            _13618 = samplePos.w > 0.25f;
                        }
                        else
                        {
                            _13618 = _13612;
                        }
                        _13619 = _13618;
                    }
                    else
                    {
                        _13619 = _13606;
                    }
                    if (_13619)
                    {
                        continue;
                    }
                    float3 delta = samplePos.xyz - pAO;
                    float _distance = length(delta);
                    float distW = smoothstep(1.0f, 0.0f, _distance / max(aoDistLimit, 1.0f));
                    float falloff = (distW * distW) * clamp((thickness - delta.z) / (0.5f * thickness), 0.0f, 1.0f);
                    float cosine = lerp(-1.0f, delta.z / max(_distance, 9.9999997473787516355514526367188e-05f), falloff);
                    best = max(best, cosine);
                }
                if (side == 0)
                {
                    horizons.x = acos(clamp(best, -1.0f, 1.0f));
                }
                else
                {
                    horizons.y = -acos(clamp(best, -1.0f, 1.0f));
                }
            }
            float h1 = n_1 + min(horizons.x - n_1, 1.57079637050628662109375f);
            float h0 = n_1 + max(horizons.y - n_1, -1.57079637050628662109375f);
            float sinN = sin(n_1);
            float sliceVis = (projectedLength * 0.25f) * ((((-cos((2.0f * h0) - n_1)) + cosN) + ((2.0f * h0) * sinN)) + (((-cos((2.0f * h1) - n_1)) + cosN) + ((2.0f * h1) * sinN)));
            visibility += sliceVis;
            float bentAng = 0.5f * (h0 + h1);
            float3 sliceBent = float3(direction * sin(bentAng), cos(bentAng));
            bentAccum += (sliceBent * max(sliceVis, 0.0199999995529651641845703125f));
        }
        visibility = clamp(visibility / 4.0f, 0.0f, 1.0f);
        float bentLen = length(bentAccum);
        if (bentLen > 9.9999997473787516355514526367188e-05f)
        {
            bentNormal = normalize(lerp(normal, bentAccum / bentLen.xxx, clamp(ambient_params.y, 0.0f, 1.0f).xxx));
        }
    }
    float mbA = 0.116488002240657806396484375f;
    float mbB = -0.4132219851016998291015625f;
    float mbC = 1.29644405841827392578125f;
    float multiBounceVis = pow(clamp(visibility * ((visibility * ((mbA * visibility) + mbB)) + mbC), 0.0f, 1.0f), 1.2999999523162841796875f);
    float occlusion = clamp(lerp(1.0f, multiBounceVis, ambient_params.y), 0.20000000298023223876953125f, 1.0f);
    float _13808;
    if (centre.w < 0.25f)
    {
        _13808 = (0.62000000476837158203125f - closedCentreDepth) / 0.0030000000260770320892333984375f;
    }
    else
    {
        _13808 = ((0.62000000476837158203125f - groundMap.Load(int3(fullPx, 0)).x) / 0.0030000000260770320892333984375f) + ambient_view.w;
    }
    float key = _13808;
    float2 param_19 = p.xy;
    float param_20 = key;
    bool param_21 = centre.w > 0.25f;
    float2 param_22 = ambient_frame.xy;
    float3 here = lotPoint(param_19, param_20, param_21, param_22);
    float riseHere;
    if (centre.w > 0.25f)
    {
        riseHere = 0.0f;
    }
    else
    {
        bool _13850 = ambient_sunLot.w > 0.0f;
        bool _13858;
        if (_13850)
        {
            uint _13855_dummy_parameter;
            _13858 = int2(spvTextureSize(overheadMap, uint(0), _13855_dummy_parameter)).x > 1;
        }
        else
        {
            _13858 = _13850;
        }
        if (_13858)
        {
            float2 param_23 = pixel;
            float gAtHere = groundAt(param_23);
            float _13868;
            if (gAtHere > (-10000.0f))
            {
                float2 param_24 = p.xy;
                float param_25 = gAtHere / 27.7128124237060546875f;
                bool param_26 = true;
                float2 param_27 = ambient_frame.xy;
                _13868 = lotPoint(param_24, param_25, param_26, param_27).z;
            }
            else
            {
                float2 param_28 = here.xy;
                float param_29 = ambient_contact.w;
                _13868 = terrainBaseClamped(param_28, param_29);
            }
            float fallbackBaseZ = _13868;
            float2 param_30 = here.xy;
            float param_31 = fallbackBaseZ;
            float groundBaseZ = terrainBaseAt(param_30, param_31);
            riseHere = max(0.0f, here.z - groundBaseZ) * 40.0f;
        }
        else
        {
            float2 param_32 = pixel;
            bool _13910 = groundAt(param_32) < (-10000.0f);
            bool _13919;
            if (!_13910)
            {
                float2 param_33 = pixel + float2(0.0f, 4.0f);
                _13919 = groundAt(param_33) < (-10000.0f);
            }
            else
            {
                _13919 = _13910;
            }
            float _13920;
            if (_13919)
            {
                _13920 = max(20.0f, (here.z - ambient_contact.w) * 40.0f);
            }
            else
            {
                float2 param_34 = pixel;
                float param_35 = p.z;
                _13920 = riseAt(param_34, param_35);
            }
            riseHere = _13920;
        }
    }
    float _13945;
    if (centre.w > 0.25f)
    {
        _13945 = 1.0f;
    }
    else
    {
        _13945 = smoothstep(0.449999988079071044921875f, 0.75f, dot(nSurf, float3(0.0f, -0.866025388240814208984375f, 0.5f)));
    }
    float onGround = (1.0f - smoothstep(2.0f, 6.0f, riseHere)) * _13945;
    uint _13958_dummy_parameter;
    float4 _13961;
    if (int2(spvTextureSize(liftMap, uint(0), _13958_dummy_parameter)).x > 1)
    {
        _13961 = liftMap.Load(int3(fullPx, 0));
    }
    else
    {
        _13961 = 0.0f.xxxx;
    }
    float4 lift = _13961;
    bool onSnow = lift.z > 0.5f;
    if (onSnow)
    {
        here += float3(0.5f * lift.x, 0.5f * lift.x, lift.y);
        onGround = 1.0f;
        occlusion = 1.0f;
    }
    int2 hereCell = int2(floor(here.xy + ambient_frame.w.xx));
    int storiesCount = indoorStories();
    int2 param_36 = hereCell;
    int param_37 = 0;
    float param_38 = here.z;
    float hereBase0 = floorAt(param_36, param_37, param_38);
    int candUpperRow = clamp(int(floor(((here.z - hereBase0) / 2.9500000476837158203125f) + 0.5f)), 1, max(1, (storiesCount - 1)));
    float _14025;
    if (candUpperRow < storiesCount)
    {
        int2 param_39 = hereCell;
        int param_40 = candUpperRow;
        float param_41 = -100.0f;
        _14025 = floorAt(param_39, param_40, param_41);
    }
    else
    {
        _14025 = -100.0f;
    }
    float floor2Z = _14025;
    float _14041;
    if (floor2Z > (-50.0f))
    {
        _14041 = (1.0f - smoothstep(0.07999999821186065673828125f, 0.2199999988079071044921875f, abs(here.z - floor2Z))) * smoothstep(0.550000011920928955078125f, 0.819999992847442626953125f, dot(nSurf, float3(0.0f, -0.866025388240814208984375f, 0.5f)));
    }
    else
    {
        _14041 = 0.0f;
    }
    float onLevel2Floor = _14041;
    float onFlatFloor = max(onGround, onLevel2Floor);
    float onDynamicSim = onAvatarMask;
    bool _14066 = (onDynamicSim < 0.9900000095367431640625f) && hasVoxels;
    bool _14072;
    if (_14066)
    {
        _14072 = ambient_shadowView.w > 0.5f;
    }
    else
    {
        _14072 = _14066;
    }
    bool _14078;
    if (_14072)
    {
        _14078 = centre.w < 0.25f;
    }
    else
    {
        _14078 = _14072;
    }
    if (_14078)
    {
        float2 wpSelf = ambient_shadowView.xy + (p.xy * ambient_shadowView.z);
        bool _14095 = wpSelf.x >= ambient_dynShadowBounds.x;
        bool _14103;
        if (_14095)
        {
            _14103 = wpSelf.y >= ambient_dynShadowBounds.y;
        }
        else
        {
            _14103 = _14095;
        }
        bool _14111;
        if (_14103)
        {
            _14111 = wpSelf.x <= ambient_dynShadowBounds.z;
        }
        else
        {
            _14111 = _14103;
        }
        bool _14119;
        if (_14111)
        {
            _14119 = wpSelf.y <= ambient_dynShadowBounds.w;
        }
        else
        {
            _14119 = _14111;
        }
        if (_14119)
        {
            uint _14125_dummy_parameter;
            float2 wSize = float2(int2(spvTextureSize(worldDepthMap, uint(0), _14125_dummy_parameter)));
            bool _14129 = all(bool2(wpSelf.x >= 0.0f.xx.x, wpSelf.y >= 0.0f.xx.y));
            bool _14136;
            if (_14129)
            {
                _14136 = all(bool2(wpSelf.x < wSize.x, wpSelf.y < wSize.y));
            }
            else
            {
                _14136 = _14129;
            }
            if (_14136)
            {
                float wSelf = worldDepthMap.Load(int3(clamp(int2(floor(wpSelf)), int2(0, 0), int2(wSize) - int2(1, 1)), 0)).x;
                bool _14153 = wSelf < 0.99989998340606689453125f;
                bool _14163;
                if (_14153)
                {
                    _14163 = abs(((0.62000000476837158203125f - wSelf) / 0.0030000000260770320892333984375f) - key) < 0.550000011920928955078125f;
                }
                else
                {
                    _14163 = _14153;
                }
                if (_14163)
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
    bool _14176 = worldSpaceAO && (!onSnow);
    bool _14182;
    if (_14176)
    {
        _14182 = centre.w < 0.25f;
    }
    else
    {
        _14182 = _14176;
    }
    if (((_14182 && (onFlatFloor < 0.5f)) && (onDynamicSim < 0.5f)) && (roofSnow < 0.5f))
    {
        float _14196;
        if (hasVertGrad)
        {
            _14196 = dot(nSurf, float3(0.0f, -0.866025388240814208984375f, 0.5f));
        }
        else
        {
            _14196 = 0.0f;
        }
        float upCheck = _14196;
        float wallStoryRel = max(0.0f, (here.z - hereBase0) - (floor(max(0.0f, (here.z - hereBase0) + 0.0500000007450580596923828125f) / 2.9500000476837158203125f) * 2.9500000476837158203125f));
        float midWallBand = smoothstep(0.4600000083446502685546875f, 0.60000002384185791015625f, wallStoryRel) * (1.0f - smoothstep(2.6700000762939453125f, 2.809999942779541015625f, wallStoryRel));
        float upLo = lerp(0.2800000011920928955078125f, 0.560000002384185791015625f, midWallBand);
        float upHi = lerp(0.439999997615814208984375f, 0.7200000286102294921875f, midWallBand);
        if (upCheck < upHi)
        {
            float3 param_42 = here;
            float2 param_43 = p.xy;
            float param_44 = key;
            float param_45 = nSurf.x;
            float3 param_46;
            float2 param_47;
            float _14251 = matchArchWall(param_42, param_43, param_44, param_45, param_46, param_47);
            matchedWallPos = param_46;
            matchedWallN = param_47;
            archWallMatch = _14251;
            if (archWallMatch > 0.001000000047497451305389404296875f)
            {
                archWallMatch *= (1.0f - smoothstep(upLo, upHi, upCheck));
                float2 wallPlaneXY = matchedWallPos.xy - (matchedWallN * 0.0350000001490116119384765625f);
                float frontOfWall = smoothstep(-0.300000011920928955078125f, -0.1599999964237213134765625f, dot(here.xy - wallPlaneXY, matchedWallN));
                if (hasVoxels && (frontOfWall > 0.001000000047497451305389404296875f))
                {
                    float3 param_48 = float3(wallPlaneXY + (matchedWallN * 0.0500000007450580596923828125f), here.z);
                    int2 param_49 = vSize;
                    int param_50 = vHalfH;
                    float param_51 = vTopMarginHalf;
                    int2 param_52 = vSliceMax;
                    float2 param_53 = lotSz;
                    float param_54 = 0.1599999964237213134765625f;
                    float h0_1 = dualViewHullSolid(param_48, param_49, param_50, param_51, param_52, param_53, param_54);
                    float3 param_55 = float3(wallPlaneXY + (matchedWallN * 0.1599999964237213134765625f), here.z);
                    int2 param_56 = vSize;
                    int param_57 = vHalfH;
                    float param_58 = vTopMarginHalf;
                    int2 param_59 = vSliceMax;
                    float2 param_60 = lotSz;
                    float param_61 = 0.14000000059604644775390625f;
                    float hA = dualViewHullSolid(param_55, param_56, param_57, param_58, param_59, param_60, param_61);
                    float3 param_62 = here + float3(matchedWallN * 0.07999999821186065673828125f, 0.0f);
                    int2 param_63 = vSize;
                    int param_64 = vHalfH;
                    float param_65 = vTopMarginHalf;
                    int2 param_66 = vSliceMax;
                    float2 param_67 = lotSz;
                    float param_68 = 0.1599999964237213134765625f;
                    float hB = dualViewHullSolid(param_62, param_63, param_64, param_65, param_66, param_67, param_68);
                    float selfHull = frontOfWall * max(h0_1, max(hA, hB));
                    archWallMatch *= (1.0f - smoothstep(0.180000007152557373046875f, 0.579999983310699462890625f, selfHull));
                }
            }
        }
    }
    bool _14374 = ((!onSnow) && hasVertGrad) && (archWallMatch < 0.5f);
    bool _14380;
    if (_14374)
    {
        _14380 = centre.w < 0.25f;
    }
    else
    {
        _14380 = _14374;
    }
    bool _14383 = _14380 && (onLevel2Floor < 0.25f);
    bool _14389;
    if (_14383)
    {
        _14389 = ambient_sunLot.w > 0.0f;
    }
    else
    {
        _14389 = _14383;
    }
    bool _14393 = _14389 && (riseHere > 115.0f);
    bool _14400;
    if (_14393)
    {
        float3 param_69 = here;
        _14400 = indoors(param_69) < 0.20000000298023223876953125f;
    }
    else
    {
        _14400 = _14393;
    }
    float _14401;
    if (_14400)
    {
        _14401 = (smoothstep(115.0f, 124.0f, riseHere) * smoothstep(0.319999992847442626953125f, 0.60000002384185791015625f, dot(normal, float3(0.0f, -0.866025388240814208984375f, 0.5f)))) * (1.0f - archWallMatch);
    }
    else
    {
        _14401 = 0.0f;
    }
    float highRoof = _14401;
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
    bool _14445 = (onFlatFloor > 0.5f) && worldSpaceAO;
    bool _14462;
    if (_14445)
    {
        bool _14450 = ambient_params.y > 0.001000000047497451305389404296875f;
        bool _14461;
        if (!_14450)
        {
            bool _14460;
            if (onSnow)
            {
                _14460 = ambient_contact.y > 0.0f;
            }
            else
            {
                _14460 = onSnow;
            }
            _14461 = _14460;
        }
        else
        {
            _14461 = _14450;
        }
        _14462 = _14461;
    }
    else
    {
        _14462 = _14445;
    }
    if (_14462)
    {
        float3 param_70 = here;
        wallFloor = floorWallAO(param_70);
        bool _14469 = !onSnow;
        bool _14475;
        if (_14469)
        {
            _14475 = ambient_params.y > 0.001000000047497451305389404296875f;
        }
        else
        {
            _14475 = _14469;
        }
        if (_14475)
        {
            occlusion *= (1.0f - ((0.4199999868869781494140625f * clamp(ambient_params.y, 0.0f, 1.0f)) * clamp(wallFloor, 0.0f, 1.35000002384185791015625f)));
        }
    }
    float contact = 1.0f;
    if (worldSpaceAO)
    {
        bool _14499 = ((centre.w > 0.25f) || onSnow) || (onLevel2Floor > 0.5f);
        bool _14519;
        if (_14499)
        {
            bool _14504 = ambient_contact.y > 0.0f;
            bool _14518;
            if (!_14504)
            {
                bool _14511 = (!onSnow) && hasVoxels;
                bool _14517;
                if (_14511)
                {
                    _14517 = ambient_params.y > 0.001000000047497451305389404296875f;
                }
                else
                {
                    _14517 = _14511;
                }
                _14518 = _14517;
            }
            else
            {
                _14518 = _14504;
            }
            _14519 = _14518;
        }
        else
        {
            _14519 = _14499;
        }
        if (_14519)
        {
            if (hasVoxels)
            {
                int levelRow = (onLevel2Floor > 0.5f) ? candUpperRow : 0;
                float voxelContact = 0.0f;
                float3 param_71 = here;
                int param_72 = levelRow;
                int2 param_73 = vSize;
                float param_74;
                float _14539 = voxelGroundAO(param_71, param_72, param_73, param_74);
                voxelContact = param_74;
                float voxelHemi = _14539;
                float borderDist = min(min(here.x, lotSz.x - here.x), min(here.y, lotSz.y - here.y));
                if ((onLevel2Floor <= 0.5f) && (borderDist < 0.3499999940395355224609375f))
                {
                    float wOff = 1.0f - smoothstep(-0.0500000007450580596923828125f, 0.3499999940395355224609375f, borderDist);
                    float offContact = 0.0f;
                    float3 param_75 = here;
                    float param_76 = scale;
                    float param_77;
                    float _14577 = offLotGroundAO(param_75, param_76, param_77);
                    offContact = param_77;
                    float offHemi = _14577;
                    voxelContact = max(voxelContact, offContact * wOff);
                    voxelHemi = max(voxelHemi, offHemi * wOff);
                }
                bool _14590 = !onSnow;
                bool _14596;
                if (_14590)
                {
                    _14596 = ambient_params.y > 0.001000000047497451305389404296875f;
                }
                else
                {
                    _14596 = _14590;
                }
                if (_14596)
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
                    uint _14645_dummy_parameter;
                    int2 footSize = int2(spvTextureSize(footMap, uint(0), _14645_dummy_parameter));
                    float2 invFootSize = 1.0f.xx / float2(footSize);
                    float2 at = (here.xy + ambient_frame.w.xx) * detail;
                    float best_1 = 0.0f;
                    float sum = 0.0f;
                    int2 base = int2(floor(at - 1.5f.xx));
                    float _14758;
                    float _14766;
                    float _14774;
                    int2 _14793;
                    int2 _14799;
                    for (int qy = 0; qy < 4; qy += 2)
                    {
                        for (int qx = 0; qx < 4; qx += 2)
                        {
                            int2 qb = base + int2(qx, qy);
                            bool _14693 = (qb.x + 1) < 0;
                            bool _14701;
                            if (!_14693)
                            {
                                _14701 = (qb.y + 1) < 0;
                            }
                            else
                            {
                                _14701 = _14693;
                            }
                            bool _14710;
                            if (!_14701)
                            {
                                _14710 = qb.x >= footSize.x;
                            }
                            else
                            {
                                _14710 = _14701;
                            }
                            bool _14719;
                            if (!_14710)
                            {
                                _14719 = qb.y >= footSize.y;
                            }
                            else
                            {
                                _14719 = _14710;
                            }
                            if (_14719)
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
                                    _14758 = g.x;
                                }
                                else
                                {
                                    if (k == 1)
                                    {
                                        _14766 = g.y;
                                    }
                                    else
                                    {
                                        if (k == 2)
                                        {
                                            _14774 = g.z;
                                        }
                                        else
                                        {
                                            _14774 = g.w;
                                        }
                                        _14766 = _14774;
                                    }
                                    _14758 = _14766;
                                }
                                float stored = _14758;
                                if (stored >= 1.0f)
                                {
                                    continue;
                                }
                                if (k == 0)
                                {
                                    _14793 = int2(0, 1);
                                }
                                else
                                {
                                    if (k == 1)
                                    {
                                        _14799 = int2(1, 1);
                                    }
                                    else
                                    {
                                        bool2 _14805 = (k == 2).xx;
                                        _14799 = int2(_14805.x ? int2(1, 0).x : int2(0, 0).x, _14805.y ? int2(1, 0).y : int2(0, 0).y);
                                    }
                                    _14793 = _14799;
                                }
                                int2 qo = _14793;
                                int2 texel = qb + qo;
                                bool _14815 = any(bool2(texel.x < int2(0, 0).x, texel.y < int2(0, 0).y));
                                bool _14823;
                                if (!_14815)
                                {
                                    _14823 = any(bool2(texel.x >= footSize.x, texel.y >= footSize.y));
                                }
                                else
                                {
                                    _14823 = _14815;
                                }
                                if (_14823)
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
                                best_1 = max(best_1, w);
                                sum += w;
                            }
                        }
                    }
                    float3 param_78 = here;
                    float feet = max(clamp((0.819999992847442626953125f * best_1) + (0.0350000001490116119384765625f * sum), 0.0f, 1.0f), simFootAO(param_78));
                    uint _14883_dummy_parameter;
                    float2 gridSize = float2(int2(spvTextureSize(heightMap, uint(0), _14883_dummy_parameter)));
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
        bool _14925 = onGround > 0.0f;
        bool _14931;
        if (_14925)
        {
            _14931 = ambient_contact.y > 0.0f;
        }
        else
        {
            _14931 = _14925;
        }
        if (_14931)
        {
            float contactRadius = ambient_contact.x;
            float2 footHere = p.xy + float2(0.0f, riseHere);
            float covered = 0.0f;
            for (int d = 0; d < 8; d++)
            {
                float phi_1 = (((float(d) + 0.5f) * 2.0f) * 3.1415927410125732421875f) / 8.0f;
                float2 direction_1 = float2(cos(phi_1), sin(phi_1));
                float dirShift = 0.20000000298023223876953125f + (0.25f * float(d & 1));
                float best_2 = 0.0f;
                for (int i_1 = 1; i_1 <= 3; i_1++)
                {
                    float t_1 = (float(i_1) - dirShift) / 3.0f;
                    float2 samplePixel_1 = pixel + (((direction_1 * contactRadius) * t_1) * scale);
                    bool _14998 = any(bool2(samplePixel_1.x < 0.0f.xx.x, samplePixel_1.y < 0.0f.xx.y));
                    bool _15007;
                    if (!_14998)
                    {
                        _15007 = samplePixel_1.x >= ambient_extent.x;
                    }
                    else
                    {
                        _15007 = _14998;
                    }
                    bool _15016;
                    if (!_15007)
                    {
                        _15016 = samplePixel_1.y >= ambient_extent.y;
                    }
                    else
                    {
                        _15016 = _15007;
                    }
                    if (_15016)
                    {
                        break;
                    }
                    float2 param_79 = samplePixel_1;
                    float4 q = positionAt(param_79);
                    if (q.w > 0.75f)
                    {
                        continue;
                    }
                    float2 param_80 = samplePixel_1;
                    float param_81 = q.z;
                    float rise = riseAt(param_80, param_81);
                    float height = (rise - riseHere) / 0.866025388240814208984375f;
                    float along = length(((q.xy + float2(0.0f, rise)) - footHere) * float2(1.0f, 2.0f));
                    if ((height < 1.0f) || (along > contactRadius))
                    {
                        continue;
                    }
                    float near_1 = 1.0f - (along / contactRadius);
                    best_2 = max(best_2, (height / ((height + (0.5f * along)) + 2.0f)) * near_1);
                }
                covered += best_2;
            }
            contact = 1.0f - ((ambient_contact.y * onGround) * clamp((covered / 8.0f) * 4.0f, 0.0f, 1.0f));
        }
    }
    float nUp = dot(nSurf, float3(0.0f, -0.866025388240814208984375f, 0.5f));
    float nToward = dot(nSurf, float3(0.0f, 0.5f, 0.866025388240814208984375f));
    float nRight = nSurf.x;
    float3 nLot = float3((nToward + nRight) * 0.707106769084930419921875f, (nToward - nRight) * 0.707106769084930419921875f, nUp);
    float2 _15122;
    if (length(nLot.xy) > 0.1500000059604644775390625f)
    {
        _15122 = normalize(nLot.xy);
    }
    else
    {
        _15122 = 0.0f.xx;
    }
    float2 horizN = _15122;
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
        float3 param_82 = hereSurf + float3(insideOffset, 0.0f);
        inside = indoors(param_82);
    }
    float2 param_83 = hereSurf.xy;
    float param_84 = hereSurf.z;
    float hereRelZ = hereSurf.z - terrainBaseAt(param_83, param_84);
    float vertSkyLift = 1.0f;
    bool _15262 = ((isVertical > 0.00999999977648258209228515625f) && (!onSnow)) && (onDynamicSim < 0.5f);
    bool _15268;
    if (_15262)
    {
        _15268 = ambient_params.y > 0.001000000047497451305389404296875f;
    }
    else
    {
        _15268 = _15262;
    }
    if (_15268)
    {
        float3 _15278;
        if ((centre.w < 0.25f) && (!worldSpaceAO))
        {
            float2 param_85 = p.xy;
            float param_86 = pSmooth.z / 27.7128124237060546875f;
            bool param_87 = false;
            float2 param_88 = ambient_frame.xy;
            _15278 = lotPoint(param_85, param_86, param_87, param_88);
        }
        else
        {
            _15278 = hereSurf;
        }
        float3 hereWall = _15278;
        float2 param_89 = hereWall.xy;
        float param_90 = hereWall.z;
        float wallRelZ = hereWall.z - terrainBaseAt(param_89, param_90);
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
        float _15378;
        if (worldSpaceAO)
        {
            float3 param_91 = hereWall;
            float2 param_92 = horizN;
            _15378 = wallCornerAO(param_91, param_92);
        }
        else
        {
            _15378 = 0.0f;
        }
        float cornerOcc = _15378;
        float cornerAO = 1.0f - ((0.3400000035762786865234375f * aoStr) * cornerOcc);
        float wallFloorZ = (hereWall.z - wallRelZ) + (storyIdx * 2.9500000476837158203125f);
        float _15406;
        if (hasVoxels && worldSpaceAO)
        {
            float3 param_93 = hereWall;
            float2 param_94 = horizN;
            float param_95 = wallFloorZ;
            int2 param_96 = vSize;
            int param_97 = vHalfH;
            float param_98 = vTopMarginHalf;
            int2 param_99 = vSliceMax;
            float2 param_100 = lotSz;
            _15406 = voxelWallAO(param_93, param_94, param_95, param_96, param_97, param_98, param_99, param_100) * (1.0f - (0.7200000286102294921875f * cornerOcc));
        }
        else
        {
            _15406 = 0.0f;
        }
        float staticWallOcc = _15406;
        float _15434;
        if (worldSpaceAO)
        {
            float3 param_101 = hereWall;
            float2 param_102 = horizN;
            _15434 = simWallProximityAO(param_101, param_102) * (1.0f - (0.64999997615814208984375f * cornerOcc));
        }
        else
        {
            _15434 = 0.0f;
        }
        float simWallOcc = _15434;
        float combinedWallOcc = max(staticWallOcc, simWallOcc);
        float vWallOcc = staticWallOcc + ((combinedWallOcc - staticWallOcc) * 0.5f);
        float vWallAO = 1.0f - ((0.439999997615814208984375f * aoStr) * vWallOcc);
        occlusion = lerp(occlusion, 1.0f, (0.7200000286102294921875f * isVertical) * cornerOcc);
        occlusion = max(((occlusion * baseAO) * cornerAO) * vWallAO, 0.2199999988079071044921875f);
    }
    float isObjectSprite = (((float(centre.w < 0.25f) * (1.0f - onFlatFloor)) * (1.0f - isVertical)) * (1.0f - roofCalm)) * (1.0f - onDynamicSim);
    bool _15502 = ((!onSnow) && (isObjectSprite > 0.00999999977648258209228515625f)) && worldSpaceAO;
    bool _15508;
    if (_15502)
    {
        _15508 = ambient_params.y > 0.001000000047497451305389404296875f;
    }
    else
    {
        _15508 = _15502;
    }
    if (_15508)
    {
        float aoParam = clamp(ambient_params.y, 0.0f, 1.0f);
        uint _15519_dummy_parameter;
        float _15522;
        if (int2(spvTextureSize(objectAoMap, uint(0), _15519_dummy_parameter)).x > 1)
        {
            _15522 = (1.0f - objectAoMap.Load(int3(int2(gl_FragCoord.xy), 0)).x) * isObjectSprite;
        }
        else
        {
            _15522 = 0.0f;
        }
        float creviceOcc = _15522;
        float2 fineScene = (pixel - ambient_view.xy) / max(scale, 0.25f).xx;
        float2 param_103 = fineScene;
        float param_104 = pSmooth.z / 27.7128124237060546875f;
        bool param_105 = false;
        float2 param_106 = ambient_frame.xy;
        float3 hereObj = lotPoint(param_103, param_104, param_105, param_106);
        float2 param_107 = hereObj.xy;
        float param_108 = hereObj.z;
        float hereObjRelZ = hereObj.z - terrainBaseAt(param_107, param_108);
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
            bool _15622;
            if (hasVoxels)
            {
                _15622 = all(bool2(hereObj.xy.x >= 0.0f.xx.x, hereObj.xy.y >= 0.0f.xx.y));
            }
            else
            {
                _15622 = hasVoxels;
            }
            bool _15630;
            if (_15622)
            {
                _15630 = all(bool2(hereObj.xy.x < lotSz.x, hereObj.xy.y < lotSz.y));
            }
            else
            {
                _15630 = _15622;
            }
            if (_15630)
            {
                float2 param_109 = hereObj.xy;
                int param_110 = spriteRow;
                int2 param_111 = vSize;
                float3 selfGround = sampleBakedGroundAO(param_109, param_110, param_111);
                selfBase = clamp((0.23999999463558197021484375f + (selfGround.x * 0.579999983310699462890625f)) + (selfGround.y * 0.36000001430511474609375f), 0.0f, 1.0f);
            }
            float rootFade = 1.0f - smoothstep(0.0199999995529651641845703125f, 0.2599999904632568359375f, storySpriteZ);
            worldSpriteOcc += ((0.25f * selfBase) * rootFade);
        }
        float3 param_112 = hereObj;
        int param_113 = spriteRow;
        float param_114 = storySpriteZ;
        float wallCrevice = spriteWallProximityAO(param_112, param_113, param_114) * (1.0f - smoothstep(2.599999904632568359375f, 2.9500000476837158203125f, storySpriteZ));
        worldSpriteOcc += (0.25f * wallCrevice);
        worldSpriteOcc = clamp(worldSpriteOcc, 0.0f, 0.439999997615814208984375f) * isObjectSprite;
        float combinedObjOcc = 1.0f - ((1.0f - creviceOcc) * (1.0f - (worldSpriteOcc * (1.0f - (0.449999988079071044921875f * creviceOcc)))));
        occlusion = max(occlusion * (1.0f - (aoParam * combinedObjOcc)), 0.2199999988079071044921875f);
    }
    float lit = 1.0f;
    float litColumn = 1.0f;
    float litShell = 1.0f;
    float window = 0.0f;
    bool _15705 = ambient_sunLot.w > 0.0f;
    bool _15711;
    if (_15705)
    {
        _15711 = ambient_params.z > 0.001000000047497451305389404296875f;
    }
    else
    {
        _15711 = _15705;
    }
    bool _15720;
    if (_15711)
    {
        uint _15717_dummy_parameter;
        _15720 = int2(spvTextureSize(sunShadowMap, uint(0), _15717_dummy_parameter)).x > 1;
    }
    else
    {
        _15720 = _15711;
    }
    if (_15720)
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
    float3 _15807;
    if (centre.w > 0.25f)
    {
        _15807 = nSurf;
    }
    else
    {
        _15807 = normalize(lerp(spriteLampNormal, nSurf, onLevel2Floor.xxx));
    }
    float3 lampNormal = _15807;
    float fireGainEst = ambient_lamp.z * lerp(2.349999904632568359375f, 1.14999997615814208984375f, smoothstep(0.3499999940395355224609375f, 1.35000002384185791015625f, ambient_lamp.z));
    bool _15829 = lampCount > 0;
    bool _15842;
    if (_15829)
    {
        bool _15834 = ambient_lamp.z > 0.001000000047497451305389404296875f;
        bool _15841;
        if (!_15834)
        {
            _15841 = ambient_extent.z > 5.5f;
        }
        else
        {
            _15841 = _15834;
        }
        _15842 = _15841;
    }
    else
    {
        _15842 = _15829;
    }
    if (_15842)
    {
        float _15936;
        float _15992;
        float _16033;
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
            float _distance_1 = length(toLamp);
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
                _15936 = reach * (1.41999995708465576171875f + (0.07999999821186065673828125f * flicker01));
            }
            else
            {
                _15936 = reach * 1.35000002384185791015625f;
            }
            float lampReach = _15936;
            if (_distance_1 >= lampReach)
            {
                continue;
            }
            float3 direction_2 = toLamp / max(_distance_1, 9.9999997473787516355514526367188e-05f).xxx;
            float normD = clamp(_distance_1 / max(lampReach, 9.9999997473787516355514526367188e-05f), 0.0f, 1.0f);
            float win = clamp(1.0f - (normD * normD), 0.0f, 1.0f);
            float falloff_1 = (1.12000000476837158203125f * (win * win)) / (1.0f + ((11.0f * normD) * normD));
            float nearBulb = 1.0f - smoothstep(14.0f, 34.0f, _distance_1);
            if (isFire)
            {
                _15992 = clamp((dot(lampNormal, direction_2) * 0.64999997615814208984375f) + 0.3499999940395355224609375f, 0.0f, 1.0f);
            }
            else
            {
                _15992 = clamp((dot(lampNormal, direction_2) * 0.7200000286102294921875f) + 0.2800000011920928955078125f, 0.0f, 1.0f);
            }
            float facing = _15992;
            facing = lerp(facing, 1.0f, nearBulb);
            float rawContrib = ((strength * flicker) * falloff_1) * facing;
            if (rawContrib < 0.00120000005699694156646728515625f)
            {
                continue;
            }
            bool _16028 = ambient_extent.z < 0.5f;
            bool _16044;
            if (_16028)
            {
                if (isFire)
                {
                    _16033 = fireGainEst;
                }
                else
                {
                    _16033 = ambient_lamp.z;
                }
                _16044 = (rawContrib * _16033) < 0.0005000000237487256526947021484375f;
            }
            else
            {
                _16044 = _16028;
            }
            if (_16044)
            {
                continue;
            }
            float3 lampLot = 0.0f.xxx;
            float sameSide = 1.0f;
            if (sides)
            {
                float2 param_115 = lamp.xy;
                float param_116 = lamp.z;
                bool param_117 = false;
                float2 param_118 = ambient_frame.xy;
                lampLot = lotPoint(param_115, param_116, param_117, param_118);
                float3 param_119 = lampLot;
                bool _16068 = indoors(param_119) > 0.25f;
                bool _16088;
                if (_16068)
                {
                    bool _16072 = roofCalm > 0.20000000298023223876953125f;
                    bool _16087;
                    if (!_16072)
                    {
                        bool _16077 = inside < 0.25f;
                        bool _16086;
                        if (_16077)
                        {
                            _16086 = hereSurf.z > (lampLot.z + 1.0f);
                        }
                        else
                        {
                            _16086 = _16077;
                        }
                        _16087 = _16086;
                    }
                    else
                    {
                        _16087 = _16072;
                    }
                    _16088 = _16087;
                }
                else
                {
                    _16088 = _16068;
                }
                if (_16088)
                {
                    continue;
                }
                float3 param_120 = hereSurf;
                float3 param_121 = lampLot;
                float param_122 = onFlatFloor;
                sameSide = lampFloorVis(param_120, param_121, param_122);
                if (sameSide <= 0.00999999977648258209228515625f)
                {
                    continue;
                }
                float3 param_123 = hereSurf;
                float3 param_124 = lampLot;
                float param_125 = onFlatFloor;
                float2 param_126 = horizN;
                sameSide *= lampWallVis(param_123, param_124, param_125, param_126);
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
            falloff_1 *= smoothstep(0.00120000005699694156646728515625f, 0.0035000001080334186553955078125f, contrib);
            maxNearBulb = max(maxNearBulb, nearBulb * clamp((strength * falloff_1) * sameSide, 0.0f, 1.0f));
            float open = 1.0f;
            if (sides)
            {
                float3 param_127 = hereSurf;
                float3 param_128 = lampLot;
                float param_129 = onFlatFloor;
                float param_130 = isVertical;
                float param_131 = nUp;
                float2 param_132 = lerp(horizN, 0.0f.xx, onDynamicSim.xx);
                bool param_133 = isFire;
                float param_134 = onDynamicSim;
                open = lampMarch(param_127, param_128, param_129, param_130, param_131, param_132, param_133, param_134);
            }
            else
            {
                for (int i_2 = 1; i_2 < 16; i_2++)
                {
                    float t_2 = ((float(i_2) - 0.5f) / 16.0f) * _distance_1;
                    bool _16191;
                    if (isFire)
                    {
                        _16191 = (_distance_1 - t_2) < 22.0f;
                    }
                    else
                    {
                        _16191 = isFire;
                    }
                    if (_16191)
                    {
                        continue;
                    }
                    float3 q_1 = pLamp + (direction_2 * t_2);
                    float2 samplePixel_2 = ambient_view.xy + (q_1.xy * scale);
                    bool _16212 = any(bool2(samplePixel_2.x < 0.0f.xx.x, samplePixel_2.y < 0.0f.xx.y));
                    bool _16221;
                    if (!_16212)
                    {
                        _16221 = samplePixel_2.x >= ambient_extent.x;
                    }
                    else
                    {
                        _16221 = _16212;
                    }
                    bool _16230;
                    if (!_16221)
                    {
                        _16230 = samplePixel_2.y >= ambient_extent.y;
                    }
                    else
                    {
                        _16230 = _16221;
                    }
                    if (_16230)
                    {
                        break;
                    }
                    float2 param_135 = samplePixel_2;
                    float4 samplePos_1 = positionAt(param_135);
                    float sampleZ = samplePos_1.z;
                    bool _16243 = samplePos_1.w > 0.25f;
                    bool _16249;
                    if (_16243)
                    {
                        _16249 = samplePos_1.w < 0.75f;
                    }
                    else
                    {
                        _16249 = _16243;
                    }
                    if (_16249)
                    {
                        float2 param_136 = samplePos_1.xy;
                        float param_137 = samplePos_1.z / 27.7128124237060546875f;
                        bool param_138 = true;
                        float2 param_139 = ambient_frame.xy;
                        float3 sampleLot = lotPoint(param_136, param_137, param_138, param_139);
                        sampleZ = ((sampleLot.x + sampleLot.y) + (0.800000011920928955078125f * sampleLot.z)) * 27.7128124237060546875f;
                    }
                    float h = sampleZ - q_1.z;
                    if (h > 2.0f)
                    {
                        float thickFade = 1.0f - smoothstep(0.64999997615814208984375f * thickness, thickness, h);
                        open = min(open, 1.0f - (thickFade * clamp((h - 2.0f) / ((0.100000001490116119384765625f * t_2) + 3.0f), 0.0f, 1.0f)));
                    }
                }
            }
            if (isFire)
            {
                float3 fireTint = lerp(float3(1.0f, 0.23999999463558197021484375f, 0.02999999932944774627685546875f), float3(1.0f, 0.4199999868869781494140625f, 0.07999999821186065673828125f), flicker01.xxx);
                fireLight += (fireTint * (((((strength * flicker) * falloff_1) * facing) * open) * sameSide));
            }
            else
            {
                float3 coreLampCol = lerp(float3(1.08000004291534423828125f, 0.980000019073486328125f, 0.86000001430511474609375f), float3(1.0f, 0.819999992847442626953125f, 0.579999983310699462890625f), smoothstep(0.07999999821186065673828125f, 0.64999997615814208984375f, normD).xxx);
                lampLight += (coreLampCol * ((((strength * falloff_1) * facing) * open) * sameSide));
            }
        }
    }
    float nightFactor = clamp(ambient_weather.w, 0.0f, 1.0f);
    float lowSun = 1.0f - smoothstep(0.119999997317790985107421875f, 0.519999980926513671875f, ambient_sunLot.z);
    float _16369;
    if (ambient_tone.w >= 0.0f)
    {
        _16369 = clamp(ambient_tone.w, 0.0f, 1.0f);
    }
    else
    {
        _16369 = 0.5f + (0.449999988079071044921875f * lowSun);
    }
    float dayProgress = _16369;
    float param_140 = dayProgress;
    float3 param_141;
    float3 param_142;
    float3 param_143;
    dayPalette(param_140, param_141, param_142, param_143);
    float3 warmSun = param_141;
    float3 coolShade = param_142;
    float3 dayWindowColor = param_143;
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
    float _16470;
    if (runScreenGTAO || hasObjectGTAO)
    {
        _16470 = lerp(1.0f, smoothstep(-0.4199999868869781494140625f, 0.519999980926513671875f, dot(bentNormal, sunViewDir)), 0.4199999868869781494140625f * isObjectSprite);
    }
    else
    {
        _16470 = 1.0f;
    }
    float bentSunOcc = _16470;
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
    bool _16611 = !onSnow;
    bool _16620;
    if (_16611)
    {
        uint _16617_dummy_parameter;
        _16620 = int2(spvTextureSize(sceneColorMap, uint(0), _16617_dummy_parameter)).x > 1;
    }
    else
    {
        _16620 = _16611;
    }
    if (_16620)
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
    float3 _16661;
    if (((!onSnow) && hasSceneAlbedo) && (occlusion < 0.999000012874603271484375f))
    {
        float param_144 = occlusion;
        float3 param_145 = bounceAlbedo;
        _16661 = lerp(occlusion.xxx, multiBounceAO(param_144, param_145), lerp(0.63999998569488525390625f, 0.2599999904632568359375f, isObjectSprite).xxx);
    }
    else
    {
        _16661 = occlusion.xxx;
    }
    float3 mbOcc = _16661;
    bool _16684 = (!onSnow) && worldSpaceAO;
    bool _16690;
    if (_16684)
    {
        _16690 = ambient_params.y > 0.001000000047497451305389404296875f;
    }
    else
    {
        _16690 = _16684;
    }
    float3 _16691;
    if (_16690)
    {
        float3 param_146 = hereSurf;
        float2 param_147 = horizN;
        float2 param_148 = nLot.xy;
        float param_149 = isVertical;
        float param_150 = onFlatFloor;
        float param_151 = onDynamicSim;
        int param_152 = storiesCount;
        _16691 = gatherRoomBounceGI(param_146, param_147, param_148, param_149, param_150, param_151, param_152);
    }
    else
    {
        _16691 = 0.0f.xxx;
    }
    float3 roomBounceGI = _16691;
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
    float _16872;
    if (dayProgress < 0.5f)
    {
        _16872 = smoothstep(0.550000011920928955078125f, 0.800000011920928955078125f, nightFactor) * (1.0f - smoothstep(0.85000002384185791015625f, 0.980000019073486328125f, nightFactor));
    }
    else
    {
        _16872 = smoothstep(0.2800000011920928955078125f, 0.579999983310699462890625f, nightFactor) * (1.0f - smoothstep(0.7200000286102294921875f, 0.959999978542327880859375f, nightFactor));
    }
    float twilight = _16872;
    float3 blueHour = float3(0.863165557384490966796875f, 0.99945485591888427734375f, 1.40832269191741943359375f);
    float lampShare = dot(totalLamps, float3(0.2125999927520751953125f, 0.715200006961822509765625f, 0.072200000286102294921875f)) / ((ambient_lamp.w + dot(totalLamps, float3(0.2125999927520751953125f, 0.715200006961822509765625f, 0.072200000286102294921875f))) + 9.9999997473787516355514526367188e-05f);
    tint = lerp(tint, blueHour, ((((twilight * lerp(1.0f, 0.3499999940395355224609375f, inside)) * ambient_tone.x) * 0.699999988079071044921875f) * (1.0f - lampShare)).xxx);
    float3 moonLit = float3(0.63999998569488525390625f, 0.819999992847442626953125f, 1.37999999523162841796875f);
    float3 moonShade = float3(0.540000021457672119140625f, 0.7200000286102294921875f, 1.440000057220458984375f);
    float3 moon = lerp(moonShade, moonLit, lit.xxx);
    tint = lerp(tint, moon, (((nightFactor * lerp(1.0f, 0.4199999868869781494140625f, inside)) * 0.87999999523162841796875f) * (1.0f - lampShare)).xxx);
    light *= tint;
    bool _16947 = nightFactor > 0.0500000007450580596923828125f;
    bool _16953;
    if (_16947)
    {
        _16953 = ambient_sunLot.w > 0.0f;
    }
    else
    {
        _16953 = _16947;
    }
    bool _16959;
    if (_16953)
    {
        _16959 = centre.w > 0.25f;
    }
    else
    {
        _16959 = _16953;
    }
    if (_16959)
    {
        float3 param_153 = here;
        float param_154 = onGround;
        float2 spill = windowSpillInfo(param_153, param_154);
        float3 spillColor = lerp(float3(1.0f, 0.819999992847442626953125f, 0.579999983310699462890625f), float3(1.0f, 0.3400000035762786865234375f, 0.0500000007450580596923828125f), spill.y.xxx);
        light += (spillColor * (((occlusion * 0.699999988079071044921875f) * nightFactor) * spill.x));
    }
    bool _16987 = ambient_weather.x > 0.60000002384185791015625f;
    bool _16994;
    if (!_16987)
    {
        _16994 = ambient_skyExtra.z > 0.5f;
    }
    else
    {
        _16994 = _16987;
    }
    bool _17000;
    if (_16994)
    {
        _17000 = ambient_skyExtra.y < 0.5f;
    }
    else
    {
        _17000 = _16994;
    }
    if (_17000)
    {
        float lSlot = floor(ambient_weather.z / 7.0f);
        float _17012;
        if (ambient_skyExtra.z > 0.5f)
        {
            _17012 = 0.550000011920928955078125f;
        }
        else
        {
            _17012 = (ambient_weather.x - 0.60000002384185791015625f) * 1.60000002384185791015625f;
        }
        float lChance = _17012;
        float2 param_155 = float2(lSlot, 3.0f);
        float lStrikes = step(hash12(param_155), lChance);
        float2 param_156 = float2(lSlot, 7.0f);
        float lDt = ((ambient_weather.z - (lSlot * 7.0f)) - 1.0f) - (4.0f * hash12(param_156));
        float _17044;
        if (lDt < 0.0f)
        {
            _17044 = 0.0f;
        }
        else
        {
            float _17054;
            if (lDt < 0.180000007152557373046875f)
            {
                _17054 = 0.0f;
            }
            else
            {
                _17054 = 0.699999988079071044921875f * exp((-(lDt - 0.180000007152557373046875f)) * 9.0f);
            }
            _17044 = exp((-lDt) * 10.0f) + _17054;
        }
        float lFlash = _17044;
        lFlash = clamp(lFlash * lStrikes, 0.0f, 1.0f);
        light += ((float3(0.85000002384185791015625f, 0.949999988079071044921875f, 1.25f) * occlusion) * ((lFlash * 0.75f) * outdoor));
    }
    float _17086;
    if (ambient_skyExtra.x > 0.5f)
    {
        _17086 = 0.0f;
    }
    else
    {
        _17086 = ambient_weather.y * outdoor;
    }
    float rawWet = _17086;
    float3 param_157 = here;
    float wet = rawWet * architecturalExposure(param_157);
    float standing = 0.0f;
    if (rawWet > 0.0f)
    {
        bool _17109 = centre.w < 0.25f;
        bool _17115;
        if (_17109)
        {
            _17115 = ambient_sunLot.w > 0.0f;
        }
        else
        {
            _17115 = _17109;
        }
        bool _17127;
        if (_17115)
        {
            float2 param_158 = pixel;
            float3 param_159 = p;
            float3 param_160 = here;
            float3 param_161 = nSurf;
            _17127 = isRainRoofPixel(param_158, param_159, param_160, param_161);
        }
        else
        {
            _17127 = _17115;
        }
        bool onRoof = _17127;
        if (onRoof)
        {
            float3 param_162 = here + float3(0.0f, 0.0f, 0.449999988079071044921875f);
            float roofWet = rawWet * architecturalExposure(param_162);
            float2 param_163 = here.xy;
            float2 source = lotSource(param_163);
            float2 a = mul(source, float2x2(float2(0.800000011920928955078125f, 0.60000002384185791015625f), float2(-0.60000002384185791015625f, 0.800000011920928955078125f)));
            float2 b = mul(source, float2x2(float2(0.2800000011920928955078125f, -0.959999978542327880859375f), float2(0.959999978542327880859375f, 0.2800000011920928955078125f)));
            float2 param_164 = (a / 1.89999997615814208984375f.xx) + 5.30000019073486328125f.xx;
            float2 param_165 = (b / 0.85000002384185791015625f.xx) + 19.700000762939453125f.xx;
            float2 param_166 = float2((source.x * 2.599999904632568359375f) + (here.z * 0.4000000059604644775390625f), (source.y * 2.599999904632568359375f) - (here.z * 0.4000000059604644775390625f));
            float roofField = ((0.550000011920928955078125f * smoothNoise(param_164)) + (0.300000011920928955078125f * smoothNoise(param_165))) + (0.1500000059604644775390625f * smoothNoise(param_166));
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
                float2 param_167 = rid + 11.30000019073486328125f.xx;
                float2 param_168 = rid + 23.700000762939453125f.xx;
                float2 rdrop = (rid + 0.25f.xx) + (float2(hash12(param_167), hash12(param_168)) * 0.5f);
                float2 param_169 = rid + 5.099999904632568359375f.xx;
                float rage = frac((ambient_weather.z * (1.10000002384185791015625f + (0.64999997615814208984375f * ambient_weather.x))) + hash12(param_169));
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
                    float2 param_170 = here.xy;
                    float2 source_1 = lotSource(param_170);
                    float2 a_1 = mul(source_1, float2x2(float2(0.800000011920928955078125f, 0.60000002384185791015625f), float2(-0.60000002384185791015625f, 0.800000011920928955078125f)));
                    float2 b_1 = mul(source_1, float2x2(float2(0.2800000011920928955078125f, -0.959999978542327880859375f), float2(0.959999978542327880859375f, 0.2800000011920928955078125f)));
                    float2 c = mul(source_1, float2x2(float2(-0.60000002384185791015625f, 0.800000011920928955078125f), float2(-0.800000011920928955078125f, -0.60000002384185791015625f)));
                    float2 param_171 = a_1 / 2.400000095367431640625f.xx;
                    float2 param_172 = (b_1 / 1.14999997615814208984375f.xx) + 13.0f.xx;
                    float2 param_173 = (c / 0.550000011920928955078125f.xx) + 29.0f.xx;
                    float field = ((0.519999980926513671875f * smoothNoise(param_171)) + (0.3300000131130218505859375f * smoothNoise(param_172))) + (0.1500000059604644775390625f * smoothNoise(param_173));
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
                    bool _17480 = ambient_weather.x > 0.0f;
                    bool _17488;
                    if (_17480)
                    {
                        _17488 = (pool > 0.0199999995529651641845703125f) || (soaked > 0.3499999940395355224609375f);
                    }
                    else
                    {
                        _17488 = _17480;
                    }
                    if (_17488)
                    {
                        float2 g_1 = source_1 * 3.2000000476837158203125f;
                        float2 id = floor(g_1);
                        float2 param_174 = id;
                        float2 param_175 = id + 7.099999904632568359375f.xx;
                        float2 drop = (id + 0.25f.xx) + (float2(hash12(param_174), hash12(param_175)) * 0.5f);
                        float2 param_176 = id + 3.7000000476837158203125f.xx;
                        float age = frac((ambient_weather.z * (0.85000002384185791015625f + (0.550000011920928955078125f * ambient_weather.x))) + hash12(param_176));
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
    float mode = ambient_extent.z;
    if (mode > 14.5f)
    {
        float3 param_177 = hereSurf;
        float2 param_178 = horizN;
        float2 param_179 = nLot.xy;
        float param_180 = isVertical;
        float param_181 = onFlatFloor;
        float param_182 = onDynamicSim;
        int param_183 = storiesCount;
        float3 dbgGI = gatherRoomBounceGI(param_177, param_178, param_179, param_180, param_181, param_182, param_183);
        color = float4(clamp((dbgGI * 1.7999999523162841796875f) + ((mbOcc - occlusion.xxx) * 1.39999997615814208984375f), 0.0f.xxx, 1.0f.xxx), 1.0f);
        return;
    }
    if (mode > 13.5f)
    {
        uint _17650_dummy_parameter;
        int2 oSize = int2(spvTextureSize(voxelMap, uint(0), _17650_dummy_parameter));
        float2 lotSz_1 = max(ambient_drift.zw, 1.0f.xx);
        float gDepth = groundMap.Sample(_groundMap_sampler, pixel / ambient_extent.xy).x;
        float3 _17668;
        if (gDepth < 0.99989998340606689453125f)
        {
            float2 param_184 = p.xy;
            float param_185 = (0.62000000476837158203125f - gDepth) / 0.0030000000260770320892333984375f;
            bool param_186 = true;
            float2 param_187 = ambient_frame.xy;
            _17668 = lotPoint(param_184, param_185, param_186, param_187);
        }
        else
        {
            _17668 = here;
        }
        float3 rayBase = _17668;
        bool _17691 = frac(rayBase.x) < 0.039999999105930328369140625f;
        bool _17699;
        if (!_17691)
        {
            _17699 = frac(rayBase.y) < 0.039999999105930328369140625f;
        }
        else
        {
            _17699 = _17691;
        }
        float gridLine = _17699 ? 1.14999997615814208984375f : 1.0f;
        float3 litGround = float3(0.4600000083446502685546875f, 0.5f, 0.439999997615814208984375f) * gridLine;
        float3 shadowGround = float3(0.0599999986588954925537109375f, 0.07999999821186065673828125f, 0.14000000059604644775390625f) * gridLine;
        float3 baseCol_1 = lerp(shadowGround, litGround, clamp(lit, 0.0f, 1.0f).xxx);
        bool _17718 = oSize.x > 1;
        bool _17724;
        if (_17718)
        {
            _17724 = ambient_shadowView.w > 0.5f;
        }
        else
        {
            _17724 = _17718;
        }
        if (_17724)
        {
            uint _17730_dummy_parameter;
            float2 wSize_1 = float2(int2(spvTextureSize(worldDepthMap, uint(0), _17730_dummy_parameter)));
            float2 wp = ambient_shadowView.xy + (p.xy * ambient_shadowView.z);
            float wFront = worldDepthMap.Load(int3(clamp(int2(floor(wp)), int2(0, 0), int2(wSize_1) - int2(1, 1)), 0)).x;
            if (wFront < 0.99989998340606689453125f)
            {
                float frontKeyA = (0.62000000476837158203125f - wFront) / 0.0030000000260770320892333984375f;
                float baseKeyA = (rayBase.x + rayBase.y) + (0.800000011920928955078125f * rayBase.z);
                float sFront = (frontKeyA - baseKeyA) / 2.6400001049041748046875f;
                float sEnd = max(-0.20000000298023223876953125f, sFront - 2.400000095367431640625f);
                float3 hitCol = baseCol_1;
                bool hit = false;
                for (int i_3 = 0; i_3 <= 48; i_3++)
                {
                    float s = lerp(sFront, sEnd, float(i_3) / 48.0f);
                    float3 q_2 = rayBase + (float3(1.0f, 1.0f, 0.800000011920928955078125f) * s);
                    float3 param_188 = q_2;
                    int2 param_189 = oSize;
                    float2 param_190 = lotSz_1;
                    float2 param_191 = 0.0f.xx;
                    float param_192 = 0.0f;
                    float oOcc = dualViewHullAt(param_188, param_189, param_190, param_191, param_192);
                    if (oOcc > 0.3499999940395355224609375f)
                    {
                        float relZ = max(0.0f, q_2.z - rayBase.z);
                        float hNorm = clamp(relZ / 4.5f, 0.0f, 1.0f);
                        float3 ramp_1 = lerp(float3(0.20000000298023223876953125f, 0.7799999713897705078125f, 0.980000019073486328125f), lerp(float3(0.3499999940395355224609375f, 0.949999988079071044921875f, 0.4000000059604644775390625f), float3(1.0f, 0.550000011920928955078125f, 0.180000007152557373046875f), clamp((hNorm * 2.0f) - 1.0f, 0.0f, 1.0f).xxx), clamp(hNorm * 2.0f, 0.0f, 1.0f).xxx);
                        hitCol = ramp_1 * (0.64999997615814208984375f + (0.3499999940395355224609375f * oOcc));
                        hit = true;
                        break;
                    }
                }
                bool3 _17858 = hit.xxx;
                color = float4(float3(_17858.x ? hitCol.x : float3(0.85000002384185791015625f, 0.20000000298023223876953125f, 0.449999988079071044921875f).x, _17858.y ? hitCol.y : float3(0.85000002384185791015625f, 0.20000000298023223876953125f, 0.449999988079071044921875f).y, _17858.z ? hitCol.z : float3(0.85000002384185791015625f, 0.20000000298023223876953125f, 0.449999988079071044921875f).z), 1.0f);
            }
            else
            {
                color = float4(baseCol_1, 1.0f);
            }
        }
        else
        {
            color = float4(baseCol_1, 1.0f);
        }
        return;
    }
    if (mode > 12.5f)
    {
        float3 param_193 = here;
        float param_194 = onGround;
        float3 param_195 = here;
        color = float4(0.0f, windowSpill(param_193, param_194), lampNear(param_195), 1.0f);
        return;
    }
    if (mode > 11.5f)
    {
        color = 1.0f.xxxx;
        return;
    }
    if (mode > 10.5f)
    {
        int2 dbgCell = int2(floor(here.xy + ambient_frame.w.xx));
        int2 param_196 = dbgCell;
        float param_197 = here.z;
        float param_198 = here.z;
        float param_199 = 0.1500000059604644775390625f;
        int dbgRow = storyRowAt(param_196, param_197, param_198, param_199);
        int2 param_200 = dbgCell;
        int param_201 = 0;
        int param_202 = dbgRow;
        int cellMask = maskCatAt(param_200, param_201, param_202);
        color = float4(window, float(cellMask & 1) * 0.60000002384185791015625f, inside * 0.5f, 1.0f);
        return;
    }
    if (mode > 9.5f)
    {
        color = float4(litColumn, lit, litShell, 1.0f);
        return;
    }
    if (mode > 8.5f)
    {
        uint _17957_dummy_parameter;
        float2 gridSize_1 = float2(int2(spvTextureSize(heightMap, uint(0), _17957_dummy_parameter)));
        float top = (0.5f - heightMap.Sample(_heightMap_sampler, ((here.xy + ambient_frame.w.xx) * ambient_frame.z) / gridSize_1).x) * 128.0f;
        color = float4(clamp(top / 6.0f, 0.0f, 1.0f), frac(top), float(top < (-16.0f)), 1.0f);
        return;
    }
    if (mode > 7.5f)
    {
        float depth = depthMap.Load(int3(int2(pixel), 0)).x;
        float ground = groundMap.Load(int3(int2(pixel), 0)).x;
        float _18008;
        if (depth < 1.0f)
        {
            _18008 = (0.62000000476837158203125f - depth) / 0.0030000000260770320892333984375f;
        }
        else
        {
            _18008 = ((0.62000000476837158203125f - ground) / 0.0030000000260770320892333984375f) + ambient_view.w;
        }
        float key_1 = _18008;
        float2 param_203 = p.xy;
        float param_204 = key_1;
        bool param_205 = depth >= 1.0f;
        float2 param_206 = ambient_frame.xy;
        float3 lot = lotPoint(param_203, param_204, param_205, param_206);
        float2 grid = step(0.89999997615814208984375f.xx, frac(lot.xy));
        color = float4(grid, step(0.5f, frac(lot.z)), 1.0f);
        float4 _18050 = color;
        float3 param_207 = lot;
        float3 _18058 = lerp(_18050.xyz, float3(1.0f, 0.800000011920928955078125f, 0.20000000298023223876953125f), (0.60000002384185791015625f * indoors(param_207)).xxx);
        color.x = _18058.x;
        color.y = _18058.y;
        color.z = _18058.z;
        return;
    }
    if (mode > 6.5f)
    {
        color = float4(contact.xxx, 1.0f);
        return;
    }
    if (mode > 5.5f)
    {
        color = float4(clamp(lampLight + fireLight, 0.0f.xxx, 1.0f.xxx), 1.0f);
        return;
    }
    if (mode > 4.5f)
    {
        float ground_1 = groundMap.Load(int3(int2(pixel), 0)).x;
        float _18111;
        if ((centre.w < 0.25f) && (ground_1 < 1.0f))
        {
            _18111 = ((0.62000000476837158203125f - depthMap.Load(int3(int2(pixel), 0)).x) - (0.62000000476837158203125f - ground_1)) / 0.0030000000260770320892333984375f;
        }
        else
        {
            _18111 = 0.0f;
        }
        float difference = _18111;
        color = float4(clamp(0.5f + (difference / 64.0f), 0.0f, 1.0f), centre.w, float(ground_1 < 1.0f), 1.0f);
        return;
    }
    if (mode > 3.5f)
    {
        color = float4(frac(p.z / 32.0f), frac(p.z / 256.0f), centre.w, 1.0f);
        return;
    }
    if (mode > 2.5f)
    {
        color = float4((normal * 0.5f) + 0.5f.xxx, 1.0f);
        return;
    }
    if (mode > 1.5f)
    {
        color = float4(shadow.xxx, 1.0f);
        return;
    }
    if (mode > 0.5f)
    {
        color = float4((occlusion * contact).xxx, 1.0f);
        return;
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
