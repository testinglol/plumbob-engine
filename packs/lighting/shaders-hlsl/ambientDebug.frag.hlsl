static const float _10714[5] = { 0.0625f, 0.25f, 0.375f, 0.25f, 0.0625f };
static const float _10808[3] = { -8.5f, -3.5f, 2.0f };
static const float3 _11157[8] = { float3(0.2199999988079071044921875f, -0.100000001490116119384765625f, 0.039999999105930328369140625f), float3(0.23000000417232513427734375f, 0.100000001490116119384765625f, 0.039999999105930328369140625f), float3(0.25f, 0.0f, 0.14000000059604644775390625f), float3(0.319999992847442626953125f, 0.0f, 0.07999999821186065673828125f), float3(0.2800000011920928955078125f, 0.0f, 0.3400000035762786865234375f), float3(0.449999988079071044921875f, 0.0f, 0.5f), float3(0.300000011920928955078125f, -0.14000000059604644775390625f, -0.2199999988079071044921875f), float3(0.300000011920928955078125f, 0.14000000059604644775390625f, -0.2199999988079071044921875f) };
static const float _11254[8] = { 1.0f, 1.0f, 0.85000002384185791015625f, 0.60000002384185791015625f, 0.7200000286102294921875f, 0.5f, 0.62000000476837158203125f, 0.62000000476837158203125f };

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
Texture2D<float4> builtSurfaceMap : register(t15, space2);
SamplerState _builtSurfaceMap_sampler : register(s15, space2);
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
        bool _12042 = (hMax < 1.0f) && (vMax < 1.0f);
        bool _12051;
        if (_12042)
        {
            _12051 = abs(dL2 - dR2) < 0.00179999996908009052276611328125f;
        }
        else
        {
            _12051 = _12042;
        }
        bool _12059;
        if (_12051)
        {
            _12059 = abs(dU2 - dD2) < 0.00179999996908009052276611328125f;
        }
        else
        {
            _12059 = _12051;
        }
        if (_12059)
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
    bool _12141 = bridge < 1.0f;
    bool _12149;
    if (_12141)
    {
        _12149 = (rawDepth - bridge) > 0.000349999987520277500152587890625f;
    }
    else
    {
        _12149 = _12141;
    }
    return _12149 ? bridge : rawDepth;
}

int voxelAoRows(int2 oSize)
{
    int aoSize = max(1, (oSize.x / 4));
    return max(1, (((oSize.y - oSize.x) - 256) / (512 + aoSize)));
}

float3 lotPoint(float2 scene, float key, bool terrain, float2 frame)
{
    float2 local = scene - frame;
    float _424;
    if (terrain)
    {
        _424 = ((16.0f * key) - local.y) / 40.0f;
    }
    else
    {
        _424 = ((16.0f * key) - local.y) / 52.799999237060546875f;
    }
    float h = _424;
    float _448;
    if (terrain)
    {
        _448 = key;
    }
    else
    {
        _448 = key - (0.800000011920928955078125f * h);
    }
    float s = _448;
    float u = local.x / 32.0f;
    return float3(0.5f * (s + u), 0.5f * (s - u), h);
}

float groundAt(float2 pixel)
{
    int2 ip = clamp(int2(floor(pixel)), int2(0, 0), max((int2(ambient_extent.xy) - int2(1, 1)), int2(0, 0)));
    float ground = groundMap.Load(int3(ip, 0)).x;
    float _755;
    if (ground < 1.0f)
    {
        _755 = (((0.62000000476837158203125f - ground) / 0.0030000000260770320892333984375f) + ambient_view.w) * 27.7128124237060546875f;
    }
    else
    {
        _755 = -100000.0f;
    }
    return _755;
}

float terrainBaseClamped(float2 _point, float fallback)
{
    float2 size = ambient_drift.zw;
    bool _1707 = size.x <= 0.0f;
    bool _1714;
    if (!_1707)
    {
        _1714 = size.y <= 0.0f;
    }
    else
    {
        _1714 = _1707;
    }
    if (_1714)
    {
        return fallback;
    }
    int orientation = int(ambient_clouds.z + 0.5f);
    float2 _1727;
    if (orientation == 1)
    {
        _1727 = float2(_point.y, size.y - _point.x);
    }
    else
    {
        float2 _1741;
        if (orientation == 2)
        {
            _1741 = size - _point;
        }
        else
        {
            float2 _1750;
            if (orientation == 3)
            {
                _1750 = float2(size.x - _point.y, _point.x);
            }
            else
            {
                _1750 = _point;
            }
            _1741 = _1750;
        }
        _1727 = _1741;
    }
    float2 source = _1727;
    uint _1769_dummy_parameter;
    int2 mapSize = int2(spvTextureSize(overheadMap, uint(0), _1769_dummy_parameter));
    bool _1776 = mapSize.y >= (mapSize.x * 2);
    bool _1782;
    if (_1776)
    {
        _1782 = mapSize.x > 1;
    }
    else
    {
        _1782 = _1776;
    }
    int2 _1783;
    if (_1782)
    {
        _1783 = int2(mapSize.x, mapSize.x);
    }
    else
    {
        _1783 = mapSize;
    }
    int2 baseSize = _1783;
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
    float2 _1572;
    if (orientation == 1)
    {
        _1572 = float2(_point.y, size.y - _point.x);
    }
    else
    {
        float2 _1586;
        if (orientation == 2)
        {
            _1586 = size - _point;
        }
        else
        {
            float2 _1595;
            if (orientation == 3)
            {
                _1595 = float2(size.x - _point.y, _point.x);
            }
            else
            {
                _1595 = _point;
            }
            _1586 = _1595;
        }
        _1572 = _1586;
    }
    float2 source = _1572;
    bool _1613 = any(bool2(source.x < 0.0f.xx.x, source.y < 0.0f.xx.y));
    bool _1621;
    if (!_1613)
    {
        _1621 = any(bool2(source.x >= size.x, source.y >= size.y));
    }
    else
    {
        _1621 = _1613;
    }
    if (_1621)
    {
        return fallback;
    }
    uint _1629_dummy_parameter;
    int2 mapSize = int2(spvTextureSize(overheadMap, uint(0), _1629_dummy_parameter));
    bool _1636 = mapSize.y >= (mapSize.x * 2);
    bool _1642;
    if (_1636)
    {
        _1642 = mapSize.x > 1;
    }
    else
    {
        _1642 = _1636;
    }
    int2 _1643;
    if (_1642)
    {
        _1643 = int2(mapSize.x, mapSize.x);
    }
    else
    {
        _1643 = mapSize;
    }
    int2 baseSize = _1643;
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
    float _1882;
    if (slope > 0.100000001490116119384765625f)
    {
        _1882 = max(0.0f, (z - ground) / ((slope * 4.0f) / 3.0f));
    }
    else
    {
        _1882 = 0.0f;
    }
    return _1882;
}

int indoorBandH(int2 size)
{
    if (size.x <= 1)
    {
        return max(1, (size.y / 10));
    }
    int orient = int(ambient_clouds.z + 0.5f);
    int _790;
    if ((orient & 1) == 0)
    {
        _790 = int(ambient_drift.w + 0.5f);
    }
    else
    {
        _790 = int(ambient_drift.z + 0.5f);
    }
    int hTiles = _790;
    int margin = int(ambient_frame.w + 0.5f);
    int _811;
    if (hTiles > 0)
    {
        _811 = hTiles + (2 * margin);
    }
    else
    {
        _811 = size.x;
    }
    return _811;
}

int indoorStories()
{
    uint _829_dummy_parameter;
    int2 size = int2(spvTextureSize(indoorMap, uint(0), _829_dummy_parameter));
    int2 param = size;
    int bandH = indoorBandH(param);
    return max(1, (size.y / max(1, (5 * bandH))));
}

int maskCatFast(int2 at, int cat, int row, int2 size, int bandH, int stories)
{
    bool _920 = (row < 0) || (row >= stories);
    bool _927;
    if (!_920)
    {
        _927 = at.x < 0;
    }
    else
    {
        _927 = _920;
    }
    bool _934;
    if (!_927)
    {
        _934 = at.y < 0;
    }
    else
    {
        _934 = _927;
    }
    bool _943;
    if (!_934)
    {
        _943 = at.x >= size.x;
    }
    else
    {
        _943 = _934;
    }
    bool _951;
    if (!_943)
    {
        _951 = at.y >= bandH;
    }
    else
    {
        _951 = _943;
    }
    if (_951)
    {
        return 0;
    }
    int band = (cat * stories) + row;
    bool _962 = band < 0;
    bool _973;
    if (!_962)
    {
        _973 = ((band + 1) * bandH) > size.y;
    }
    else
    {
        _973 = _962;
    }
    if (_973)
    {
        return 0;
    }
    return int((indoorMap.Load(int3(int2(at.x, at.y + (band * bandH)), 0)).x * 255.0f) + 0.5f);
}

int maskCatAt(int2 at, int cat, int row)
{
    uint _998_dummy_parameter;
    int2 size = int2(spvTextureSize(indoorMap, uint(0), _998_dummy_parameter));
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
    float _1035;
    if (code == 0)
    {
        _1035 = fallback;
    }
    else
    {
        _1035 = (ambient_contact.w + (float(row) * 2.9500000476837158203125f)) + (float(code - 1) / 8.0f);
    }
    return _1035;
}

float matchArchWall(float3 rawHere, float2 sceneXY, float rawKey, float nSurfX, out float3 outWallPos, out float2 outWallN)
{
    outWallPos = rawHere;
    outWallN = 0.0f.xx;
    uint _8720_dummy_parameter;
    int2 mSize = int2(spvTextureSize(indoorMap, uint(0), _8720_dummy_parameter));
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
    bool bestOverhangs = false;
    bool hasDiagonal = false;
    float2 diagonalAt = atS;
    float hasNx = step(0.1500000059604644775390625f, abs(nSurfX));
    float clampedNx = clamp(nSurfX, -0.75f, 0.75f);
    float _8856;
    int _8904;
    int _8911;
    int _8933;
    float _8954;
    float _9070;
    float _9091;
    float2 _9111;
    float2 _9118;
    float2 _9129;
    float2 _9145;
    float2 _9156;
    float2 _9163;
    bool _9317;
    float _9477;
    for (int cy = 0; cy <= 1; cy++)
    {
        for (int cx = 0; cx <= 1; cx++)
        {
            int2 cell = baseCell + int2(cx, cy);
            bool _8813 = cell.x < 0;
            bool _8820;
            if (!_8813)
            {
                _8820 = cell.y < 0;
            }
            else
            {
                _8820 = _8813;
            }
            bool _8829;
            if (!_8820)
            {
                _8829 = cell.x >= mSize.x;
            }
            else
            {
                _8829 = _8820;
            }
            bool _8837;
            if (!_8829)
            {
                _8837 = cell.y >= bandH;
            }
            else
            {
                _8837 = _8829;
            }
            if (_8837)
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
                _8856 = terrainBaseAt(param_11, param_12);
            }
            else
            {
                _8856 = ambient_contact.w + (float(baseCode - 1) / 8.0f);
            }
            float base0 = _8856;
            int rBase = clamp(int(floor((shifted.z - base0) / 2.9500000476837158203125f)), 0, stories - 1);
            int wBits = 0;
            for (int rOff = 0; rOff <= 2; rOff++)
            {
                if (rOff == 0)
                {
                    _8904 = rBase;
                }
                else
                {
                    if (rOff == 1)
                    {
                        _8911 = rBase - 1;
                    }
                    else
                    {
                        _8911 = rBase + 1;
                    }
                    _8904 = _8911;
                }
                int r = _8904;
                if ((r < 0) || (r >= stories))
                {
                    continue;
                }
                if (r == 0)
                {
                    _8933 = baseCode;
                }
                else
                {
                    int2 param_13 = cell;
                    int param_14 = 1;
                    int param_15 = r;
                    int2 param_16 = mSize;
                    int param_17 = bandH;
                    int param_18 = stories;
                    _8933 = maskCatFast(param_13, param_14, param_15, param_16, param_17, param_18);
                }
                int rowCode = _8933;
                if (rowCode == 0)
                {
                    _8954 = base0 + (float(r) * 2.9500000476837158203125f);
                }
                else
                {
                    _8954 = (ambient_contact.w + (float(r) * 2.9500000476837158203125f)) + (float(rowCode - 1) / 8.0f);
                }
                float floorZ = _8954;
                bool _8979 = shifted.z < (floorZ - 0.1599999964237213134765625f);
                bool _8989;
                if (!_8979)
                {
                    _8989 = shifted.z > ((floorZ + 2.9500000476837158203125f) + 0.07999999821186065673828125f);
                }
                else
                {
                    _8989 = _8979;
                }
                if (_8989)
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
                bool2 _9065 = (d <= 1).xx;
                float2 wn = float2(_9065.x ? float2(1.0f, 0.0f).x : float2(0.0f, 1.0f).x, _9065.y ? float2(1.0f, 0.0f).y : float2(0.0f, 1.0f).y);
                if (d <= 1)
                {
                    _9070 = clamp(atS.y - cMin.y, -0.20000000298023223876953125f, 1.0f);
                }
                else
                {
                    _9070 = clamp(atS.x - cMin.x, -0.20000000298023223876953125f, 1.0f);
                }
                float pS = _9070;
                if (d <= 1)
                {
                    _9091 = clamp(atR.y - cMin.y, -0.20000000298023223876953125f, 1.0f);
                }
                else
                {
                    _9091 = clamp(atR.x - cMin.x, -0.20000000298023223876953125f, 1.0f);
                }
                float pR = _9091;
                if (d == 0)
                {
                    _9111 = cMin;
                }
                else
                {
                    if (d == 1)
                    {
                        _9118 = float2(cMax.x, cMin.y);
                    }
                    else
                    {
                        if (d == 2)
                        {
                            _9129 = cMin;
                        }
                        else
                        {
                            _9129 = float2(cMin.x, cMax.y);
                        }
                        _9118 = _9129;
                    }
                    _9111 = _9118;
                }
                float2 segA = _9111;
                if (d == 0)
                {
                    _9145 = float2(cMin.x, cMax.y);
                }
                else
                {
                    if (d == 1)
                    {
                        _9156 = cMax;
                    }
                    else
                    {
                        if (d == 2)
                        {
                            _9163 = float2(cMax.x, cMin.y);
                        }
                        else
                        {
                            _9163 = cMax;
                        }
                        _9156 = _9163;
                    }
                    _9145 = _9156;
                }
                float2 segB = _9145;
                float2 clS = lerp(segA, segB, pS.xx);
                float2 clR = lerp(segA, segB, pR.xx);
                float dS = length(atS - clS);
                float dR = length(atR - clR);
                bool useR = (dot(atR - clR, wn) >= (-0.0199999995529651641845703125f)) && (dR < dS);
                float dist = useR ? dR : dS;
                float w = 1.0f - smoothstep(0.07999999821186065673828125f, 0.1599999964237213134765625f, dist);
                if (w > 0.0f)
                {
                    bool2 _9227 = useR.xx;
                    float2 closest = float2(_9227.x ? clR.x : clS.x, _9227.y ? clR.y : clS.y);
                    float pSeg = useR ? pR : pS;
                    float2 segMid = (segA + segB) * 0.5f;
                    float camDelta = (segMid.x + segMid.y) - (closest.x + closest.y);
                    float nearLowEnd = 1.0f - smoothstep(-0.189999997615814208984375f, -0.100000001490116119384765625f, pSeg);
                    float nearHighEnd = smoothstep(0.800000011920928955078125f, 0.959999978542327880859375f, pSeg);
                    float endPen = (nearLowEnd * 0.14000000059604644775390625f) + (nearHighEnd * ((camDelta < (-0.100000001490116119384765625f)) ? 0.449999988079071044921875f : 0.14000000059604644775390625f));
                    float expNx = (wn.x - wn.y) * 0.4799999892711639404296875f;
                    float nxBonus = (hasNx * 0.119999997317790985107421875f) * (1.0f - abs(clampedNx - expNx));
                    float score = ((1.0f - (dist / 0.1599999964237213134765625f)) - endPen) + nxBonus;
                    bestW = max(bestW, w);
                    if (score > bestScore)
                    {
                        bestScore = score;
                        bestN = wn;
                        float column = (atS.x - atS.y) - (segA.x - segA.y);
                        if (d <= 1)
                        {
                            _9317 = (column > 0.0f) || (column < (-1.0f));
                        }
                        else
                        {
                            _9317 = (column < 0.0f) || (column > 1.0f);
                        }
                        bestOverhangs = _9317;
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
                    bool2 _9434 = useR_1.xx;
                    float2 closest_1 = float2(_9434.x ? clR_1.x : clS_1.x, _9434.y ? clR_1.y : clS_1.y);
                    if ((pS_1 > 0.0f) && (pS_1 < 1.0f))
                    {
                        hasDiagonal = true;
                        diagonalAt = closest_1 + (wn_1 * 0.0350000001490116119384765625f);
                    }
                    float pSeg_1 = useR_1 ? pR_1 : pS_1;
                    float2 segMid_1 = (segA_1 + segB_1) * 0.5f;
                    float camDelta_1 = (segMid_1.x + segMid_1.y) - (closest_1.x + closest_1.y);
                    if ((pSeg_1 <= 0.00200000009499490261077880859375f) || (pSeg_1 >= 0.99800002574920654296875f))
                    {
                        _9477 = (camDelta_1 < (-0.20000000298023223876953125f)) ? 0.449999988079071044921875f : 0.14000000059604644775390625f;
                    }
                    else
                    {
                        _9477 = 0.0f;
                    }
                    float endPen_1 = _9477;
                    float nxBonus_1 = (hasNx * 0.119999997317790985107421875f) * (1.0f - abs(clampedNx));
                    float score_1 = ((1.0f - (dist_1 / 0.1599999964237213134765625f)) - endPen_1) + nxBonus_1;
                    bestW = max(bestW, w_1);
                    if (score_1 > bestScore)
                    {
                        bestScore = score_1;
                        bestN = wn_1;
                        bestOverhangs = false;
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
                    bool2 _9615 = useR_2.xx;
                    float2 closest_2 = float2(_9615.x ? clR_2.x : clS_2.x, _9615.y ? clR_2.y : clS_2.y);
                    float pSeg_2 = useR_2 ? pR_2 : pS_2;
                    float2 segMid_2 = cMin + 0.5f.xx;
                    float camDelta_2 = (segMid_2.x + segMid_2.y) - (closest_2.x + closest_2.y);
                    float nearLowEnd_1 = 1.0f - smoothstep(0.0f, 0.07999999821186065673828125f, pSeg_2);
                    float nearHighEnd_1 = smoothstep(0.839999973773956298828125f, 0.9700000286102294921875f, pSeg_2);
                    float endPen_2 = (nearLowEnd_1 * 0.14000000059604644775390625f) + (nearHighEnd_1 * ((camDelta_2 < (-0.100000001490116119384765625f)) ? 0.449999988079071044921875f : 0.14000000059604644775390625f));
                    float score_2 = (1.0f - (dist_2 / 0.1599999964237213134765625f)) - endPen_2;
                    bestW = max(bestW, w_2);
                    if (score_2 > bestScore)
                    {
                        bestScore = score_2;
                        bestN = wn_2;
                        bestOverhangs = false;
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
    if (bestOverhangs && hasDiagonal)
    {
        bestN = 0.707106769084930419921875f.xx;
        snappedAt = diagonalAt;
    }
    outWallN = bestN;
    outWallPos = float3(snappedAt - ambient_frame.w.xx, shifted.z);
    return bestW;
}

float3 builtWallPoint(float2 sceneXY, float key, float2 n)
{
    float2 param = sceneXY;
    float param_1 = key + 0.14000000059604644775390625f;
    bool param_2 = false;
    float2 param_3 = ambient_frame.xy;
    float3 shifted = lotPoint(param, param_1, param_2, param_3);
    float2 at = shifted.xy + ambient_frame.w.xx;
    float2 snapped = at;
    if (abs(n.x) > 0.89999997615814208984375f)
    {
        snapped.x = floor(at.x + 0.5f);
    }
    else
    {
        if (abs(n.y) > 0.89999997615814208984375f)
        {
            snapped.y = floor(at.y + 0.5f);
        }
        else
        {
            snapped += (0.5f * (floor((at.x + at.y) + 0.5f) - (at.x + at.y))).xx;
        }
    }
    if (length(snapped - at) > 0.25f)
    {
        snapped = at;
    }
    return float3((snapped + (n * 0.0350000001490116119384765625f)) - ambient_frame.w.xx, shifted.z);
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
    bool _3712 = any(bool2(op0.x < 0.0f.xx.x, op0.y < 0.0f.xx.y));
    bool _3722;
    if (!_3712)
    {
        _3722 = op0.x >= float(oSize.x);
    }
    else
    {
        _3722 = _3712;
    }
    bool _3731;
    if (!_3722)
    {
        _3731 = op0.y >= float(halfH);
    }
    else
    {
        _3731 = _3722;
    }
    if (_3731)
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
    bool _3795 = any(bool2(op1.x < 0.0f.xx.x, op1.y < 0.0f.xx.y));
    bool _3805;
    if (!_3795)
    {
        _3805 = op1.x >= float(oSize.x);
    }
    else
    {
        _3805 = _3795;
    }
    bool _3814;
    if (!_3805)
    {
        _3814 = op1.y >= float(halfH);
    }
    else
    {
        _3814 = _3805;
    }
    if (_3814)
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
    uint _1059_dummy_parameter;
    int2 mSize = int2(spvTextureSize(indoorMap, uint(0), _1059_dummy_parameter));
    int2 param = mSize;
    int bandH = indoorBandH(param);
    int stories = max(1, (mSize.y / max(1, (5 * bandH))));
    float2 cell = (lot.xy + ambient_frame.w.xx) - 0.5f.xx;
    int2 base = int2(floor(cell));
    float2 f = clamp(((frac(cell) - 0.5f.xx) / 0.20000000298023223876953125f.xx) + 0.5f.xx, 0.0f.xx, 1.0f.xx);
    float sum = 0.0f;
    float _1112;
    float _1125;
    float2 _1246;
    float2 _1254;
    for (int i = 0; i < 4; i++)
    {
        if ((i & 1) == 1)
        {
            _1112 = f.x;
        }
        else
        {
            _1112 = 1.0f - f.x;
        }
        if ((i >> 1) == 1)
        {
            _1125 = f.y;
        }
        else
        {
            _1125 = 1.0f - f.y;
        }
        float weight = _1112 * _1125;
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
        if (lot.z < (ground - 0.119999997317790985107421875f))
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
            _1246 = float2(1.0f, -1.0f);
        }
        else
        {
            if (part == 2)
            {
                _1254 = float2(-1.0f, 1.0f);
            }
            else
            {
                bool2 _1264 = (part == 3).xx;
                _1254 = float2(_1264.x ? (-1.0f).xx.x : 1.0f.xx.x, _1264.y ? (-1.0f).xx.y : 1.0f.xx.y);
            }
            _1246 = _1254;
        }
        float2 toward = _1246;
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
    float2 _2423;
    if (part == 1)
    {
        _2423 = float2(1.0f, -1.0f);
    }
    else
    {
        float2 _2429;
        if (part == 2)
        {
            _2429 = float2(-1.0f, 1.0f);
        }
        else
        {
            bool2 _2435 = (part == 3).xx;
            _2429 = float2(_2435.x ? (-1.0f).xx.x : 1.0f.xx.x, _2435.y ? (-1.0f).xx.y : 1.0f.xx.y);
        }
        _2423 = _2429;
    }
    float2 toward = _2423;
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
    uint _8108_dummy_parameter;
    float2 gridSize = float2(int2(spvTextureSize(heightMap, uint(0), _8108_dummy_parameter)));
    float occ = 0.0f;
    float _8122;
    float _8130;
    float _8139;
    int2 _8237;
    int2 _8243;
    float2 _8256;
    float2 _8265;
    float2 _8274;
    float2 _8315;
    float2 _8324;
    float2 _8333;
    for (int d = 0; d < 4; d++)
    {
        if (d == 0)
        {
            _8122 = u.x;
        }
        else
        {
            if (d == 1)
            {
                _8130 = 1.0f - u.x;
            }
            else
            {
                if (d == 2)
                {
                    _8139 = u.y;
                }
                else
                {
                    _8139 = 1.0f - u.y;
                }
                _8130 = _8139;
            }
            _8122 = _8130;
        }
        float dist = _8122;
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
                _8237 = int2(-1, 0);
            }
            else
            {
                if (d == 1)
                {
                    _8243 = int2(1, 0);
                }
                else
                {
                    bool2 _8249 = (d == 2).xx;
                    _8243 = int2(_8249.x ? int2(0, -1).x : int2(0, 1).x, _8249.y ? int2(0, -1).y : int2(0, 1).y);
                }
                _8237 = _8243;
            }
            int2 _step = _8237;
            if (d == 0)
            {
                _8256 = float2(0.9900000095367431640625f, u.y);
            }
            else
            {
                if (d == 1)
                {
                    _8265 = float2(0.00999999977648258209228515625f, u.y);
                }
                else
                {
                    if (d == 2)
                    {
                        _8274 = float2(u.x, 0.9900000095367431640625f);
                    }
                    else
                    {
                        _8274 = float2(u.x, 0.00999999977648258209228515625f);
                    }
                    _8265 = _8274;
                }
                _8256 = _8265;
            }
            float2 nbrU = _8256;
            int2 param_13 = cell + _step;
            int param_14 = row;
            float2 param_15 = nbrU;
            int rNbr = effectiveRoomAt(param_13, param_14, param_15);
            bool _8299 = rHere == rNbr;
            bool _8308;
            if (!_8299)
            {
                _8308 = (rHere == 0) && (rNbr == 0);
            }
            else
            {
                _8308 = _8299;
            }
            if (_8308)
            {
                continue;
            }
            if (d == 0)
            {
                _8315 = float2(0.0f, u.y);
            }
            else
            {
                if (d == 1)
                {
                    _8324 = float2(1.0f, u.y);
                }
                else
                {
                    if (d == 2)
                    {
                        _8333 = float2(u.x, 0.0f);
                    }
                    else
                    {
                        _8333 = float2(u.x, 1.0f);
                    }
                    _8324 = _8333;
                }
                _8315 = _8324;
            }
            float2 edgeLocal = _8315;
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
                float _8611;
                if (part <= 2)
                {
                    _8611 = abs(u.x - u.y) * 0.707106769084930419921875f;
                }
                else
                {
                    _8611 = abs((u.x + u.y) - 1.0f) * 0.707106769084930419921875f;
                }
                float dist_5 = _8611;
                if (dist_5 < 0.560000002384185791015625f)
                {
                    float2 _8638;
                    if (part <= 2)
                    {
                        _8638 = (0.5f * (u.x + u.y)).xx;
                    }
                    else
                    {
                        _8638 = float2(0.5f * ((u.x - u.y) + 1.0f), 0.5f * ((u.y - u.x) + 1.0f));
                    }
                    float2 edgeLocal_1 = _8638;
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
    bool _10396 = p.x < (-0.5f);
    bool _10403;
    if (!_10396)
    {
        _10403 = p.y < (-0.5f);
    }
    else
    {
        _10403 = _10396;
    }
    bool _10412;
    if (!_10403)
    {
        _10412 = p.x >= float(aoSize);
    }
    else
    {
        _10412 = _10403;
    }
    bool _10421;
    if (!_10412)
    {
        _10421 = p.y >= float(aoSize);
    }
    else
    {
        _10421 = _10412;
    }
    if (_10421)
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
    uint _3463_dummy_parameter;
    float2 wSize = float2(int2(spvTextureSize(worldDepthMap, uint(0), _3463_dummy_parameter)));
    float2 wp = ambient_shadowView.xy + (scene * ambient_shadowView.z);
    bool _3477 = any(bool2(wp.x < 0.5f.xx.x, wp.y < 0.5f.xx.y));
    bool _3487;
    if (!_3477)
    {
        float2 _3484 = wSize - 0.5f.xx;
        _3487 = any(bool2(wp.x >= _3484.x, wp.y >= _3484.y));
    }
    else
    {
        _3487 = _3477;
    }
    if (_3487)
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
    bool _10590 = wpC.x < (ambient_dynShadowBounds.x - 8.0f);
    bool _10600;
    if (!_10590)
    {
        _10600 = wpC.y < (ambient_dynShadowBounds.y - 8.0f);
    }
    else
    {
        _10600 = _10590;
    }
    bool _10610;
    if (!_10600)
    {
        _10610 = wpC.x > (ambient_dynShadowBounds.z + 8.0f);
    }
    else
    {
        _10610 = _10600;
    }
    bool _10620;
    if (!_10610)
    {
        _10620 = wpC.y > (ambient_dynShadowBounds.w + 8.0f);
    }
    else
    {
        _10620 = _10610;
    }
    if (_10620)
    {
        return 0.0f;
    }
    uint _10627_dummy_parameter;
    float2 wSize = float2(int2(spvTextureSize(worldDepthMap, uint(0), _10627_dummy_parameter)));
    bool _10632 = any(bool2(wpC.x < 8.0f.xx.x, wpC.y < 8.0f.xx.y));
    bool _10642;
    if (!_10632)
    {
        float2 _10639 = wSize - 8.0f.xx;
        _10642 = any(bool2(wpC.x >= _10639.x, wpC.y >= _10639.y));
    }
    else
    {
        _10642 = _10632;
    }
    if (_10642)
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
        float wy = _10714[iy + 2];
        for (int ix = -2; ix <= 2; ix++)
        {
            float3 q = float3(here.xy + (float2(float(ix), float(iy)) * 0.034000001847743988037109375f), here.z + 0.054999999701976776123046875f);
            float3 param = q;
            float param_1 = 0.100000001490116119384765625f;
            acc += (dynamicSimOccAt(param, param_1) * (_10714[ix + 2] * wy));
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
        float sy = ambient_view.y + ((snapScene.y + _10808[r]) * scale);
        bool _10819 = sy < 0.0f;
        bool _10828;
        if (!_10819)
        {
            _10828 = sy > float(limit.y);
        }
        else
        {
            _10828 = _10819;
        }
        if (_10828)
        {
            continue;
        }
        int iy = int(floor(sy));
        for (int c = -6; c <= 6; c++)
        {
            float sx = ambient_view.x + ((snapScene.x + (float(c) * 2.5f)) * scale);
            bool _10858 = sx < 0.0f;
            bool _10867;
            if (!_10858)
            {
                _10867 = sx > float(limit.x);
            }
            else
            {
                _10867 = _10858;
            }
            if (_10867)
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
    int2 _9963;
    int2 _9969;
    float2 _9996;
    float2 _10003;
    float2 _10014;
    float2 _10030;
    float2 _10041;
    float2 _10048;
    float2 _10082;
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
                    _9963 = int2(-1, 0);
                }
                else
                {
                    if (d == 1)
                    {
                        _9969 = int2(1, 0);
                    }
                    else
                    {
                        bool2 _9975 = (d == 2).xx;
                        _9969 = int2(_9975.x ? int2(0, -1).x : int2(0, 1).x, _9975.y ? int2(0, -1).y : int2(0, 1).y);
                    }
                    _9963 = _9969;
                }
                int2 _step = _9963;
                float perpWeight = 1.0f - smoothstep(0.7599999904632568359375f, 0.949999988079071044921875f, -dot(float2(_step), horizN));
                if (perpWeight <= 0.001000000047497451305389404296875f)
                {
                    continue;
                }
                if (d == 0)
                {
                    _9996 = cMin;
                }
                else
                {
                    if (d == 1)
                    {
                        _10003 = float2(cMax.x, cMin.y);
                    }
                    else
                    {
                        if (d == 2)
                        {
                            _10014 = cMin;
                        }
                        else
                        {
                            _10014 = float2(cMin.x, cMax.y);
                        }
                        _10003 = _10014;
                    }
                    _9996 = _10003;
                }
                float2 segA = _9996;
                if (d == 0)
                {
                    _10030 = float2(cMin.x, cMax.y);
                }
                else
                {
                    if (d == 1)
                    {
                        _10041 = cMax;
                    }
                    else
                    {
                        if (d == 2)
                        {
                            _10048 = float2(cMax.x, cMin.y);
                        }
                        else
                        {
                            _10048 = cMax;
                        }
                        _10041 = _10048;
                    }
                    _10030 = _10041;
                }
                float2 segB = _10030;
                float frontHemi = smoothstep(0.14000000059604644775390625f, 0.449999988079071044921875f, max(dot(segA - planePos, horizN), dot(segB - planePos, horizN)));
                if (frontHemi <= 0.001000000047497451305389404296875f)
                {
                    continue;
                }
                if (d <= 1)
                {
                    _10082 = float2(segA.x, clamp(at.y, cMin.y, cMax.y));
                }
                else
                {
                    _10082 = float2(clamp(at.x, cMin.x, cMax.x), segA.y);
                }
                float2 closest = _10082;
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
    float _3063;
    if (f00 == 0)
    {
        _3063 = 0.0f;
    }
    else
    {
        _3063 = smoothstep(-pad, 0.039999999105930328369140625f, ((float(f00) / 256.0f) - 16.0f) - key) * smoothstep(-pad, 0.039999999105930328369140625f, key - ((float((r00.z * 256) + r00.w) / 256.0f) - 16.0f));
    }
    float v00 = _3063;
    float _3096;
    if (f10 == 0)
    {
        _3096 = 0.0f;
    }
    else
    {
        _3096 = smoothstep(-pad, 0.039999999105930328369140625f, ((float(f10) / 256.0f) - 16.0f) - key) * smoothstep(-pad, 0.039999999105930328369140625f, key - ((float((r10.z * 256) + r10.w) / 256.0f) - 16.0f));
    }
    float v10 = _3096;
    float _3128;
    if (f01 == 0)
    {
        _3128 = 0.0f;
    }
    else
    {
        _3128 = smoothstep(-pad, 0.039999999105930328369140625f, ((float(f01) / 256.0f) - 16.0f) - key) * smoothstep(-pad, 0.039999999105930328369140625f, key - ((float((r01.z * 256) + r01.w) / 256.0f) - 16.0f));
    }
    float v01 = _3128;
    float _3160;
    if (f11 == 0)
    {
        _3160 = 0.0f;
    }
    else
    {
        _3160 = smoothstep(-pad, 0.039999999105930328369140625f, ((float(f11) / 256.0f) - 16.0f) - key) * smoothstep(-pad, 0.039999999105930328369140625f, key - ((float((r11.z * 256) + r11.w) / 256.0f) - 16.0f));
    }
    float v11 = _3160;
    return lerp(lerp(v00, v10, f.x), lerp(v01, v11, f.x), f.y);
}

float dualViewHullAtPrecomp(float3 q, int2 oSize, int halfH, float topMarginHalf, int2 sliceMax, float2 lotSz, float spreadPx)
{
    float pad = 0.180000007152557373046875f + (0.0199999995529651641845703125f * spreadPx);
    float2 op0 = float2(((q.x - q.y) + lotSz.x) * 16.0f, (((q.x + q.y) * 8.0f) - (q.z * 20.0f)) + topMarginHalf);
    bool _3253 = any(bool2(op0.x < 0.0f.xx.x, op0.y < 0.0f.xx.y));
    bool _3263;
    if (!_3253)
    {
        _3263 = op0.x >= float(oSize.x);
    }
    else
    {
        _3263 = _3253;
    }
    bool _3272;
    if (!_3263)
    {
        _3272 = op0.y >= float(halfH);
    }
    else
    {
        _3272 = _3263;
    }
    if (_3272)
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
    bool _3339 = any(bool2(op1.x < 0.0f.xx.x, op1.y < 0.0f.xx.y));
    bool _3349;
    if (!_3339)
    {
        _3349 = op1.x >= float(oSize.x);
    }
    else
    {
        _3349 = _3339;
    }
    bool _3358;
    if (!_3349)
    {
        _3358 = op1.y >= float(halfH);
    }
    else
    {
        _3358 = _3349;
    }
    if (_3358)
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
    float _11233;
    for (int i = 0; i < 8; i++)
    {
        float3 o = _11157[i];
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
            _11233 = dualViewHullAtPrecomp(param_10, param_11, param_12, param_13, param_14, param_15, param_16);
        }
        else
        {
            _11233 = 0.0f;
        }
        float occ = _11233;
        sum += (occ * _11254[i]);
        wSum += _11254[i];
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
    bool _11318 = wp.x < (ambient_dynShadowBounds.x - 8.0f);
    bool _11328;
    if (!_11318)
    {
        _11328 = wp.y < (ambient_dynShadowBounds.y - 8.0f);
    }
    else
    {
        _11328 = _11318;
    }
    bool _11338;
    if (!_11328)
    {
        _11338 = wp.x > (ambient_dynShadowBounds.z + 8.0f);
    }
    else
    {
        _11338 = _11328;
    }
    bool _11348;
    if (!_11338)
    {
        _11348 = wp.y > (ambient_dynShadowBounds.w + 8.0f);
    }
    else
    {
        _11348 = _11338;
    }
    if (_11348)
    {
        return 0.0f;
    }
    uint _11355_dummy_parameter;
    float2 wSize = float2(int2(spvTextureSize(worldDepthMap, uint(0), _11355_dummy_parameter)));
    bool _11360 = any(bool2(wp.x < 6.0f.xx.x, wp.y < 6.0f.xx.y));
    bool _11370;
    if (!_11360)
    {
        float2 _11367 = wSize - 6.0f.xx;
        _11370 = any(bool2(wp.x >= _11367.x, wp.y >= _11367.y));
    }
    else
    {
        _11370 = _11360;
    }
    if (_11370)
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
    float _9767;
    float _9775;
    float _9784;
    for (int d = 0; d < 4; d++)
    {
        if ((wEdges & (1 << d)) == 0)
        {
            continue;
        }
        if (d == 0)
        {
            _9767 = u.x;
        }
        else
        {
            if (d == 1)
            {
                _9775 = 1.0f - u.x;
            }
            else
            {
                if (d == 2)
                {
                    _9784 = u.y;
                }
                else
                {
                    _9784 = 1.0f - u.y;
                }
                _9775 = _9784;
            }
            _9767 = _9775;
        }
        float dist = _9767;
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
    float2 _5465;
    if (part == 1)
    {
        _5465 = float2(1.0f, -1.0f);
    }
    else
    {
        float2 _5471;
        if (part == 2)
        {
            _5471 = float2(-1.0f, 1.0f);
        }
        else
        {
            bool2 _5477 = (part == 3).xx;
            _5471 = float2(_5477.x ? (-1.0f).xx.x : 1.0f.xx.x, _5477.y ? (-1.0f).xx.y : 1.0f.xx.y);
        }
        _5465 = _5471;
    }
    float2 toward = _5465;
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
    float _5629;
    for (int s = sMin; s <= sMax; s++)
    {
        float nomZ = base0 + (float(s) * 2.9500000476837158203125f);
        bool _5588 = nomZ > (zMin + 0.0500000007450580596923828125f);
        bool _5595;
        if (_5588)
        {
            _5595 = nomZ < (zMax - 0.0500000007450580596923828125f);
        }
        else
        {
            _5595 = _5588;
        }
        bool between = _5595;
        bool _5598 = onFlatFloor > 0.5f;
        bool _5607;
        if (_5598)
        {
            _5607 = lampLot.z < (here.z - 0.20000000298023223876953125f);
        }
        else
        {
            _5607 = _5598;
        }
        bool _5616;
        if (_5607)
        {
            _5616 = abs(here.z - nomZ) < 0.23999999463558197021484375f;
        }
        else
        {
            _5616 = _5607;
        }
        bool underReceiverFloor = _5616;
        if ((!between) && (!underReceiverFloor))
        {
            continue;
        }
        if (abs(dz) > 9.9999997473787516355514526367188e-05f)
        {
            _5629 = clamp((nomZ - lampLot.z) / dz, 0.0f, 1.0f);
        }
        else
        {
            _5629 = 1.0f;
        }
        float t = _5629;
        float2 p = lerp(lampLot.xy, here.xy, t.xx) + ambient_frame.w.xx;
        int2 c = int2(floor(p));
        int2 param_6 = c;
        int param_7 = s;
        float param_8 = nomZ;
        float slabZ = floorAt(param_6, param_7, param_8);
        bool _5669 = slabZ > (zMin + 0.0500000007450580596923828125f);
        bool _5676;
        if (_5669)
        {
            _5676 = slabZ < (zMax - 0.0500000007450580596923828125f);
        }
        else
        {
            _5676 = _5669;
        }
        bool slabBetween = _5676;
        bool _5679 = onFlatFloor > 0.5f;
        bool _5687;
        if (_5679)
        {
            _5687 = lampLot.z < (slabZ - 0.20000000298023223876953125f);
        }
        else
        {
            _5687 = _5679;
        }
        bool _5696;
        if (_5687)
        {
            _5696 = abs(here.z - slabZ) < 0.23999999463558197021484375f;
        }
        else
        {
            _5696 = _5687;
        }
        bool slabUnderFloor = _5696;
        bool _5699 = slabBetween || slabUnderFloor;
        bool _5712;
        if (_5699)
        {
            int2 param_9 = c;
            int param_10 = s;
            float2 param_11 = p - float2(c);
            _5712 = hasFloorSlabAt(param_9, param_10, param_11);
        }
        else
        {
            _5712 = _5699;
        }
        if (_5712)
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
    uint _5756_dummy_parameter;
    int2 maskTexSize = int2(spvTextureSize(indoorMap, uint(0), _5756_dummy_parameter));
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
    float _5894;
    float _5965;
    float _5988;
    float _6065;
    int2 _6141;
    float _6175;
    float2 _6213;
    int _6229;
    int _6250;
    float _6284;
    int2 _6350;
    for (int i = 0; i < 28; i++)
    {
        bool _5834 = cell.x < 0;
        bool _5840;
        if (_5834)
        {
            _5840 = stepDir.x <= 0;
        }
        else
        {
            _5840 = _5834;
        }
        bool _5855;
        if (!_5840)
        {
            bool _5848 = cell.x >= maskTexSize.x;
            bool _5854;
            if (_5848)
            {
                _5854 = stepDir.x >= 0;
            }
            else
            {
                _5854 = _5848;
            }
            _5855 = _5854;
        }
        else
        {
            _5855 = _5840;
        }
        bool _5868;
        if (!_5855)
        {
            bool _5861 = cell.y < 0;
            bool _5867;
            if (_5861)
            {
                _5867 = stepDir.y <= 0;
            }
            else
            {
                _5867 = _5861;
            }
            _5868 = _5867;
        }
        else
        {
            _5868 = _5855;
        }
        bool _5882;
        if (!_5868)
        {
            bool _5875 = cell.y >= maskBandH;
            bool _5881;
            if (_5875)
            {
                _5881 = stepDir.y >= 0;
            }
            else
            {
                _5881 = _5875;
            }
            _5882 = _5881;
        }
        else
        {
            _5882 = _5868;
        }
        if (_5882)
        {
            break;
        }
        bool alongX = next.x < next.y;
        if (alongX)
        {
            _5894 = next.x;
        }
        else
        {
            _5894 = next.y;
        }
        float t = _5894;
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
                    _5965 = direction.x - direction.y;
                }
                else
                {
                    _5965 = direction.x + direction.y;
                }
                float denom = _5965;
                if (abs(denom) > 9.9999997473787516355514526367188e-05f)
                {
                    if (part <= 2)
                    {
                        _5988 = ((start.y - float(cell.y)) - (start.x - float(cell.x))) / denom;
                    }
                    else
                    {
                        _5988 = ((1.0f - (start.x - float(cell.x))) - (start.y - float(cell.y))) / denom;
                    }
                    float tDiag = _5988;
                    bool _6028 = tDiag > max(tPrev, 0.02999999932944774627685546875f);
                    bool _6035;
                    if (_6028)
                    {
                        _6035 = tDiag <= (segEnd + 9.9999997473787516355514526367188e-05f);
                    }
                    else
                    {
                        _6035 = _6028;
                    }
                    if (_6035)
                    {
                        float2 uDiag = (start + (direction * tDiag)) - float2(cell);
                        bool _6051 = all(bool2(uDiag.x >= (-0.00999999977648258209228515625f).xx.x, uDiag.y >= (-0.00999999977648258209228515625f).xx.y));
                        bool _6059;
                        if (_6051)
                        {
                            _6059 = all(bool2(uDiag.x <= 1.0099999904632568359375f.xx.x, uDiag.y <= 1.0099999904632568359375f.xx.y));
                        }
                        else
                        {
                            _6059 = _6051;
                        }
                        if (_6059)
                        {
                            if (rowCell == 0)
                            {
                                _6065 = cellBase0;
                            }
                            else
                            {
                                int2 param_7 = cell;
                                int param_8 = rowCell;
                                float param_9 = cellBase0 + (float(rowCell) * 2.9500000476837158203125f);
                                _6065 = floorAt(param_7, param_8, param_9);
                            }
                            float floorH = _6065;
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
                _6141 = int2(stepDir.x, 0);
            }
            else
            {
                _6141 = int2(0, stepDir.y);
            }
            int2 to = cell + _6141;
            int2 param_10 = to;
            int param_11 = 1;
            int param_12 = 0;
            int toCode0 = maskCatAt(param_10, param_11, param_12);
            if ((cellCode0 | toCode0) != 0)
            {
                float zCross = here.z + (t * rise);
                if (cellCode0 != 0)
                {
                    _6175 = ambient_contact.w + (float(cellCode0 - 1) / 8.0f);
                }
                else
                {
                    _6175 = ambient_contact.w + (float(toCode0 - 1) / 8.0f);
                }
                float base0 = _6175;
                int row = clamp(int(floor(((zCross - base0) + 0.0500000007450580596923828125f) / 2.9500000476837158203125f)), 0, stories - 1);
                float2 crossing = start + (direction * t);
                if (alongX)
                {
                    _6213 = float2(float(stepDir.x), 0.0f);
                }
                else
                {
                    _6213 = float2(0.0f, float(stepDir.y));
                }
                float2 edgeStep = _6213;
                if (cellCode0 != 0)
                {
                    int2 param_13 = cell;
                    int param_14 = row;
                    float2 param_15 = (crossing - float2(cell)) - (edgeStep * 0.00999999977648258209228515625f);
                    _6229 = effectiveRoomAt(param_13, param_14, param_15);
                }
                else
                {
                    _6229 = 0;
                }
                int roomA = _6229;
                if (toCode0 != 0)
                {
                    int2 param_16 = to;
                    int param_17 = row;
                    float2 param_18 = (crossing - float2(to)) + (edgeStep * 0.00999999977648258209228515625f);
                    _6250 = effectiveRoomAt(param_16, param_17, param_18);
                }
                else
                {
                    _6250 = 0;
                }
                int roomB = _6250;
                bool _6270 = roomA != roomB;
                bool _6278;
                if (_6270)
                {
                    _6278 = (roomA > 0) || (roomB > 0);
                }
                else
                {
                    _6278 = _6270;
                }
                if (_6278)
                {
                    if (row == 0)
                    {
                        _6284 = base0;
                    }
                    else
                    {
                        int2 param_19 = to;
                        int param_20 = row;
                        float param_21 = base0 + (float(row) * 2.9500000476837158203125f);
                        int2 param_22 = cell;
                        int param_23 = row;
                        float param_24 = floorAt(param_19, param_20, param_21);
                        _6284 = floorAt(param_22, param_23, param_24);
                    }
                    float floorH_1 = _6284;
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
                _6350 = int2(stepDir.x, 0);
            }
            else
            {
                _6350 = int2(0, stepDir.y);
            }
            cell += _6350;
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
    bool _4922 = xy.x < (-0.449999988079071044921875f);
    bool _4929;
    if (!_4922)
    {
        _4929 = xy.y < (-0.449999988079071044921875f);
    }
    else
    {
        _4929 = _4922;
    }
    bool _4939;
    if (!_4929)
    {
        _4939 = xy.x > (lotSz.x + 0.449999988079071044921875f);
    }
    else
    {
        _4939 = _4929;
    }
    bool _4949;
    if (!_4939)
    {
        _4949 = xy.y > (lotSz.y + 0.449999988079071044921875f);
    }
    else
    {
        _4949 = _4939;
    }
    if (_4949)
    {
        return false;
    }
    int2 cg = clamp(int2(floor(xy * 8.0f)), int2(0, 0), (vAoSize - 1).xx);
    int y = vAoYBase + cg.y;
    int allMaxB = int((voxelMap.Load(int3(int2(cg.x, y), 0)).w * 255.0f) + 0.5f);
    bool _4980 = allMaxB == 0;
    bool _4993;
    if (!_4980)
    {
        _4993 = qMinZ > ((float(allMaxB - 1) * 0.125f) - 3.61999988555908203125f);
    }
    else
    {
        _4993 = _4980;
    }
    if (_4993)
    {
        return false;
    }
    int allMinB = int((voxelMap.Load(int3(int2(vAoSize + cg.x, y), 0)).w * 255.0f) + 0.5f);
    bool _5012 = allMinB > 0;
    bool _5023;
    if (_5012)
    {
        _5023 = qMaxZ < ((float(allMinB - 1) * 0.125f) - 4.38000011444091796875f);
    }
    else
    {
        _5023 = _5012;
    }
    if (_5023)
    {
        return false;
    }
    int s1MaxB = int((voxelMap.Load(int3(int2((2 * vAoSize) + cg.x, y), 0)).w * 255.0f) + 0.5f);
    bool _5043 = s1MaxB == 0;
    bool _5054;
    if (!_5043)
    {
        _5054 = qMinZ > ((float(s1MaxB - 1) * 0.125f) - 3.61999988555908203125f);
    }
    else
    {
        _5054 = _5043;
    }
    if (_5054)
    {
        int upMinB = int((voxelMap.Load(int3(int2((3 * vAoSize) + cg.x, y), 0)).w * 255.0f) + 0.5f);
        bool _5073 = upMinB == 0;
        bool _5084;
        if (!_5073)
        {
            _5084 = qMaxZ < ((float(upMinB - 1) * 0.125f) - 4.38000011444091796875f);
        }
        else
        {
            _5084 = _5073;
        }
        if (_5084)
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
    bool _4220 = maxR < 0.5f;
    bool _4231;
    if (!_4220)
    {
        _4231 = (maxR - 14.8999996185302734375f) < (kMin - pad);
    }
    else
    {
        _4231 = _4220;
    }
    if (_4231)
    {
        return 0.0f;
    }
    float4 gB = voxelMap.GatherBlue(_voxelMap_sampler, gUv) * 255.0f;
    bool _4245 = gR.x > 0.5f;
    bool _4255;
    if (_4245)
    {
        _4255 = (gR.x - 14.8999996185302734375f) >= (kMin - pad);
    }
    else
    {
        _4255 = _4245;
    }
    bool _4266;
    if (_4255)
    {
        _4266 = (gB.x - 16.1000003814697265625f) <= (kMax + pad);
    }
    else
    {
        _4266 = _4255;
    }
    bool _4269 = gR.y > 0.5f;
    bool _4279;
    if (_4269)
    {
        _4279 = (gR.y - 14.8999996185302734375f) >= (kMin - pad);
    }
    else
    {
        _4279 = _4269;
    }
    bool _4289;
    if (_4279)
    {
        _4289 = (gB.y - 16.1000003814697265625f) <= (kMax + pad);
    }
    else
    {
        _4289 = _4279;
    }
    bool _4292 = gR.z > 0.5f;
    bool _4302;
    if (_4292)
    {
        _4302 = (gR.z - 14.8999996185302734375f) >= (kMin - pad);
    }
    else
    {
        _4302 = _4292;
    }
    bool _4312;
    if (_4302)
    {
        _4312 = (gB.z - 16.1000003814697265625f) <= (kMax + pad);
    }
    else
    {
        _4312 = _4302;
    }
    bool _4315 = gR.w > 0.5f;
    bool _4325;
    if (_4315)
    {
        _4325 = (gR.w - 14.8999996185302734375f) >= (kMin - pad);
    }
    else
    {
        _4325 = _4315;
    }
    bool _4335;
    if (_4325)
    {
        _4335 = (gB.w - 16.1000003814697265625f) <= (kMax + pad);
    }
    else
    {
        _4335 = _4325;
    }
    bool4 cand = bool4(_4266, _4289, _4312, _4335);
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
    float _4567;
    if (f00 == 0)
    {
        _4567 = 0.0f;
    }
    else
    {
        _4567 = smoothstep(-pad, kTop, ((float(f00) / 256.0f) - 16.0f) - kMin) * smoothstep(-pad, kTop, kMax - ((float((r00.z * 256) + r00.w) / 256.0f) - 16.0f));
    }
    float v00 = _4567;
    float _4601;
    if (f10 == 0)
    {
        _4601 = 0.0f;
    }
    else
    {
        _4601 = smoothstep(-pad, kTop, ((float(f10) / 256.0f) - 16.0f) - kMin) * smoothstep(-pad, kTop, kMax - ((float((r10.z * 256) + r10.w) / 256.0f) - 16.0f));
    }
    float v10 = _4601;
    float _4635;
    if (f01 == 0)
    {
        _4635 = 0.0f;
    }
    else
    {
        _4635 = smoothstep(-pad, kTop, ((float(f01) / 256.0f) - 16.0f) - kMin) * smoothstep(-pad, kTop, kMax - ((float((r01.z * 256) + r01.w) / 256.0f) - 16.0f));
    }
    float v01 = _4635;
    float _4669;
    if (f11 == 0)
    {
        _4669 = 0.0f;
    }
    else
    {
        _4669 = smoothstep(-pad, kTop, ((float(f11) / 256.0f) - 16.0f) - kMin) * smoothstep(-pad, kTop, kMax - ((float((r11.z * 256) + r11.w) / 256.0f) - 16.0f));
    }
    float v11 = _4669;
    return lerp(lerp(v00, v10, f.x), lerp(v01, v11, f.x), f.y);
}

float evalHullInterval3D(float3 qSub, float3 halfStepQ, float pad, float kTop, int2 oSize, int halfH, float topMarginHalf, int2 sliceMax, float2 lotSz, float2 invVSize)
{
    float2 op0 = float2(((qSub.x - qSub.y) + lotSz.x) * 16.0f, (((qSub.x + qSub.y) * 8.0f) - (qSub.z * 20.0f)) + topMarginHalf);
    bool _4740 = any(bool2(op0.x < 0.0f.xx.x, op0.y < 0.0f.xx.y));
    bool _4750;
    if (!_4740)
    {
        _4750 = op0.x >= float(oSize.x);
    }
    else
    {
        _4750 = _4740;
    }
    bool _4759;
    if (!_4750)
    {
        _4759 = op0.y >= float(halfH);
    }
    else
    {
        _4759 = _4750;
    }
    if (_4759)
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
    bool _4847 = any(bool2(op1.x < 0.0f.xx.x, op1.y < 0.0f.xx.y));
    bool _4857;
    if (!_4847)
    {
        _4857 = op1.x >= float(oSize.x);
    }
    else
    {
        _4857 = _4847;
    }
    bool _4866;
    if (!_4857)
    {
        _4866 = op1.y >= float(halfH);
    }
    else
    {
        _4866 = _4857;
    }
    if (_4866)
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
    float2 _5121 = (-marginPx).xx;
    bool _5123 = any(bool2(op0Mid.x < _5121.x, op0Mid.y < _5121.y));
    bool _5135;
    if (!_5123)
    {
        _5135 = op0Mid.x >= (float(oSize.x) + marginPx);
    }
    else
    {
        _5135 = _5123;
    }
    bool _5146;
    if (!_5135)
    {
        _5146 = op0Mid.y >= (float(halfH) + marginPx);
    }
    else
    {
        _5146 = _5135;
    }
    if (_5146)
    {
        return;
    }
    float3 qBMid = float3(lotSz.y - qMid.y, qMid.x, qMid.z);
    float2 op1Mid = float2(((qBMid.x - qBMid.y) + lotSz.x) * 16.0f, (((qBMid.x + qBMid.y) * 8.0f) - (qBMid.z * 20.0f)) + topMarginHalf);
    float2 _5187 = (-marginPx).xx;
    bool _5189 = any(bool2(op1Mid.x < _5187.x, op1Mid.y < _5187.y));
    bool _5201;
    if (!_5189)
    {
        _5201 = op1Mid.x >= (float(oSize.x) + marginPx);
    }
    else
    {
        _5201 = _5189;
    }
    bool _5212;
    if (!_5201)
    {
        _5212 = op1Mid.y >= (float(halfH) + marginPx);
    }
    else
    {
        _5212 = _5201;
    }
    if (_5212)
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
    bool _3845 = any(bool2(wp.x < 0.5f.xx.x, wp.y < 0.5f.xx.y));
    bool _3855;
    if (!_3845)
    {
        float2 _3852 = wSize - 0.5f.xx;
        _3855 = any(bool2(wp.x >= _3852.x, wp.y >= _3852.y));
    }
    else
    {
        _3855 = _3845;
    }
    if (_3855)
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
    bool _3998 = wpMid.x < (ambient_dynShadowBounds.x - rBound);
    bool _4009;
    if (!_3998)
    {
        _4009 = wpMid.y < (ambient_dynShadowBounds.y - rBound);
    }
    else
    {
        _4009 = _3998;
    }
    bool _4020;
    if (!_4009)
    {
        _4020 = wpMid.x > (ambient_dynShadowBounds.z + rBound);
    }
    else
    {
        _4020 = _4009;
    }
    bool _4031;
    if (!_4020)
    {
        _4031 = wpMid.y > (ambient_dynShadowBounds.w + rBound);
    }
    else
    {
        _4031 = _4020;
    }
    if (_4031)
    {
        return;
    }
    bool _4039 = any(bool2(wpMid.x < (-3.0f).xx.x, wpMid.y < (-3.0f).xx.y));
    bool _4049;
    if (!_4039)
    {
        float2 _4046 = wSize + 3.0f.xx;
        _4049 = any(bool2(wpMid.x >= _4046.x, wpMid.y >= _4046.y));
    }
    else
    {
        _4049 = _4039;
    }
    if (_4049)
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
    bool _1951 = any(bool2(wp.x < 1.0f.xx.x, wp.y < 1.0f.xx.y));
    bool _1961;
    if (!_1951)
    {
        float2 _1958 = wSize - 1.0f.xx;
        _1961 = any(bool2(wp.x >= _1958.x, wp.y >= _1958.y));
    }
    else
    {
        _1961 = _1951;
    }
    if (_1961)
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
        uint _2207_dummy_parameter;
        float2 wSize = float2(int2(spvTextureSize(worldDepthMap, uint(0), _2207_dummy_parameter)));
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
    bool _2279 = any(bool2(pixel.x < 0.0f.xx.x, pixel.y < 0.0f.xx.y));
    bool _2288;
    if (!_2279)
    {
        _2288 = pixel.x >= ambient_extent.x;
    }
    else
    {
        _2288 = _2279;
    }
    bool _2297;
    if (!_2288)
    {
        _2297 = pixel.y >= ambient_extent.y;
    }
    else
    {
        _2297 = _2288;
    }
    if (_2297)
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
    uint _6450_dummy_parameter;
    float2 gridSize = float2(int2(spvTextureSize(heightMap, uint(0), _6450_dummy_parameter)));
    int2 hMax = int2(gridSize) - int2(1, 1);
    uint _6460_dummy_parameter;
    int2 vSize = int2(spvTextureSize(voxelMap, uint(0), _6460_dummy_parameter));
    bool hasVoxels = vSize.x > 1;
    float2 invVSize = 1.0f.xx / float2(max(vSize, int2(1, 1)));
    uint _6474_dummy_parameter;
    float2 wSize = float2(int2(spvTextureSize(worldDepthMap, uint(0), _6474_dummy_parameter)));
    int _6478;
    if (hasVoxels)
    {
        int2 param = vSize;
        _6478 = voxelAoRows(param);
    }
    else
    {
        _6478 = 1;
    }
    int vAoRows = _6478;
    int vHalfH = ((vSize.x / 2) + 128) + (256 * vAoRows);
    int vAoSize = vSize.x / 4;
    int vAoYBase = vHalfH * 2;
    bool _6505 = hasVoxels && (vAoSize > 0);
    bool _6514;
    if (_6505)
    {
        _6514 = vSize.y >= (vAoYBase + vAoSize);
    }
    else
    {
        _6514 = _6505;
    }
    bool hasColBounds = _6514;
    float vTopMarginHalf = float(64 + (256 * vAoRows));
    int2 vSliceMax = int2(vSize.x - 1, vHalfH - 1);
    float2 lotSz = max(ambient_drift.zw, 1.0f.xx);
    float2 rayProj = float2(32.0f * (outDir.x - outDir.y), (16.0f * (outDir.x + outDir.y)) - (40.0f * outDir.z));
    float projLen = length(rayProj);
    float2 _6556;
    if (projLen > 0.001000000047497451305389404296875f)
    {
        _6556 = rayProj / projLen.xx;
    }
    else
    {
        _6556 = float2(1.0f, 0.0f);
    }
    float2 rayDirPx = _6556;
    float2 rayPerp = float2(-rayDirPx.y, rayDirPx.x);
    float wScale = max(ambient_shadowView.z, 0.5f);
    float drBase = clamp(1.5f / max(projLen, 20.0f), 0.05200000107288360595703125f, 0.0719999969005584716796875f);
    float spanR = rEnd - rStart;
    float farAccel = max(0.0f, (spanR - (32.0f * drBase)) / 496.0f);
    float signedKeyRate = (outDir.x + outDir.y) + (0.800000011920928955078125f * outDir.z);
    float keyRate = abs(signedKeyRate);
    float keyPerPx = signedKeyRate / max(projLen * wScale, 1.0f);
    float horizLen = length(outDir.xy);
    float2 _6622;
    if (horizLen > 9.9999997473787516355514526367188e-05f)
    {
        _6622 = (float2(-outDir.y, outDir.x) / horizLen.xx) * 1.4500000476837158203125f;
    }
    else
    {
        _6622 = float2(1.4500000476837158203125f, 0.0f);
    }
    float2 perpTexel = _6622;
    float lightRadiusScenePx = isFire ? 11.0f : 7.0f;
    float2 diskJitter = 0.0f.xx;
    bool3 _6653 = (abs(outDir.z) < 0.920000016689300537109375f).xxx;
    float3 refAxis = float3(_6653.x ? float3(0.0f, 0.0f, 1.0f).x : float3(1.0f, 0.0f, 0.0f).x, _6653.y ? float3(0.0f, 0.0f, 1.0f).y : float3(1.0f, 0.0f, 0.0f).y, _6653.z ? float3(0.0f, 0.0f, 1.0f).z : float3(1.0f, 0.0f, 0.0f).z);
    float3 coneU = normalize(cross(outDir, refAxis));
    float3 coneV = cross(outDir, coneU);
    float4 laneLit = 1.0f.xxxx;
    float2 simLaneLit = 1.0f.xx;
    float r = rStart;
    float solidRun = 0.0f;
    float lit = 1.0f;
    float _6891;
    float _7074;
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
            bool _6745 = all(bool2(texel.x >= 1.0f.xx.x, texel.y >= 1.0f.xx.y));
            bool _6754;
            if (_6745)
            {
                float2 _6751 = gridSize - 1.0f.xx;
                _6754 = all(bool2(texel.x <= _6751.x, texel.y <= _6751.y));
            }
            else
            {
                _6754 = _6745;
            }
            if (_6754)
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
                    bool _6808 = !hasColBounds;
                    bool _6832;
                    if (!_6808)
                    {
                        float2 param_1 = q.xy;
                        float param_2 = q.z - halfDz;
                        float param_3 = q.z + halfDz;
                        int param_4 = vAoSize;
                        int param_5 = vAoYBase;
                        float2 param_6 = lotSz;
                        _6832 = voxelColumnOverlap(param_1, param_2, param_3, param_4, param_5, param_6);
                    }
                    else
                    {
                        _6832 = _6808;
                    }
                    bool checkLampHull = _6832;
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
                        _6891 = smoothstep(0.4000000059604644775390625f, 0.64999997615814208984375f, dToReceiver);
                    }
                    else
                    {
                        _6891 = 1.0f;
                    }
                    float simLampGuard = _6891;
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
                                _7074 = solidRun + stepLen;
                            }
                            else
                            {
                                _7074 = max(0.0f, solidRun - (2.0f * stepLen));
                            }
                            solidRun = _7074;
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
    float3 _11572;
    if (tap.w > 0.0199999995529651641845703125f)
    {
        _11572 = tap.xyz / max(tap.w, 0.0500000007450580596923828125f).xxx;
    }
    else
    {
        _11572 = 0.0f.xxx;
    }
    return _11572;
}

float3 gatherRoomBounceGI(float3 here, float2 horizN, float2 nLotXY, float isVertical, float onFlatFloor, float onDynamicSim, int storiesCount)
{
    uint _11589_dummy_parameter;
    int2 bSize = int2(spvTextureSize(bounceMap, uint(0), _11589_dummy_parameter));
    bool _11592 = bSize.x <= 1;
    bool _11600;
    if (!_11592)
    {
        _11600 = ambient_skyExtra.w <= 0.001000000047497451305389404296875f;
    }
    else
    {
        _11600 = _11592;
    }
    if (_11600)
    {
        return 0.0f.xxx;
    }
    int orient = int(ambient_clouds.z + 0.5f);
    float2 _11613;
    if ((orient & 1) == 0)
    {
        _11613 = ambient_drift.zw;
    }
    else
    {
        _11613 = ambient_drift.wz;
    }
    float2 camLotSz = max(_11613, 1.0f.xx);
    bool2 _11630 = (length(horizN) > 0.1500000059604644775390625f).xx;
    float2 surfFwd = normalize(lerp(0.707106769084930419921875f.xx, float2(_11630.x ? horizN.x : 0.707106769084930419921875f.xx.x, _11630.y ? horizN.y : 0.707106769084930419921875f.xx.y), isVertical.xx));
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
    float2 _11780;
    float2 _11787;
    float2 _11794;
    float _11811;
    float _11818;
    float _11826;
    float _11834;
    for (int k = 0; k < 5; k++)
    {
        if (k == 0)
        {
            _11780 = off0;
        }
        else
        {
            if (k == 1)
            {
                _11787 = off1;
            }
            else
            {
                if (k == 2)
                {
                    _11794 = off2;
                }
                else
                {
                    bool2 _11803 = (k == 3).xx;
                    _11794 = float2(_11803.x ? off3.x : off4.x, _11803.y ? off3.y : off4.y);
                }
                _11787 = _11794;
            }
            _11780 = _11787;
        }
        float2 offK = _11780;
        if (k == 0)
        {
            _11811 = w0;
        }
        else
        {
            if (k == 1)
            {
                _11818 = w14.x;
            }
            else
            {
                if (k == 2)
                {
                    _11826 = w14.y;
                }
                else
                {
                    if (k == 3)
                    {
                        _11834 = w14.z;
                    }
                    else
                    {
                        _11834 = w14.w;
                    }
                    _11826 = _11834;
                }
                _11818 = _11826;
            }
            _11811 = _11818;
        }
        float wK = _11811;
        float2 qXY = probeXY + offK;
        bool _11852 = any(bool2(qXY.x < 0.0f.xx.x, qXY.y < 0.0f.xx.y));
        bool _11860;
        if (!_11852)
        {
            _11860 = any(bool2(qXY.x >= camLotSz.x, qXY.y >= camLotSz.y));
        }
        else
        {
            _11860 = _11852;
        }
        if (_11860)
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
    float3 _11915;
    if (wSum > 0.00999999977648258209228515625f)
    {
        _11915 = acc / wSum.xxx;
    }
    else
    {
        _11915 = 0.0f.xxx;
    }
    return _11915;
}

int maskAt(int2 at, int band)
{
    uint _847_dummy_parameter;
    int2 size = int2(spvTextureSize(indoorMap, uint(0), _847_dummy_parameter));
    int2 param = size;
    int bandH = indoorBandH(param);
    bool _854 = at.x < 0;
    bool _861;
    if (!_854)
    {
        _861 = at.y < 0;
    }
    else
    {
        _861 = _854;
    }
    bool _870;
    if (!_861)
    {
        _870 = at.x >= size.x;
    }
    else
    {
        _870 = _861;
    }
    bool _878;
    if (!_870)
    {
        _878 = at.y >= bandH;
    }
    else
    {
        _878 = _870;
    }
    bool _881 = _878 || (band < 0);
    bool _892;
    if (!_881)
    {
        _892 = ((band + 1) * bandH) > size.y;
    }
    else
    {
        _892 = _881;
    }
    if (_892)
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
    float _2544;
    if (best > 9.9999997473787516355514526367188e-05f)
    {
        _2544 = clamp(bestFire / best, 0.0f, 1.0f);
    }
    else
    {
        _2544 = 0.0f;
    }
    return float2(clamp(best * 2.0f, 0.0f, 1.0f), _2544);
}

float2 windowSpillInfo(float3 here, float onGround)
{
    float2 at = here.xy + ambient_frame.w.xx;
    int2 cell = int2(floor(at));
    int2 param = cell;
    int param_1 = 0;
    float param_2 = here.z;
    float ground = floorAt(param, param_1, param_2);
    bool _2582 = onGround <= 0.5f;
    bool _2592;
    if (!_2582)
    {
        _2592 = here.z > ((ground + 2.9500000476837158203125f) - 0.100000001490116119384765625f);
    }
    else
    {
        _2592 = _2582;
    }
    bool _2601;
    if (!_2592)
    {
        int2 param_3 = cell;
        int param_4 = 0;
        _2601 = maskAt(param_3, param_4) >= 2;
    }
    else
    {
        _2601 = _2592;
    }
    if (_2601)
    {
        return 0.0f.xx;
    }
    float best = 0.0f;
    float3 source = 0.0f.xxx;
    float3 glass = 0.0f.xxx;
    int2 _2660;
    int2 _2667;
    for (int y = -3; y <= 3; y++)
    {
        for (int x = -3; x <= 3; x++)
        {
            int2 room = cell + int2(x, y);
            int2 param_5 = room;
            int param_6 = 0;
            int code = maskAt(param_5, param_6);
            bool _2638 = code < 2;
            bool _2645;
            if (!_2638)
            {
                _2645 = (code & 1) == 0;
            }
            else
            {
                _2645 = _2638;
            }
            if (_2645)
            {
                continue;
            }
            for (int d = 0; d < 4; d++)
            {
                if (d == 0)
                {
                    _2660 = int2(1, 0);
                }
                else
                {
                    if (d == 1)
                    {
                        _2667 = int2(-1, 0);
                    }
                    else
                    {
                        bool2 _2677 = (d == 2).xx;
                        _2667 = int2(_2677.x ? int2(0, 1).x : int2(0, -1).x, _2677.y ? int2(0, 1).y : int2(0, -1).y);
                    }
                    _2660 = _2667;
                }
                int2 _step = _2660;
                int2 param_7 = room + _step;
                int param_8 = 0;
                int outside = maskAt(param_7, param_8);
                bool _2689 = outside >= 2;
                bool _2696;
                if (!_2689)
                {
                    _2696 = (outside & 1) == 0;
                }
                else
                {
                    _2696 = _2689;
                }
                if (_2696)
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
    uint _2812_dummy_parameter;
    float2 gridSize = float2(int2(spvTextureSize(heightMap, uint(0), _2812_dummy_parameter)));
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
    float2 _1357;
    if (orientation == 1)
    {
        _1357 = float2(_point.y, size.y - _point.x);
    }
    else
    {
        float2 _1371;
        if (orientation == 2)
        {
            _1371 = size - _point.xy;
        }
        else
        {
            float2 _1381;
            if (orientation == 3)
            {
                _1381 = float2(size.x - _point.y, _point.x);
            }
            else
            {
                _1381 = _point.xy;
            }
            _1371 = _1381;
        }
        _1357 = _1371;
    }
    float2 source = _1357;
    bool _1401 = any(bool2(source.x < 0.0f.xx.x, source.y < 0.0f.xx.y));
    bool _1409;
    if (!_1401)
    {
        _1409 = any(bool2(source.x >= size.x, source.y >= size.y));
    }
    else
    {
        _1409 = _1401;
    }
    if (_1409)
    {
        return 1.0f;
    }
    uint _1417_dummy_parameter;
    int2 mapSize = int2(spvTextureSize(overheadMap, uint(0), _1417_dummy_parameter));
    bool _1424 = mapSize.y >= (mapSize.x * 2);
    bool _1430;
    if (_1424)
    {
        _1430 = mapSize.x > 1;
    }
    else
    {
        _1430 = _1424;
    }
    bool hasBand1 = _1430;
    int2 _1433;
    if (hasBand1)
    {
        _1433 = int2(mapSize.x, mapSize.x);
    }
    else
    {
        _1433 = mapSize;
    }
    int2 baseSize = _1433;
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
        bool _7368 = length(pT - pixel) < (0.699999988079071044921875f * rP);
        bool _7379;
        if (!_7368)
        {
            _7379 = length(pL - pR) < (0.75f * wP);
        }
        else
        {
            _7379 = _7368;
        }
        if (_7379)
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
        bool _7405 = qML.w < 0.25f;
        bool _7416;
        if (_7405)
        {
            _7416 = abs(qML.z - p0.z) < 14.0f;
        }
        else
        {
            _7416 = _7405;
        }
        bool _7422;
        if (_7416)
        {
            _7422 = qMR.w < 0.25f;
        }
        else
        {
            _7422 = _7416;
        }
        bool _7432;
        if (_7422)
        {
            _7432 = abs(qMR.z - p0.z) < 14.0f;
        }
        else
        {
            _7432 = _7422;
        }
        bool _7438;
        if (_7432)
        {
            _7438 = qT.w < 0.25f;
        }
        else
        {
            _7438 = _7432;
        }
        bool _7449;
        if (_7438)
        {
            _7449 = abs(qT.z - p0.z) < 22.0f;
        }
        else
        {
            _7449 = _7438;
        }
        bool _7455;
        if (_7449)
        {
            _7455 = qL.w < 0.25f;
        }
        else
        {
            _7455 = _7449;
        }
        bool _7465;
        if (_7455)
        {
            _7465 = abs(qL.z - p0.z) < 22.0f;
        }
        else
        {
            _7465 = _7455;
        }
        bool _7471;
        if (_7465)
        {
            _7471 = qR.w < 0.25f;
        }
        else
        {
            _7471 = _7465;
        }
        bool _7481;
        if (_7471)
        {
            _7481 = abs(qR.z - p0.z) < 22.0f;
        }
        else
        {
            _7481 = _7471;
        }
        bool _7492;
        if (_7481)
        {
            _7492 = abs(qL.z - qR.z) < 7.5f;
        }
        else
        {
            _7492 = _7481;
        }
        if (_7492)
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
                bool _7531 = (wFacing > 0.319999992847442626953125f) && (wFacing < 0.89999997615814208984375f);
                bool _7537;
                if (_7531)
                {
                    _7537 = nW.z > 0.3499999940395355224609375f;
                }
                else
                {
                    _7537 = _7531;
                }
                bool _7545;
                if (_7537)
                {
                    _7545 = abs(nW.x) > 0.1500000059604644775390625f;
                }
                else
                {
                    _7545 = _7537;
                }
                if (_7545)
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
            bool _7686 = any(bool2(pML_1.x < 0.5f.xx.x, pML_1.y < 0.5f.xx.y));
            bool _7694;
            if (!_7686)
            {
                _7694 = any(bool2(pML_1.x > maxPx.x, pML_1.y > maxPx.y));
            }
            else
            {
                _7694 = _7686;
            }
            bool _7701;
            if (!_7694)
            {
                _7701 = any(bool2(pMR_1.x < 0.5f.xx.x, pMR_1.y < 0.5f.xx.y));
            }
            else
            {
                _7701 = _7694;
            }
            bool _7709;
            if (!_7701)
            {
                _7709 = any(bool2(pMR_1.x > maxPx.x, pMR_1.y > maxPx.y));
            }
            else
            {
                _7709 = _7701;
            }
            bool _7716;
            if (!_7709)
            {
                _7716 = any(bool2(pT_1.x < 0.5f.xx.x, pT_1.y < 0.5f.xx.y));
            }
            else
            {
                _7716 = _7709;
            }
            bool _7724;
            if (!_7716)
            {
                _7724 = any(bool2(pT_1.x > maxPx.x, pT_1.y > maxPx.y));
            }
            else
            {
                _7724 = _7716;
            }
            bool _7731;
            if (!_7724)
            {
                _7731 = any(bool2(pL_1.x < 0.5f.xx.x, pL_1.y < 0.5f.xx.y));
            }
            else
            {
                _7731 = _7724;
            }
            bool _7739;
            if (!_7731)
            {
                _7739 = any(bool2(pL_1.x > maxPx.x, pL_1.y > maxPx.y));
            }
            else
            {
                _7739 = _7731;
            }
            bool _7746;
            if (!_7739)
            {
                _7746 = any(bool2(pR_1.x < 0.5f.xx.x, pR_1.y < 0.5f.xx.y));
            }
            else
            {
                _7746 = _7739;
            }
            bool _7754;
            if (!_7746)
            {
                _7754 = any(bool2(pR_1.x > maxPx.x, pR_1.y > maxPx.y));
            }
            else
            {
                _7754 = _7746;
            }
            if (_7754)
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
            bool _7780 = qML_1.w < 0.25f;
            bool _7791;
            if (_7780)
            {
                _7791 = abs(qML_1.z - p0.z) < 28.0f;
            }
            else
            {
                _7791 = _7780;
            }
            bool _7797;
            if (_7791)
            {
                _7797 = qMR_1.w < 0.25f;
            }
            else
            {
                _7797 = _7791;
            }
            bool _7807;
            if (_7797)
            {
                _7807 = abs(qMR_1.z - p0.z) < 28.0f;
            }
            else
            {
                _7807 = _7797;
            }
            bool _7813;
            if (_7807)
            {
                _7813 = qT_1.w < 0.25f;
            }
            else
            {
                _7813 = _7807;
            }
            bool _7824;
            if (_7813)
            {
                _7824 = abs(qT_1.z - p0.z) < 48.0f;
            }
            else
            {
                _7824 = _7813;
            }
            bool _7830;
            if (_7824)
            {
                _7830 = qL_1.w < 0.25f;
            }
            else
            {
                _7830 = _7824;
            }
            bool _7840;
            if (_7830)
            {
                _7840 = abs(qL_1.z - p0.z) < 48.0f;
            }
            else
            {
                _7840 = _7830;
            }
            bool _7846;
            if (_7840)
            {
                _7846 = qR_1.w < 0.25f;
            }
            else
            {
                _7846 = _7840;
            }
            bool _7856;
            if (_7846)
            {
                _7856 = abs(qR_1.z - p0.z) < 48.0f;
            }
            else
            {
                _7856 = _7846;
            }
            bool _7866;
            if (_7856)
            {
                _7866 = abs(qL_1.z - qR_1.z) < 20.0f;
            }
            else
            {
                _7866 = _7856;
            }
            if (_7866)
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
                    bool _7902 = wFacing_1 >= 0.920000016689300537109375f;
                    bool _7908;
                    if (_7902)
                    {
                        _7908 = nW_1.z > 0.3499999940395355224609375f;
                    }
                    else
                    {
                        _7908 = _7902;
                    }
                    if (_7908)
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
    float2 _1304;
    if (orientation == 1)
    {
        _1304 = float2(camera.y, size.y - camera.x);
    }
    else
    {
        float2 _1318;
        if (orientation == 2)
        {
            _1318 = size - camera;
        }
        else
        {
            float2 _1327;
            if (orientation == 3)
            {
                _1327 = float2(size.x - camera.y, camera.x);
            }
            else
            {
                _1327 = camera;
            }
            _1318 = _1327;
        }
        _1304 = _1318;
    }
    return _1304;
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
    float _12159;
    if (ambient_extent.w > 0.5f)
    {
        _12159 = ambient_extent.w;
    }
    else
    {
        _12159 = 1.0f;
    }
    float ambScale = _12159;
    float2 param = floor(gl_FragCoord.xy);
    float param_1 = ambScale;
    float2 rawPx = termPixel(param, param_1);
    bool _12182 = rawPx.x >= (ambient_extent.x + ambScale);
    bool _12193;
    if (!_12182)
    {
        _12193 = rawPx.y >= (ambient_extent.y + ambScale);
    }
    else
    {
        _12193 = _12182;
    }
    if (_12193)
    {
        color = float4(0.5f, 0.5f, 0.5f, 1.0f);
        return;
    }
    int2 limitPx = max((int2(ambient_extent.xy) - int2(1, 1)), int2(0, 0));
    int2 fullPx = clamp(int2(floor(rawPx)), int2(0, 0), limitPx);
    float2 pixel = float2(fullPx) + 0.5f.xx;
    float2 param_2 = pixel;
    float4 centre = positionAt(param_2);
    bool _12226 = centre.w > 0.25f;
    bool _12232;
    if (_12226)
    {
        _12232 = centre.w < 0.75f;
    }
    else
    {
        _12232 = _12226;
    }
    bool _12246;
    if (_12232)
    {
        _12246 = int((builtSurfaceMap.Load(int3(int2(pixel), 0)).w * 4.0f) + 0.5f) == 2;
    }
    else
    {
        _12246 = _12232;
    }
    bool builtMeshFace = _12246;
    if (centre.w > 0.75f)
    {
        color = float4(0.5f, 0.5f, 0.5f, 1.0f);
        return;
    }
    float scale = ambient_view.z;
    float _12258;
    if (builtMeshFace)
    {
        _12258 = groundMap.Load(int3(fullPx, 0)).x - (0.0030000000260770320892333984375f * ambient_view.w);
    }
    else
    {
        int2 param_3 = fullPx;
        float param_4 = depthMap.Load(int3(fullPx, 0)).x;
        float param_5 = scale;
        int2 param_6 = limitPx;
        _12258 = closeSpritePinholesDepth(param_3, param_4, param_5, param_6);
    }
    float closedCentreDepth = _12258;
    if (closedCentreDepth < 1.0f)
    {
        centre.z = ((0.62000000476837158203125f - closedCentreDepth) / 0.0030000000260770320892333984375f) * 27.7128124237060546875f;
        centre.w = 0.0f;
    }
    float3 p = centre.xyz;
    float3 pSmooth = p;
    bool hasVertGrad = true;
    bool isSprite = centre.w < 0.25f;
    float _12307;
    if (isSprite)
    {
        _12307 = clamp(2.599999904632568359375f * scale, max(2.599999904632568359375f, ambScale * 1.35000002384185791015625f), max(5.5f, 2.599999904632568359375f * scale));
    }
    else
    {
        _12307 = clamp(1.75f * scale, max(1.75f, ambScale), max(4.0f, 1.75f * scale));
    }
    float _step = _12307;
    float maxCont = max(3.5f, (1.35000002384185791015625f * _step) / max(scale, 0.25f));
    float2 param_7 = pixel - float2(_step, 0.0f);
    float4 leftP = positionAt(param_7);
    float2 param_8 = pixel + float2(_step, 0.0f);
    float4 rightP = positionAt(param_8);
    float2 param_9 = pixel - float2(0.0f, _step);
    float4 upP = positionAt(param_9);
    float2 param_10 = pixel + float2(0.0f, _step);
    float4 downP = positionAt(param_10);
    float3 left = leftP.xyz;
    float3 right = rightP.xyz;
    float3 up = upP.xyz;
    float3 down = downP.xyz;
    bool _12382 = leftP.w < 0.75f;
    bool _12390;
    if (_12382)
    {
        _12390 = (leftP.w < 0.25f) == isSprite;
    }
    else
    {
        _12390 = _12382;
    }
    bool _12401;
    if (_12390)
    {
        _12401 = abs(p.z - left.z) < maxCont;
    }
    else
    {
        _12401 = _12390;
    }
    bool lOk = _12401;
    bool _12405 = rightP.w < 0.75f;
    bool _12413;
    if (_12405)
    {
        _12413 = (rightP.w < 0.25f) == isSprite;
    }
    else
    {
        _12413 = _12405;
    }
    bool _12424;
    if (_12413)
    {
        _12424 = abs(right.z - p.z) < maxCont;
    }
    else
    {
        _12424 = _12413;
    }
    bool rOk = _12424;
    bool _12428 = upP.w < 0.75f;
    bool _12436;
    if (_12428)
    {
        _12436 = (upP.w < 0.25f) == isSprite;
    }
    else
    {
        _12436 = _12428;
    }
    bool _12447;
    if (_12436)
    {
        _12447 = abs(p.z - up.z) < maxCont;
    }
    else
    {
        _12447 = _12436;
    }
    bool uOk = _12447;
    bool _12451 = downP.w < 0.75f;
    bool _12459;
    if (_12451)
    {
        _12459 = (downP.w < 0.25f) == isSprite;
    }
    else
    {
        _12459 = _12451;
    }
    bool _12470;
    if (_12459)
    {
        _12470 = abs(down.z - p.z) < maxCont;
    }
    else
    {
        _12470 = _12459;
    }
    bool dOk = _12470;
    float creaseTol = max(2.2000000476837158203125f, (0.550000011920928955078125f * _step) / max(scale, 0.25f));
    float dLx = p.z - left.z;
    float dRx = right.z - p.z;
    float dUy = p.z - up.z;
    float dDy = down.z - p.z;
    bool _12506 = lOk && rOk;
    bool _12515;
    if (_12506)
    {
        _12515 = abs(dRx - dLx) < creaseTol;
    }
    else
    {
        _12515 = _12506;
    }
    bool _12523;
    if (_12515)
    {
        _12523 = (dRx * dLx) >= (-0.0500000007450580596923828125f);
    }
    else
    {
        _12523 = _12515;
    }
    bool xSmooth = _12523;
    bool _12527 = uOk && dOk;
    bool _12536;
    if (_12527)
    {
        _12536 = abs(dDy - dUy) < creaseTol;
    }
    else
    {
        _12536 = _12527;
    }
    bool _12543;
    if (_12536)
    {
        _12543 = (dDy * dUy) >= (-0.0500000007450580596923828125f);
    }
    else
    {
        _12543 = _12536;
    }
    bool ySmooth = _12543;
    float dxSpan = _step;
    float dySpan = _step;
    float3 _12550;
    if (xSmooth)
    {
        _12550 = (right - left) * 0.5f;
    }
    else
    {
        float3 _12559;
        if (lOk)
        {
            _12559 = p - left;
        }
        else
        {
            float3 _12567;
            if (rOk)
            {
                _12567 = right - p;
            }
            else
            {
                _12567 = float3(_step / max(scale, 0.25f), 0.0f, 0.0f);
            }
            _12559 = _12567;
        }
        _12550 = _12559;
    }
    float3 dx = _12550;
    float3 _12584;
    if (ySmooth)
    {
        _12584 = (down - up) * 0.5f;
    }
    else
    {
        float3 _12593;
        if (uOk)
        {
            _12593 = p - up;
        }
        else
        {
            float3 _12601;
            if (dOk)
            {
                _12601 = down - p;
            }
            else
            {
                _12601 = float3(0.0f, _step / max(scale, 0.25f), 0.0f);
            }
            _12593 = _12601;
        }
        _12584 = _12593;
    }
    float3 dy = _12584;
    float fineStep = max(1.0f, ambScale);
    bool _12623 = (!lOk) && (!rOk);
    bool _12630;
    if (_12623)
    {
        _12630 = _step > (fineStep + 0.5f);
    }
    else
    {
        _12630 = _12623;
    }
    if (_12630)
    {
        float fineMaxCont = max(1.7999999523162841796875f, (1.35000002384185791015625f * fineStep) / max(scale, 0.25f));
        float2 param_11 = pixel - float2(fineStep, 0.0f);
        float4 lfP = positionAt(param_11);
        float2 param_12 = pixel + float2(fineStep, 0.0f);
        float4 rfP = positionAt(param_12);
        bool _12658 = lfP.w < 0.75f;
        bool _12666;
        if (_12658)
        {
            _12666 = (lfP.w < 0.25f) == isSprite;
        }
        else
        {
            _12666 = _12658;
        }
        bool _12677;
        if (_12666)
        {
            _12677 = abs(p.z - lfP.z) < fineMaxCont;
        }
        else
        {
            _12677 = _12666;
        }
        bool lfOk = _12677;
        bool _12681 = rfP.w < 0.75f;
        bool _12689;
        if (_12681)
        {
            _12689 = (rfP.w < 0.25f) == isSprite;
        }
        else
        {
            _12689 = _12681;
        }
        bool _12700;
        if (_12689)
        {
            _12700 = abs(rfP.z - p.z) < fineMaxCont;
        }
        else
        {
            _12700 = _12689;
        }
        bool rfOk = _12700;
        if (lfOk || rfOk)
        {
            dxSpan = fineStep;
            float3 _12710;
            if (lfOk && rfOk)
            {
                _12710 = (rfP.xyz - lfP.xyz) * 0.5f;
            }
            else
            {
                float3 _12721;
                if (lfOk)
                {
                    _12721 = p - lfP.xyz;
                }
                else
                {
                    _12721 = rfP.xyz - p;
                }
                _12710 = _12721;
            }
            dx = _12710;
        }
    }
    hasVertGrad = uOk || dOk;
    bool _12742 = (!uOk) && (!dOk);
    bool _12749;
    if (_12742)
    {
        _12749 = _step > (fineStep + 0.5f);
    }
    else
    {
        _12749 = _12742;
    }
    if (_12749)
    {
        float fineMaxCont_1 = max(1.7999999523162841796875f, (1.35000002384185791015625f * fineStep) / max(scale, 0.25f));
        float2 param_13 = pixel - float2(0.0f, fineStep);
        float4 ufP = positionAt(param_13);
        float2 param_14 = pixel + float2(0.0f, fineStep);
        float4 dfP = positionAt(param_14);
        bool _12776 = ufP.w < 0.75f;
        bool _12784;
        if (_12776)
        {
            _12784 = (ufP.w < 0.25f) == isSprite;
        }
        else
        {
            _12784 = _12776;
        }
        bool _12795;
        if (_12784)
        {
            _12795 = abs(p.z - ufP.z) < fineMaxCont_1;
        }
        else
        {
            _12795 = _12784;
        }
        bool ufOk = _12795;
        bool _12799 = dfP.w < 0.75f;
        bool _12807;
        if (_12799)
        {
            _12807 = (dfP.w < 0.25f) == isSprite;
        }
        else
        {
            _12807 = _12799;
        }
        bool _12818;
        if (_12807)
        {
            _12818 = abs(dfP.z - p.z) < fineMaxCont_1;
        }
        else
        {
            _12818 = _12807;
        }
        bool dfOk = _12818;
        hasVertGrad = ufOk || dfOk;
        if (hasVertGrad)
        {
            dySpan = fineStep;
            float3 _12829;
            if (ufOk && dfOk)
            {
                _12829 = (dfP.xyz - ufP.xyz) * 0.5f;
            }
            else
            {
                float3 _12840;
                if (ufOk)
                {
                    _12840 = p - ufP.xyz;
                }
                else
                {
                    _12840 = dfP.xyz - p;
                }
                _12829 = _12840;
            }
            dy = _12829;
        }
    }
    if (isSprite)
    {
        float step2 = _step * 2.0f;
        float maxCont2 = max(6.0f, (1.5499999523162841796875f * step2) / max(scale, 0.25f));
        float2 param_15 = pixel - float2(step2, 0.0f);
        float4 l2P = positionAt(param_15);
        float2 param_16 = pixel + float2(step2, 0.0f);
        float4 r2P = positionAt(param_16);
        float2 param_17 = pixel - float2(0.0f, step2);
        float4 u2P = positionAt(param_17);
        float2 param_18 = pixel + float2(0.0f, step2);
        float4 d2P = positionAt(param_18);
        float3 l2 = l2P.xyz;
        float3 r2 = r2P.xyz;
        float3 u2 = u2P.xyz;
        float3 d2 = d2P.xyz;
        bool _12915;
        if (lOk)
        {
            _12915 = l2P.w < 0.25f;
        }
        else
        {
            _12915 = lOk;
        }
        bool _12926;
        if (_12915)
        {
            _12926 = abs(left.z - l2.z) < maxCont;
        }
        else
        {
            _12926 = _12915;
        }
        bool _12937;
        if (_12926)
        {
            _12937 = abs(p.z - l2.z) < maxCont2;
        }
        else
        {
            _12937 = _12926;
        }
        bool _12954;
        if (_12937)
        {
            _12954 = abs((p.z - left.z) - (left.z - l2.z)) < creaseTol;
        }
        else
        {
            _12954 = _12937;
        }
        bool l2Ok = _12954;
        bool _12962;
        if (rOk)
        {
            _12962 = r2P.w < 0.25f;
        }
        else
        {
            _12962 = rOk;
        }
        bool _12973;
        if (_12962)
        {
            _12973 = abs(r2.z - right.z) < maxCont;
        }
        else
        {
            _12973 = _12962;
        }
        bool _12984;
        if (_12973)
        {
            _12984 = abs(r2.z - p.z) < maxCont2;
        }
        else
        {
            _12984 = _12973;
        }
        bool _13001;
        if (_12984)
        {
            _13001 = abs((r2.z - right.z) - (right.z - p.z)) < creaseTol;
        }
        else
        {
            _13001 = _12984;
        }
        bool r2Ok = _13001;
        bool _13009;
        if (uOk)
        {
            _13009 = u2P.w < 0.25f;
        }
        else
        {
            _13009 = uOk;
        }
        bool _13020;
        if (_13009)
        {
            _13020 = abs(up.z - u2.z) < maxCont;
        }
        else
        {
            _13020 = _13009;
        }
        bool _13031;
        if (_13020)
        {
            _13031 = abs(p.z - u2.z) < maxCont2;
        }
        else
        {
            _13031 = _13020;
        }
        bool _13048;
        if (_13031)
        {
            _13048 = abs((p.z - up.z) - (up.z - u2.z)) < creaseTol;
        }
        else
        {
            _13048 = _13031;
        }
        bool u2Ok = _13048;
        bool _13056;
        if (dOk)
        {
            _13056 = d2P.w < 0.25f;
        }
        else
        {
            _13056 = dOk;
        }
        bool _13067;
        if (_13056)
        {
            _13067 = abs(d2.z - down.z) < maxCont;
        }
        else
        {
            _13067 = _13056;
        }
        bool _13078;
        if (_13067)
        {
            _13078 = abs(d2.z - p.z) < maxCont2;
        }
        else
        {
            _13078 = _13067;
        }
        bool _13095;
        if (_13078)
        {
            _13095 = abs((d2.z - down.z) - (down.z - p.z)) < creaseTol;
        }
        else
        {
            _13095 = _13078;
        }
        bool d2Ok = _13095;
        if ((xSmooth && l2Ok) && r2Ok)
        {
            dx = (r2 - l2) * 0.25f;
        }
        else
        {
            if (((!xSmooth) && lOk) && rOk)
            {
                float _13118;
                if (l2Ok)
                {
                    _13118 = abs((p.z - left.z) - (left.z - l2.z));
                }
                else
                {
                    _13118 = 10000.0f;
                }
                float errL = _13118;
                float _13138;
                if (r2Ok)
                {
                    _13138 = abs((r2.z - right.z) - (right.z - p.z));
                }
                else
                {
                    _13138 = 10000.0f;
                }
                float errR = _13138;
                float3 _13158;
                if (errR < errL)
                {
                    float3 _13162;
                    if (r2Ok)
                    {
                        _13162 = (r2 - p) * 0.5f;
                    }
                    else
                    {
                        _13162 = right - p;
                    }
                    _13158 = _13162;
                }
                else
                {
                    float3 _13176;
                    if (l2Ok)
                    {
                        _13176 = (p - l2) * 0.5f;
                    }
                    else
                    {
                        _13176 = p - left;
                    }
                    _13158 = _13176;
                }
                dx = _13158;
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
                float _13211;
                if (u2Ok)
                {
                    _13211 = abs((p.z - up.z) - (up.z - u2.z));
                }
                else
                {
                    _13211 = 10000.0f;
                }
                float errU = _13211;
                float _13230;
                if (d2Ok)
                {
                    _13230 = abs((d2.z - down.z) - (down.z - p.z));
                }
                else
                {
                    _13230 = 10000.0f;
                }
                float errD = _13230;
                float3 _13250;
                if (errD < errU)
                {
                    float3 _13254;
                    if (d2Ok)
                    {
                        _13254 = (d2 - p) * 0.5f;
                    }
                    else
                    {
                        _13254 = down - p;
                    }
                    _13250 = _13254;
                }
                else
                {
                    float3 _13268;
                    if (u2Ok)
                    {
                        _13268 = (p - u2) * 0.5f;
                    }
                    else
                    {
                        _13268 = p - up;
                    }
                    _13250 = _13268;
                }
                dy = _13250;
            }
        }
        float zSum = p.z * 2.0f;
        float zW = 2.0f;
        bool _13293;
        if (lOk)
        {
            _13293 = xSmooth || (!rOk);
        }
        else
        {
            _13293 = lOk;
        }
        bool _13303;
        if (_13293)
        {
            _13303 = abs(left.z - p.z) < 2.2000000476837158203125f;
        }
        else
        {
            _13303 = _13293;
        }
        if (_13303)
        {
            zSum += left.z;
            zW += 1.0f;
        }
        bool _13319;
        if (rOk)
        {
            _13319 = xSmooth || (!lOk);
        }
        else
        {
            _13319 = rOk;
        }
        bool _13329;
        if (_13319)
        {
            _13329 = abs(right.z - p.z) < 2.2000000476837158203125f;
        }
        else
        {
            _13329 = _13319;
        }
        if (_13329)
        {
            zSum += right.z;
            zW += 1.0f;
        }
        bool _13345;
        if (uOk)
        {
            _13345 = ySmooth || (!dOk);
        }
        else
        {
            _13345 = uOk;
        }
        bool _13355;
        if (_13345)
        {
            _13355 = abs(up.z - p.z) < 2.2000000476837158203125f;
        }
        else
        {
            _13355 = _13345;
        }
        if (_13355)
        {
            zSum += up.z;
            zW += 1.0f;
        }
        bool _13371;
        if (dOk)
        {
            _13371 = ySmooth || (!uOk);
        }
        else
        {
            _13371 = dOk;
        }
        bool _13381;
        if (_13371)
        {
            _13381 = abs(down.z - p.z) < 2.2000000476837158203125f;
        }
        else
        {
            _13381 = _13371;
        }
        if (_13381)
        {
            zSum += down.z;
            zW += 1.0f;
        }
        bool _13392 = xSmooth && l2Ok;
        bool _13403;
        if (_13392)
        {
            _13403 = abs(l2.z - p.z) < 3.0799999237060546875f;
        }
        else
        {
            _13403 = _13392;
        }
        if (_13403)
        {
            zSum += (l2.z * 0.5f);
            zW += 0.5f;
        }
        bool _13415 = xSmooth && r2Ok;
        bool _13425;
        if (_13415)
        {
            _13425 = abs(r2.z - p.z) < 3.0799999237060546875f;
        }
        else
        {
            _13425 = _13415;
        }
        if (_13425)
        {
            zSum += (r2.z * 0.5f);
            zW += 0.5f;
        }
        bool _13437 = ySmooth && u2Ok;
        bool _13447;
        if (_13437)
        {
            _13447 = abs(u2.z - p.z) < 3.0799999237060546875f;
        }
        else
        {
            _13447 = _13437;
        }
        if (_13447)
        {
            zSum += (u2.z * 0.5f);
            zW += 0.5f;
        }
        bool _13459 = ySmooth && d2Ok;
        bool _13469;
        if (_13459)
        {
            _13469 = abs(d2.z - p.z) < 3.0799999237060546875f;
        }
        else
        {
            _13469 = _13459;
        }
        if (_13469)
        {
            zSum += (d2.z * 0.5f);
            zW += 0.5f;
        }
        pSmooth.z = zSum / zW;
    }
    float3 rawCross = cross(dy, dx);
    float rawLen = length(rawCross);
    float3 _13493;
    if (rawLen > 9.9999997473787516355514526367188e-06f)
    {
        _13493 = rawCross / rawLen.xxx;
    }
    else
    {
        _13493 = float3(0.0f, 0.0f, 1.0f);
    }
    float3 n = _13493;
    if (n.z < 0.0f)
    {
        n = -n;
    }
    float3 nSurf = n;
    float gradJump = max(abs(dx.z) / max(dxSpan / scale, 0.5f), abs(dy.z) / max(dySpan / scale, 0.5f));
    float3 _13533;
    if (centre.w > 0.25f)
    {
        _13533 = n;
    }
    else
    {
        _13533 = normalize(lerp(n, float3(0.0f, 0.0f, 1.0f), 0.25f.xxx));
    }
    float3 normal = _13533;
    uint _13546_dummy_parameter;
    int2 vSize = int2(spvTextureSize(voxelMap, uint(0), _13546_dummy_parameter));
    bool hasVoxels = vSize.x > 1;
    int _13553;
    if (hasVoxels)
    {
        int2 param_19 = vSize;
        _13553 = voxelAoRows(param_19);
    }
    else
    {
        _13553 = 1;
    }
    int vAoRows = _13553;
    int vHalfH = ((vSize.x / 2) + 128) + (256 * vAoRows);
    int vAoSize = vSize.x / 4;
    int vAoYBase = vHalfH * 2;
    bool _13580 = hasVoxels && (vAoSize > 0);
    bool _13589;
    if (_13580)
    {
        _13589 = vSize.y >= (vAoYBase + vAoSize);
    }
    else
    {
        _13589 = _13580;
    }
    bool hasColBounds = _13589;
    float vTopMarginHalf = float(64 + (256 * vAoRows));
    int2 vSliceMax = int2(vSize.x - 1, vHalfH - 1);
    float2 lotSz = max(ambient_drift.zw, 1.0f.xx);
    bool _13610 = centre.w < 0.25f;
    bool _13619;
    if (_13610)
    {
        uint _13616_dummy_parameter;
        _13619 = int2(spvTextureSize(simMaskMap, uint(0), _13616_dummy_parameter)).x > 1;
    }
    else
    {
        _13619 = _13610;
    }
    float _13620;
    if (_13619)
    {
        _13620 = simMaskMap.Sample(_simMaskMap_sampler, pixel / ambient_extent.xy).x;
    }
    else
    {
        _13620 = 0.0f;
    }
    float simMaskVal = _13620;
    float onAvatarMask = smoothstep(0.100000001490116119384765625f, 0.449999988079071044921875f, simMaskVal);
    float radius = ambient_params.x;
    float thickness = ambient_params.w;
    float visibility = 1.0f;
    float3 bentNormal = normal;
    bool hasObjectGTAO = false;
    bool worldSpaceAO = ambient_sunLot.w > 0.0f;
    bool _13652 = !worldSpaceAO;
    bool _13658;
    if (_13652)
    {
        _13658 = ambient_params.y > 0.001000000047497451305389404296875f;
    }
    else
    {
        _13658 = _13652;
    }
    bool runScreenGTAO = _13658 && (onAvatarMask < 0.5f);
    if (runScreenGTAO)
    {
        visibility = 0.0f;
        float3 bentAccum = 0.0f.xxx;
        float3 _13670;
        if (centre.w < 0.25f)
        {
            _13670 = pSmooth + (normal * 0.949999988079071044921875f);
        }
        else
        {
            _13670 = p;
        }
        float3 pAO = _13670;
        float _13684;
        if (centre.w > 0.25f)
        {
            _13684 = radius * 1.85000002384185791015625f;
        }
        else
        {
            _13684 = radius;
        }
        float aoDistLimit = _13684;
        float2 _13764;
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
                    _13764 = direction;
                }
                else
                {
                    _13764 = -direction;
                }
                float2 sideDirection = _13764;
                float best = -1.0f;
                for (int i = 0; i < 4; i++)
                {
                    float t = (float(i) + sliceRadialShift) / 4.0f;
                    float2 offset = (sideDirection * (((radius * t) * t) + 1.5f)) * scale;
                    float2 samplePixel = pixel + offset;
                    bool _13804 = any(bool2(samplePixel.x < 0.0f.xx.x, samplePixel.y < 0.0f.xx.y));
                    bool _13813;
                    if (!_13804)
                    {
                        _13813 = samplePixel.x >= ambient_extent.x;
                    }
                    else
                    {
                        _13813 = _13804;
                    }
                    bool _13822;
                    if (!_13813)
                    {
                        _13822 = samplePixel.y >= ambient_extent.y;
                    }
                    else
                    {
                        _13822 = _13813;
                    }
                    if (_13822)
                    {
                        break;
                    }
                    float2 param_20 = samplePixel;
                    float4 samplePos = positionAt(param_20);
                    bool _13832 = samplePos.w > 0.75f;
                    bool _13845;
                    if (!_13832)
                    {
                        bool _13838 = centre.w < 0.25f;
                        bool _13844;
                        if (_13838)
                        {
                            _13844 = samplePos.w > 0.25f;
                        }
                        else
                        {
                            _13844 = _13838;
                        }
                        _13845 = _13844;
                    }
                    else
                    {
                        _13845 = _13832;
                    }
                    if (_13845)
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
    float _14034;
    if (centre.w < 0.25f)
    {
        _14034 = (0.62000000476837158203125f - closedCentreDepth) / 0.0030000000260770320892333984375f;
    }
    else
    {
        _14034 = ((0.62000000476837158203125f - groundMap.Load(int3(fullPx, 0)).x) / 0.0030000000260770320892333984375f) + ambient_view.w;
    }
    float key = _14034;
    float2 param_21 = p.xy;
    float param_22 = key;
    bool param_23 = centre.w > 0.25f;
    float2 param_24 = ambient_frame.xy;
    float3 here = lotPoint(param_21, param_22, param_23, param_24);
    float riseHere;
    if (centre.w > 0.25f)
    {
        riseHere = 0.0f;
    }
    else
    {
        bool _14076 = ambient_sunLot.w > 0.0f;
        bool _14084;
        if (_14076)
        {
            uint _14081_dummy_parameter;
            _14084 = int2(spvTextureSize(overheadMap, uint(0), _14081_dummy_parameter)).x > 1;
        }
        else
        {
            _14084 = _14076;
        }
        if (_14084)
        {
            float2 param_25 = pixel;
            float gAtHere = groundAt(param_25);
            float _14094;
            if (gAtHere > (-10000.0f))
            {
                float2 param_26 = p.xy;
                float param_27 = gAtHere / 27.7128124237060546875f;
                bool param_28 = true;
                float2 param_29 = ambient_frame.xy;
                _14094 = lotPoint(param_26, param_27, param_28, param_29).z;
            }
            else
            {
                float2 param_30 = here.xy;
                float param_31 = ambient_contact.w;
                _14094 = terrainBaseClamped(param_30, param_31);
            }
            float fallbackBaseZ = _14094;
            float2 param_32 = here.xy;
            float param_33 = fallbackBaseZ;
            float groundBaseZ = terrainBaseAt(param_32, param_33);
            riseHere = max(0.0f, here.z - groundBaseZ) * 40.0f;
        }
        else
        {
            float2 param_34 = pixel;
            bool _14136 = groundAt(param_34) < (-10000.0f);
            bool _14145;
            if (!_14136)
            {
                float2 param_35 = pixel + float2(0.0f, 4.0f);
                _14145 = groundAt(param_35) < (-10000.0f);
            }
            else
            {
                _14145 = _14136;
            }
            float _14146;
            if (_14145)
            {
                _14146 = max(20.0f, (here.z - ambient_contact.w) * 40.0f);
            }
            else
            {
                float2 param_36 = pixel;
                float param_37 = p.z;
                _14146 = riseAt(param_36, param_37);
            }
            riseHere = _14146;
        }
    }
    float _14171;
    if (centre.w > 0.25f)
    {
        _14171 = 1.0f;
    }
    else
    {
        _14171 = smoothstep(0.449999988079071044921875f, 0.75f, dot(nSurf, float3(0.0f, -0.866025388240814208984375f, 0.5f)));
    }
    float onGround = (1.0f - smoothstep(2.0f, 6.0f, riseHere)) * _14171;
    uint _14184_dummy_parameter;
    float4 _14187;
    if (int2(spvTextureSize(liftMap, uint(0), _14184_dummy_parameter)).x > 1)
    {
        _14187 = liftMap.Load(int3(fullPx, 0));
    }
    else
    {
        _14187 = 0.0f.xxxx;
    }
    float4 lift = _14187;
    bool onSnow = lift.z > 0.5f;
    if (onSnow)
    {
        here += float3(0.5f * lift.x, 0.5f * lift.x, lift.y);
        onGround = 1.0f;
        occlusion = 1.0f;
    }
    int2 hereCell = int2(floor(here.xy + ambient_frame.w.xx));
    int storiesCount = indoorStories();
    int2 param_38 = hereCell;
    int param_39 = 0;
    float param_40 = here.z;
    float hereBase0 = floorAt(param_38, param_39, param_40);
    int candUpperRow = clamp(int(floor(((here.z - hereBase0) / 2.9500000476837158203125f) + 0.5f)), 1, max(1, (storiesCount - 1)));
    float _14251;
    if (candUpperRow < storiesCount)
    {
        int2 param_41 = hereCell;
        int param_42 = candUpperRow;
        float param_43 = -100.0f;
        _14251 = floorAt(param_41, param_42, param_43);
    }
    else
    {
        _14251 = -100.0f;
    }
    float floor2Z = _14251;
    float _14267;
    if (floor2Z > (-50.0f))
    {
        _14267 = (1.0f - smoothstep(0.07999999821186065673828125f, 0.2199999988079071044921875f, abs(here.z - floor2Z))) * smoothstep(0.550000011920928955078125f, 0.819999992847442626953125f, dot(nSurf, float3(0.0f, -0.866025388240814208984375f, 0.5f)));
    }
    else
    {
        _14267 = 0.0f;
    }
    float onLevel2Floor = _14267;
    float _14286;
    if (floor2Z > (-50.0f))
    {
        _14286 = floor2Z;
    }
    else
    {
        float _14294;
        if (candUpperRow < storiesCount)
        {
            _14294 = hereBase0 + (float(candUpperRow) * 2.9500000476837158203125f);
        }
        else
        {
            _14294 = -100.0f;
        }
        _14286 = _14294;
    }
    float seamZ = _14286;
    float rimKeyShift = smoothstep(0.449999988079071044921875f, 0.75f, dot(nSurf, float3(0.0f, -0.866025388240814208984375f, 0.5f))) * 0.100000001490116119384765625f;
    float4 built = builtSurfaceMap.Load(int3(int2(pixel), 0));
    int _14323;
    if ((centre.w < 0.25f) && (!onSnow))
    {
        _14323 = int((built.w * 4.0f) + 0.5f);
    }
    else
    {
        _14323 = 0;
    }
    int builtKind = _14323;
    bool _14335 = builtKind == 1;
    bool _14344;
    if (_14335)
    {
        int2 param_44 = hereCell;
        int param_45 = 1;
        int param_46 = 0;
        _14344 = maskCatAt(param_44, param_45, param_46) != 0;
    }
    else
    {
        _14344 = _14335;
    }
    bool _14353;
    if (_14344)
    {
        _14353 = abs(here.z - hereBase0) < 0.1500000059604644775390625f;
    }
    else
    {
        _14353 = _14344;
    }
    float _14354;
    if (_14353)
    {
        _14354 = smoothstep(0.550000011920928955078125f, 0.819999992847442626953125f, dot(nSurf, float3(0.0f, -0.866025388240814208984375f, 0.5f)));
    }
    else
    {
        _14354 = 0.0f;
    }
    float onRaisedFloor = _14354;
    onGround = max(onGround, onRaisedFloor);
    float slabRim = 0.0f;
    float slabDz = 0.0f;
    bool _14374 = ((builtKind == 0) || (builtKind == 1)) && (!onSnow);
    bool _14380;
    if (_14374)
    {
        _14380 = centre.w < 0.25f;
    }
    else
    {
        _14380 = _14374;
    }
    bool _14383 = _14380 && (seamZ > (-50.0f));
    bool _14391;
    if (_14383)
    {
        _14391 = here.z >= (seamZ - 0.0599999986588954925537109375f);
    }
    else
    {
        _14391 = _14383;
    }
    bool _14399;
    if (_14391)
    {
        _14399 = here.z <= (seamZ + 0.23999999463558197021484375f);
    }
    else
    {
        _14399 = _14391;
    }
    if (_14399)
    {
        float rimStep = max(max(4.0f, ambScale * 1.75f), ((max(0.0f, here.z - seamZ) * 40.0f) + 6.5f) * scale);
        float2 param_47 = pixel + float2(0.0f, rimStep);
        float4 belowP = positionAt(param_47);
        bool dropsBelow = belowP.w >= 0.25f;
        if (!dropsBelow)
        {
            float2 param_48 = belowP.xy;
            float param_49 = belowP.z / 27.7128124237060546875f;
            bool param_50 = false;
            float2 param_51 = ambient_frame.xy;
            float3 belowLot = lotPoint(param_48, param_49, param_50, param_51);
            dropsBelow = belowLot.z < (seamZ - 0.070000000298023223876953125f);
        }
        if (dropsBelow)
        {
            float testDz = max(0.0f, (seamZ + 0.180000007152557373046875f) - here.z);
            float3 param_52 = here + float3(0.0f, 0.0f, testDz);
            float2 param_53 = p.xy - float2(0.0f, 40.0f * testDz);
            float param_54 = (key - rimKeyShift) + (0.800000011920928955078125f * testDz);
            float param_55 = 0.0f;
            float3 param_56;
            float2 param_57;
            float _14486 = matchArchWall(param_52, param_53, param_54, param_55, param_56, param_57);
            float3 tmpPos = param_56;
            float2 tmpN = param_57;
            float rimWall = _14486;
            if (rimWall > 0.5f)
            {
                slabRim = 1.0f;
                slabDz = testDz;
            }
        }
    }
    onLevel2Floor *= (1.0f - slabRim);
    float onFlatFloor = max(onGround, onLevel2Floor);
    float onDynamicSim = onAvatarMask;
    uint _14506_dummy_parameter;
    bool _14513 = ((int2(spvTextureSize(simMaskMap, uint(0), _14506_dummy_parameter)).x <= 1) && (onDynamicSim < 0.9900000095367431640625f)) && hasVoxels;
    bool _14519;
    if (_14513)
    {
        _14519 = ambient_shadowView.w > 0.5f;
    }
    else
    {
        _14519 = _14513;
    }
    bool _14525;
    if (_14519)
    {
        _14525 = centre.w < 0.25f;
    }
    else
    {
        _14525 = _14519;
    }
    if (_14525)
    {
        float2 wpSelf = ambient_shadowView.xy + (p.xy * ambient_shadowView.z);
        bool _14542 = wpSelf.x >= ambient_dynShadowBounds.x;
        bool _14550;
        if (_14542)
        {
            _14550 = wpSelf.y >= ambient_dynShadowBounds.y;
        }
        else
        {
            _14550 = _14542;
        }
        bool _14558;
        if (_14550)
        {
            _14558 = wpSelf.x <= ambient_dynShadowBounds.z;
        }
        else
        {
            _14558 = _14550;
        }
        bool _14566;
        if (_14558)
        {
            _14566 = wpSelf.y <= ambient_dynShadowBounds.w;
        }
        else
        {
            _14566 = _14558;
        }
        if (_14566)
        {
            uint _14572_dummy_parameter;
            float2 wSize = float2(int2(spvTextureSize(worldDepthMap, uint(0), _14572_dummy_parameter)));
            bool _14576 = all(bool2(wpSelf.x >= 0.0f.xx.x, wpSelf.y >= 0.0f.xx.y));
            bool _14583;
            if (_14576)
            {
                _14583 = all(bool2(wpSelf.x < wSize.x, wpSelf.y < wSize.y));
            }
            else
            {
                _14583 = _14576;
            }
            if (_14583)
            {
                float wSelf = worldDepthMap.Load(int3(clamp(int2(floor(wpSelf)), int2(0, 0), int2(wSize) - int2(1, 1)), 0)).x;
                bool _14600 = wSelf < 0.99989998340606689453125f;
                bool _14610;
                if (_14600)
                {
                    _14610 = abs(((0.62000000476837158203125f - wSelf) / 0.0030000000260770320892333984375f) - key) < 0.07999999821186065673828125f;
                }
                else
                {
                    _14610 = _14600;
                }
                if (_14610)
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
    if (((onDynamicSim < 0.5f) && worldSpaceAO) && (builtKind == 2))
    {
        onLevel2Floor = 0.0f;
        onFlatFloor = 0.0f;
        matchedWallN = normalize((built.xy * 2.0f) - 1.0f.xx);
        float2 param_58 = p.xy;
        float param_59 = key;
        float2 param_60 = matchedWallN;
        matchedWallPos = builtWallPoint(param_58, param_59, param_60);
        archWallMatch = 1.0f;
    }
    else
    {
        bool _14645 = builtKind == 0;
        bool _14654;
        if (!_14645)
        {
            _14654 = (builtKind == 1) && (slabRim > 0.5f);
        }
        else
        {
            _14654 = _14645;
        }
        bool _14659 = (_14654 && worldSpaceAO) && (!onSnow);
        bool _14665;
        if (_14659)
        {
            _14665 = centre.w < 0.25f;
        }
        else
        {
            _14665 = _14659;
        }
        if (((_14665 && (onFlatFloor < 0.5f)) && (onDynamicSim < 0.5f)) && (roofSnow < 0.5f))
        {
            float _14682;
            if (hasVertGrad && (slabRim < 0.5f))
            {
                _14682 = dot(nSurf, float3(0.0f, -0.866025388240814208984375f, 0.5f));
            }
            else
            {
                _14682 = 0.0f;
            }
            float upCheck = _14682;
            float wallStoryRel = max(0.0f, (here.z - hereBase0) - (floor(max(0.0f, (here.z - hereBase0) + 0.0500000007450580596923828125f) / 2.9500000476837158203125f) * 2.9500000476837158203125f));
            float midWallBand = smoothstep(0.4600000083446502685546875f, 0.60000002384185791015625f, wallStoryRel) * (1.0f - smoothstep(2.6700000762939453125f, 2.809999942779541015625f, wallStoryRel));
            float upLo = lerp(0.2800000011920928955078125f, 0.560000002384185791015625f, midWallBand);
            float upHi = lerp(0.439999997615814208984375f, 0.7200000286102294921875f, midWallBand);
            if (upCheck < upHi)
            {
                float wallKey = key - (slabRim * rimKeyShift);
                float _14747;
                if (slabRim > 0.5f)
                {
                    _14747 = 0.0f;
                }
                else
                {
                    _14747 = nSurf.x;
                }
                float3 param_61 = here + float3(0.0f, 0.0f, slabDz);
                float2 param_62 = p.xy - float2(0.0f, 40.0f * slabDz);
                float param_63 = wallKey + (0.800000011920928955078125f * slabDz);
                float param_64 = _14747;
                float3 param_65;
                float2 param_66;
                float _14760 = matchArchWall(param_61, param_62, param_63, param_64, param_65, param_66);
                matchedWallPos = param_65;
                matchedWallN = param_66;
                archWallMatch = _14760;
                if (archWallMatch > 0.001000000047497451305389404296875f)
                {
                    if (slabRim > 0.5f)
                    {
                        matchedWallPos.z = here.z;
                    }
                    archWallMatch *= (1.0f - smoothstep(upLo, upHi, upCheck));
                    float _14784;
                    if (slabRim > 0.5f)
                    {
                        _14784 = 0.0f;
                    }
                    else
                    {
                        _14784 = smoothstep(0.02999999932944774627685546875f, 0.100000001490116119384765625f, dot(here.xy - matchedWallPos.xy, matchedWallN));
                    }
                    float frontOfWall = _14784;
                    if (hasVoxels && (frontOfWall > 0.001000000047497451305389404296875f))
                    {
                        float3 param_67 = here;
                        int2 param_68 = vSize;
                        int param_69 = vHalfH;
                        float param_70 = vTopMarginHalf;
                        int2 param_71 = vSliceMax;
                        float2 param_72 = lotSz;
                        float param_73 = 0.07999999821186065673828125f;
                        float selfHull = frontOfWall * dualViewHullSolid(param_67, param_68, param_69, param_70, param_71, param_72, param_73);
                        archWallMatch *= (1.0f - smoothstep(0.180000007152557373046875f, 0.579999983310699462890625f, selfHull));
                    }
                }
            }
        }
    }
    bool _14832 = ((!onSnow) && hasVertGrad) && (archWallMatch < 0.5f);
    bool _14838;
    if (_14832)
    {
        _14838 = centre.w < 0.25f;
    }
    else
    {
        _14838 = _14832;
    }
    bool _14841 = _14838 && (onLevel2Floor < 0.25f);
    bool _14847;
    if (_14841)
    {
        _14847 = ambient_sunLot.w > 0.0f;
    }
    else
    {
        _14847 = _14841;
    }
    bool _14851 = _14847 && (riseHere > 108.0f);
    bool _14858;
    if (_14851)
    {
        float3 param_74 = here;
        _14858 = indoors(param_74) < 0.20000000298023223876953125f;
    }
    else
    {
        _14858 = _14851;
    }
    float _14859;
    if (_14858)
    {
        _14859 = (smoothstep(108.0f, 116.0f, riseHere) * smoothstep(0.319999992847442626953125f, 0.60000002384185791015625f, dot(normal, float3(0.0f, -0.866025388240814208984375f, 0.5f)))) * (1.0f - archWallMatch);
    }
    else
    {
        _14859 = 0.0f;
    }
    float highRoof = _14859;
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
    bool _14903 = (onFlatFloor > 0.5f) && worldSpaceAO;
    bool _14920;
    if (_14903)
    {
        bool _14908 = ambient_params.y > 0.001000000047497451305389404296875f;
        bool _14919;
        if (!_14908)
        {
            bool _14918;
            if (onSnow)
            {
                _14918 = ambient_contact.y > 0.0f;
            }
            else
            {
                _14918 = onSnow;
            }
            _14919 = _14918;
        }
        else
        {
            _14919 = _14908;
        }
        _14920 = _14919;
    }
    else
    {
        _14920 = _14903;
    }
    if (_14920)
    {
        float3 param_75 = here;
        wallFloor = floorWallAO(param_75);
        bool _14927 = !onSnow;
        bool _14933;
        if (_14927)
        {
            _14933 = ambient_params.y > 0.001000000047497451305389404296875f;
        }
        else
        {
            _14933 = _14927;
        }
        if (_14933)
        {
            occlusion *= (1.0f - ((0.4199999868869781494140625f * clamp(ambient_params.y, 0.0f, 1.0f)) * clamp(wallFloor, 0.0f, 1.35000002384185791015625f)));
        }
    }
    float contact = 1.0f;
    if (worldSpaceAO)
    {
        bool _14960 = (((centre.w > 0.25f) || onSnow) || (onLevel2Floor > 0.5f)) || (onRaisedFloor > 0.5f);
        bool _14980;
        if (_14960)
        {
            bool _14965 = ambient_contact.y > 0.0f;
            bool _14979;
            if (!_14965)
            {
                bool _14972 = (!onSnow) && hasVoxels;
                bool _14978;
                if (_14972)
                {
                    _14978 = ambient_params.y > 0.001000000047497451305389404296875f;
                }
                else
                {
                    _14978 = _14972;
                }
                _14979 = _14978;
            }
            else
            {
                _14979 = _14965;
            }
            _14980 = _14979;
        }
        else
        {
            _14980 = _14960;
        }
        if (_14980)
        {
            if (hasVoxels)
            {
                int levelRow = (onLevel2Floor > 0.5f) ? candUpperRow : 0;
                float voxelContact = 0.0f;
                float3 param_76 = here;
                int param_77 = levelRow;
                int2 param_78 = vSize;
                float param_79;
                float _15000 = voxelGroundAO(param_76, param_77, param_78, param_79);
                voxelContact = param_79;
                float voxelHemi = _15000;
                float borderDist = min(min(here.x, lotSz.x - here.x), min(here.y, lotSz.y - here.y));
                if ((onLevel2Floor <= 0.5f) && (borderDist < 0.3499999940395355224609375f))
                {
                    float wOff = 1.0f - smoothstep(-0.0500000007450580596923828125f, 0.3499999940395355224609375f, borderDist);
                    float offContact = 0.0f;
                    float3 param_80 = here;
                    float param_81 = scale;
                    float param_82;
                    float _15038 = offLotGroundAO(param_80, param_81, param_82);
                    offContact = param_82;
                    float offHemi = _15038;
                    voxelContact = max(voxelContact, offContact * wOff);
                    voxelHemi = max(voxelHemi, offHemi * wOff);
                }
                bool _15051 = !onSnow;
                bool _15057;
                if (_15051)
                {
                    _15057 = ambient_params.y > 0.001000000047497451305389404296875f;
                }
                else
                {
                    _15057 = _15051;
                }
                if (_15057)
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
                    uint _15106_dummy_parameter;
                    int2 footSize = int2(spvTextureSize(footMap, uint(0), _15106_dummy_parameter));
                    float2 invFootSize = 1.0f.xx / float2(footSize);
                    float2 at = (here.xy + ambient_frame.w.xx) * detail;
                    float best_1 = 0.0f;
                    float sum = 0.0f;
                    int2 base = int2(floor(at - 1.5f.xx));
                    float _15219;
                    float _15227;
                    float _15235;
                    int2 _15254;
                    int2 _15260;
                    for (int qy = 0; qy < 4; qy += 2)
                    {
                        for (int qx = 0; qx < 4; qx += 2)
                        {
                            int2 qb = base + int2(qx, qy);
                            bool _15154 = (qb.x + 1) < 0;
                            bool _15162;
                            if (!_15154)
                            {
                                _15162 = (qb.y + 1) < 0;
                            }
                            else
                            {
                                _15162 = _15154;
                            }
                            bool _15171;
                            if (!_15162)
                            {
                                _15171 = qb.x >= footSize.x;
                            }
                            else
                            {
                                _15171 = _15162;
                            }
                            bool _15180;
                            if (!_15171)
                            {
                                _15180 = qb.y >= footSize.y;
                            }
                            else
                            {
                                _15180 = _15171;
                            }
                            if (_15180)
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
                                    _15219 = g.x;
                                }
                                else
                                {
                                    if (k == 1)
                                    {
                                        _15227 = g.y;
                                    }
                                    else
                                    {
                                        if (k == 2)
                                        {
                                            _15235 = g.z;
                                        }
                                        else
                                        {
                                            _15235 = g.w;
                                        }
                                        _15227 = _15235;
                                    }
                                    _15219 = _15227;
                                }
                                float stored = _15219;
                                if (stored >= 1.0f)
                                {
                                    continue;
                                }
                                if (k == 0)
                                {
                                    _15254 = int2(0, 1);
                                }
                                else
                                {
                                    if (k == 1)
                                    {
                                        _15260 = int2(1, 1);
                                    }
                                    else
                                    {
                                        bool2 _15266 = (k == 2).xx;
                                        _15260 = int2(_15266.x ? int2(1, 0).x : int2(0, 0).x, _15266.y ? int2(1, 0).y : int2(0, 0).y);
                                    }
                                    _15254 = _15260;
                                }
                                int2 qo = _15254;
                                int2 texel = qb + qo;
                                bool _15276 = any(bool2(texel.x < int2(0, 0).x, texel.y < int2(0, 0).y));
                                bool _15284;
                                if (!_15276)
                                {
                                    _15284 = any(bool2(texel.x >= footSize.x, texel.y >= footSize.y));
                                }
                                else
                                {
                                    _15284 = _15276;
                                }
                                if (_15284)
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
                    float3 param_83 = here;
                    float feet = max(clamp((0.819999992847442626953125f * best_1) + (0.0350000001490116119384765625f * sum), 0.0f, 1.0f), simFootAO(param_83));
                    uint _15344_dummy_parameter;
                    float2 gridSize = float2(int2(spvTextureSize(heightMap, uint(0), _15344_dummy_parameter)));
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
        bool _15386 = onGround > 0.0f;
        bool _15392;
        if (_15386)
        {
            _15392 = ambient_contact.y > 0.0f;
        }
        else
        {
            _15392 = _15386;
        }
        if (_15392)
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
                    bool _15459 = any(bool2(samplePixel_1.x < 0.0f.xx.x, samplePixel_1.y < 0.0f.xx.y));
                    bool _15468;
                    if (!_15459)
                    {
                        _15468 = samplePixel_1.x >= ambient_extent.x;
                    }
                    else
                    {
                        _15468 = _15459;
                    }
                    bool _15477;
                    if (!_15468)
                    {
                        _15477 = samplePixel_1.y >= ambient_extent.y;
                    }
                    else
                    {
                        _15477 = _15468;
                    }
                    if (_15477)
                    {
                        break;
                    }
                    float2 param_84 = samplePixel_1;
                    float4 q = positionAt(param_84);
                    if (q.w > 0.75f)
                    {
                        continue;
                    }
                    float2 param_85 = samplePixel_1;
                    float param_86 = q.z;
                    float rise = riseAt(param_85, param_86);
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
    float2 _15583;
    if (length(nLot.xy) > 0.1500000059604644775390625f)
    {
        _15583 = normalize(nLot.xy);
    }
    else
    {
        _15583 = 0.0f.xx;
    }
    float2 horizN = _15583;
    float gableWall = 0.0f;
    bool _15600 = ((worldSpaceAO && (!onSnow)) && hasVertGrad) && (archWallMatch < 0.9900000095367431640625f);
    bool _15606;
    if (_15600)
    {
        _15606 = centre.w < 0.25f;
    }
    else
    {
        _15606 = _15600;
    }
    bool _15615 = ((_15606 && (onFlatFloor < 0.5f)) && (onDynamicSim < 0.5f)) && (roofSnow < 0.5f);
    bool _15621;
    if (_15615)
    {
        _15621 = ambient_sunLot.w > 0.0f;
    }
    else
    {
        _15621 = _15615;
    }
    bool _15625 = _15621 && (riseHere > 102.0f);
    bool _15632;
    if (_15625)
    {
        float3 param_87 = here;
        _15632 = indoors(param_87) < 0.20000000298023223876953125f;
    }
    else
    {
        _15632 = _15625;
    }
    if (_15632)
    {
        float upAbs = abs(nUp);
        bool _15639 = upAbs < 0.319999992847442626953125f;
        bool _15646;
        if (_15639)
        {
            _15646 = length(nLot.xy) > 0.5f;
        }
        else
        {
            _15646 = _15639;
        }
        if (_15646)
        {
            gableWall = (smoothstep(102.0f, 112.0f, riseHere) * (1.0f - smoothstep(0.180000007152557373046875f, 0.319999992847442626953125f, upAbs))) * (1.0f - archWallMatch);
            if (hasVoxels && (gableWall > 0.001000000047497451305389404296875f))
            {
                float3 param_88 = here;
                int2 param_89 = vSize;
                int param_90 = vHalfH;
                float param_91 = vTopMarginHalf;
                int2 param_92 = vSliceMax;
                float2 param_93 = lotSz;
                float param_94 = 0.1599999964237213134765625f;
                float gHull = dualViewHullSolid(param_88, param_89, param_90, param_91, param_92, param_93, param_94);
                gableWall *= (1.0f - smoothstep(0.180000007152557373046875f, 0.579999983310699462890625f, gHull));
            }
        }
    }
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
        if (gableWall > 0.001000000047497451305389404296875f)
        {
            isVertical = max(isVertical, gableWall * (1.0f - roofCalm));
            nLot = normalize(lerp(nLot, float3(horizN, 0.0f), gableWall.xxx));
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
        float3 param_95 = hereSurf + float3(insideOffset, 0.0f);
        inside = indoors(param_95);
    }
    float2 param_96 = hereSurf.xy;
    float param_97 = hereSurf.z;
    float hereRelZ = hereSurf.z - terrainBaseAt(param_96, param_97);
    float vertSkyLift = 1.0f;
    bool _15836 = ((isVertical > 0.00999999977648258209228515625f) && (!onSnow)) && (onDynamicSim < 0.5f);
    bool _15842;
    if (_15836)
    {
        _15842 = ambient_params.y > 0.001000000047497451305389404296875f;
    }
    else
    {
        _15842 = _15836;
    }
    if (_15842)
    {
        float3 _15852;
        if ((centre.w < 0.25f) && (!worldSpaceAO))
        {
            float2 param_98 = p.xy;
            float param_99 = pSmooth.z / 27.7128124237060546875f;
            bool param_100 = false;
            float2 param_101 = ambient_frame.xy;
            _15852 = lotPoint(param_98, param_99, param_100, param_101);
        }
        else
        {
            _15852 = hereSurf;
        }
        float3 hereWall = _15852;
        float2 param_102 = hereWall.xy;
        float param_103 = hereWall.z;
        float wallRelZ = hereWall.z - terrainBaseAt(param_102, param_103);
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
        float _15952;
        if (worldSpaceAO)
        {
            float3 param_104 = hereWall;
            float2 param_105 = horizN;
            _15952 = wallCornerAO(param_104, param_105);
        }
        else
        {
            _15952 = 0.0f;
        }
        float cornerOcc = _15952;
        float cornerAO = 1.0f - ((0.3400000035762786865234375f * aoStr) * cornerOcc);
        float wallFloorZ = (hereWall.z - wallRelZ) + (storyIdx * 2.9500000476837158203125f);
        float _15980;
        if (hasVoxels && worldSpaceAO)
        {
            float3 param_106 = hereWall;
            float2 param_107 = horizN;
            float param_108 = wallFloorZ;
            int2 param_109 = vSize;
            int param_110 = vHalfH;
            float param_111 = vTopMarginHalf;
            int2 param_112 = vSliceMax;
            float2 param_113 = lotSz;
            _15980 = voxelWallAO(param_106, param_107, param_108, param_109, param_110, param_111, param_112, param_113) * (1.0f - (0.7200000286102294921875f * cornerOcc));
        }
        else
        {
            _15980 = 0.0f;
        }
        float staticWallOcc = _15980;
        float _16008;
        if (worldSpaceAO)
        {
            float3 param_114 = hereWall;
            float2 param_115 = horizN;
            _16008 = simWallProximityAO(param_114, param_115) * (1.0f - (0.64999997615814208984375f * cornerOcc));
        }
        else
        {
            _16008 = 0.0f;
        }
        float simWallOcc = _16008;
        float combinedWallOcc = max(staticWallOcc, simWallOcc);
        float vWallOcc = staticWallOcc + ((combinedWallOcc - staticWallOcc) * 0.5f);
        float vWallAO = 1.0f - ((0.439999997615814208984375f * aoStr) * vWallOcc);
        occlusion = lerp(occlusion, 1.0f, (0.7200000286102294921875f * isVertical) * cornerOcc);
        occlusion = max(((occlusion * baseAO) * cornerAO) * vWallAO, 0.2199999988079071044921875f);
    }
    float isObjectSprite = (((float(centre.w < 0.25f) * (1.0f - onFlatFloor)) * (1.0f - isVertical)) * (1.0f - roofCalm)) * (1.0f - onDynamicSim);
    bool _16076 = ((!onSnow) && (isObjectSprite > 0.00999999977648258209228515625f)) && worldSpaceAO;
    bool _16082;
    if (_16076)
    {
        _16082 = ambient_params.y > 0.001000000047497451305389404296875f;
    }
    else
    {
        _16082 = _16076;
    }
    if (_16082)
    {
        float aoParam = clamp(ambient_params.y, 0.0f, 1.0f);
        uint _16093_dummy_parameter;
        float _16096;
        if (int2(spvTextureSize(objectAoMap, uint(0), _16093_dummy_parameter)).x > 1)
        {
            _16096 = (1.0f - objectAoMap.Load(int3(int2(gl_FragCoord.xy), 0)).x) * isObjectSprite;
        }
        else
        {
            _16096 = 0.0f;
        }
        float creviceOcc = _16096;
        float2 fineScene = (pixel - ambient_view.xy) / max(scale, 0.25f).xx;
        float2 param_116 = fineScene;
        float param_117 = pSmooth.z / 27.7128124237060546875f;
        bool param_118 = false;
        float2 param_119 = ambient_frame.xy;
        float3 hereObj = lotPoint(param_116, param_117, param_118, param_119);
        float2 param_120 = hereObj.xy;
        float param_121 = hereObj.z;
        float hereObjRelZ = hereObj.z - terrainBaseAt(param_120, param_121);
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
            bool _16196;
            if (hasVoxels)
            {
                _16196 = all(bool2(hereObj.xy.x >= 0.0f.xx.x, hereObj.xy.y >= 0.0f.xx.y));
            }
            else
            {
                _16196 = hasVoxels;
            }
            bool _16204;
            if (_16196)
            {
                _16204 = all(bool2(hereObj.xy.x < lotSz.x, hereObj.xy.y < lotSz.y));
            }
            else
            {
                _16204 = _16196;
            }
            if (_16204)
            {
                float2 param_122 = hereObj.xy;
                int param_123 = spriteRow;
                int2 param_124 = vSize;
                float3 selfGround = sampleBakedGroundAO(param_122, param_123, param_124);
                selfBase = clamp((0.23999999463558197021484375f + (selfGround.x * 0.579999983310699462890625f)) + (selfGround.y * 0.36000001430511474609375f), 0.0f, 1.0f);
            }
            float rootFade = 1.0f - smoothstep(0.0199999995529651641845703125f, 0.2599999904632568359375f, storySpriteZ);
            worldSpriteOcc += ((0.25f * selfBase) * rootFade);
        }
        float3 param_125 = hereObj;
        int param_126 = spriteRow;
        float param_127 = storySpriteZ;
        float wallCrevice = spriteWallProximityAO(param_125, param_126, param_127) * (1.0f - smoothstep(2.599999904632568359375f, 2.9500000476837158203125f, storySpriteZ));
        worldSpriteOcc += (0.25f * wallCrevice);
        worldSpriteOcc = clamp(worldSpriteOcc, 0.0f, 0.439999997615814208984375f) * isObjectSprite;
        float combinedObjOcc = 1.0f - ((1.0f - creviceOcc) * (1.0f - (worldSpriteOcc * (1.0f - (0.449999988079071044921875f * creviceOcc)))));
        occlusion = max(occlusion * (1.0f - (aoParam * combinedObjOcc)), 0.2199999988079071044921875f);
    }
    float lit = 1.0f;
    float litColumn = 1.0f;
    float litShell = 1.0f;
    float window = 0.0f;
    bool _16279 = ambient_sunLot.w > 0.0f;
    bool _16285;
    if (_16279)
    {
        _16285 = ambient_params.z > 0.001000000047497451305389404296875f;
    }
    else
    {
        _16285 = _16279;
    }
    bool _16294;
    if (_16285)
    {
        uint _16291_dummy_parameter;
        _16294 = int2(spvTextureSize(sunShadowMap, uint(0), _16291_dummy_parameter)).x > 1;
    }
    else
    {
        _16294 = _16285;
    }
    if (_16294)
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
    float3 _16381;
    if (centre.w > 0.25f)
    {
        _16381 = nSurf;
    }
    else
    {
        _16381 = normalize(lerp(spriteLampNormal, nSurf, onLevel2Floor.xxx));
    }
    float3 lampNormal = _16381;
    float fireGainEst = ambient_lamp.z * lerp(2.349999904632568359375f, 1.14999997615814208984375f, smoothstep(0.3499999940395355224609375f, 1.35000002384185791015625f, ambient_lamp.z));
    bool _16403 = lampCount > 0;
    bool _16416;
    if (_16403)
    {
        bool _16408 = ambient_lamp.z > 0.001000000047497451305389404296875f;
        bool _16415;
        if (!_16408)
        {
            _16415 = ambient_extent.z > 5.5f;
        }
        else
        {
            _16415 = _16408;
        }
        _16416 = _16415;
    }
    else
    {
        _16416 = _16403;
    }
    if (_16416)
    {
        float _16510;
        float _16566;
        float _16607;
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
                _16510 = reach * (1.41999995708465576171875f + (0.07999999821186065673828125f * flicker01));
            }
            else
            {
                _16510 = reach * 1.35000002384185791015625f;
            }
            float lampReach = _16510;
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
                _16566 = clamp((dot(lampNormal, direction_2) * 0.64999997615814208984375f) + 0.3499999940395355224609375f, 0.0f, 1.0f);
            }
            else
            {
                _16566 = clamp((dot(lampNormal, direction_2) * 0.7200000286102294921875f) + 0.2800000011920928955078125f, 0.0f, 1.0f);
            }
            float facing = _16566;
            facing = lerp(facing, 1.0f, nearBulb);
            float rawContrib = ((strength * flicker) * falloff_1) * facing;
            if (rawContrib < 0.00120000005699694156646728515625f)
            {
                continue;
            }
            bool _16602 = ambient_extent.z < 0.5f;
            bool _16618;
            if (_16602)
            {
                if (isFire)
                {
                    _16607 = fireGainEst;
                }
                else
                {
                    _16607 = ambient_lamp.z;
                }
                _16618 = (rawContrib * _16607) < 0.0005000000237487256526947021484375f;
            }
            else
            {
                _16618 = _16602;
            }
            if (_16618)
            {
                continue;
            }
            float3 lampLot = 0.0f.xxx;
            float sameSide = 1.0f;
            if (sides)
            {
                float2 param_128 = lamp.xy;
                float param_129 = lamp.z;
                bool param_130 = false;
                float2 param_131 = ambient_frame.xy;
                lampLot = lotPoint(param_128, param_129, param_130, param_131);
                float3 param_132 = lampLot;
                bool _16642 = indoors(param_132) > 0.25f;
                bool _16662;
                if (_16642)
                {
                    bool _16646 = roofCalm > 0.20000000298023223876953125f;
                    bool _16661;
                    if (!_16646)
                    {
                        bool _16651 = inside < 0.25f;
                        bool _16660;
                        if (_16651)
                        {
                            _16660 = hereSurf.z > (lampLot.z + 1.0f);
                        }
                        else
                        {
                            _16660 = _16651;
                        }
                        _16661 = _16660;
                    }
                    else
                    {
                        _16661 = _16646;
                    }
                    _16662 = _16661;
                }
                else
                {
                    _16662 = _16642;
                }
                if (_16662)
                {
                    continue;
                }
                float3 param_133 = hereSurf;
                float3 param_134 = lampLot;
                float param_135 = onFlatFloor;
                sameSide = lampFloorVis(param_133, param_134, param_135);
                if (sameSide <= 0.00999999977648258209228515625f)
                {
                    continue;
                }
                float3 param_136 = hereSurf;
                float3 param_137 = lampLot;
                float param_138 = onFlatFloor;
                float2 param_139 = horizN;
                sameSide *= lampWallVis(param_136, param_137, param_138, param_139);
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
                float3 param_140 = hereSurf;
                float3 param_141 = lampLot;
                float param_142 = onFlatFloor;
                float param_143 = isVertical;
                float param_144 = nUp;
                float2 param_145 = lerp(horizN, 0.0f.xx, onDynamicSim.xx);
                bool param_146 = isFire;
                float param_147 = onDynamicSim;
                open = lampMarch(param_140, param_141, param_142, param_143, param_144, param_145, param_146, param_147);
            }
            else
            {
                for (int i_2 = 1; i_2 < 16; i_2++)
                {
                    float t_2 = ((float(i_2) - 0.5f) / 16.0f) * _distance_1;
                    bool _16765;
                    if (isFire)
                    {
                        _16765 = (_distance_1 - t_2) < 22.0f;
                    }
                    else
                    {
                        _16765 = isFire;
                    }
                    if (_16765)
                    {
                        continue;
                    }
                    float3 q_1 = pLamp + (direction_2 * t_2);
                    float2 samplePixel_2 = ambient_view.xy + (q_1.xy * scale);
                    bool _16786 = any(bool2(samplePixel_2.x < 0.0f.xx.x, samplePixel_2.y < 0.0f.xx.y));
                    bool _16795;
                    if (!_16786)
                    {
                        _16795 = samplePixel_2.x >= ambient_extent.x;
                    }
                    else
                    {
                        _16795 = _16786;
                    }
                    bool _16804;
                    if (!_16795)
                    {
                        _16804 = samplePixel_2.y >= ambient_extent.y;
                    }
                    else
                    {
                        _16804 = _16795;
                    }
                    if (_16804)
                    {
                        break;
                    }
                    float2 param_148 = samplePixel_2;
                    float4 samplePos_1 = positionAt(param_148);
                    float sampleZ = samplePos_1.z;
                    bool _16817 = samplePos_1.w > 0.25f;
                    bool _16823;
                    if (_16817)
                    {
                        _16823 = samplePos_1.w < 0.75f;
                    }
                    else
                    {
                        _16823 = _16817;
                    }
                    if (_16823)
                    {
                        float2 param_149 = samplePos_1.xy;
                        float param_150 = samplePos_1.z / 27.7128124237060546875f;
                        bool param_151 = true;
                        float2 param_152 = ambient_frame.xy;
                        float3 sampleLot = lotPoint(param_149, param_150, param_151, param_152);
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
    float _16943;
    if (ambient_tone.w >= 0.0f)
    {
        _16943 = clamp(ambient_tone.w, 0.0f, 1.0f);
    }
    else
    {
        _16943 = 0.5f + (0.449999988079071044921875f * lowSun);
    }
    float dayProgress = _16943;
    float param_153 = dayProgress;
    float3 param_154;
    float3 param_155;
    float3 param_156;
    dayPalette(param_153, param_154, param_155, param_156);
    float3 warmSun = param_154;
    float3 coolShade = param_155;
    float3 dayWindowColor = param_156;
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
    float _17044;
    if (runScreenGTAO || hasObjectGTAO)
    {
        _17044 = lerp(1.0f, smoothstep(-0.4199999868869781494140625f, 0.519999980926513671875f, dot(bentNormal, sunViewDir)), 0.4199999868869781494140625f * isObjectSprite);
    }
    else
    {
        _17044 = 1.0f;
    }
    float bentSunOcc = _17044;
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
    bool _17185 = !onSnow;
    bool _17194;
    if (_17185)
    {
        uint _17191_dummy_parameter;
        _17194 = int2(spvTextureSize(sceneColorMap, uint(0), _17191_dummy_parameter)).x > 1;
    }
    else
    {
        _17194 = _17185;
    }
    if (_17194)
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
    float3 _17235;
    if (((!onSnow) && hasSceneAlbedo) && (occlusion < 0.999000012874603271484375f))
    {
        float param_157 = occlusion;
        float3 param_158 = bounceAlbedo;
        _17235 = lerp(occlusion.xxx, multiBounceAO(param_157, param_158), lerp(0.63999998569488525390625f, 0.2599999904632568359375f, isObjectSprite).xxx);
    }
    else
    {
        _17235 = occlusion.xxx;
    }
    float3 mbOcc = _17235;
    bool _17258 = (!onSnow) && worldSpaceAO;
    bool _17264;
    if (_17258)
    {
        _17264 = ambient_params.y > 0.001000000047497451305389404296875f;
    }
    else
    {
        _17264 = _17258;
    }
    float3 _17265;
    if (_17264)
    {
        float3 param_159 = hereSurf;
        float2 param_160 = horizN;
        float2 param_161 = nLot.xy;
        float param_162 = isVertical;
        float param_163 = onFlatFloor;
        float param_164 = onDynamicSim;
        int param_165 = storiesCount;
        _17265 = gatherRoomBounceGI(param_159, param_160, param_161, param_162, param_163, param_164, param_165);
    }
    else
    {
        _17265 = 0.0f.xxx;
    }
    float3 roomBounceGI = _17265;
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
    float _17446;
    if (dayProgress < 0.5f)
    {
        _17446 = smoothstep(0.550000011920928955078125f, 0.800000011920928955078125f, nightFactor) * (1.0f - smoothstep(0.85000002384185791015625f, 0.980000019073486328125f, nightFactor));
    }
    else
    {
        _17446 = smoothstep(0.2800000011920928955078125f, 0.579999983310699462890625f, nightFactor) * (1.0f - smoothstep(0.7200000286102294921875f, 0.959999978542327880859375f, nightFactor));
    }
    float twilight = _17446;
    float3 blueHour = float3(0.863165557384490966796875f, 0.99945485591888427734375f, 1.40832269191741943359375f);
    float lampShare = dot(totalLamps, float3(0.2125999927520751953125f, 0.715200006961822509765625f, 0.072200000286102294921875f)) / ((ambient_lamp.w + dot(totalLamps, float3(0.2125999927520751953125f, 0.715200006961822509765625f, 0.072200000286102294921875f))) + 9.9999997473787516355514526367188e-05f);
    tint = lerp(tint, blueHour, ((((twilight * lerp(1.0f, 0.3499999940395355224609375f, inside)) * ambient_tone.x) * 0.699999988079071044921875f) * (1.0f - lampShare)).xxx);
    float3 moonLit = float3(0.63999998569488525390625f, 0.819999992847442626953125f, 1.37999999523162841796875f);
    float3 moonShade = float3(0.540000021457672119140625f, 0.7200000286102294921875f, 1.440000057220458984375f);
    float3 moon = lerp(moonShade, moonLit, lit.xxx);
    tint = lerp(tint, moon, (((nightFactor * lerp(1.0f, 0.4199999868869781494140625f, inside)) * 0.87999999523162841796875f) * (1.0f - lampShare)).xxx);
    light *= tint;
    bool _17521 = nightFactor > 0.0500000007450580596923828125f;
    bool _17527;
    if (_17521)
    {
        _17527 = ambient_sunLot.w > 0.0f;
    }
    else
    {
        _17527 = _17521;
    }
    bool _17533;
    if (_17527)
    {
        _17533 = centre.w > 0.25f;
    }
    else
    {
        _17533 = _17527;
    }
    if (_17533)
    {
        float3 param_166 = here;
        float param_167 = onGround;
        float2 spill = windowSpillInfo(param_166, param_167);
        float3 spillColor = lerp(float3(1.0f, 0.819999992847442626953125f, 0.579999983310699462890625f), float3(1.0f, 0.3400000035762786865234375f, 0.0500000007450580596923828125f), spill.y.xxx);
        light += (spillColor * (((occlusion * 0.699999988079071044921875f) * nightFactor) * spill.x));
    }
    bool _17561 = ambient_weather.x > 0.60000002384185791015625f;
    bool _17568;
    if (!_17561)
    {
        _17568 = ambient_skyExtra.z > 0.5f;
    }
    else
    {
        _17568 = _17561;
    }
    bool _17574;
    if (_17568)
    {
        _17574 = ambient_skyExtra.y < 0.5f;
    }
    else
    {
        _17574 = _17568;
    }
    if (_17574)
    {
        float lSlot = floor(ambient_weather.z / 7.0f);
        float _17586;
        if (ambient_skyExtra.z > 0.5f)
        {
            _17586 = 0.550000011920928955078125f;
        }
        else
        {
            _17586 = (ambient_weather.x - 0.60000002384185791015625f) * 1.60000002384185791015625f;
        }
        float lChance = _17586;
        float2 param_168 = float2(lSlot, 3.0f);
        float lStrikes = step(hash12(param_168), lChance);
        float2 param_169 = float2(lSlot, 7.0f);
        float lDt = ((ambient_weather.z - (lSlot * 7.0f)) - 1.0f) - (4.0f * hash12(param_169));
        float _17618;
        if (lDt < 0.0f)
        {
            _17618 = 0.0f;
        }
        else
        {
            float _17628;
            if (lDt < 0.180000007152557373046875f)
            {
                _17628 = 0.0f;
            }
            else
            {
                _17628 = 0.699999988079071044921875f * exp((-(lDt - 0.180000007152557373046875f)) * 9.0f);
            }
            _17618 = exp((-lDt) * 10.0f) + _17628;
        }
        float lFlash = _17618;
        lFlash = clamp(lFlash * lStrikes, 0.0f, 1.0f);
        light += ((float3(0.85000002384185791015625f, 0.949999988079071044921875f, 1.25f) * occlusion) * ((lFlash * 0.75f) * lerp(0.550000011920928955078125f, 1.0f, outdoor)));
    }
    float _17661;
    if (ambient_skyExtra.x > 0.5f)
    {
        _17661 = 0.0f;
    }
    else
    {
        _17661 = ambient_weather.y * outdoor;
    }
    float rawWet = _17661;
    float3 param_170 = here;
    float wet = rawWet * architecturalExposure(param_170);
    float standing = 0.0f;
    if (rawWet > 0.0f)
    {
        bool _17684 = centre.w < 0.25f;
        bool _17690;
        if (_17684)
        {
            _17690 = ambient_sunLot.w > 0.0f;
        }
        else
        {
            _17690 = _17684;
        }
        bool _17702;
        if (_17690)
        {
            float2 param_171 = pixel;
            float3 param_172 = p;
            float3 param_173 = here;
            float3 param_174 = nSurf;
            _17702 = isRainRoofPixel(param_171, param_172, param_173, param_174);
        }
        else
        {
            _17702 = _17690;
        }
        bool onRoof = _17702;
        if (onRoof)
        {
            float3 param_175 = here + float3(0.0f, 0.0f, 0.449999988079071044921875f);
            float roofWet = rawWet * architecturalExposure(param_175);
            float2 param_176 = here.xy;
            float2 source = lotSource(param_176);
            float2 a = mul(source, float2x2(float2(0.800000011920928955078125f, 0.60000002384185791015625f), float2(-0.60000002384185791015625f, 0.800000011920928955078125f)));
            float2 b = mul(source, float2x2(float2(0.2800000011920928955078125f, -0.959999978542327880859375f), float2(0.959999978542327880859375f, 0.2800000011920928955078125f)));
            float2 param_177 = (a / 1.89999997615814208984375f.xx) + 5.30000019073486328125f.xx;
            float2 param_178 = (b / 0.85000002384185791015625f.xx) + 19.700000762939453125f.xx;
            float2 param_179 = float2((source.x * 2.599999904632568359375f) + (here.z * 0.4000000059604644775390625f), (source.y * 2.599999904632568359375f) - (here.z * 0.4000000059604644775390625f));
            float roofField = ((0.550000011920928955078125f * smoothNoise(param_177)) + (0.300000011920928955078125f * smoothNoise(param_178))) + (0.1500000059604644775390625f * smoothNoise(param_179));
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
                float2 param_180 = rid + 11.30000019073486328125f.xx;
                float2 param_181 = rid + 23.700000762939453125f.xx;
                float2 rdrop = (rid + 0.25f.xx) + (float2(hash12(param_180), hash12(param_181)) * 0.5f);
                float2 param_182 = rid + 5.099999904632568359375f.xx;
                float rage = frac((ambient_weather.z * (1.10000002384185791015625f + (0.64999997615814208984375f * ambient_weather.x))) + hash12(param_182));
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
                    float2 param_183 = here.xy;
                    float2 source_1 = lotSource(param_183);
                    float2 a_1 = mul(source_1, float2x2(float2(0.800000011920928955078125f, 0.60000002384185791015625f), float2(-0.60000002384185791015625f, 0.800000011920928955078125f)));
                    float2 b_1 = mul(source_1, float2x2(float2(0.2800000011920928955078125f, -0.959999978542327880859375f), float2(0.959999978542327880859375f, 0.2800000011920928955078125f)));
                    float2 c = mul(source_1, float2x2(float2(-0.60000002384185791015625f, 0.800000011920928955078125f), float2(-0.800000011920928955078125f, -0.60000002384185791015625f)));
                    float2 param_184 = a_1 / 2.400000095367431640625f.xx;
                    float2 param_185 = (b_1 / 1.14999997615814208984375f.xx) + 13.0f.xx;
                    float2 param_186 = (c / 0.550000011920928955078125f.xx) + 29.0f.xx;
                    float field = ((0.519999980926513671875f * smoothNoise(param_184)) + (0.3300000131130218505859375f * smoothNoise(param_185))) + (0.1500000059604644775390625f * smoothNoise(param_186));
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
                    standing = clamp((pool * 0.7200000286102294921875f) + (soaked * 0.4799999892711639404296875f), 0.0f, 0.920000016689300537109375f);
                    if (ambient_weather.x <= 0.0f)
                    {
                        light *= (1.0f + (((0.039999999105930328369140625f * soaked) * (1.0f - smoothstep(0.20000000298023223876953125f, 0.60000002384185791015625f, ambient_weather.w))) * (1.0f - clamp(ambient_clouds.x, 0.0f, 1.0f))));
                    }
                }
            }
        }
    }
    float mode = ambient_extent.z;
    if (mode > 16.5f)
    {
        float4 built_1 = builtSurfaceMap.Load(int3(int2(pixel), 0));
        float4 _18088;
        if (built_1.w > 0.100000001490116119384765625f)
        {
            _18088 = float4(built_1.xyz, 1.0f);
        }
        else
        {
            _18088 = float4(0.119999997317790985107421875f, 0.119999997317790985107421875f, 0.119999997317790985107421875f, 1.0f);
        }
        color = _18088;
        return;
    }
    if (mode > 14.5f)
    {
        float3 param_187 = hereSurf;
        float2 param_188 = horizN;
        float2 param_189 = nLot.xy;
        float param_190 = isVertical;
        float param_191 = onFlatFloor;
        float param_192 = onDynamicSim;
        int param_193 = storiesCount;
        float3 dbgGI = gatherRoomBounceGI(param_187, param_188, param_189, param_190, param_191, param_192, param_193);
        color = float4(clamp((dbgGI * 1.7999999523162841796875f) + ((mbOcc - occlusion.xxx) * 1.39999997615814208984375f), 0.0f.xxx, 1.0f.xxx), 1.0f);
        return;
    }
    if (mode > 13.5f)
    {
        uint _18147_dummy_parameter;
        int2 oSize = int2(spvTextureSize(voxelMap, uint(0), _18147_dummy_parameter));
        float2 lotSz_1 = max(ambient_drift.zw, 1.0f.xx);
        float gDepth = groundMap.Sample(_groundMap_sampler, pixel / ambient_extent.xy).x;
        float3 _18165;
        if (gDepth < 0.99989998340606689453125f)
        {
            float2 param_194 = p.xy;
            float param_195 = (0.62000000476837158203125f - gDepth) / 0.0030000000260770320892333984375f;
            bool param_196 = true;
            float2 param_197 = ambient_frame.xy;
            _18165 = lotPoint(param_194, param_195, param_196, param_197);
        }
        else
        {
            _18165 = here;
        }
        float3 rayBase = _18165;
        bool _18188 = frac(rayBase.x) < 0.039999999105930328369140625f;
        bool _18196;
        if (!_18188)
        {
            _18196 = frac(rayBase.y) < 0.039999999105930328369140625f;
        }
        else
        {
            _18196 = _18188;
        }
        float gridLine = _18196 ? 1.14999997615814208984375f : 1.0f;
        float3 litGround = float3(0.4600000083446502685546875f, 0.5f, 0.439999997615814208984375f) * gridLine;
        float3 shadowGround = float3(0.0599999986588954925537109375f, 0.07999999821186065673828125f, 0.14000000059604644775390625f) * gridLine;
        float3 baseCol_1 = lerp(shadowGround, litGround, clamp(lit, 0.0f, 1.0f).xxx);
        bool _18215 = oSize.x > 1;
        bool _18221;
        if (_18215)
        {
            _18221 = ambient_shadowView.w > 0.5f;
        }
        else
        {
            _18221 = _18215;
        }
        if (_18221)
        {
            uint _18227_dummy_parameter;
            float2 wSize_1 = float2(int2(spvTextureSize(worldDepthMap, uint(0), _18227_dummy_parameter)));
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
                    float3 param_198 = q_2;
                    int2 param_199 = oSize;
                    float2 param_200 = lotSz_1;
                    float2 param_201 = 0.0f.xx;
                    float param_202 = 0.0f;
                    float oOcc = dualViewHullAt(param_198, param_199, param_200, param_201, param_202);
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
                bool3 _18355 = hit.xxx;
                color = float4(float3(_18355.x ? hitCol.x : float3(0.85000002384185791015625f, 0.20000000298023223876953125f, 0.449999988079071044921875f).x, _18355.y ? hitCol.y : float3(0.85000002384185791015625f, 0.20000000298023223876953125f, 0.449999988079071044921875f).y, _18355.z ? hitCol.z : float3(0.85000002384185791015625f, 0.20000000298023223876953125f, 0.449999988079071044921875f).z), 1.0f);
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
        float3 param_203 = here;
        float param_204 = onGround;
        float3 param_205 = here;
        color = float4(0.0f, windowSpill(param_203, param_204), lampNear(param_205), 1.0f);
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
        int2 param_206 = dbgCell;
        float param_207 = here.z;
        float param_208 = here.z;
        float param_209 = 0.1500000059604644775390625f;
        int dbgRow = storyRowAt(param_206, param_207, param_208, param_209);
        int2 param_210 = dbgCell;
        int param_211 = 0;
        int param_212 = dbgRow;
        int cellMask = maskCatAt(param_210, param_211, param_212);
        int2 param_213 = dbgCell;
        int param_214 = 4;
        int param_215 = dbgRow;
        color = float4(window, (((cellMask & 1) | (maskCatAt(param_213, param_214, param_215) & 192)) != 0) ? 0.60000002384185791015625f : 0.0f, inside * 0.5f, 1.0f);
        return;
    }
    if (mode > 9.5f)
    {
        color = float4(litColumn, lit, litShell, 1.0f);
        return;
    }
    if (mode > 8.5f)
    {
        uint _18463_dummy_parameter;
        float2 gridSize_1 = float2(int2(spvTextureSize(heightMap, uint(0), _18463_dummy_parameter)));
        float top = (0.5f - heightMap.Sample(_heightMap_sampler, ((here.xy + ambient_frame.w.xx) * ambient_frame.z) / gridSize_1).x) * 128.0f;
        color = float4(clamp(top / 6.0f, 0.0f, 1.0f), frac(top), float(top < (-16.0f)), 1.0f);
        return;
    }
    if (mode > 7.5f)
    {
        float depth = depthMap.Load(int3(int2(pixel), 0)).x;
        float ground = groundMap.Load(int3(int2(pixel), 0)).x;
        float _18514;
        if (depth < 1.0f)
        {
            _18514 = (0.62000000476837158203125f - depth) / 0.0030000000260770320892333984375f;
        }
        else
        {
            _18514 = ((0.62000000476837158203125f - ground) / 0.0030000000260770320892333984375f) + ambient_view.w;
        }
        float key_1 = _18514;
        float2 param_216 = p.xy;
        float param_217 = key_1;
        bool param_218 = depth >= 1.0f;
        float2 param_219 = ambient_frame.xy;
        float3 lot = lotPoint(param_216, param_217, param_218, param_219);
        float2 grid = step(0.89999997615814208984375f.xx, frac(lot.xy));
        color = float4(grid, step(0.5f, frac(lot.z)), 1.0f);
        float4 _18556 = color;
        float3 param_220 = lot;
        float3 _18564 = lerp(_18556.xyz, float3(1.0f, 0.800000011920928955078125f, 0.20000000298023223876953125f), (0.60000002384185791015625f * indoors(param_220)).xxx);
        color.x = _18564.x;
        color.y = _18564.y;
        color.z = _18564.z;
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
        float _18617;
        if ((centre.w < 0.25f) && (ground_1 < 1.0f))
        {
            _18617 = ((0.62000000476837158203125f - depthMap.Load(int3(int2(pixel), 0)).x) - (0.62000000476837158203125f - ground_1)) / 0.0030000000260770320892333984375f;
        }
        else
        {
            _18617 = 0.0f;
        }
        float difference = _18617;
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
