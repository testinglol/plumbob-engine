static const float _10499[5] = { 0.0625f, 0.25f, 0.375f, 0.25f, 0.0625f };
static const float _10593[3] = { -8.5f, -3.5f, 2.0f };
static const float3 _10943[8] = { float3(0.2199999988079071044921875f, -0.100000001490116119384765625f, 0.039999999105930328369140625f), float3(0.23000000417232513427734375f, 0.100000001490116119384765625f, 0.039999999105930328369140625f), float3(0.25f, 0.0f, 0.14000000059604644775390625f), float3(0.319999992847442626953125f, 0.0f, 0.07999999821186065673828125f), float3(0.2800000011920928955078125f, 0.0f, 0.3400000035762786865234375f), float3(0.449999988079071044921875f, 0.0f, 0.5f), float3(0.300000011920928955078125f, -0.14000000059604644775390625f, -0.2199999988079071044921875f), float3(0.300000011920928955078125f, 0.14000000059604644775390625f, -0.2199999988079071044921875f) };
static const float _11040[8] = { 1.0f, 1.0f, 0.85000002384185791015625f, 0.60000002384185791015625f, 0.7200000286102294921875f, 0.5f, 0.62000000476837158203125f, 0.62000000476837158203125f };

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
        bool _11828 = (hMax < 1.0f) && (vMax < 1.0f);
        bool _11837;
        if (_11828)
        {
            _11837 = abs(dL2 - dR2) < 0.00179999996908009052276611328125f;
        }
        else
        {
            _11837 = _11828;
        }
        bool _11845;
        if (_11837)
        {
            _11845 = abs(dU2 - dD2) < 0.00179999996908009052276611328125f;
        }
        else
        {
            _11845 = _11837;
        }
        if (_11845)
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
    bool _11927 = bridge < 1.0f;
    bool _11935;
    if (_11927)
    {
        _11935 = (rawDepth - bridge) > 0.000349999987520277500152587890625f;
    }
    else
    {
        _11935 = _11927;
    }
    return _11935 ? bridge : rawDepth;
}

int voxelAoRows(int2 oSize)
{
    int aoSize = max(1, (oSize.x / 4));
    return max(1, (((oSize.y - oSize.x) - 256) / (512 + aoSize)));
}

float3 lotPoint(float2 scene, float key, bool terrain, float2 frame)
{
    float2 local = scene - frame;
    float _408;
    if (terrain)
    {
        _408 = ((16.0f * key) - local.y) / 40.0f;
    }
    else
    {
        _408 = ((16.0f * key) - local.y) / 52.799999237060546875f;
    }
    float h = _408;
    float _432;
    if (terrain)
    {
        _432 = key;
    }
    else
    {
        _432 = key - (0.800000011920928955078125f * h);
    }
    float s = _432;
    float u = local.x / 32.0f;
    return float3(0.5f * (s + u), 0.5f * (s - u), h);
}

float groundAt(float2 pixel)
{
    int2 ip = clamp(int2(floor(pixel)), int2(0, 0), max((int2(ambient_extent.xy) - int2(1, 1)), int2(0, 0)));
    float ground = groundMap.Load(int3(ip, 0)).x;
    float _629;
    if (ground < 1.0f)
    {
        _629 = (((0.62000000476837158203125f - ground) / 0.0030000000260770320892333984375f) + ambient_view.w) * 27.7128124237060546875f;
    }
    else
    {
        _629 = -100000.0f;
    }
    return _629;
}

float terrainBaseClamped(float2 _point, float fallback)
{
    float2 size = ambient_drift.zw;
    bool _1572 = size.x <= 0.0f;
    bool _1579;
    if (!_1572)
    {
        _1579 = size.y <= 0.0f;
    }
    else
    {
        _1579 = _1572;
    }
    if (_1579)
    {
        return fallback;
    }
    int orientation = int(ambient_clouds.z + 0.5f);
    float2 _1592;
    if (orientation == 1)
    {
        _1592 = float2(_point.y, size.y - _point.x);
    }
    else
    {
        float2 _1606;
        if (orientation == 2)
        {
            _1606 = size - _point;
        }
        else
        {
            float2 _1615;
            if (orientation == 3)
            {
                _1615 = float2(size.x - _point.y, _point.x);
            }
            else
            {
                _1615 = _point;
            }
            _1606 = _1615;
        }
        _1592 = _1606;
    }
    float2 source = _1592;
    uint _1634_dummy_parameter;
    int2 mapSize = int2(spvTextureSize(overheadMap, uint(0), _1634_dummy_parameter));
    bool _1641 = mapSize.y >= (mapSize.x * 2);
    bool _1647;
    if (_1641)
    {
        _1647 = mapSize.x > 1;
    }
    else
    {
        _1647 = _1641;
    }
    int2 _1648;
    if (_1647)
    {
        _1648 = int2(mapSize.x, mapSize.x);
    }
    else
    {
        _1648 = mapSize;
    }
    int2 baseSize = _1648;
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
    float2 _1437;
    if (orientation == 1)
    {
        _1437 = float2(_point.y, size.y - _point.x);
    }
    else
    {
        float2 _1451;
        if (orientation == 2)
        {
            _1451 = size - _point;
        }
        else
        {
            float2 _1460;
            if (orientation == 3)
            {
                _1460 = float2(size.x - _point.y, _point.x);
            }
            else
            {
                _1460 = _point;
            }
            _1451 = _1460;
        }
        _1437 = _1451;
    }
    float2 source = _1437;
    bool _1478 = any(bool2(source.x < 0.0f.xx.x, source.y < 0.0f.xx.y));
    bool _1486;
    if (!_1478)
    {
        _1486 = any(bool2(source.x >= size.x, source.y >= size.y));
    }
    else
    {
        _1486 = _1478;
    }
    if (_1486)
    {
        return fallback;
    }
    uint _1494_dummy_parameter;
    int2 mapSize = int2(spvTextureSize(overheadMap, uint(0), _1494_dummy_parameter));
    bool _1501 = mapSize.y >= (mapSize.x * 2);
    bool _1507;
    if (_1501)
    {
        _1507 = mapSize.x > 1;
    }
    else
    {
        _1507 = _1501;
    }
    int2 _1508;
    if (_1507)
    {
        _1508 = int2(mapSize.x, mapSize.x);
    }
    else
    {
        _1508 = mapSize;
    }
    int2 baseSize = _1508;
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
    float _1747;
    if (slope > 0.100000001490116119384765625f)
    {
        _1747 = max(0.0f, (z - ground) / ((slope * 4.0f) / 3.0f));
    }
    else
    {
        _1747 = 0.0f;
    }
    return _1747;
}

int indoorBandH(int2 size)
{
    if (size.x <= 1)
    {
        return max(1, (size.y / 10));
    }
    int orient = int(ambient_clouds.z + 0.5f);
    int _664;
    if ((orient & 1) == 0)
    {
        _664 = int(ambient_drift.w + 0.5f);
    }
    else
    {
        _664 = int(ambient_drift.z + 0.5f);
    }
    int hTiles = _664;
    int margin = int(ambient_frame.w + 0.5f);
    int _685;
    if (hTiles > 0)
    {
        _685 = hTiles + (2 * margin);
    }
    else
    {
        _685 = size.x;
    }
    return _685;
}

int indoorStories()
{
    uint _703_dummy_parameter;
    int2 size = int2(spvTextureSize(indoorMap, uint(0), _703_dummy_parameter));
    int2 param = size;
    int bandH = indoorBandH(param);
    return max(1, (size.y / max(1, (5 * bandH))));
}

int maskCatFast(int2 at, int cat, int row, int2 size, int bandH, int stories)
{
    bool _794 = (row < 0) || (row >= stories);
    bool _801;
    if (!_794)
    {
        _801 = at.x < 0;
    }
    else
    {
        _801 = _794;
    }
    bool _808;
    if (!_801)
    {
        _808 = at.y < 0;
    }
    else
    {
        _808 = _801;
    }
    bool _817;
    if (!_808)
    {
        _817 = at.x >= size.x;
    }
    else
    {
        _817 = _808;
    }
    bool _825;
    if (!_817)
    {
        _825 = at.y >= bandH;
    }
    else
    {
        _825 = _817;
    }
    if (_825)
    {
        return 0;
    }
    int band = (cat * stories) + row;
    bool _836 = band < 0;
    bool _847;
    if (!_836)
    {
        _847 = ((band + 1) * bandH) > size.y;
    }
    else
    {
        _847 = _836;
    }
    if (_847)
    {
        return 0;
    }
    return int((indoorMap.Load(int3(int2(at.x, at.y + (band * bandH)), 0)).x * 255.0f) + 0.5f);
}

int maskCatAt(int2 at, int cat, int row)
{
    uint _872_dummy_parameter;
    int2 size = int2(spvTextureSize(indoorMap, uint(0), _872_dummy_parameter));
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
    float _909;
    if (code == 0)
    {
        _909 = fallback;
    }
    else
    {
        _909 = (ambient_contact.w + (float(row) * 2.9500000476837158203125f)) + (float(code - 1) / 8.0f);
    }
    return _909;
}

float matchArchWall(float3 rawHere, float2 sceneXY, float rawKey, float nSurfX, out float3 outWallPos, out float2 outWallN)
{
    outWallPos = rawHere;
    outWallN = 0.0f.xx;
    uint _8590_dummy_parameter;
    int2 mSize = int2(spvTextureSize(indoorMap, uint(0), _8590_dummy_parameter));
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
    float _8722;
    int _8759;
    int _8766;
    int _8788;
    float _8809;
    float _8925;
    float _8945;
    float2 _8965;
    float2 _8972;
    float2 _8983;
    float2 _8999;
    float2 _9010;
    float2 _9017;
    float _9113;
    float _9289;
    float _9455;
    for (int cy = 0; cy <= 1; cy++)
    {
        for (int cx = 0; cx <= 1; cx++)
        {
            int2 cell = baseCell + int2(cx, cy);
            bool _8679 = cell.x < 0;
            bool _8686;
            if (!_8679)
            {
                _8686 = cell.y < 0;
            }
            else
            {
                _8686 = _8679;
            }
            bool _8695;
            if (!_8686)
            {
                _8695 = cell.x >= mSize.x;
            }
            else
            {
                _8695 = _8686;
            }
            bool _8703;
            if (!_8695)
            {
                _8703 = cell.y >= bandH;
            }
            else
            {
                _8703 = _8695;
            }
            if (_8703)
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
                _8722 = shifted.z;
            }
            else
            {
                _8722 = ambient_contact.w + (float(baseCode - 1) / 8.0f);
            }
            float base0 = _8722;
            int rBase = clamp(int(floor((shifted.z - base0) / 2.9500000476837158203125f)), 0, stories - 1);
            int wBits = 0;
            for (int rOff = 0; rOff <= 2; rOff++)
            {
                if (rOff == 0)
                {
                    _8759 = rBase;
                }
                else
                {
                    if (rOff == 1)
                    {
                        _8766 = rBase - 1;
                    }
                    else
                    {
                        _8766 = rBase + 1;
                    }
                    _8759 = _8766;
                }
                int r = _8759;
                if ((r < 0) || (r >= stories))
                {
                    continue;
                }
                if (r == 0)
                {
                    _8788 = baseCode;
                }
                else
                {
                    int2 param_11 = cell;
                    int param_12 = 1;
                    int param_13 = r;
                    int2 param_14 = mSize;
                    int param_15 = bandH;
                    int param_16 = stories;
                    _8788 = maskCatFast(param_11, param_12, param_13, param_14, param_15, param_16);
                }
                int rowCode = _8788;
                if (rowCode == 0)
                {
                    _8809 = base0 + (float(r) * 2.9500000476837158203125f);
                }
                else
                {
                    _8809 = (ambient_contact.w + (float(r) * 2.9500000476837158203125f)) + (float(rowCode - 1) / 8.0f);
                }
                float floorZ = _8809;
                bool _8834 = shifted.z < (floorZ - 0.1599999964237213134765625f);
                bool _8844;
                if (!_8834)
                {
                    _8844 = shifted.z > ((floorZ + 2.9500000476837158203125f) + 0.07999999821186065673828125f);
                }
                else
                {
                    _8844 = _8834;
                }
                if (_8844)
                {
                    continue;
                }
                int2 param_17 = cell;
                int param_18 = 3;
                int param_19 = r;
                int2 param_20 = mSize;
                int param_21 = bandH;
                int param_22 = stories;
                int cellW = maskCatFast(param_17, param_18, param_19, param_20, param_21, param_22);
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
                bool2 _8920 = (d <= 1).xx;
                float2 wn = float2(_8920.x ? float2(1.0f, 0.0f).x : float2(0.0f, 1.0f).x, _8920.y ? float2(1.0f, 0.0f).y : float2(0.0f, 1.0f).y);
                if (d <= 1)
                {
                    _8925 = clamp(atS.y - cMin.y, 0.0f, 1.0f);
                }
                else
                {
                    _8925 = clamp(atS.x - cMin.x, 0.0f, 1.0f);
                }
                float pS = _8925;
                if (d <= 1)
                {
                    _8945 = clamp(atR.y - cMin.y, 0.0f, 1.0f);
                }
                else
                {
                    _8945 = clamp(atR.x - cMin.x, 0.0f, 1.0f);
                }
                float pR = _8945;
                if (d == 0)
                {
                    _8965 = cMin;
                }
                else
                {
                    if (d == 1)
                    {
                        _8972 = float2(cMax.x, cMin.y);
                    }
                    else
                    {
                        if (d == 2)
                        {
                            _8983 = cMin;
                        }
                        else
                        {
                            _8983 = float2(cMin.x, cMax.y);
                        }
                        _8972 = _8983;
                    }
                    _8965 = _8972;
                }
                float2 segA = _8965;
                if (d == 0)
                {
                    _8999 = float2(cMin.x, cMax.y);
                }
                else
                {
                    if (d == 1)
                    {
                        _9010 = cMax;
                    }
                    else
                    {
                        if (d == 2)
                        {
                            _9017 = float2(cMax.x, cMin.y);
                        }
                        else
                        {
                            _9017 = cMax;
                        }
                        _9010 = _9017;
                    }
                    _8999 = _9010;
                }
                float2 segB = _8999;
                float2 clS = lerp(segA, segB, pS.xx);
                float2 clR = lerp(segA, segB, pR.xx);
                float dS = length(atS - clS);
                float dR = length(atR - clR);
                bool useR = (dot(atR - clR, wn) >= (-0.0199999995529651641845703125f)) && (dR < dS);
                float dist = useR ? dR : dS;
                float w = 1.0f - smoothstep(0.07999999821186065673828125f, 0.1599999964237213134765625f, dist);
                if (w > 0.0f)
                {
                    bool2 _9081 = useR.xx;
                    float2 closest = float2(_9081.x ? clR.x : clS.x, _9081.y ? clR.y : clS.y);
                    float pSeg = useR ? pR : pS;
                    float2 segMid = (segA + segB) * 0.5f;
                    float camDelta = (segMid.x + segMid.y) - (closest.x + closest.y);
                    if ((pSeg <= 0.00200000009499490261077880859375f) || (pSeg >= 0.99800002574920654296875f))
                    {
                        _9113 = (camDelta < (-0.20000000298023223876953125f)) ? 0.449999988079071044921875f : 0.14000000059604644775390625f;
                    }
                    else
                    {
                        _9113 = 0.0f;
                    }
                    float endPen = _9113;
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
                    bool2 _9259 = useR_1.xx;
                    float2 closest_1 = float2(_9259.x ? clR_1.x : clS_1.x, _9259.y ? clR_1.y : clS_1.y);
                    float pSeg_1 = useR_1 ? pR_1 : pS_1;
                    float2 segMid_1 = (segA_1 + segB_1) * 0.5f;
                    float camDelta_1 = (segMid_1.x + segMid_1.y) - (closest_1.x + closest_1.y);
                    if ((pSeg_1 <= 0.00200000009499490261077880859375f) || (pSeg_1 >= 0.99800002574920654296875f))
                    {
                        _9289 = (camDelta_1 < (-0.20000000298023223876953125f)) ? 0.449999988079071044921875f : 0.14000000059604644775390625f;
                    }
                    else
                    {
                        _9289 = 0.0f;
                    }
                    float endPen_1 = _9289;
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
                    bool2 _9427 = useR_2.xx;
                    float2 closest_2 = float2(_9427.x ? clR_2.x : clS_2.x, _9427.y ? clR_2.y : clS_2.y);
                    float pSeg_2 = useR_2 ? pR_2 : pS_2;
                    float2 segMid_2 = cMin + 0.5f.xx;
                    float camDelta_2 = (segMid_2.x + segMid_2.y) - (closest_2.x + closest_2.y);
                    if ((pSeg_2 <= 0.00200000009499490261077880859375f) || (pSeg_2 >= 0.99800002574920654296875f))
                    {
                        _9455 = (camDelta_2 < (-0.20000000298023223876953125f)) ? 0.449999988079071044921875f : 0.14000000059604644775390625f;
                    }
                    else
                    {
                        _9455 = 0.0f;
                    }
                    float endPen_2 = _9455;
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
    bool _3580 = any(bool2(op0.x < 0.0f.xx.x, op0.y < 0.0f.xx.y));
    bool _3590;
    if (!_3580)
    {
        _3590 = op0.x >= float(oSize.x);
    }
    else
    {
        _3590 = _3580;
    }
    bool _3599;
    if (!_3590)
    {
        _3599 = op0.y >= float(halfH);
    }
    else
    {
        _3599 = _3590;
    }
    if (_3599)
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
    bool _3663 = any(bool2(op1.x < 0.0f.xx.x, op1.y < 0.0f.xx.y));
    bool _3673;
    if (!_3663)
    {
        _3673 = op1.x >= float(oSize.x);
    }
    else
    {
        _3673 = _3663;
    }
    bool _3682;
    if (!_3673)
    {
        _3682 = op1.y >= float(halfH);
    }
    else
    {
        _3682 = _3673;
    }
    if (_3682)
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
    uint _933_dummy_parameter;
    int2 mSize = int2(spvTextureSize(indoorMap, uint(0), _933_dummy_parameter));
    int2 param = mSize;
    int bandH = indoorBandH(param);
    int stories = max(1, (mSize.y / max(1, (5 * bandH))));
    float2 cell = (lot.xy + ambient_frame.w.xx) - 0.5f.xx;
    int2 base = int2(floor(cell));
    float2 f = clamp(((frac(cell) - 0.5f.xx) / 0.20000000298023223876953125f.xx) + 0.5f.xx, 0.0f.xx, 1.0f.xx);
    float sum = 0.0f;
    float _986;
    float _999;
    float2 _1111;
    float2 _1119;
    for (int i = 0; i < 4; i++)
    {
        if ((i & 1) == 1)
        {
            _986 = f.x;
        }
        else
        {
            _986 = 1.0f - f.x;
        }
        if ((i >> 1) == 1)
        {
            _999 = f.y;
        }
        else
        {
            _999 = 1.0f - f.y;
        }
        float weight = _986 * _999;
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
            _1111 = float2(1.0f, -1.0f);
        }
        else
        {
            if (part == 2)
            {
                _1119 = float2(-1.0f, 1.0f);
            }
            else
            {
                bool2 _1129 = (part == 3).xx;
                _1119 = float2(_1129.x ? (-1.0f).xx.x : 1.0f.xx.x, _1129.y ? (-1.0f).xx.y : 1.0f.xx.y);
            }
            _1111 = _1119;
        }
        float2 toward = _1111;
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
    float2 _2290;
    if (part == 1)
    {
        _2290 = float2(1.0f, -1.0f);
    }
    else
    {
        float2 _2296;
        if (part == 2)
        {
            _2296 = float2(-1.0f, 1.0f);
        }
        else
        {
            bool2 _2302 = (part == 3).xx;
            _2296 = float2(_2302.x ? (-1.0f).xx.x : 1.0f.xx.x, _2302.y ? (-1.0f).xx.y : 1.0f.xx.y);
        }
        _2290 = _2296;
    }
    float2 toward = _2290;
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
    uint _7978_dummy_parameter;
    float2 gridSize = float2(int2(spvTextureSize(heightMap, uint(0), _7978_dummy_parameter)));
    float occ = 0.0f;
    float _7992;
    float _8000;
    float _8009;
    int2 _8107;
    int2 _8113;
    float2 _8126;
    float2 _8135;
    float2 _8144;
    float2 _8185;
    float2 _8194;
    float2 _8203;
    for (int d = 0; d < 4; d++)
    {
        if (d == 0)
        {
            _7992 = u.x;
        }
        else
        {
            if (d == 1)
            {
                _8000 = 1.0f - u.x;
            }
            else
            {
                if (d == 2)
                {
                    _8009 = u.y;
                }
                else
                {
                    _8009 = 1.0f - u.y;
                }
                _8000 = _8009;
            }
            _7992 = _8000;
        }
        float dist = _7992;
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
                _8107 = int2(-1, 0);
            }
            else
            {
                if (d == 1)
                {
                    _8113 = int2(1, 0);
                }
                else
                {
                    bool2 _8119 = (d == 2).xx;
                    _8113 = int2(_8119.x ? int2(0, -1).x : int2(0, 1).x, _8119.y ? int2(0, -1).y : int2(0, 1).y);
                }
                _8107 = _8113;
            }
            int2 _step = _8107;
            if (d == 0)
            {
                _8126 = float2(0.9900000095367431640625f, u.y);
            }
            else
            {
                if (d == 1)
                {
                    _8135 = float2(0.00999999977648258209228515625f, u.y);
                }
                else
                {
                    if (d == 2)
                    {
                        _8144 = float2(u.x, 0.9900000095367431640625f);
                    }
                    else
                    {
                        _8144 = float2(u.x, 0.00999999977648258209228515625f);
                    }
                    _8135 = _8144;
                }
                _8126 = _8135;
            }
            float2 nbrU = _8126;
            int2 param_13 = cell + _step;
            int param_14 = row;
            float2 param_15 = nbrU;
            int rNbr = effectiveRoomAt(param_13, param_14, param_15);
            bool _8169 = rHere == rNbr;
            bool _8178;
            if (!_8169)
            {
                _8178 = (rHere == 0) && (rNbr == 0);
            }
            else
            {
                _8178 = _8169;
            }
            if (_8178)
            {
                continue;
            }
            if (d == 0)
            {
                _8185 = float2(0.0f, u.y);
            }
            else
            {
                if (d == 1)
                {
                    _8194 = float2(1.0f, u.y);
                }
                else
                {
                    if (d == 2)
                    {
                        _8203 = float2(u.x, 0.0f);
                    }
                    else
                    {
                        _8203 = float2(u.x, 1.0f);
                    }
                    _8194 = _8203;
                }
                _8185 = _8194;
            }
            float2 edgeLocal = _8185;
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
                float _8481;
                if (part <= 2)
                {
                    _8481 = abs(u.x - u.y) * 0.707106769084930419921875f;
                }
                else
                {
                    _8481 = abs((u.x + u.y) - 1.0f) * 0.707106769084930419921875f;
                }
                float dist_5 = _8481;
                if (dist_5 < 0.560000002384185791015625f)
                {
                    float2 _8508;
                    if (part <= 2)
                    {
                        _8508 = (0.5f * (u.x + u.y)).xx;
                    }
                    else
                    {
                        _8508 = float2(0.5f * ((u.x - u.y) + 1.0f), 0.5f * ((u.y - u.x) + 1.0f));
                    }
                    float2 edgeLocal_1 = _8508;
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
    bool _10181 = p.x < (-0.5f);
    bool _10188;
    if (!_10181)
    {
        _10188 = p.y < (-0.5f);
    }
    else
    {
        _10188 = _10181;
    }
    bool _10197;
    if (!_10188)
    {
        _10197 = p.x >= float(aoSize);
    }
    else
    {
        _10197 = _10188;
    }
    bool _10206;
    if (!_10197)
    {
        _10206 = p.y >= float(aoSize);
    }
    else
    {
        _10206 = _10197;
    }
    if (_10206)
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
    uint _3331_dummy_parameter;
    float2 wSize = float2(int2(spvTextureSize(worldDepthMap, uint(0), _3331_dummy_parameter)));
    float2 wp = ambient_shadowView.xy + (scene * ambient_shadowView.z);
    bool _3345 = any(bool2(wp.x < 0.5f.xx.x, wp.y < 0.5f.xx.y));
    bool _3355;
    if (!_3345)
    {
        float2 _3352 = wSize - 0.5f.xx;
        _3355 = any(bool2(wp.x >= _3352.x, wp.y >= _3352.y));
    }
    else
    {
        _3355 = _3345;
    }
    if (_3355)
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
    bool _10375 = wpC.x < (ambient_dynShadowBounds.x - 8.0f);
    bool _10385;
    if (!_10375)
    {
        _10385 = wpC.y < (ambient_dynShadowBounds.y - 8.0f);
    }
    else
    {
        _10385 = _10375;
    }
    bool _10395;
    if (!_10385)
    {
        _10395 = wpC.x > (ambient_dynShadowBounds.z + 8.0f);
    }
    else
    {
        _10395 = _10385;
    }
    bool _10405;
    if (!_10395)
    {
        _10405 = wpC.y > (ambient_dynShadowBounds.w + 8.0f);
    }
    else
    {
        _10405 = _10395;
    }
    if (_10405)
    {
        return 0.0f;
    }
    uint _10412_dummy_parameter;
    float2 wSize = float2(int2(spvTextureSize(worldDepthMap, uint(0), _10412_dummy_parameter)));
    bool _10417 = any(bool2(wpC.x < 8.0f.xx.x, wpC.y < 8.0f.xx.y));
    bool _10427;
    if (!_10417)
    {
        float2 _10424 = wSize - 8.0f.xx;
        _10427 = any(bool2(wpC.x >= _10424.x, wpC.y >= _10424.y));
    }
    else
    {
        _10427 = _10417;
    }
    if (_10427)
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
        float wy = _10499[iy + 2];
        for (int ix = -2; ix <= 2; ix++)
        {
            float3 q = float3(here.xy + (float2(float(ix), float(iy)) * 0.034000001847743988037109375f), here.z + 0.054999999701976776123046875f);
            float3 param = q;
            float param_1 = 0.100000001490116119384765625f;
            acc += (dynamicSimOccAt(param, param_1) * (_10499[ix + 2] * wy));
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
        float sy = ambient_view.y + ((snapScene.y + _10593[r]) * scale);
        bool _10604 = sy < 0.0f;
        bool _10613;
        if (!_10604)
        {
            _10613 = sy > float(limit.y);
        }
        else
        {
            _10613 = _10604;
        }
        if (_10613)
        {
            continue;
        }
        int iy = int(floor(sy));
        for (int c = -6; c <= 6; c++)
        {
            float sx = ambient_view.x + ((snapScene.x + (float(c) * 2.5f)) * scale);
            bool _10643 = sx < 0.0f;
            bool _10652;
            if (!_10643)
            {
                _10652 = sx > float(limit.x);
            }
            else
            {
                _10652 = _10643;
            }
            if (_10652)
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
    int2 _9748;
    int2 _9754;
    float2 _9781;
    float2 _9788;
    float2 _9799;
    float2 _9815;
    float2 _9826;
    float2 _9833;
    float2 _9867;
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
                    _9748 = int2(-1, 0);
                }
                else
                {
                    if (d == 1)
                    {
                        _9754 = int2(1, 0);
                    }
                    else
                    {
                        bool2 _9760 = (d == 2).xx;
                        _9754 = int2(_9760.x ? int2(0, -1).x : int2(0, 1).x, _9760.y ? int2(0, -1).y : int2(0, 1).y);
                    }
                    _9748 = _9754;
                }
                int2 _step = _9748;
                float perpWeight = 1.0f - smoothstep(0.7599999904632568359375f, 0.949999988079071044921875f, -dot(float2(_step), horizN));
                if (perpWeight <= 0.001000000047497451305389404296875f)
                {
                    continue;
                }
                if (d == 0)
                {
                    _9781 = cMin;
                }
                else
                {
                    if (d == 1)
                    {
                        _9788 = float2(cMax.x, cMin.y);
                    }
                    else
                    {
                        if (d == 2)
                        {
                            _9799 = cMin;
                        }
                        else
                        {
                            _9799 = float2(cMin.x, cMax.y);
                        }
                        _9788 = _9799;
                    }
                    _9781 = _9788;
                }
                float2 segA = _9781;
                if (d == 0)
                {
                    _9815 = float2(cMin.x, cMax.y);
                }
                else
                {
                    if (d == 1)
                    {
                        _9826 = cMax;
                    }
                    else
                    {
                        if (d == 2)
                        {
                            _9833 = float2(cMax.x, cMin.y);
                        }
                        else
                        {
                            _9833 = cMax;
                        }
                        _9826 = _9833;
                    }
                    _9815 = _9826;
                }
                float2 segB = _9815;
                float frontHemi = smoothstep(0.14000000059604644775390625f, 0.449999988079071044921875f, max(dot(segA - planePos, horizN), dot(segB - planePos, horizN)));
                if (frontHemi <= 0.001000000047497451305389404296875f)
                {
                    continue;
                }
                if (d <= 1)
                {
                    _9867 = float2(segA.x, clamp(at.y, cMin.y, cMax.y));
                }
                else
                {
                    _9867 = float2(clamp(at.x, cMin.x, cMax.x), segA.y);
                }
                float2 closest = _9867;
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
    float _2931;
    if (f00 == 0)
    {
        _2931 = 0.0f;
    }
    else
    {
        _2931 = smoothstep(-pad, 0.039999999105930328369140625f, ((float(f00) / 256.0f) - 16.0f) - key) * smoothstep(-pad, 0.039999999105930328369140625f, key - ((float((r00.z * 256) + r00.w) / 256.0f) - 16.0f));
    }
    float v00 = _2931;
    float _2964;
    if (f10 == 0)
    {
        _2964 = 0.0f;
    }
    else
    {
        _2964 = smoothstep(-pad, 0.039999999105930328369140625f, ((float(f10) / 256.0f) - 16.0f) - key) * smoothstep(-pad, 0.039999999105930328369140625f, key - ((float((r10.z * 256) + r10.w) / 256.0f) - 16.0f));
    }
    float v10 = _2964;
    float _2996;
    if (f01 == 0)
    {
        _2996 = 0.0f;
    }
    else
    {
        _2996 = smoothstep(-pad, 0.039999999105930328369140625f, ((float(f01) / 256.0f) - 16.0f) - key) * smoothstep(-pad, 0.039999999105930328369140625f, key - ((float((r01.z * 256) + r01.w) / 256.0f) - 16.0f));
    }
    float v01 = _2996;
    float _3028;
    if (f11 == 0)
    {
        _3028 = 0.0f;
    }
    else
    {
        _3028 = smoothstep(-pad, 0.039999999105930328369140625f, ((float(f11) / 256.0f) - 16.0f) - key) * smoothstep(-pad, 0.039999999105930328369140625f, key - ((float((r11.z * 256) + r11.w) / 256.0f) - 16.0f));
    }
    float v11 = _3028;
    return lerp(lerp(v00, v10, f.x), lerp(v01, v11, f.x), f.y);
}

float dualViewHullAtPrecomp(float3 q, int2 oSize, int halfH, float topMarginHalf, int2 sliceMax, float2 lotSz, float spreadPx)
{
    float pad = 0.180000007152557373046875f + (0.0199999995529651641845703125f * spreadPx);
    float2 op0 = float2(((q.x - q.y) + lotSz.x) * 16.0f, (((q.x + q.y) * 8.0f) - (q.z * 20.0f)) + topMarginHalf);
    bool _3121 = any(bool2(op0.x < 0.0f.xx.x, op0.y < 0.0f.xx.y));
    bool _3131;
    if (!_3121)
    {
        _3131 = op0.x >= float(oSize.x);
    }
    else
    {
        _3131 = _3121;
    }
    bool _3140;
    if (!_3131)
    {
        _3140 = op0.y >= float(halfH);
    }
    else
    {
        _3140 = _3131;
    }
    if (_3140)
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
    bool _3207 = any(bool2(op1.x < 0.0f.xx.x, op1.y < 0.0f.xx.y));
    bool _3217;
    if (!_3207)
    {
        _3217 = op1.x >= float(oSize.x);
    }
    else
    {
        _3217 = _3207;
    }
    bool _3226;
    if (!_3217)
    {
        _3226 = op1.y >= float(halfH);
    }
    else
    {
        _3226 = _3217;
    }
    if (_3226)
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
    float _11019;
    for (int i = 0; i < 8; i++)
    {
        float3 o = _10943[i];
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
            _11019 = dualViewHullAtPrecomp(param_10, param_11, param_12, param_13, param_14, param_15, param_16);
        }
        else
        {
            _11019 = 0.0f;
        }
        float occ = _11019;
        sum += (occ * _11040[i]);
        wSum += _11040[i];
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
    bool _11104 = wp.x < (ambient_dynShadowBounds.x - 8.0f);
    bool _11114;
    if (!_11104)
    {
        _11114 = wp.y < (ambient_dynShadowBounds.y - 8.0f);
    }
    else
    {
        _11114 = _11104;
    }
    bool _11124;
    if (!_11114)
    {
        _11124 = wp.x > (ambient_dynShadowBounds.z + 8.0f);
    }
    else
    {
        _11124 = _11114;
    }
    bool _11134;
    if (!_11124)
    {
        _11134 = wp.y > (ambient_dynShadowBounds.w + 8.0f);
    }
    else
    {
        _11134 = _11124;
    }
    if (_11134)
    {
        return 0.0f;
    }
    uint _11141_dummy_parameter;
    float2 wSize = float2(int2(spvTextureSize(worldDepthMap, uint(0), _11141_dummy_parameter)));
    bool _11146 = any(bool2(wp.x < 6.0f.xx.x, wp.y < 6.0f.xx.y));
    bool _11156;
    if (!_11146)
    {
        float2 _11153 = wSize - 6.0f.xx;
        _11156 = any(bool2(wp.x >= _11153.x, wp.y >= _11153.y));
    }
    else
    {
        _11156 = _11146;
    }
    if (_11156)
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

float spriteWallProximityAO(float3 here, int row)
{
    float2 at = here.xy + ambient_frame.w.xx;
    int2 cell = int2(floor(at));
    float2 u = frac(at);
    int2 param = cell;
    int param_1 = 3;
    int param_2 = row;
    int wEdges = maskCatAt(param, param_1, param_2);
    if (wEdges == 0)
    {
        return 0.0f;
    }
    float occ = 0.0f;
    float _9552;
    float _9560;
    float _9569;
    for (int d = 0; d < 4; d++)
    {
        if ((wEdges & (1 << d)) == 0)
        {
            continue;
        }
        if (d == 0)
        {
            _9552 = u.x;
        }
        else
        {
            if (d == 1)
            {
                _9560 = 1.0f - u.x;
            }
            else
            {
                if (d == 2)
                {
                    _9569 = u.y;
                }
                else
                {
                    _9569 = 1.0f - u.y;
                }
                _9560 = _9569;
            }
            _9552 = _9560;
        }
        float dist = _9552;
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
    float2 _5334;
    if (part == 1)
    {
        _5334 = float2(1.0f, -1.0f);
    }
    else
    {
        float2 _5340;
        if (part == 2)
        {
            _5340 = float2(-1.0f, 1.0f);
        }
        else
        {
            bool2 _5346 = (part == 3).xx;
            _5340 = float2(_5346.x ? (-1.0f).xx.x : 1.0f.xx.x, _5346.y ? (-1.0f).xx.y : 1.0f.xx.y);
        }
        _5334 = _5340;
    }
    float2 toward = _5334;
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
    float _5498;
    for (int s = sMin; s <= sMax; s++)
    {
        float nomZ = base0 + (float(s) * 2.9500000476837158203125f);
        bool _5457 = nomZ > (zMin + 0.0500000007450580596923828125f);
        bool _5464;
        if (_5457)
        {
            _5464 = nomZ < (zMax - 0.0500000007450580596923828125f);
        }
        else
        {
            _5464 = _5457;
        }
        bool between = _5464;
        bool _5467 = onFlatFloor > 0.5f;
        bool _5476;
        if (_5467)
        {
            _5476 = lampLot.z < (here.z - 0.20000000298023223876953125f);
        }
        else
        {
            _5476 = _5467;
        }
        bool _5485;
        if (_5476)
        {
            _5485 = abs(here.z - nomZ) < 0.23999999463558197021484375f;
        }
        else
        {
            _5485 = _5476;
        }
        bool underReceiverFloor = _5485;
        if ((!between) && (!underReceiverFloor))
        {
            continue;
        }
        if (abs(dz) > 9.9999997473787516355514526367188e-05f)
        {
            _5498 = clamp((nomZ - lampLot.z) / dz, 0.0f, 1.0f);
        }
        else
        {
            _5498 = 1.0f;
        }
        float t = _5498;
        float2 p = lerp(lampLot.xy, here.xy, t.xx) + ambient_frame.w.xx;
        int2 c = int2(floor(p));
        int2 param_6 = c;
        int param_7 = s;
        float param_8 = nomZ;
        float slabZ = floorAt(param_6, param_7, param_8);
        bool _5538 = slabZ > (zMin + 0.0500000007450580596923828125f);
        bool _5545;
        if (_5538)
        {
            _5545 = slabZ < (zMax - 0.0500000007450580596923828125f);
        }
        else
        {
            _5545 = _5538;
        }
        bool slabBetween = _5545;
        bool _5548 = onFlatFloor > 0.5f;
        bool _5556;
        if (_5548)
        {
            _5556 = lampLot.z < (slabZ - 0.20000000298023223876953125f);
        }
        else
        {
            _5556 = _5548;
        }
        bool _5565;
        if (_5556)
        {
            _5565 = abs(here.z - slabZ) < 0.23999999463558197021484375f;
        }
        else
        {
            _5565 = _5556;
        }
        bool slabUnderFloor = _5565;
        bool _5568 = slabBetween || slabUnderFloor;
        bool _5581;
        if (_5568)
        {
            int2 param_9 = c;
            int param_10 = s;
            float2 param_11 = p - float2(c);
            _5581 = hasFloorSlabAt(param_9, param_10, param_11);
        }
        else
        {
            _5581 = _5568;
        }
        if (_5581)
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
    uint _5625_dummy_parameter;
    int2 maskTexSize = int2(spvTextureSize(indoorMap, uint(0), _5625_dummy_parameter));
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
    float _5764;
    float _5835;
    float _5858;
    float _5935;
    int2 _6011;
    float _6045;
    float2 _6083;
    int _6099;
    int _6120;
    float _6154;
    int2 _6220;
    for (int i = 0; i < 28; i++)
    {
        bool _5704 = cell.x < 0;
        bool _5710;
        if (_5704)
        {
            _5710 = stepDir.x <= 0;
        }
        else
        {
            _5710 = _5704;
        }
        bool _5725;
        if (!_5710)
        {
            bool _5718 = cell.x >= maskTexSize.x;
            bool _5724;
            if (_5718)
            {
                _5724 = stepDir.x >= 0;
            }
            else
            {
                _5724 = _5718;
            }
            _5725 = _5724;
        }
        else
        {
            _5725 = _5710;
        }
        bool _5738;
        if (!_5725)
        {
            bool _5731 = cell.y < 0;
            bool _5737;
            if (_5731)
            {
                _5737 = stepDir.y <= 0;
            }
            else
            {
                _5737 = _5731;
            }
            _5738 = _5737;
        }
        else
        {
            _5738 = _5725;
        }
        bool _5752;
        if (!_5738)
        {
            bool _5745 = cell.y >= maskBandH;
            bool _5751;
            if (_5745)
            {
                _5751 = stepDir.y >= 0;
            }
            else
            {
                _5751 = _5745;
            }
            _5752 = _5751;
        }
        else
        {
            _5752 = _5738;
        }
        if (_5752)
        {
            break;
        }
        bool alongX = next.x < next.y;
        if (alongX)
        {
            _5764 = next.x;
        }
        else
        {
            _5764 = next.y;
        }
        float t = _5764;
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
                    _5835 = direction.x - direction.y;
                }
                else
                {
                    _5835 = direction.x + direction.y;
                }
                float denom = _5835;
                if (abs(denom) > 9.9999997473787516355514526367188e-05f)
                {
                    if (part <= 2)
                    {
                        _5858 = ((start.y - float(cell.y)) - (start.x - float(cell.x))) / denom;
                    }
                    else
                    {
                        _5858 = ((1.0f - (start.x - float(cell.x))) - (start.y - float(cell.y))) / denom;
                    }
                    float tDiag = _5858;
                    bool _5898 = tDiag > max(tPrev, 0.02999999932944774627685546875f);
                    bool _5905;
                    if (_5898)
                    {
                        _5905 = tDiag <= (segEnd + 9.9999997473787516355514526367188e-05f);
                    }
                    else
                    {
                        _5905 = _5898;
                    }
                    if (_5905)
                    {
                        float2 uDiag = (start + (direction * tDiag)) - float2(cell);
                        bool _5921 = all(bool2(uDiag.x >= (-0.00999999977648258209228515625f).xx.x, uDiag.y >= (-0.00999999977648258209228515625f).xx.y));
                        bool _5929;
                        if (_5921)
                        {
                            _5929 = all(bool2(uDiag.x <= 1.0099999904632568359375f.xx.x, uDiag.y <= 1.0099999904632568359375f.xx.y));
                        }
                        else
                        {
                            _5929 = _5921;
                        }
                        if (_5929)
                        {
                            if (rowCell == 0)
                            {
                                _5935 = cellBase0;
                            }
                            else
                            {
                                int2 param_7 = cell;
                                int param_8 = rowCell;
                                float param_9 = cellBase0 + (float(rowCell) * 2.9500000476837158203125f);
                                _5935 = floorAt(param_7, param_8, param_9);
                            }
                            float floorH = _5935;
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
                _6011 = int2(stepDir.x, 0);
            }
            else
            {
                _6011 = int2(0, stepDir.y);
            }
            int2 to = cell + _6011;
            int2 param_10 = to;
            int param_11 = 1;
            int param_12 = 0;
            int toCode0 = maskCatAt(param_10, param_11, param_12);
            if ((cellCode0 | toCode0) != 0)
            {
                float zCross = here.z + (t * rise);
                if (cellCode0 != 0)
                {
                    _6045 = ambient_contact.w + (float(cellCode0 - 1) / 8.0f);
                }
                else
                {
                    _6045 = ambient_contact.w + (float(toCode0 - 1) / 8.0f);
                }
                float base0 = _6045;
                int row = clamp(int(floor(((zCross - base0) + 0.0500000007450580596923828125f) / 2.9500000476837158203125f)), 0, stories - 1);
                float2 crossing = start + (direction * t);
                if (alongX)
                {
                    _6083 = float2(float(stepDir.x), 0.0f);
                }
                else
                {
                    _6083 = float2(0.0f, float(stepDir.y));
                }
                float2 edgeStep = _6083;
                if (cellCode0 != 0)
                {
                    int2 param_13 = cell;
                    int param_14 = row;
                    float2 param_15 = (crossing - float2(cell)) - (edgeStep * 0.00999999977648258209228515625f);
                    _6099 = effectiveRoomAt(param_13, param_14, param_15);
                }
                else
                {
                    _6099 = 0;
                }
                int roomA = _6099;
                if (toCode0 != 0)
                {
                    int2 param_16 = to;
                    int param_17 = row;
                    float2 param_18 = (crossing - float2(to)) + (edgeStep * 0.00999999977648258209228515625f);
                    _6120 = effectiveRoomAt(param_16, param_17, param_18);
                }
                else
                {
                    _6120 = 0;
                }
                int roomB = _6120;
                bool _6140 = roomA != roomB;
                bool _6148;
                if (_6140)
                {
                    _6148 = (roomA > 0) || (roomB > 0);
                }
                else
                {
                    _6148 = _6140;
                }
                if (_6148)
                {
                    if (row == 0)
                    {
                        _6154 = base0;
                    }
                    else
                    {
                        int2 param_19 = to;
                        int param_20 = row;
                        float param_21 = base0 + (float(row) * 2.9500000476837158203125f);
                        int2 param_22 = cell;
                        int param_23 = row;
                        float param_24 = floorAt(param_19, param_20, param_21);
                        _6154 = floorAt(param_22, param_23, param_24);
                    }
                    float floorH_1 = _6154;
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
                _6220 = int2(stepDir.x, 0);
            }
            else
            {
                _6220 = int2(0, stepDir.y);
            }
            cell += _6220;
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
    bool _4790 = xy.x < (-0.449999988079071044921875f);
    bool _4797;
    if (!_4790)
    {
        _4797 = xy.y < (-0.449999988079071044921875f);
    }
    else
    {
        _4797 = _4790;
    }
    bool _4807;
    if (!_4797)
    {
        _4807 = xy.x > (lotSz.x + 0.449999988079071044921875f);
    }
    else
    {
        _4807 = _4797;
    }
    bool _4817;
    if (!_4807)
    {
        _4817 = xy.y > (lotSz.y + 0.449999988079071044921875f);
    }
    else
    {
        _4817 = _4807;
    }
    if (_4817)
    {
        return false;
    }
    int2 cg = clamp(int2(floor(xy * 8.0f)), int2(0, 0), (vAoSize - 1).xx);
    int y = vAoYBase + cg.y;
    int allMaxB = int((voxelMap.Load(int3(int2(cg.x, y), 0)).w * 255.0f) + 0.5f);
    bool _4849 = allMaxB == 0;
    bool _4862;
    if (!_4849)
    {
        _4862 = qMinZ > ((float(allMaxB - 1) * 0.125f) - 3.61999988555908203125f);
    }
    else
    {
        _4862 = _4849;
    }
    if (_4862)
    {
        return false;
    }
    int allMinB = int((voxelMap.Load(int3(int2(vAoSize + cg.x, y), 0)).w * 255.0f) + 0.5f);
    bool _4881 = allMinB > 0;
    bool _4892;
    if (_4881)
    {
        _4892 = qMaxZ < ((float(allMinB - 1) * 0.125f) - 4.38000011444091796875f);
    }
    else
    {
        _4892 = _4881;
    }
    if (_4892)
    {
        return false;
    }
    int s1MaxB = int((voxelMap.Load(int3(int2((2 * vAoSize) + cg.x, y), 0)).w * 255.0f) + 0.5f);
    bool _4912 = s1MaxB == 0;
    bool _4923;
    if (!_4912)
    {
        _4923 = qMinZ > ((float(s1MaxB - 1) * 0.125f) - 3.61999988555908203125f);
    }
    else
    {
        _4923 = _4912;
    }
    if (_4923)
    {
        int upMinB = int((voxelMap.Load(int3(int2((3 * vAoSize) + cg.x, y), 0)).w * 255.0f) + 0.5f);
        bool _4942 = upMinB == 0;
        bool _4953;
        if (!_4942)
        {
            _4953 = qMaxZ < ((float(upMinB - 1) * 0.125f) - 4.38000011444091796875f);
        }
        else
        {
            _4953 = _4942;
        }
        if (_4953)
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
    bool _4088 = maxR < 0.5f;
    bool _4099;
    if (!_4088)
    {
        _4099 = (maxR - 14.8999996185302734375f) < (kMin - pad);
    }
    else
    {
        _4099 = _4088;
    }
    if (_4099)
    {
        return 0.0f;
    }
    float4 gB = voxelMap.GatherBlue(_voxelMap_sampler, gUv) * 255.0f;
    bool _4113 = gR.x > 0.5f;
    bool _4123;
    if (_4113)
    {
        _4123 = (gR.x - 14.8999996185302734375f) >= (kMin - pad);
    }
    else
    {
        _4123 = _4113;
    }
    bool _4134;
    if (_4123)
    {
        _4134 = (gB.x - 16.1000003814697265625f) <= (kMax + pad);
    }
    else
    {
        _4134 = _4123;
    }
    bool _4137 = gR.y > 0.5f;
    bool _4147;
    if (_4137)
    {
        _4147 = (gR.y - 14.8999996185302734375f) >= (kMin - pad);
    }
    else
    {
        _4147 = _4137;
    }
    bool _4157;
    if (_4147)
    {
        _4157 = (gB.y - 16.1000003814697265625f) <= (kMax + pad);
    }
    else
    {
        _4157 = _4147;
    }
    bool _4160 = gR.z > 0.5f;
    bool _4170;
    if (_4160)
    {
        _4170 = (gR.z - 14.8999996185302734375f) >= (kMin - pad);
    }
    else
    {
        _4170 = _4160;
    }
    bool _4180;
    if (_4170)
    {
        _4180 = (gB.z - 16.1000003814697265625f) <= (kMax + pad);
    }
    else
    {
        _4180 = _4170;
    }
    bool _4183 = gR.w > 0.5f;
    bool _4193;
    if (_4183)
    {
        _4193 = (gR.w - 14.8999996185302734375f) >= (kMin - pad);
    }
    else
    {
        _4193 = _4183;
    }
    bool _4203;
    if (_4193)
    {
        _4203 = (gB.w - 16.1000003814697265625f) <= (kMax + pad);
    }
    else
    {
        _4203 = _4193;
    }
    bool4 cand = bool4(_4134, _4157, _4180, _4203);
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
    float _4435;
    if (f00 == 0)
    {
        _4435 = 0.0f;
    }
    else
    {
        _4435 = smoothstep(-pad, kTop, ((float(f00) / 256.0f) - 16.0f) - kMin) * smoothstep(-pad, kTop, kMax - ((float((r00.z * 256) + r00.w) / 256.0f) - 16.0f));
    }
    float v00 = _4435;
    float _4469;
    if (f10 == 0)
    {
        _4469 = 0.0f;
    }
    else
    {
        _4469 = smoothstep(-pad, kTop, ((float(f10) / 256.0f) - 16.0f) - kMin) * smoothstep(-pad, kTop, kMax - ((float((r10.z * 256) + r10.w) / 256.0f) - 16.0f));
    }
    float v10 = _4469;
    float _4503;
    if (f01 == 0)
    {
        _4503 = 0.0f;
    }
    else
    {
        _4503 = smoothstep(-pad, kTop, ((float(f01) / 256.0f) - 16.0f) - kMin) * smoothstep(-pad, kTop, kMax - ((float((r01.z * 256) + r01.w) / 256.0f) - 16.0f));
    }
    float v01 = _4503;
    float _4537;
    if (f11 == 0)
    {
        _4537 = 0.0f;
    }
    else
    {
        _4537 = smoothstep(-pad, kTop, ((float(f11) / 256.0f) - 16.0f) - kMin) * smoothstep(-pad, kTop, kMax - ((float((r11.z * 256) + r11.w) / 256.0f) - 16.0f));
    }
    float v11 = _4537;
    return lerp(lerp(v00, v10, f.x), lerp(v01, v11, f.x), f.y);
}

float evalHullInterval3D(float3 qSub, float3 halfStepQ, float pad, float kTop, int2 oSize, int halfH, float topMarginHalf, int2 sliceMax, float2 lotSz, float2 invVSize)
{
    float2 op0 = float2(((qSub.x - qSub.y) + lotSz.x) * 16.0f, (((qSub.x + qSub.y) * 8.0f) - (qSub.z * 20.0f)) + topMarginHalf);
    bool _4608 = any(bool2(op0.x < 0.0f.xx.x, op0.y < 0.0f.xx.y));
    bool _4618;
    if (!_4608)
    {
        _4618 = op0.x >= float(oSize.x);
    }
    else
    {
        _4618 = _4608;
    }
    bool _4627;
    if (!_4618)
    {
        _4627 = op0.y >= float(halfH);
    }
    else
    {
        _4627 = _4618;
    }
    if (_4627)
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
    bool _4715 = any(bool2(op1.x < 0.0f.xx.x, op1.y < 0.0f.xx.y));
    bool _4725;
    if (!_4715)
    {
        _4725 = op1.x >= float(oSize.x);
    }
    else
    {
        _4725 = _4715;
    }
    bool _4734;
    if (!_4725)
    {
        _4734 = op1.y >= float(halfH);
    }
    else
    {
        _4734 = _4725;
    }
    if (_4734)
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
    float2 _4990 = (-marginPx).xx;
    bool _4992 = any(bool2(op0Mid.x < _4990.x, op0Mid.y < _4990.y));
    bool _5004;
    if (!_4992)
    {
        _5004 = op0Mid.x >= (float(oSize.x) + marginPx);
    }
    else
    {
        _5004 = _4992;
    }
    bool _5015;
    if (!_5004)
    {
        _5015 = op0Mid.y >= (float(halfH) + marginPx);
    }
    else
    {
        _5015 = _5004;
    }
    if (_5015)
    {
        return;
    }
    float3 qBMid = float3(lotSz.y - qMid.y, qMid.x, qMid.z);
    float2 op1Mid = float2(((qBMid.x - qBMid.y) + lotSz.x) * 16.0f, (((qBMid.x + qBMid.y) * 8.0f) - (qBMid.z * 20.0f)) + topMarginHalf);
    float2 _5056 = (-marginPx).xx;
    bool _5058 = any(bool2(op1Mid.x < _5056.x, op1Mid.y < _5056.y));
    bool _5070;
    if (!_5058)
    {
        _5070 = op1Mid.x >= (float(oSize.x) + marginPx);
    }
    else
    {
        _5070 = _5058;
    }
    bool _5081;
    if (!_5070)
    {
        _5081 = op1Mid.y >= (float(halfH) + marginPx);
    }
    else
    {
        _5081 = _5070;
    }
    if (_5081)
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
    bool _3713 = any(bool2(wp.x < 0.5f.xx.x, wp.y < 0.5f.xx.y));
    bool _3723;
    if (!_3713)
    {
        float2 _3720 = wSize - 0.5f.xx;
        _3723 = any(bool2(wp.x >= _3720.x, wp.y >= _3720.y));
    }
    else
    {
        _3723 = _3713;
    }
    if (_3723)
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
    bool _3866 = wpMid.x < (ambient_dynShadowBounds.x - rBound);
    bool _3877;
    if (!_3866)
    {
        _3877 = wpMid.y < (ambient_dynShadowBounds.y - rBound);
    }
    else
    {
        _3877 = _3866;
    }
    bool _3888;
    if (!_3877)
    {
        _3888 = wpMid.x > (ambient_dynShadowBounds.z + rBound);
    }
    else
    {
        _3888 = _3877;
    }
    bool _3899;
    if (!_3888)
    {
        _3899 = wpMid.y > (ambient_dynShadowBounds.w + rBound);
    }
    else
    {
        _3899 = _3888;
    }
    if (_3899)
    {
        return;
    }
    bool _3907 = any(bool2(wpMid.x < (-3.0f).xx.x, wpMid.y < (-3.0f).xx.y));
    bool _3917;
    if (!_3907)
    {
        float2 _3914 = wSize + 3.0f.xx;
        _3917 = any(bool2(wpMid.x >= _3914.x, wpMid.y >= _3914.y));
    }
    else
    {
        _3917 = _3907;
    }
    if (_3917)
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
    bool _1816 = any(bool2(wp.x < 1.0f.xx.x, wp.y < 1.0f.xx.y));
    bool _1826;
    if (!_1816)
    {
        float2 _1823 = wSize - 1.0f.xx;
        _1826 = any(bool2(wp.x >= _1823.x, wp.y >= _1823.y));
    }
    else
    {
        _1826 = _1816;
    }
    if (_1826)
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
        uint _2072_dummy_parameter;
        float2 wSize = float2(int2(spvTextureSize(worldDepthMap, uint(0), _2072_dummy_parameter)));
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
    bool _2145 = any(bool2(pixel.x < 0.0f.xx.x, pixel.y < 0.0f.xx.y));
    bool _2154;
    if (!_2145)
    {
        _2154 = pixel.x >= ambient_extent.x;
    }
    else
    {
        _2154 = _2145;
    }
    bool _2163;
    if (!_2154)
    {
        _2163 = pixel.y >= ambient_extent.y;
    }
    else
    {
        _2163 = _2154;
    }
    if (_2163)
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
    uint _6320_dummy_parameter;
    float2 gridSize = float2(int2(spvTextureSize(heightMap, uint(0), _6320_dummy_parameter)));
    int2 hMax = int2(gridSize) - int2(1, 1);
    uint _6330_dummy_parameter;
    int2 vSize = int2(spvTextureSize(voxelMap, uint(0), _6330_dummy_parameter));
    bool hasVoxels = vSize.x > 1;
    float2 invVSize = 1.0f.xx / float2(max(vSize, int2(1, 1)));
    uint _6344_dummy_parameter;
    float2 wSize = float2(int2(spvTextureSize(worldDepthMap, uint(0), _6344_dummy_parameter)));
    int _6348;
    if (hasVoxels)
    {
        int2 param = vSize;
        _6348 = voxelAoRows(param);
    }
    else
    {
        _6348 = 1;
    }
    int vAoRows = _6348;
    int vHalfH = ((vSize.x / 2) + 128) + (256 * vAoRows);
    int vAoSize = vSize.x / 4;
    int vAoYBase = vHalfH * 2;
    bool _6375 = hasVoxels && (vAoSize > 0);
    bool _6384;
    if (_6375)
    {
        _6384 = vSize.y >= (vAoYBase + vAoSize);
    }
    else
    {
        _6384 = _6375;
    }
    bool hasColBounds = _6384;
    float vTopMarginHalf = float(64 + (256 * vAoRows));
    int2 vSliceMax = int2(vSize.x - 1, vHalfH - 1);
    float2 lotSz = max(ambient_drift.zw, 1.0f.xx);
    float2 rayProj = float2(32.0f * (outDir.x - outDir.y), (16.0f * (outDir.x + outDir.y)) - (40.0f * outDir.z));
    float projLen = length(rayProj);
    float2 _6426;
    if (projLen > 0.001000000047497451305389404296875f)
    {
        _6426 = rayProj / projLen.xx;
    }
    else
    {
        _6426 = float2(1.0f, 0.0f);
    }
    float2 rayDirPx = _6426;
    float2 rayPerp = float2(-rayDirPx.y, rayDirPx.x);
    float wScale = max(ambient_shadowView.z, 0.5f);
    float drBase = clamp(1.5f / max(projLen, 20.0f), 0.05200000107288360595703125f, 0.0719999969005584716796875f);
    float spanR = rEnd - rStart;
    float farAccel = max(0.0f, (spanR - (32.0f * drBase)) / 496.0f);
    float signedKeyRate = (outDir.x + outDir.y) + (0.800000011920928955078125f * outDir.z);
    float keyRate = abs(signedKeyRate);
    float keyPerPx = signedKeyRate / max(projLen * wScale, 1.0f);
    float horizLen = length(outDir.xy);
    float2 _6492;
    if (horizLen > 9.9999997473787516355514526367188e-05f)
    {
        _6492 = (float2(-outDir.y, outDir.x) / horizLen.xx) * 1.4500000476837158203125f;
    }
    else
    {
        _6492 = float2(1.4500000476837158203125f, 0.0f);
    }
    float2 perpTexel = _6492;
    float lightRadiusScenePx = isFire ? 11.0f : 7.0f;
    float2 diskJitter = 0.0f.xx;
    bool3 _6523 = (abs(outDir.z) < 0.920000016689300537109375f).xxx;
    float3 refAxis = float3(_6523.x ? float3(0.0f, 0.0f, 1.0f).x : float3(1.0f, 0.0f, 0.0f).x, _6523.y ? float3(0.0f, 0.0f, 1.0f).y : float3(1.0f, 0.0f, 0.0f).y, _6523.z ? float3(0.0f, 0.0f, 1.0f).z : float3(1.0f, 0.0f, 0.0f).z);
    float3 coneU = normalize(cross(outDir, refAxis));
    float3 coneV = cross(outDir, coneU);
    float4 laneLit = 1.0f.xxxx;
    float2 simLaneLit = 1.0f.xx;
    float r = rStart;
    float solidRun = 0.0f;
    float lit = 1.0f;
    float _6761;
    float _6944;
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
            bool _6615 = all(bool2(texel.x >= 1.0f.xx.x, texel.y >= 1.0f.xx.y));
            bool _6624;
            if (_6615)
            {
                float2 _6621 = gridSize - 1.0f.xx;
                _6624 = all(bool2(texel.x <= _6621.x, texel.y <= _6621.y));
            }
            else
            {
                _6624 = _6615;
            }
            if (_6624)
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
                    bool _6678 = !hasColBounds;
                    bool _6702;
                    if (!_6678)
                    {
                        float2 param_1 = q.xy;
                        float param_2 = q.z - halfDz;
                        float param_3 = q.z + halfDz;
                        int param_4 = vAoSize;
                        int param_5 = vAoYBase;
                        float2 param_6 = lotSz;
                        _6702 = voxelColumnOverlap(param_1, param_2, param_3, param_4, param_5, param_6);
                    }
                    else
                    {
                        _6702 = _6678;
                    }
                    bool checkLampHull = _6702;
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
                        _6761 = smoothstep(0.4000000059604644775390625f, 0.64999997615814208984375f, dToReceiver);
                    }
                    else
                    {
                        _6761 = 1.0f;
                    }
                    float simLampGuard = _6761;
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
                                _6944 = solidRun + stepLen;
                            }
                            else
                            {
                                _6944 = max(0.0f, solidRun - (2.0f * stepLen));
                            }
                            solidRun = _6944;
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
    float3 _11358;
    if (tap.w > 0.0199999995529651641845703125f)
    {
        _11358 = tap.xyz / max(tap.w, 0.0500000007450580596923828125f).xxx;
    }
    else
    {
        _11358 = 0.0f.xxx;
    }
    return _11358;
}

float3 gatherRoomBounceGI(float3 here, float2 horizN, float2 nLotXY, float isVertical, float onFlatFloor, float onDynamicSim, int storiesCount)
{
    uint _11375_dummy_parameter;
    int2 bSize = int2(spvTextureSize(bounceMap, uint(0), _11375_dummy_parameter));
    bool _11378 = bSize.x <= 1;
    bool _11386;
    if (!_11378)
    {
        _11386 = ambient_skyExtra.w <= 0.001000000047497451305389404296875f;
    }
    else
    {
        _11386 = _11378;
    }
    if (_11386)
    {
        return 0.0f.xxx;
    }
    int orient = int(ambient_clouds.z + 0.5f);
    float2 _11399;
    if ((orient & 1) == 0)
    {
        _11399 = ambient_drift.zw;
    }
    else
    {
        _11399 = ambient_drift.wz;
    }
    float2 camLotSz = max(_11399, 1.0f.xx);
    bool2 _11416 = (length(horizN) > 0.1500000059604644775390625f).xx;
    float2 surfFwd = normalize(lerp(0.707106769084930419921875f.xx, float2(_11416.x ? horizN.x : 0.707106769084930419921875f.xx.x, _11416.y ? horizN.y : 0.707106769084930419921875f.xx.y), isVertical.xx));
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
    float2 _11566;
    float2 _11573;
    float2 _11580;
    float _11597;
    float _11604;
    float _11612;
    float _11620;
    for (int k = 0; k < 5; k++)
    {
        if (k == 0)
        {
            _11566 = off0;
        }
        else
        {
            if (k == 1)
            {
                _11573 = off1;
            }
            else
            {
                if (k == 2)
                {
                    _11580 = off2;
                }
                else
                {
                    bool2 _11589 = (k == 3).xx;
                    _11580 = float2(_11589.x ? off3.x : off4.x, _11589.y ? off3.y : off4.y);
                }
                _11573 = _11580;
            }
            _11566 = _11573;
        }
        float2 offK = _11566;
        if (k == 0)
        {
            _11597 = w0;
        }
        else
        {
            if (k == 1)
            {
                _11604 = w14.x;
            }
            else
            {
                if (k == 2)
                {
                    _11612 = w14.y;
                }
                else
                {
                    if (k == 3)
                    {
                        _11620 = w14.z;
                    }
                    else
                    {
                        _11620 = w14.w;
                    }
                    _11612 = _11620;
                }
                _11604 = _11612;
            }
            _11597 = _11604;
        }
        float wK = _11597;
        float2 qXY = probeXY + offK;
        bool _11638 = any(bool2(qXY.x < 0.0f.xx.x, qXY.y < 0.0f.xx.y));
        bool _11646;
        if (!_11638)
        {
            _11646 = any(bool2(qXY.x >= camLotSz.x, qXY.y >= camLotSz.y));
        }
        else
        {
            _11646 = _11638;
        }
        if (_11646)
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
    float3 _11701;
    if (wSum > 0.00999999977648258209228515625f)
    {
        _11701 = acc / wSum.xxx;
    }
    else
    {
        _11701 = 0.0f.xxx;
    }
    return _11701;
}

int maskAt(int2 at, int band)
{
    uint _721_dummy_parameter;
    int2 size = int2(spvTextureSize(indoorMap, uint(0), _721_dummy_parameter));
    int2 param = size;
    int bandH = indoorBandH(param);
    bool _728 = at.x < 0;
    bool _735;
    if (!_728)
    {
        _735 = at.y < 0;
    }
    else
    {
        _735 = _728;
    }
    bool _744;
    if (!_735)
    {
        _744 = at.x >= size.x;
    }
    else
    {
        _744 = _735;
    }
    bool _752;
    if (!_744)
    {
        _752 = at.y >= bandH;
    }
    else
    {
        _752 = _744;
    }
    bool _755 = _752 || (band < 0);
    bool _766;
    if (!_755)
    {
        _766 = ((band + 1) * bandH) > size.y;
    }
    else
    {
        _766 = _755;
    }
    if (_766)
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
    float _2411;
    if (best > 9.9999997473787516355514526367188e-05f)
    {
        _2411 = clamp(bestFire / best, 0.0f, 1.0f);
    }
    else
    {
        _2411 = 0.0f;
    }
    return float2(clamp(best * 2.0f, 0.0f, 1.0f), _2411);
}

float2 windowSpillInfo(float3 here, float onGround)
{
    float2 at = here.xy + ambient_frame.w.xx;
    int2 cell = int2(floor(at));
    int2 param = cell;
    int param_1 = 0;
    float param_2 = here.z;
    float ground = floorAt(param, param_1, param_2);
    bool _2449 = onGround <= 0.5f;
    bool _2459;
    if (!_2449)
    {
        _2459 = here.z > ((ground + 2.9500000476837158203125f) - 0.100000001490116119384765625f);
    }
    else
    {
        _2459 = _2449;
    }
    bool _2468;
    if (!_2459)
    {
        int2 param_3 = cell;
        int param_4 = 0;
        _2468 = maskAt(param_3, param_4) >= 2;
    }
    else
    {
        _2468 = _2459;
    }
    if (_2468)
    {
        return 0.0f.xx;
    }
    float best = 0.0f;
    float3 source = 0.0f.xxx;
    float3 glass = 0.0f.xxx;
    int2 _2527;
    int2 _2534;
    for (int y = -3; y <= 3; y++)
    {
        for (int x = -3; x <= 3; x++)
        {
            int2 room = cell + int2(x, y);
            int2 param_5 = room;
            int param_6 = 0;
            int code = maskAt(param_5, param_6);
            bool _2505 = code < 2;
            bool _2512;
            if (!_2505)
            {
                _2512 = (code & 1) == 0;
            }
            else
            {
                _2512 = _2505;
            }
            if (_2512)
            {
                continue;
            }
            for (int d = 0; d < 4; d++)
            {
                if (d == 0)
                {
                    _2527 = int2(1, 0);
                }
                else
                {
                    if (d == 1)
                    {
                        _2534 = int2(-1, 0);
                    }
                    else
                    {
                        bool2 _2544 = (d == 2).xx;
                        _2534 = int2(_2544.x ? int2(0, 1).x : int2(0, -1).x, _2544.y ? int2(0, 1).y : int2(0, -1).y);
                    }
                    _2527 = _2534;
                }
                int2 _step = _2527;
                int2 param_7 = room + _step;
                int param_8 = 0;
                int outside = maskAt(param_7, param_8);
                bool _2556 = outside >= 2;
                bool _2563;
                if (!_2556)
                {
                    _2563 = (outside & 1) == 0;
                }
                else
                {
                    _2563 = _2556;
                }
                if (_2563)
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
    uint _2680_dummy_parameter;
    float2 gridSize = float2(int2(spvTextureSize(heightMap, uint(0), _2680_dummy_parameter)));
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
    float2 _1222;
    if (orientation == 1)
    {
        _1222 = float2(_point.y, size.y - _point.x);
    }
    else
    {
        float2 _1236;
        if (orientation == 2)
        {
            _1236 = size - _point.xy;
        }
        else
        {
            float2 _1246;
            if (orientation == 3)
            {
                _1246 = float2(size.x - _point.y, _point.x);
            }
            else
            {
                _1246 = _point.xy;
            }
            _1236 = _1246;
        }
        _1222 = _1236;
    }
    float2 source = _1222;
    bool _1266 = any(bool2(source.x < 0.0f.xx.x, source.y < 0.0f.xx.y));
    bool _1274;
    if (!_1266)
    {
        _1274 = any(bool2(source.x >= size.x, source.y >= size.y));
    }
    else
    {
        _1274 = _1266;
    }
    if (_1274)
    {
        return 1.0f;
    }
    uint _1282_dummy_parameter;
    int2 mapSize = int2(spvTextureSize(overheadMap, uint(0), _1282_dummy_parameter));
    bool _1289 = mapSize.y >= (mapSize.x * 2);
    bool _1295;
    if (_1289)
    {
        _1295 = mapSize.x > 1;
    }
    else
    {
        _1295 = _1289;
    }
    bool hasBand1 = _1295;
    int2 _1298;
    if (hasBand1)
    {
        _1298 = int2(mapSize.x, mapSize.x);
    }
    else
    {
        _1298 = mapSize;
    }
    int2 baseSize = _1298;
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
        bool _7238 = length(pT - pixel) < (0.699999988079071044921875f * rP);
        bool _7249;
        if (!_7238)
        {
            _7249 = length(pL - pR) < (0.75f * wP);
        }
        else
        {
            _7249 = _7238;
        }
        if (_7249)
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
        bool _7275 = qML.w < 0.25f;
        bool _7286;
        if (_7275)
        {
            _7286 = abs(qML.z - p0.z) < 14.0f;
        }
        else
        {
            _7286 = _7275;
        }
        bool _7292;
        if (_7286)
        {
            _7292 = qMR.w < 0.25f;
        }
        else
        {
            _7292 = _7286;
        }
        bool _7302;
        if (_7292)
        {
            _7302 = abs(qMR.z - p0.z) < 14.0f;
        }
        else
        {
            _7302 = _7292;
        }
        bool _7308;
        if (_7302)
        {
            _7308 = qT.w < 0.25f;
        }
        else
        {
            _7308 = _7302;
        }
        bool _7319;
        if (_7308)
        {
            _7319 = abs(qT.z - p0.z) < 22.0f;
        }
        else
        {
            _7319 = _7308;
        }
        bool _7325;
        if (_7319)
        {
            _7325 = qL.w < 0.25f;
        }
        else
        {
            _7325 = _7319;
        }
        bool _7335;
        if (_7325)
        {
            _7335 = abs(qL.z - p0.z) < 22.0f;
        }
        else
        {
            _7335 = _7325;
        }
        bool _7341;
        if (_7335)
        {
            _7341 = qR.w < 0.25f;
        }
        else
        {
            _7341 = _7335;
        }
        bool _7351;
        if (_7341)
        {
            _7351 = abs(qR.z - p0.z) < 22.0f;
        }
        else
        {
            _7351 = _7341;
        }
        bool _7362;
        if (_7351)
        {
            _7362 = abs(qL.z - qR.z) < 7.5f;
        }
        else
        {
            _7362 = _7351;
        }
        if (_7362)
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
                bool _7401 = (wFacing > 0.319999992847442626953125f) && (wFacing < 0.89999997615814208984375f);
                bool _7407;
                if (_7401)
                {
                    _7407 = nW.z > 0.3499999940395355224609375f;
                }
                else
                {
                    _7407 = _7401;
                }
                bool _7415;
                if (_7407)
                {
                    _7415 = abs(nW.x) > 0.1500000059604644775390625f;
                }
                else
                {
                    _7415 = _7407;
                }
                if (_7415)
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
            bool _7556 = any(bool2(pML_1.x < 0.5f.xx.x, pML_1.y < 0.5f.xx.y));
            bool _7564;
            if (!_7556)
            {
                _7564 = any(bool2(pML_1.x > maxPx.x, pML_1.y > maxPx.y));
            }
            else
            {
                _7564 = _7556;
            }
            bool _7571;
            if (!_7564)
            {
                _7571 = any(bool2(pMR_1.x < 0.5f.xx.x, pMR_1.y < 0.5f.xx.y));
            }
            else
            {
                _7571 = _7564;
            }
            bool _7579;
            if (!_7571)
            {
                _7579 = any(bool2(pMR_1.x > maxPx.x, pMR_1.y > maxPx.y));
            }
            else
            {
                _7579 = _7571;
            }
            bool _7586;
            if (!_7579)
            {
                _7586 = any(bool2(pT_1.x < 0.5f.xx.x, pT_1.y < 0.5f.xx.y));
            }
            else
            {
                _7586 = _7579;
            }
            bool _7594;
            if (!_7586)
            {
                _7594 = any(bool2(pT_1.x > maxPx.x, pT_1.y > maxPx.y));
            }
            else
            {
                _7594 = _7586;
            }
            bool _7601;
            if (!_7594)
            {
                _7601 = any(bool2(pL_1.x < 0.5f.xx.x, pL_1.y < 0.5f.xx.y));
            }
            else
            {
                _7601 = _7594;
            }
            bool _7609;
            if (!_7601)
            {
                _7609 = any(bool2(pL_1.x > maxPx.x, pL_1.y > maxPx.y));
            }
            else
            {
                _7609 = _7601;
            }
            bool _7616;
            if (!_7609)
            {
                _7616 = any(bool2(pR_1.x < 0.5f.xx.x, pR_1.y < 0.5f.xx.y));
            }
            else
            {
                _7616 = _7609;
            }
            bool _7624;
            if (!_7616)
            {
                _7624 = any(bool2(pR_1.x > maxPx.x, pR_1.y > maxPx.y));
            }
            else
            {
                _7624 = _7616;
            }
            if (_7624)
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
            bool _7650 = qML_1.w < 0.25f;
            bool _7661;
            if (_7650)
            {
                _7661 = abs(qML_1.z - p0.z) < 28.0f;
            }
            else
            {
                _7661 = _7650;
            }
            bool _7667;
            if (_7661)
            {
                _7667 = qMR_1.w < 0.25f;
            }
            else
            {
                _7667 = _7661;
            }
            bool _7677;
            if (_7667)
            {
                _7677 = abs(qMR_1.z - p0.z) < 28.0f;
            }
            else
            {
                _7677 = _7667;
            }
            bool _7683;
            if (_7677)
            {
                _7683 = qT_1.w < 0.25f;
            }
            else
            {
                _7683 = _7677;
            }
            bool _7694;
            if (_7683)
            {
                _7694 = abs(qT_1.z - p0.z) < 48.0f;
            }
            else
            {
                _7694 = _7683;
            }
            bool _7700;
            if (_7694)
            {
                _7700 = qL_1.w < 0.25f;
            }
            else
            {
                _7700 = _7694;
            }
            bool _7710;
            if (_7700)
            {
                _7710 = abs(qL_1.z - p0.z) < 48.0f;
            }
            else
            {
                _7710 = _7700;
            }
            bool _7716;
            if (_7710)
            {
                _7716 = qR_1.w < 0.25f;
            }
            else
            {
                _7716 = _7710;
            }
            bool _7726;
            if (_7716)
            {
                _7726 = abs(qR_1.z - p0.z) < 48.0f;
            }
            else
            {
                _7726 = _7716;
            }
            bool _7736;
            if (_7726)
            {
                _7736 = abs(qL_1.z - qR_1.z) < 20.0f;
            }
            else
            {
                _7736 = _7726;
            }
            if (_7736)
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
                    bool _7772 = wFacing_1 >= 0.920000016689300537109375f;
                    bool _7778;
                    if (_7772)
                    {
                        _7778 = nW_1.z > 0.3499999940395355224609375f;
                    }
                    else
                    {
                        _7778 = _7772;
                    }
                    if (_7778)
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
    float2 _1169;
    if (orientation == 1)
    {
        _1169 = float2(camera.y, size.y - camera.x);
    }
    else
    {
        float2 _1183;
        if (orientation == 2)
        {
            _1183 = size - camera;
        }
        else
        {
            float2 _1192;
            if (orientation == 3)
            {
                _1192 = float2(size.x - camera.y, camera.x);
            }
            else
            {
                _1192 = camera;
            }
            _1183 = _1192;
        }
        _1169 = _1183;
    }
    return _1169;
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
    float _11945;
    if (ambient_extent.w > 0.5f)
    {
        _11945 = ambient_extent.w;
    }
    else
    {
        _11945 = 1.0f;
    }
    float ambScale = _11945;
    float2 rawPx = (floor(gl_FragCoord.xy) + 0.5f.xx) * ambScale;
    bool _11966 = rawPx.x >= ambient_extent.x;
    bool _11975;
    if (!_11966)
    {
        _11975 = rawPx.y >= ambient_extent.y;
    }
    else
    {
        _11975 = _11966;
    }
    if (_11975)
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
    float _12050;
    if (isSprite)
    {
        _12050 = clamp(2.599999904632568359375f * scale, max(2.599999904632568359375f, ambScale * 1.35000002384185791015625f), max(5.5f, 2.599999904632568359375f * scale));
    }
    else
    {
        _12050 = clamp(1.75f * scale, max(1.75f, ambScale), max(4.0f, 1.75f * scale));
    }
    float _step = _12050;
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
    bool _12125 = leftP.w < 0.75f;
    bool _12133;
    if (_12125)
    {
        _12133 = (leftP.w < 0.25f) == isSprite;
    }
    else
    {
        _12133 = _12125;
    }
    bool _12144;
    if (_12133)
    {
        _12144 = abs(p.z - left.z) < maxCont;
    }
    else
    {
        _12144 = _12133;
    }
    bool lOk = _12144;
    bool _12148 = rightP.w < 0.75f;
    bool _12156;
    if (_12148)
    {
        _12156 = (rightP.w < 0.25f) == isSprite;
    }
    else
    {
        _12156 = _12148;
    }
    bool _12167;
    if (_12156)
    {
        _12167 = abs(right.z - p.z) < maxCont;
    }
    else
    {
        _12167 = _12156;
    }
    bool rOk = _12167;
    bool _12171 = upP.w < 0.75f;
    bool _12179;
    if (_12171)
    {
        _12179 = (upP.w < 0.25f) == isSprite;
    }
    else
    {
        _12179 = _12171;
    }
    bool _12190;
    if (_12179)
    {
        _12190 = abs(p.z - up.z) < maxCont;
    }
    else
    {
        _12190 = _12179;
    }
    bool uOk = _12190;
    bool _12194 = downP.w < 0.75f;
    bool _12202;
    if (_12194)
    {
        _12202 = (downP.w < 0.25f) == isSprite;
    }
    else
    {
        _12202 = _12194;
    }
    bool _12213;
    if (_12202)
    {
        _12213 = abs(down.z - p.z) < maxCont;
    }
    else
    {
        _12213 = _12202;
    }
    bool dOk = _12213;
    float creaseTol = max(2.2000000476837158203125f, (0.550000011920928955078125f * _step) / max(scale, 0.25f));
    float dLx = p.z - left.z;
    float dRx = right.z - p.z;
    float dUy = p.z - up.z;
    float dDy = down.z - p.z;
    bool _12249 = lOk && rOk;
    bool _12258;
    if (_12249)
    {
        _12258 = abs(dRx - dLx) < creaseTol;
    }
    else
    {
        _12258 = _12249;
    }
    bool _12266;
    if (_12258)
    {
        _12266 = (dRx * dLx) >= (-0.0500000007450580596923828125f);
    }
    else
    {
        _12266 = _12258;
    }
    bool xSmooth = _12266;
    bool _12270 = uOk && dOk;
    bool _12279;
    if (_12270)
    {
        _12279 = abs(dDy - dUy) < creaseTol;
    }
    else
    {
        _12279 = _12270;
    }
    bool _12286;
    if (_12279)
    {
        _12286 = (dDy * dUy) >= (-0.0500000007450580596923828125f);
    }
    else
    {
        _12286 = _12279;
    }
    bool ySmooth = _12286;
    float dxSpan = _step;
    float dySpan = _step;
    float3 _12293;
    if (xSmooth)
    {
        _12293 = (right - left) * 0.5f;
    }
    else
    {
        float3 _12302;
        if (lOk)
        {
            _12302 = p - left;
        }
        else
        {
            float3 _12310;
            if (rOk)
            {
                _12310 = right - p;
            }
            else
            {
                _12310 = float3(_step / max(scale, 0.25f), 0.0f, 0.0f);
            }
            _12302 = _12310;
        }
        _12293 = _12302;
    }
    float3 dx = _12293;
    float3 _12327;
    if (ySmooth)
    {
        _12327 = (down - up) * 0.5f;
    }
    else
    {
        float3 _12336;
        if (uOk)
        {
            _12336 = p - up;
        }
        else
        {
            float3 _12344;
            if (dOk)
            {
                _12344 = down - p;
            }
            else
            {
                _12344 = float3(0.0f, _step / max(scale, 0.25f), 0.0f);
            }
            _12336 = _12344;
        }
        _12327 = _12336;
    }
    float3 dy = _12327;
    float fineStep = max(1.0f, ambScale);
    bool _12366 = (!lOk) && (!rOk);
    bool _12373;
    if (_12366)
    {
        _12373 = _step > (fineStep + 0.5f);
    }
    else
    {
        _12373 = _12366;
    }
    if (_12373)
    {
        float fineMaxCont = max(1.7999999523162841796875f, (1.35000002384185791015625f * fineStep) / max(scale, 0.25f));
        float2 param_9 = pixel - float2(fineStep, 0.0f);
        float4 lfP = positionAt(param_9);
        float2 param_10 = pixel + float2(fineStep, 0.0f);
        float4 rfP = positionAt(param_10);
        bool _12401 = lfP.w < 0.75f;
        bool _12409;
        if (_12401)
        {
            _12409 = (lfP.w < 0.25f) == isSprite;
        }
        else
        {
            _12409 = _12401;
        }
        bool _12420;
        if (_12409)
        {
            _12420 = abs(p.z - lfP.z) < fineMaxCont;
        }
        else
        {
            _12420 = _12409;
        }
        bool lfOk = _12420;
        bool _12424 = rfP.w < 0.75f;
        bool _12432;
        if (_12424)
        {
            _12432 = (rfP.w < 0.25f) == isSprite;
        }
        else
        {
            _12432 = _12424;
        }
        bool _12443;
        if (_12432)
        {
            _12443 = abs(rfP.z - p.z) < fineMaxCont;
        }
        else
        {
            _12443 = _12432;
        }
        bool rfOk = _12443;
        if (lfOk || rfOk)
        {
            dxSpan = fineStep;
            float3 _12453;
            if (lfOk && rfOk)
            {
                _12453 = (rfP.xyz - lfP.xyz) * 0.5f;
            }
            else
            {
                float3 _12464;
                if (lfOk)
                {
                    _12464 = p - lfP.xyz;
                }
                else
                {
                    _12464 = rfP.xyz - p;
                }
                _12453 = _12464;
            }
            dx = _12453;
        }
    }
    hasVertGrad = uOk || dOk;
    bool _12485 = (!uOk) && (!dOk);
    bool _12492;
    if (_12485)
    {
        _12492 = _step > (fineStep + 0.5f);
    }
    else
    {
        _12492 = _12485;
    }
    if (_12492)
    {
        float fineMaxCont_1 = max(1.7999999523162841796875f, (1.35000002384185791015625f * fineStep) / max(scale, 0.25f));
        float2 param_11 = pixel - float2(0.0f, fineStep);
        float4 ufP = positionAt(param_11);
        float2 param_12 = pixel + float2(0.0f, fineStep);
        float4 dfP = positionAt(param_12);
        bool _12519 = ufP.w < 0.75f;
        bool _12527;
        if (_12519)
        {
            _12527 = (ufP.w < 0.25f) == isSprite;
        }
        else
        {
            _12527 = _12519;
        }
        bool _12538;
        if (_12527)
        {
            _12538 = abs(p.z - ufP.z) < fineMaxCont_1;
        }
        else
        {
            _12538 = _12527;
        }
        bool ufOk = _12538;
        bool _12542 = dfP.w < 0.75f;
        bool _12550;
        if (_12542)
        {
            _12550 = (dfP.w < 0.25f) == isSprite;
        }
        else
        {
            _12550 = _12542;
        }
        bool _12561;
        if (_12550)
        {
            _12561 = abs(dfP.z - p.z) < fineMaxCont_1;
        }
        else
        {
            _12561 = _12550;
        }
        bool dfOk = _12561;
        hasVertGrad = ufOk || dfOk;
        if (hasVertGrad)
        {
            dySpan = fineStep;
            float3 _12572;
            if (ufOk && dfOk)
            {
                _12572 = (dfP.xyz - ufP.xyz) * 0.5f;
            }
            else
            {
                float3 _12583;
                if (ufOk)
                {
                    _12583 = p - ufP.xyz;
                }
                else
                {
                    _12583 = dfP.xyz - p;
                }
                _12572 = _12583;
            }
            dy = _12572;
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
        bool _12658;
        if (lOk)
        {
            _12658 = l2P.w < 0.25f;
        }
        else
        {
            _12658 = lOk;
        }
        bool _12669;
        if (_12658)
        {
            _12669 = abs(left.z - l2.z) < maxCont;
        }
        else
        {
            _12669 = _12658;
        }
        bool _12680;
        if (_12669)
        {
            _12680 = abs(p.z - l2.z) < maxCont2;
        }
        else
        {
            _12680 = _12669;
        }
        bool _12697;
        if (_12680)
        {
            _12697 = abs((p.z - left.z) - (left.z - l2.z)) < creaseTol;
        }
        else
        {
            _12697 = _12680;
        }
        bool l2Ok = _12697;
        bool _12705;
        if (rOk)
        {
            _12705 = r2P.w < 0.25f;
        }
        else
        {
            _12705 = rOk;
        }
        bool _12716;
        if (_12705)
        {
            _12716 = abs(r2.z - right.z) < maxCont;
        }
        else
        {
            _12716 = _12705;
        }
        bool _12727;
        if (_12716)
        {
            _12727 = abs(r2.z - p.z) < maxCont2;
        }
        else
        {
            _12727 = _12716;
        }
        bool _12744;
        if (_12727)
        {
            _12744 = abs((r2.z - right.z) - (right.z - p.z)) < creaseTol;
        }
        else
        {
            _12744 = _12727;
        }
        bool r2Ok = _12744;
        bool _12752;
        if (uOk)
        {
            _12752 = u2P.w < 0.25f;
        }
        else
        {
            _12752 = uOk;
        }
        bool _12763;
        if (_12752)
        {
            _12763 = abs(up.z - u2.z) < maxCont;
        }
        else
        {
            _12763 = _12752;
        }
        bool _12774;
        if (_12763)
        {
            _12774 = abs(p.z - u2.z) < maxCont2;
        }
        else
        {
            _12774 = _12763;
        }
        bool _12791;
        if (_12774)
        {
            _12791 = abs((p.z - up.z) - (up.z - u2.z)) < creaseTol;
        }
        else
        {
            _12791 = _12774;
        }
        bool u2Ok = _12791;
        bool _12799;
        if (dOk)
        {
            _12799 = d2P.w < 0.25f;
        }
        else
        {
            _12799 = dOk;
        }
        bool _12810;
        if (_12799)
        {
            _12810 = abs(d2.z - down.z) < maxCont;
        }
        else
        {
            _12810 = _12799;
        }
        bool _12821;
        if (_12810)
        {
            _12821 = abs(d2.z - p.z) < maxCont2;
        }
        else
        {
            _12821 = _12810;
        }
        bool _12838;
        if (_12821)
        {
            _12838 = abs((d2.z - down.z) - (down.z - p.z)) < creaseTol;
        }
        else
        {
            _12838 = _12821;
        }
        bool d2Ok = _12838;
        if ((xSmooth && l2Ok) && r2Ok)
        {
            dx = (r2 - l2) * 0.25f;
        }
        else
        {
            if (((!xSmooth) && lOk) && rOk)
            {
                float _12861;
                if (l2Ok)
                {
                    _12861 = abs((p.z - left.z) - (left.z - l2.z));
                }
                else
                {
                    _12861 = 10000.0f;
                }
                float errL = _12861;
                float _12881;
                if (r2Ok)
                {
                    _12881 = abs((r2.z - right.z) - (right.z - p.z));
                }
                else
                {
                    _12881 = 10000.0f;
                }
                float errR = _12881;
                float3 _12901;
                if (errR < errL)
                {
                    float3 _12905;
                    if (r2Ok)
                    {
                        _12905 = (r2 - p) * 0.5f;
                    }
                    else
                    {
                        _12905 = right - p;
                    }
                    _12901 = _12905;
                }
                else
                {
                    float3 _12919;
                    if (l2Ok)
                    {
                        _12919 = (p - l2) * 0.5f;
                    }
                    else
                    {
                        _12919 = p - left;
                    }
                    _12901 = _12919;
                }
                dx = _12901;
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
                float _12954;
                if (u2Ok)
                {
                    _12954 = abs((p.z - up.z) - (up.z - u2.z));
                }
                else
                {
                    _12954 = 10000.0f;
                }
                float errU = _12954;
                float _12973;
                if (d2Ok)
                {
                    _12973 = abs((d2.z - down.z) - (down.z - p.z));
                }
                else
                {
                    _12973 = 10000.0f;
                }
                float errD = _12973;
                float3 _12993;
                if (errD < errU)
                {
                    float3 _12997;
                    if (d2Ok)
                    {
                        _12997 = (d2 - p) * 0.5f;
                    }
                    else
                    {
                        _12997 = down - p;
                    }
                    _12993 = _12997;
                }
                else
                {
                    float3 _13011;
                    if (u2Ok)
                    {
                        _13011 = (p - u2) * 0.5f;
                    }
                    else
                    {
                        _13011 = p - up;
                    }
                    _12993 = _13011;
                }
                dy = _12993;
            }
        }
        float zSum = p.z * 2.0f;
        float zW = 2.0f;
        bool _13036;
        if (lOk)
        {
            _13036 = xSmooth || (!rOk);
        }
        else
        {
            _13036 = lOk;
        }
        bool _13046;
        if (_13036)
        {
            _13046 = abs(left.z - p.z) < 2.2000000476837158203125f;
        }
        else
        {
            _13046 = _13036;
        }
        if (_13046)
        {
            zSum += left.z;
            zW += 1.0f;
        }
        bool _13062;
        if (rOk)
        {
            _13062 = xSmooth || (!lOk);
        }
        else
        {
            _13062 = rOk;
        }
        bool _13072;
        if (_13062)
        {
            _13072 = abs(right.z - p.z) < 2.2000000476837158203125f;
        }
        else
        {
            _13072 = _13062;
        }
        if (_13072)
        {
            zSum += right.z;
            zW += 1.0f;
        }
        bool _13088;
        if (uOk)
        {
            _13088 = ySmooth || (!dOk);
        }
        else
        {
            _13088 = uOk;
        }
        bool _13098;
        if (_13088)
        {
            _13098 = abs(up.z - p.z) < 2.2000000476837158203125f;
        }
        else
        {
            _13098 = _13088;
        }
        if (_13098)
        {
            zSum += up.z;
            zW += 1.0f;
        }
        bool _13114;
        if (dOk)
        {
            _13114 = ySmooth || (!uOk);
        }
        else
        {
            _13114 = dOk;
        }
        bool _13124;
        if (_13114)
        {
            _13124 = abs(down.z - p.z) < 2.2000000476837158203125f;
        }
        else
        {
            _13124 = _13114;
        }
        if (_13124)
        {
            zSum += down.z;
            zW += 1.0f;
        }
        bool _13135 = xSmooth && l2Ok;
        bool _13146;
        if (_13135)
        {
            _13146 = abs(l2.z - p.z) < 3.0799999237060546875f;
        }
        else
        {
            _13146 = _13135;
        }
        if (_13146)
        {
            zSum += (l2.z * 0.5f);
            zW += 0.5f;
        }
        bool _13158 = xSmooth && r2Ok;
        bool _13168;
        if (_13158)
        {
            _13168 = abs(r2.z - p.z) < 3.0799999237060546875f;
        }
        else
        {
            _13168 = _13158;
        }
        if (_13168)
        {
            zSum += (r2.z * 0.5f);
            zW += 0.5f;
        }
        bool _13180 = ySmooth && u2Ok;
        bool _13190;
        if (_13180)
        {
            _13190 = abs(u2.z - p.z) < 3.0799999237060546875f;
        }
        else
        {
            _13190 = _13180;
        }
        if (_13190)
        {
            zSum += (u2.z * 0.5f);
            zW += 0.5f;
        }
        bool _13202 = ySmooth && d2Ok;
        bool _13212;
        if (_13202)
        {
            _13212 = abs(d2.z - p.z) < 3.0799999237060546875f;
        }
        else
        {
            _13212 = _13202;
        }
        if (_13212)
        {
            zSum += (d2.z * 0.5f);
            zW += 0.5f;
        }
        pSmooth.z = zSum / zW;
    }
    float3 rawCross = cross(dy, dx);
    float rawLen = length(rawCross);
    float3 _13236;
    if (rawLen > 9.9999997473787516355514526367188e-06f)
    {
        _13236 = rawCross / rawLen.xxx;
    }
    else
    {
        _13236 = float3(0.0f, 0.0f, 1.0f);
    }
    float3 n = _13236;
    if (n.z < 0.0f)
    {
        n = -n;
    }
    float3 nSurf = n;
    float gradJump = max(abs(dx.z) / max(dxSpan / scale, 0.5f), abs(dy.z) / max(dySpan / scale, 0.5f));
    float3 _13276;
    if (centre.w > 0.25f)
    {
        _13276 = n;
    }
    else
    {
        _13276 = normalize(lerp(n, float3(0.0f, 0.0f, 1.0f), 0.25f.xxx));
    }
    float3 normal = _13276;
    uint _13289_dummy_parameter;
    int2 vSize = int2(spvTextureSize(voxelMap, uint(0), _13289_dummy_parameter));
    bool hasVoxels = vSize.x > 1;
    int _13296;
    if (hasVoxels)
    {
        int2 param_17 = vSize;
        _13296 = voxelAoRows(param_17);
    }
    else
    {
        _13296 = 1;
    }
    int vAoRows = _13296;
    int vHalfH = ((vSize.x / 2) + 128) + (256 * vAoRows);
    int vAoSize = vSize.x / 4;
    int vAoYBase = vHalfH * 2;
    bool _13323 = hasVoxels && (vAoSize > 0);
    bool _13332;
    if (_13323)
    {
        _13332 = vSize.y >= (vAoYBase + vAoSize);
    }
    else
    {
        _13332 = _13323;
    }
    bool hasColBounds = _13332;
    float vTopMarginHalf = float(64 + (256 * vAoRows));
    int2 vSliceMax = int2(vSize.x - 1, vHalfH - 1);
    float2 lotSz = max(ambient_drift.zw, 1.0f.xx);
    bool _13353 = centre.w < 0.25f;
    bool _13362;
    if (_13353)
    {
        uint _13359_dummy_parameter;
        _13362 = int2(spvTextureSize(simMaskMap, uint(0), _13359_dummy_parameter)).x > 1;
    }
    else
    {
        _13362 = _13353;
    }
    float _13363;
    if (_13362)
    {
        _13363 = simMaskMap.Sample(_simMaskMap_sampler, pixel / ambient_extent.xy).x;
    }
    else
    {
        _13363 = 0.0f;
    }
    float simMaskVal = _13363;
    float onAvatarMask = smoothstep(0.100000001490116119384765625f, 0.449999988079071044921875f, simMaskVal);
    float radius = ambient_params.x;
    float thickness = ambient_params.w;
    float visibility = 1.0f;
    float3 bentNormal = normal;
    bool hasObjectGTAO = false;
    bool worldSpaceAO = ambient_sunLot.w > 0.0f;
    bool _13395 = !worldSpaceAO;
    bool _13401;
    if (_13395)
    {
        _13401 = ambient_params.y > 0.001000000047497451305389404296875f;
    }
    else
    {
        _13401 = _13395;
    }
    bool runScreenGTAO = _13401 && (onAvatarMask < 0.5f);
    if (runScreenGTAO)
    {
        visibility = 0.0f;
        float3 bentAccum = 0.0f.xxx;
        float3 _13413;
        if (centre.w < 0.25f)
        {
            _13413 = pSmooth + (normal * 0.949999988079071044921875f);
        }
        else
        {
            _13413 = p;
        }
        float3 pAO = _13413;
        float _13427;
        if (centre.w > 0.25f)
        {
            _13427 = radius * 1.85000002384185791015625f;
        }
        else
        {
            _13427 = radius;
        }
        float aoDistLimit = _13427;
        float2 _13507;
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
                    _13507 = direction;
                }
                else
                {
                    _13507 = -direction;
                }
                float2 sideDirection = _13507;
                float best = -1.0f;
                for (int i = 0; i < 4; i++)
                {
                    float t = (float(i) + sliceRadialShift) / 4.0f;
                    float2 offset = (sideDirection * (((radius * t) * t) + 1.5f)) * scale;
                    float2 samplePixel = pixel + offset;
                    bool _13547 = any(bool2(samplePixel.x < 0.0f.xx.x, samplePixel.y < 0.0f.xx.y));
                    bool _13556;
                    if (!_13547)
                    {
                        _13556 = samplePixel.x >= ambient_extent.x;
                    }
                    else
                    {
                        _13556 = _13547;
                    }
                    bool _13565;
                    if (!_13556)
                    {
                        _13565 = samplePixel.y >= ambient_extent.y;
                    }
                    else
                    {
                        _13565 = _13556;
                    }
                    if (_13565)
                    {
                        break;
                    }
                    float2 param_18 = samplePixel;
                    float4 samplePos = positionAt(param_18);
                    bool _13575 = samplePos.w > 0.75f;
                    bool _13588;
                    if (!_13575)
                    {
                        bool _13581 = centre.w < 0.25f;
                        bool _13587;
                        if (_13581)
                        {
                            _13587 = samplePos.w > 0.25f;
                        }
                        else
                        {
                            _13587 = _13581;
                        }
                        _13588 = _13587;
                    }
                    else
                    {
                        _13588 = _13575;
                    }
                    if (_13588)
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
    float _13777;
    if (centre.w < 0.25f)
    {
        _13777 = (0.62000000476837158203125f - closedCentreDepth) / 0.0030000000260770320892333984375f;
    }
    else
    {
        _13777 = ((0.62000000476837158203125f - groundMap.Load(int3(fullPx, 0)).x) / 0.0030000000260770320892333984375f) + ambient_view.w;
    }
    float key = _13777;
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
        bool _13819 = ambient_sunLot.w > 0.0f;
        bool _13827;
        if (_13819)
        {
            uint _13824_dummy_parameter;
            _13827 = int2(spvTextureSize(overheadMap, uint(0), _13824_dummy_parameter)).x > 1;
        }
        else
        {
            _13827 = _13819;
        }
        if (_13827)
        {
            float2 param_23 = pixel;
            float gAtHere = groundAt(param_23);
            float _13837;
            if (gAtHere > (-10000.0f))
            {
                float2 param_24 = p.xy;
                float param_25 = gAtHere / 27.7128124237060546875f;
                bool param_26 = true;
                float2 param_27 = ambient_frame.xy;
                _13837 = lotPoint(param_24, param_25, param_26, param_27).z;
            }
            else
            {
                float2 param_28 = here.xy;
                float param_29 = ambient_contact.w;
                _13837 = terrainBaseClamped(param_28, param_29);
            }
            float fallbackBaseZ = _13837;
            float2 param_30 = here.xy;
            float param_31 = fallbackBaseZ;
            float groundBaseZ = terrainBaseAt(param_30, param_31);
            riseHere = max(0.0f, here.z - groundBaseZ) * 40.0f;
        }
        else
        {
            float2 param_32 = pixel;
            bool _13879 = groundAt(param_32) < (-10000.0f);
            bool _13888;
            if (!_13879)
            {
                float2 param_33 = pixel + float2(0.0f, 4.0f);
                _13888 = groundAt(param_33) < (-10000.0f);
            }
            else
            {
                _13888 = _13879;
            }
            float _13889;
            if (_13888)
            {
                _13889 = max(20.0f, (here.z - ambient_contact.w) * 40.0f);
            }
            else
            {
                float2 param_34 = pixel;
                float param_35 = p.z;
                _13889 = riseAt(param_34, param_35);
            }
            riseHere = _13889;
        }
    }
    float onGround = 1.0f - smoothstep(2.0f, 6.0f, riseHere);
    uint _13915_dummy_parameter;
    float4 _13918;
    if (int2(spvTextureSize(liftMap, uint(0), _13915_dummy_parameter)).x > 1)
    {
        _13918 = liftMap.Load(int3(fullPx, 0));
    }
    else
    {
        _13918 = 0.0f.xxxx;
    }
    float4 lift = _13918;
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
    float _13982;
    if (candUpperRow < storiesCount)
    {
        int2 param_39 = hereCell;
        int param_40 = candUpperRow;
        float param_41 = -100.0f;
        _13982 = floorAt(param_39, param_40, param_41);
    }
    else
    {
        _13982 = -100.0f;
    }
    float floor2Z = _13982;
    float _13998;
    if (floor2Z > (-50.0f))
    {
        _13998 = (1.0f - smoothstep(0.07999999821186065673828125f, 0.2199999988079071044921875f, abs(here.z - floor2Z))) * smoothstep(0.550000011920928955078125f, 0.819999992847442626953125f, dot(nSurf, float3(0.0f, -0.866025388240814208984375f, 0.5f)));
    }
    else
    {
        _13998 = 0.0f;
    }
    float onLevel2Floor = _13998;
    float onFlatFloor = max(onGround, onLevel2Floor);
    float onDynamicSim = onAvatarMask;
    bool _14023 = (onDynamicSim < 0.9900000095367431640625f) && hasVoxels;
    bool _14029;
    if (_14023)
    {
        _14029 = ambient_shadowView.w > 0.5f;
    }
    else
    {
        _14029 = _14023;
    }
    bool _14035;
    if (_14029)
    {
        _14035 = centre.w < 0.25f;
    }
    else
    {
        _14035 = _14029;
    }
    if (_14035)
    {
        float2 wpSelf = ambient_shadowView.xy + (p.xy * ambient_shadowView.z);
        bool _14052 = wpSelf.x >= ambient_dynShadowBounds.x;
        bool _14060;
        if (_14052)
        {
            _14060 = wpSelf.y >= ambient_dynShadowBounds.y;
        }
        else
        {
            _14060 = _14052;
        }
        bool _14068;
        if (_14060)
        {
            _14068 = wpSelf.x <= ambient_dynShadowBounds.z;
        }
        else
        {
            _14068 = _14060;
        }
        bool _14076;
        if (_14068)
        {
            _14076 = wpSelf.y <= ambient_dynShadowBounds.w;
        }
        else
        {
            _14076 = _14068;
        }
        if (_14076)
        {
            uint _14082_dummy_parameter;
            float2 wSize = float2(int2(spvTextureSize(worldDepthMap, uint(0), _14082_dummy_parameter)));
            bool _14086 = all(bool2(wpSelf.x >= 0.0f.xx.x, wpSelf.y >= 0.0f.xx.y));
            bool _14093;
            if (_14086)
            {
                _14093 = all(bool2(wpSelf.x < wSize.x, wpSelf.y < wSize.y));
            }
            else
            {
                _14093 = _14086;
            }
            if (_14093)
            {
                float wSelf = worldDepthMap.Load(int3(clamp(int2(floor(wpSelf)), int2(0, 0), int2(wSize) - int2(1, 1)), 0)).x;
                bool _14110 = wSelf < 0.99989998340606689453125f;
                bool _14120;
                if (_14110)
                {
                    _14120 = abs(((0.62000000476837158203125f - wSelf) / 0.0030000000260770320892333984375f) - key) < 0.550000011920928955078125f;
                }
                else
                {
                    _14120 = _14110;
                }
                if (_14120)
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
    bool _14133 = worldSpaceAO && (!onSnow);
    bool _14139;
    if (_14133)
    {
        _14139 = centre.w < 0.25f;
    }
    else
    {
        _14139 = _14133;
    }
    if (((_14139 && (onFlatFloor < 0.5f)) && (onDynamicSim < 0.5f)) && (roofSnow < 0.5f))
    {
        float _14153;
        if (hasVertGrad)
        {
            _14153 = dot(nSurf, float3(0.0f, -0.866025388240814208984375f, 0.5f));
        }
        else
        {
            _14153 = 0.0f;
        }
        float upCheck = _14153;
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
            float _14208 = matchArchWall(param_42, param_43, param_44, param_45, param_46, param_47);
            matchedWallPos = param_46;
            matchedWallN = param_47;
            archWallMatch = _14208;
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
    bool _14331 = ((!onSnow) && hasVertGrad) && (archWallMatch < 0.5f);
    bool _14337;
    if (_14331)
    {
        _14337 = centre.w < 0.25f;
    }
    else
    {
        _14337 = _14331;
    }
    bool _14340 = _14337 && (onLevel2Floor < 0.25f);
    bool _14346;
    if (_14340)
    {
        _14346 = ambient_sunLot.w > 0.0f;
    }
    else
    {
        _14346 = _14340;
    }
    bool _14350 = _14346 && (riseHere > 115.0f);
    bool _14357;
    if (_14350)
    {
        float3 param_69 = here;
        _14357 = indoors(param_69) < 0.20000000298023223876953125f;
    }
    else
    {
        _14357 = _14350;
    }
    float _14358;
    if (_14357)
    {
        _14358 = (smoothstep(115.0f, 124.0f, riseHere) * smoothstep(0.319999992847442626953125f, 0.60000002384185791015625f, dot(normal, float3(0.0f, -0.866025388240814208984375f, 0.5f)))) * (1.0f - archWallMatch);
    }
    else
    {
        _14358 = 0.0f;
    }
    float highRoof = _14358;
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
    bool _14402 = (onFlatFloor > 0.5f) && worldSpaceAO;
    bool _14419;
    if (_14402)
    {
        bool _14407 = ambient_params.y > 0.001000000047497451305389404296875f;
        bool _14418;
        if (!_14407)
        {
            bool _14417;
            if (onSnow)
            {
                _14417 = ambient_contact.y > 0.0f;
            }
            else
            {
                _14417 = onSnow;
            }
            _14418 = _14417;
        }
        else
        {
            _14418 = _14407;
        }
        _14419 = _14418;
    }
    else
    {
        _14419 = _14402;
    }
    if (_14419)
    {
        float3 param_70 = here;
        wallFloor = floorWallAO(param_70);
        bool _14426 = !onSnow;
        bool _14432;
        if (_14426)
        {
            _14432 = ambient_params.y > 0.001000000047497451305389404296875f;
        }
        else
        {
            _14432 = _14426;
        }
        if (_14432)
        {
            occlusion *= (1.0f - ((0.4199999868869781494140625f * clamp(ambient_params.y, 0.0f, 1.0f)) * clamp(wallFloor, 0.0f, 1.35000002384185791015625f)));
        }
    }
    float contact = 1.0f;
    if (worldSpaceAO)
    {
        bool _14456 = ((centre.w > 0.25f) || onSnow) || (onLevel2Floor > 0.5f);
        bool _14476;
        if (_14456)
        {
            bool _14461 = ambient_contact.y > 0.0f;
            bool _14475;
            if (!_14461)
            {
                bool _14468 = (!onSnow) && hasVoxels;
                bool _14474;
                if (_14468)
                {
                    _14474 = ambient_params.y > 0.001000000047497451305389404296875f;
                }
                else
                {
                    _14474 = _14468;
                }
                _14475 = _14474;
            }
            else
            {
                _14475 = _14461;
            }
            _14476 = _14475;
        }
        else
        {
            _14476 = _14456;
        }
        if (_14476)
        {
            if (hasVoxels)
            {
                int levelRow = (onLevel2Floor > 0.5f) ? candUpperRow : 0;
                float voxelContact = 0.0f;
                float3 param_71 = here;
                int param_72 = levelRow;
                int2 param_73 = vSize;
                float param_74;
                float _14496 = voxelGroundAO(param_71, param_72, param_73, param_74);
                voxelContact = param_74;
                float voxelHemi = _14496;
                float borderDist = min(min(here.x, lotSz.x - here.x), min(here.y, lotSz.y - here.y));
                if ((onLevel2Floor <= 0.5f) && (borderDist < 0.3499999940395355224609375f))
                {
                    float wOff = 1.0f - smoothstep(-0.0500000007450580596923828125f, 0.3499999940395355224609375f, borderDist);
                    float offContact = 0.0f;
                    float3 param_75 = here;
                    float param_76 = scale;
                    float param_77;
                    float _14534 = offLotGroundAO(param_75, param_76, param_77);
                    offContact = param_77;
                    float offHemi = _14534;
                    voxelContact = max(voxelContact, offContact * wOff);
                    voxelHemi = max(voxelHemi, offHemi * wOff);
                }
                bool _14547 = !onSnow;
                bool _14553;
                if (_14547)
                {
                    _14553 = ambient_params.y > 0.001000000047497451305389404296875f;
                }
                else
                {
                    _14553 = _14547;
                }
                if (_14553)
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
                    uint _14602_dummy_parameter;
                    int2 footSize = int2(spvTextureSize(footMap, uint(0), _14602_dummy_parameter));
                    float2 invFootSize = 1.0f.xx / float2(footSize);
                    float2 at = (here.xy + ambient_frame.w.xx) * detail;
                    float best_1 = 0.0f;
                    float sum = 0.0f;
                    int2 base = int2(floor(at - 1.5f.xx));
                    float _14715;
                    float _14723;
                    float _14731;
                    int2 _14750;
                    int2 _14756;
                    for (int qy = 0; qy < 4; qy += 2)
                    {
                        for (int qx = 0; qx < 4; qx += 2)
                        {
                            int2 qb = base + int2(qx, qy);
                            bool _14650 = (qb.x + 1) < 0;
                            bool _14658;
                            if (!_14650)
                            {
                                _14658 = (qb.y + 1) < 0;
                            }
                            else
                            {
                                _14658 = _14650;
                            }
                            bool _14667;
                            if (!_14658)
                            {
                                _14667 = qb.x >= footSize.x;
                            }
                            else
                            {
                                _14667 = _14658;
                            }
                            bool _14676;
                            if (!_14667)
                            {
                                _14676 = qb.y >= footSize.y;
                            }
                            else
                            {
                                _14676 = _14667;
                            }
                            if (_14676)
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
                                    _14715 = g.x;
                                }
                                else
                                {
                                    if (k == 1)
                                    {
                                        _14723 = g.y;
                                    }
                                    else
                                    {
                                        if (k == 2)
                                        {
                                            _14731 = g.z;
                                        }
                                        else
                                        {
                                            _14731 = g.w;
                                        }
                                        _14723 = _14731;
                                    }
                                    _14715 = _14723;
                                }
                                float stored = _14715;
                                if (stored >= 1.0f)
                                {
                                    continue;
                                }
                                if (k == 0)
                                {
                                    _14750 = int2(0, 1);
                                }
                                else
                                {
                                    if (k == 1)
                                    {
                                        _14756 = int2(1, 1);
                                    }
                                    else
                                    {
                                        bool2 _14762 = (k == 2).xx;
                                        _14756 = int2(_14762.x ? int2(1, 0).x : int2(0, 0).x, _14762.y ? int2(1, 0).y : int2(0, 0).y);
                                    }
                                    _14750 = _14756;
                                }
                                int2 qo = _14750;
                                int2 texel = qb + qo;
                                bool _14772 = any(bool2(texel.x < int2(0, 0).x, texel.y < int2(0, 0).y));
                                bool _14780;
                                if (!_14772)
                                {
                                    _14780 = any(bool2(texel.x >= footSize.x, texel.y >= footSize.y));
                                }
                                else
                                {
                                    _14780 = _14772;
                                }
                                if (_14780)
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
                    uint _14840_dummy_parameter;
                    float2 gridSize = float2(int2(spvTextureSize(heightMap, uint(0), _14840_dummy_parameter)));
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
        bool _14882 = onGround > 0.0f;
        bool _14888;
        if (_14882)
        {
            _14888 = ambient_contact.y > 0.0f;
        }
        else
        {
            _14888 = _14882;
        }
        if (_14888)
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
                    bool _14955 = any(bool2(samplePixel_1.x < 0.0f.xx.x, samplePixel_1.y < 0.0f.xx.y));
                    bool _14964;
                    if (!_14955)
                    {
                        _14964 = samplePixel_1.x >= ambient_extent.x;
                    }
                    else
                    {
                        _14964 = _14955;
                    }
                    bool _14973;
                    if (!_14964)
                    {
                        _14973 = samplePixel_1.y >= ambient_extent.y;
                    }
                    else
                    {
                        _14973 = _14964;
                    }
                    if (_14973)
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
    float2 _15079;
    if (length(nLot.xy) > 0.1500000059604644775390625f)
    {
        _15079 = normalize(nLot.xy);
    }
    else
    {
        _15079 = 0.0f.xx;
    }
    float2 horizN = _15079;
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
        float2 insideOffset = lerp(horizN * 0.25f, 0.0f.xx, onFlatFloor.xx);
        float3 param_82 = hereSurf + float3(insideOffset, 0.0f);
        inside = indoors(param_82);
    }
    float2 param_83 = hereSurf.xy;
    float param_84 = hereSurf.z;
    float hereRelZ = hereSurf.z - terrainBaseAt(param_83, param_84);
    float vertSkyLift = 1.0f;
    bool _15220 = ((isVertical > 0.00999999977648258209228515625f) && (!onSnow)) && (onDynamicSim < 0.5f);
    bool _15226;
    if (_15220)
    {
        _15226 = ambient_params.y > 0.001000000047497451305389404296875f;
    }
    else
    {
        _15226 = _15220;
    }
    if (_15226)
    {
        float3 _15236;
        if ((centre.w < 0.25f) && (!worldSpaceAO))
        {
            float2 param_85 = p.xy;
            float param_86 = pSmooth.z / 27.7128124237060546875f;
            bool param_87 = false;
            float2 param_88 = ambient_frame.xy;
            _15236 = lotPoint(param_85, param_86, param_87, param_88);
        }
        else
        {
            _15236 = hereSurf;
        }
        float3 hereWall = _15236;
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
        float _15336;
        if (worldSpaceAO)
        {
            float3 param_91 = hereWall;
            float2 param_92 = horizN;
            _15336 = wallCornerAO(param_91, param_92);
        }
        else
        {
            _15336 = 0.0f;
        }
        float cornerOcc = _15336;
        float cornerAO = 1.0f - ((0.3400000035762786865234375f * aoStr) * cornerOcc);
        float wallFloorZ = (hereWall.z - wallRelZ) + (storyIdx * 2.9500000476837158203125f);
        float _15364;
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
            _15364 = voxelWallAO(param_93, param_94, param_95, param_96, param_97, param_98, param_99, param_100) * (1.0f - (0.7200000286102294921875f * cornerOcc));
        }
        else
        {
            _15364 = 0.0f;
        }
        float staticWallOcc = _15364;
        float _15392;
        if (worldSpaceAO)
        {
            float3 param_101 = hereWall;
            float2 param_102 = horizN;
            _15392 = simWallProximityAO(param_101, param_102) * (1.0f - (0.64999997615814208984375f * cornerOcc));
        }
        else
        {
            _15392 = 0.0f;
        }
        float simWallOcc = _15392;
        float combinedWallOcc = max(staticWallOcc, simWallOcc);
        float vWallOcc = staticWallOcc + ((combinedWallOcc - staticWallOcc) * 0.5f);
        float vWallAO = 1.0f - ((0.439999997615814208984375f * aoStr) * vWallOcc);
        occlusion = lerp(occlusion, 1.0f, (0.7200000286102294921875f * isVertical) * cornerOcc);
        occlusion = max(((occlusion * baseAO) * cornerAO) * vWallAO, 0.2199999988079071044921875f);
    }
    float isObjectSprite = (((float(centre.w < 0.25f) * (1.0f - onFlatFloor)) * (1.0f - isVertical)) * (1.0f - roofCalm)) * (1.0f - onDynamicSim);
    bool _15460 = ((!onSnow) && (isObjectSprite > 0.00999999977648258209228515625f)) && worldSpaceAO;
    bool _15466;
    if (_15460)
    {
        _15466 = ambient_params.y > 0.001000000047497451305389404296875f;
    }
    else
    {
        _15466 = _15460;
    }
    if (_15466)
    {
        float aoParam = clamp(ambient_params.y, 0.0f, 1.0f);
        uint _15477_dummy_parameter;
        float _15480;
        if (int2(spvTextureSize(objectAoMap, uint(0), _15477_dummy_parameter)).x > 1)
        {
            _15480 = (1.0f - objectAoMap.Load(int3(int2(gl_FragCoord.xy), 0)).x) * isObjectSprite;
        }
        else
        {
            _15480 = 0.0f;
        }
        float creviceOcc = _15480;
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
            bool _15580;
            if (hasVoxels)
            {
                _15580 = all(bool2(hereObj.xy.x >= 0.0f.xx.x, hereObj.xy.y >= 0.0f.xx.y));
            }
            else
            {
                _15580 = hasVoxels;
            }
            bool _15588;
            if (_15580)
            {
                _15588 = all(bool2(hereObj.xy.x < lotSz.x, hereObj.xy.y < lotSz.y));
            }
            else
            {
                _15588 = _15580;
            }
            if (_15588)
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
        float wallCrevice = spriteWallProximityAO(param_112, param_113) * (1.0f - smoothstep(2.599999904632568359375f, 2.9500000476837158203125f, storySpriteZ));
        worldSpriteOcc += (0.25f * wallCrevice);
        worldSpriteOcc = clamp(worldSpriteOcc, 0.0f, 0.439999997615814208984375f) * isObjectSprite;
        float combinedObjOcc = 1.0f - ((1.0f - creviceOcc) * (1.0f - (worldSpriteOcc * (1.0f - (0.449999988079071044921875f * creviceOcc)))));
        occlusion = max(occlusion * (1.0f - (aoParam * combinedObjOcc)), 0.2199999988079071044921875f);
    }
    float lit = 1.0f;
    float litColumn = 1.0f;
    float litShell = 1.0f;
    float window = 0.0f;
    bool _15661 = ambient_sunLot.w > 0.0f;
    bool _15667;
    if (_15661)
    {
        _15667 = ambient_params.z > 0.001000000047497451305389404296875f;
    }
    else
    {
        _15667 = _15661;
    }
    bool _15676;
    if (_15667)
    {
        uint _15673_dummy_parameter;
        _15676 = int2(spvTextureSize(sunShadowMap, uint(0), _15673_dummy_parameter)).x > 1;
    }
    else
    {
        _15676 = _15667;
    }
    if (_15676)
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
    float3 _15763;
    if (centre.w > 0.25f)
    {
        _15763 = nSurf;
    }
    else
    {
        _15763 = normalize(lerp(spriteLampNormal, nSurf, onLevel2Floor.xxx));
    }
    float3 lampNormal = _15763;
    float fireGainEst = ambient_lamp.z * lerp(2.349999904632568359375f, 1.14999997615814208984375f, smoothstep(0.3499999940395355224609375f, 1.35000002384185791015625f, ambient_lamp.z));
    bool _15785 = lampCount > 0;
    bool _15798;
    if (_15785)
    {
        bool _15790 = ambient_lamp.z > 0.001000000047497451305389404296875f;
        bool _15797;
        if (!_15790)
        {
            _15797 = ambient_extent.z > 5.5f;
        }
        else
        {
            _15797 = _15790;
        }
        _15798 = _15797;
    }
    else
    {
        _15798 = _15785;
    }
    if (_15798)
    {
        float _15892;
        float _15948;
        float _15989;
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
                _15892 = reach * (1.41999995708465576171875f + (0.07999999821186065673828125f * flicker01));
            }
            else
            {
                _15892 = reach * 1.35000002384185791015625f;
            }
            float lampReach = _15892;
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
                _15948 = clamp((dot(lampNormal, direction_2) * 0.64999997615814208984375f) + 0.3499999940395355224609375f, 0.0f, 1.0f);
            }
            else
            {
                _15948 = clamp((dot(lampNormal, direction_2) * 0.7200000286102294921875f) + 0.2800000011920928955078125f, 0.0f, 1.0f);
            }
            float facing = _15948;
            facing = lerp(facing, 1.0f, nearBulb);
            float rawContrib = ((strength * flicker) * falloff_1) * facing;
            if (rawContrib < 0.00120000005699694156646728515625f)
            {
                continue;
            }
            bool _15984 = ambient_extent.z < 0.5f;
            bool _16000;
            if (_15984)
            {
                if (isFire)
                {
                    _15989 = fireGainEst;
                }
                else
                {
                    _15989 = ambient_lamp.z;
                }
                _16000 = (rawContrib * _15989) < 0.0005000000237487256526947021484375f;
            }
            else
            {
                _16000 = _15984;
            }
            if (_16000)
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
                bool _16024 = indoors(param_118) > 0.25f;
                bool _16044;
                if (_16024)
                {
                    bool _16028 = roofCalm > 0.20000000298023223876953125f;
                    bool _16043;
                    if (!_16028)
                    {
                        bool _16033 = inside < 0.25f;
                        bool _16042;
                        if (_16033)
                        {
                            _16042 = hereSurf.z > (lampLot.z + 1.0f);
                        }
                        else
                        {
                            _16042 = _16033;
                        }
                        _16043 = _16042;
                    }
                    else
                    {
                        _16043 = _16028;
                    }
                    _16044 = _16043;
                }
                else
                {
                    _16044 = _16024;
                }
                if (_16044)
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
            falloff_1 *= smoothstep(0.00120000005699694156646728515625f, 0.0035000001080334186553955078125f, contrib);
            maxNearBulb = max(maxNearBulb, nearBulb * clamp((strength * falloff_1) * sameSide, 0.0f, 1.0f));
            float open = 1.0f;
            if (sides)
            {
                float3 param_126 = hereSurf;
                float3 param_127 = lampLot;
                float param_128 = onFlatFloor;
                float param_129 = isVertical;
                float param_130 = nUp;
                float2 param_131 = lerp(horizN, 0.0f.xx, onDynamicSim.xx);
                bool param_132 = isFire;
                float param_133 = onDynamicSim;
                open = lampMarch(param_126, param_127, param_128, param_129, param_130, param_131, param_132, param_133);
            }
            else
            {
                for (int i_2 = 1; i_2 < 16; i_2++)
                {
                    float t_2 = ((float(i_2) - 0.5f) / 16.0f) * _distance_1;
                    bool _16147;
                    if (isFire)
                    {
                        _16147 = (_distance_1 - t_2) < 22.0f;
                    }
                    else
                    {
                        _16147 = isFire;
                    }
                    if (_16147)
                    {
                        continue;
                    }
                    float3 q_1 = pLamp + (direction_2 * t_2);
                    float2 samplePixel_2 = ambient_view.xy + (q_1.xy * scale);
                    bool _16168 = any(bool2(samplePixel_2.x < 0.0f.xx.x, samplePixel_2.y < 0.0f.xx.y));
                    bool _16177;
                    if (!_16168)
                    {
                        _16177 = samplePixel_2.x >= ambient_extent.x;
                    }
                    else
                    {
                        _16177 = _16168;
                    }
                    bool _16186;
                    if (!_16177)
                    {
                        _16186 = samplePixel_2.y >= ambient_extent.y;
                    }
                    else
                    {
                        _16186 = _16177;
                    }
                    if (_16186)
                    {
                        break;
                    }
                    float2 param_134 = samplePixel_2;
                    float4 samplePos_1 = positionAt(param_134);
                    float sampleZ = samplePos_1.z;
                    bool _16199 = samplePos_1.w > 0.25f;
                    bool _16205;
                    if (_16199)
                    {
                        _16205 = samplePos_1.w < 0.75f;
                    }
                    else
                    {
                        _16205 = _16199;
                    }
                    if (_16205)
                    {
                        float2 param_135 = samplePos_1.xy;
                        float param_136 = samplePos_1.z / 27.7128124237060546875f;
                        bool param_137 = true;
                        float2 param_138 = ambient_frame.xy;
                        float3 sampleLot = lotPoint(param_135, param_136, param_137, param_138);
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
    float _16325;
    if (ambient_tone.w >= 0.0f)
    {
        _16325 = clamp(ambient_tone.w, 0.0f, 1.0f);
    }
    else
    {
        _16325 = 0.5f + (0.449999988079071044921875f * lowSun);
    }
    float dayProgress = _16325;
    float param_139 = dayProgress;
    float3 param_140;
    float3 param_141;
    float3 param_142;
    dayPalette(param_139, param_140, param_141, param_142);
    float3 warmSun = param_140;
    float3 coolShade = param_141;
    float3 dayWindowColor = param_142;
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
    float _16426;
    if (runScreenGTAO || hasObjectGTAO)
    {
        _16426 = lerp(1.0f, smoothstep(-0.4199999868869781494140625f, 0.519999980926513671875f, dot(bentNormal, sunViewDir)), 0.4199999868869781494140625f * isObjectSprite);
    }
    else
    {
        _16426 = 1.0f;
    }
    float bentSunOcc = _16426;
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
    bool _16567 = !onSnow;
    bool _16576;
    if (_16567)
    {
        uint _16573_dummy_parameter;
        _16576 = int2(spvTextureSize(sceneColorMap, uint(0), _16573_dummy_parameter)).x > 1;
    }
    else
    {
        _16576 = _16567;
    }
    if (_16576)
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
    float3 _16617;
    if (((!onSnow) && hasSceneAlbedo) && (occlusion < 0.999000012874603271484375f))
    {
        float param_143 = occlusion;
        float3 param_144 = bounceAlbedo;
        _16617 = lerp(occlusion.xxx, multiBounceAO(param_143, param_144), lerp(0.63999998569488525390625f, 0.2599999904632568359375f, isObjectSprite).xxx);
    }
    else
    {
        _16617 = occlusion.xxx;
    }
    float3 mbOcc = _16617;
    bool _16640 = (!onSnow) && worldSpaceAO;
    bool _16646;
    if (_16640)
    {
        _16646 = ambient_params.y > 0.001000000047497451305389404296875f;
    }
    else
    {
        _16646 = _16640;
    }
    float3 _16647;
    if (_16646)
    {
        float3 param_145 = hereSurf;
        float2 param_146 = horizN;
        float2 param_147 = nLot.xy;
        float param_148 = isVertical;
        float param_149 = onFlatFloor;
        float param_150 = onDynamicSim;
        int param_151 = storiesCount;
        _16647 = gatherRoomBounceGI(param_145, param_146, param_147, param_148, param_149, param_150, param_151);
    }
    else
    {
        _16647 = 0.0f.xxx;
    }
    float3 roomBounceGI = _16647;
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
    float _16828;
    if (dayProgress < 0.5f)
    {
        _16828 = smoothstep(0.550000011920928955078125f, 0.800000011920928955078125f, nightFactor) * (1.0f - smoothstep(0.85000002384185791015625f, 0.980000019073486328125f, nightFactor));
    }
    else
    {
        _16828 = smoothstep(0.2800000011920928955078125f, 0.579999983310699462890625f, nightFactor) * (1.0f - smoothstep(0.7200000286102294921875f, 0.959999978542327880859375f, nightFactor));
    }
    float twilight = _16828;
    float3 blueHour = float3(0.863165557384490966796875f, 0.99945485591888427734375f, 1.40832269191741943359375f);
    float lampShare = dot(totalLamps, float3(0.2125999927520751953125f, 0.715200006961822509765625f, 0.072200000286102294921875f)) / ((ambient_lamp.w + dot(totalLamps, float3(0.2125999927520751953125f, 0.715200006961822509765625f, 0.072200000286102294921875f))) + 9.9999997473787516355514526367188e-05f);
    tint = lerp(tint, blueHour, ((((twilight * lerp(1.0f, 0.3499999940395355224609375f, inside)) * ambient_tone.x) * 0.699999988079071044921875f) * (1.0f - lampShare)).xxx);
    float3 moonLit = float3(0.63999998569488525390625f, 0.819999992847442626953125f, 1.37999999523162841796875f);
    float3 moonShade = float3(0.540000021457672119140625f, 0.7200000286102294921875f, 1.440000057220458984375f);
    float3 moon = lerp(moonShade, moonLit, lit.xxx);
    tint = lerp(tint, moon, (((nightFactor * lerp(1.0f, 0.4199999868869781494140625f, inside)) * 0.87999999523162841796875f) * (1.0f - lampShare)).xxx);
    light *= tint;
    bool _16903 = nightFactor > 0.0500000007450580596923828125f;
    bool _16909;
    if (_16903)
    {
        _16909 = ambient_sunLot.w > 0.0f;
    }
    else
    {
        _16909 = _16903;
    }
    bool _16915;
    if (_16909)
    {
        _16915 = centre.w > 0.25f;
    }
    else
    {
        _16915 = _16909;
    }
    if (_16915)
    {
        float3 param_152 = here;
        float param_153 = onGround;
        float2 spill = windowSpillInfo(param_152, param_153);
        float3 spillColor = lerp(float3(1.0f, 0.819999992847442626953125f, 0.579999983310699462890625f), float3(1.0f, 0.3400000035762786865234375f, 0.0500000007450580596923828125f), spill.y.xxx);
        light += (spillColor * (((occlusion * 0.699999988079071044921875f) * nightFactor) * spill.x));
    }
    bool _16943 = ambient_weather.x > 0.60000002384185791015625f;
    bool _16950;
    if (!_16943)
    {
        _16950 = ambient_skyExtra.z > 0.5f;
    }
    else
    {
        _16950 = _16943;
    }
    bool _16956;
    if (_16950)
    {
        _16956 = ambient_skyExtra.y < 0.5f;
    }
    else
    {
        _16956 = _16950;
    }
    if (_16956)
    {
        float lSlot = floor(ambient_weather.z / 7.0f);
        float _16968;
        if (ambient_skyExtra.z > 0.5f)
        {
            _16968 = 0.550000011920928955078125f;
        }
        else
        {
            _16968 = (ambient_weather.x - 0.60000002384185791015625f) * 1.60000002384185791015625f;
        }
        float lChance = _16968;
        float2 param_154 = float2(lSlot, 3.0f);
        float lStrikes = step(hash12(param_154), lChance);
        float2 param_155 = float2(lSlot, 7.0f);
        float lDt = ((ambient_weather.z - (lSlot * 7.0f)) - 1.0f) - (4.0f * hash12(param_155));
        float _17000;
        if (lDt < 0.0f)
        {
            _17000 = 0.0f;
        }
        else
        {
            float _17010;
            if (lDt < 0.180000007152557373046875f)
            {
                _17010 = 0.0f;
            }
            else
            {
                _17010 = 0.699999988079071044921875f * exp((-(lDt - 0.180000007152557373046875f)) * 9.0f);
            }
            _17000 = exp((-lDt) * 10.0f) + _17010;
        }
        float lFlash = _17000;
        lFlash = clamp(lFlash * lStrikes, 0.0f, 1.0f);
        light += ((float3(0.85000002384185791015625f, 0.949999988079071044921875f, 1.25f) * occlusion) * ((lFlash * 0.75f) * outdoor));
    }
    float _17042;
    if (ambient_skyExtra.x > 0.5f)
    {
        _17042 = 0.0f;
    }
    else
    {
        _17042 = ambient_weather.y * outdoor;
    }
    float rawWet = _17042;
    float3 param_156 = here;
    float wet = rawWet * architecturalExposure(param_156);
    float standing = 0.0f;
    if (rawWet > 0.0f)
    {
        bool _17065 = centre.w < 0.25f;
        bool _17071;
        if (_17065)
        {
            _17071 = ambient_sunLot.w > 0.0f;
        }
        else
        {
            _17071 = _17065;
        }
        bool _17083;
        if (_17071)
        {
            float2 param_157 = pixel;
            float3 param_158 = p;
            float3 param_159 = here;
            float3 param_160 = nSurf;
            _17083 = isRainRoofPixel(param_157, param_158, param_159, param_160);
        }
        else
        {
            _17083 = _17071;
        }
        bool onRoof = _17083;
        if (onRoof)
        {
            float3 param_161 = here + float3(0.0f, 0.0f, 0.449999988079071044921875f);
            float roofWet = rawWet * architecturalExposure(param_161);
            float2 param_162 = here.xy;
            float2 source = lotSource(param_162);
            float2 a = mul(source, float2x2(float2(0.800000011920928955078125f, 0.60000002384185791015625f), float2(-0.60000002384185791015625f, 0.800000011920928955078125f)));
            float2 b = mul(source, float2x2(float2(0.2800000011920928955078125f, -0.959999978542327880859375f), float2(0.959999978542327880859375f, 0.2800000011920928955078125f)));
            float2 param_163 = (a / 1.89999997615814208984375f.xx) + 5.30000019073486328125f.xx;
            float2 param_164 = (b / 0.85000002384185791015625f.xx) + 19.700000762939453125f.xx;
            float2 param_165 = float2((source.x * 2.599999904632568359375f) + (here.z * 0.4000000059604644775390625f), (source.y * 2.599999904632568359375f) - (here.z * 0.4000000059604644775390625f));
            float roofField = ((0.550000011920928955078125f * smoothNoise(param_163)) + (0.300000011920928955078125f * smoothNoise(param_164))) + (0.1500000059604644775390625f * smoothNoise(param_165));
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
                float2 param_166 = rid + 11.30000019073486328125f.xx;
                float2 param_167 = rid + 23.700000762939453125f.xx;
                float2 rdrop = (rid + 0.25f.xx) + (float2(hash12(param_166), hash12(param_167)) * 0.5f);
                float2 param_168 = rid + 5.099999904632568359375f.xx;
                float rage = frac((ambient_weather.z * (1.10000002384185791015625f + (0.64999997615814208984375f * ambient_weather.x))) + hash12(param_168));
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
                    float2 param_169 = here.xy;
                    float2 source_1 = lotSource(param_169);
                    float2 a_1 = mul(source_1, float2x2(float2(0.800000011920928955078125f, 0.60000002384185791015625f), float2(-0.60000002384185791015625f, 0.800000011920928955078125f)));
                    float2 b_1 = mul(source_1, float2x2(float2(0.2800000011920928955078125f, -0.959999978542327880859375f), float2(0.959999978542327880859375f, 0.2800000011920928955078125f)));
                    float2 c = mul(source_1, float2x2(float2(-0.60000002384185791015625f, 0.800000011920928955078125f), float2(-0.800000011920928955078125f, -0.60000002384185791015625f)));
                    float2 param_170 = a_1 / 2.400000095367431640625f.xx;
                    float2 param_171 = (b_1 / 1.14999997615814208984375f.xx) + 13.0f.xx;
                    float2 param_172 = (c / 0.550000011920928955078125f.xx) + 29.0f.xx;
                    float field = ((0.519999980926513671875f * smoothNoise(param_170)) + (0.3300000131130218505859375f * smoothNoise(param_171))) + (0.1500000059604644775390625f * smoothNoise(param_172));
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
                    bool _17436 = ambient_weather.x > 0.0f;
                    bool _17444;
                    if (_17436)
                    {
                        _17444 = (pool > 0.0199999995529651641845703125f) || (soaked > 0.3499999940395355224609375f);
                    }
                    else
                    {
                        _17444 = _17436;
                    }
                    if (_17444)
                    {
                        float2 g_1 = source_1 * 3.2000000476837158203125f;
                        float2 id = floor(g_1);
                        float2 param_173 = id;
                        float2 param_174 = id + 7.099999904632568359375f.xx;
                        float2 drop = (id + 0.25f.xx) + (float2(hash12(param_173), hash12(param_174)) * 0.5f);
                        float2 param_175 = id + 3.7000000476837158203125f.xx;
                        float age = frac((ambient_weather.z * (0.85000002384185791015625f + (0.550000011920928955078125f * ambient_weather.x))) + hash12(param_175));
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
        float3 param_176 = hereSurf;
        float2 param_177 = horizN;
        float2 param_178 = nLot.xy;
        float param_179 = isVertical;
        float param_180 = onFlatFloor;
        float param_181 = onDynamicSim;
        int param_182 = storiesCount;
        float3 dbgGI = gatherRoomBounceGI(param_176, param_177, param_178, param_179, param_180, param_181, param_182);
        color = float4(clamp((dbgGI * 1.7999999523162841796875f) + ((mbOcc - occlusion.xxx) * 1.39999997615814208984375f), 0.0f.xxx, 1.0f.xxx), 1.0f);
        return;
    }
    if (mode > 13.5f)
    {
        uint _17606_dummy_parameter;
        int2 oSize = int2(spvTextureSize(voxelMap, uint(0), _17606_dummy_parameter));
        float2 lotSz_1 = max(ambient_drift.zw, 1.0f.xx);
        float gDepth = groundMap.Sample(_groundMap_sampler, pixel / ambient_extent.xy).x;
        float3 _17624;
        if (gDepth < 0.99989998340606689453125f)
        {
            float2 param_183 = p.xy;
            float param_184 = (0.62000000476837158203125f - gDepth) / 0.0030000000260770320892333984375f;
            bool param_185 = true;
            float2 param_186 = ambient_frame.xy;
            _17624 = lotPoint(param_183, param_184, param_185, param_186);
        }
        else
        {
            _17624 = here;
        }
        float3 rayBase = _17624;
        bool _17647 = frac(rayBase.x) < 0.039999999105930328369140625f;
        bool _17655;
        if (!_17647)
        {
            _17655 = frac(rayBase.y) < 0.039999999105930328369140625f;
        }
        else
        {
            _17655 = _17647;
        }
        float gridLine = _17655 ? 1.14999997615814208984375f : 1.0f;
        float3 litGround = float3(0.4600000083446502685546875f, 0.5f, 0.439999997615814208984375f) * gridLine;
        float3 shadowGround = float3(0.0599999986588954925537109375f, 0.07999999821186065673828125f, 0.14000000059604644775390625f) * gridLine;
        float3 baseCol_1 = lerp(shadowGround, litGround, clamp(lit, 0.0f, 1.0f).xxx);
        bool _17674 = oSize.x > 1;
        bool _17680;
        if (_17674)
        {
            _17680 = ambient_shadowView.w > 0.5f;
        }
        else
        {
            _17680 = _17674;
        }
        if (_17680)
        {
            uint _17686_dummy_parameter;
            float2 wSize_1 = float2(int2(spvTextureSize(worldDepthMap, uint(0), _17686_dummy_parameter)));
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
                    float3 param_187 = q_2;
                    int2 param_188 = oSize;
                    float2 param_189 = lotSz_1;
                    float2 param_190 = 0.0f.xx;
                    float param_191 = 0.0f;
                    float oOcc = dualViewHullAt(param_187, param_188, param_189, param_190, param_191);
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
                bool3 _17814 = hit.xxx;
                color = float4(float3(_17814.x ? hitCol.x : float3(0.85000002384185791015625f, 0.20000000298023223876953125f, 0.449999988079071044921875f).x, _17814.y ? hitCol.y : float3(0.85000002384185791015625f, 0.20000000298023223876953125f, 0.449999988079071044921875f).y, _17814.z ? hitCol.z : float3(0.85000002384185791015625f, 0.20000000298023223876953125f, 0.449999988079071044921875f).z), 1.0f);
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
        float3 param_192 = here;
        float param_193 = onGround;
        float3 param_194 = here;
        color = float4(0.0f, windowSpill(param_192, param_193), lampNear(param_194), 1.0f);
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
        int2 param_195 = dbgCell;
        float param_196 = here.z;
        float param_197 = here.z;
        float param_198 = 0.1500000059604644775390625f;
        int dbgRow = storyRowAt(param_195, param_196, param_197, param_198);
        int2 param_199 = dbgCell;
        int param_200 = 0;
        int param_201 = dbgRow;
        int cellMask = maskCatAt(param_199, param_200, param_201);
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
        uint _17913_dummy_parameter;
        float2 gridSize_1 = float2(int2(spvTextureSize(heightMap, uint(0), _17913_dummy_parameter)));
        float top = (0.5f - heightMap.Sample(_heightMap_sampler, ((here.xy + ambient_frame.w.xx) * ambient_frame.z) / gridSize_1).x) * 128.0f;
        color = float4(clamp(top / 6.0f, 0.0f, 1.0f), frac(top), float(top < (-16.0f)), 1.0f);
        return;
    }
    if (mode > 7.5f)
    {
        float depth = depthMap.Load(int3(int2(pixel), 0)).x;
        float ground = groundMap.Load(int3(int2(pixel), 0)).x;
        float _17964;
        if (depth < 1.0f)
        {
            _17964 = (0.62000000476837158203125f - depth) / 0.0030000000260770320892333984375f;
        }
        else
        {
            _17964 = ((0.62000000476837158203125f - ground) / 0.0030000000260770320892333984375f) + ambient_view.w;
        }
        float key_1 = _17964;
        float2 param_202 = p.xy;
        float param_203 = key_1;
        bool param_204 = depth >= 1.0f;
        float2 param_205 = ambient_frame.xy;
        float3 lot = lotPoint(param_202, param_203, param_204, param_205);
        float2 grid = step(0.89999997615814208984375f.xx, frac(lot.xy));
        color = float4(grid, step(0.5f, frac(lot.z)), 1.0f);
        float4 _18006 = color;
        float3 param_206 = lot;
        float3 _18014 = lerp(_18006.xyz, float3(1.0f, 0.800000011920928955078125f, 0.20000000298023223876953125f), (0.60000002384185791015625f * indoors(param_206)).xxx);
        color.x = _18014.x;
        color.y = _18014.y;
        color.z = _18014.z;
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
        float _18067;
        if ((centre.w < 0.25f) && (ground_1 < 1.0f))
        {
            _18067 = ((0.62000000476837158203125f - depthMap.Load(int3(int2(pixel), 0)).x) - (0.62000000476837158203125f - ground_1)) / 0.0030000000260770320892333984375f;
        }
        else
        {
            _18067 = 0.0f;
        }
        float difference = _18067;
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
