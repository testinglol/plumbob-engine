static const float _10858[5] = { 0.0625f, 0.25f, 0.375f, 0.25f, 0.0625f };
static const float _10952[3] = { -8.5f, -3.5f, 2.0f };
static const float3 _11301[8] = { float3(0.2199999988079071044921875f, -0.100000001490116119384765625f, 0.039999999105930328369140625f), float3(0.23000000417232513427734375f, 0.100000001490116119384765625f, 0.039999999105930328369140625f), float3(0.25f, 0.0f, 0.14000000059604644775390625f), float3(0.319999992847442626953125f, 0.0f, 0.07999999821186065673828125f), float3(0.2800000011920928955078125f, 0.0f, 0.3400000035762786865234375f), float3(0.449999988079071044921875f, 0.0f, 0.5f), float3(0.300000011920928955078125f, -0.14000000059604644775390625f, -0.2199999988079071044921875f), float3(0.300000011920928955078125f, 0.14000000059604644775390625f, -0.2199999988079071044921875f) };
static const float _11398[8] = { 1.0f, 1.0f, 0.85000002384185791015625f, 0.60000002384185791015625f, 0.7200000286102294921875f, 0.5f, 0.62000000476837158203125f, 0.62000000476837158203125f };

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
        bool _12186 = (hMax < 1.0f) && (vMax < 1.0f);
        bool _12195;
        if (_12186)
        {
            _12195 = abs(dL2 - dR2) < 0.00179999996908009052276611328125f;
        }
        else
        {
            _12195 = _12186;
        }
        bool _12203;
        if (_12195)
        {
            _12203 = abs(dU2 - dD2) < 0.00179999996908009052276611328125f;
        }
        else
        {
            _12203 = _12195;
        }
        if (_12203)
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
    bool _12285 = bridge < 1.0f;
    bool _12293;
    if (_12285)
    {
        _12293 = (rawDepth - bridge) > 0.000349999987520277500152587890625f;
    }
    else
    {
        _12293 = _12285;
    }
    return _12293 ? bridge : rawDepth;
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
    float _740;
    if (ground < 1.0f)
    {
        _740 = (((0.62000000476837158203125f - ground) / 0.0030000000260770320892333984375f) + ambient_view.w) * 27.7128124237060546875f;
    }
    else
    {
        _740 = -100000.0f;
    }
    return _740;
}

float terrainBaseClamped(float2 _point, float fallback)
{
    float2 size = ambient_drift.zw;
    bool _1692 = size.x <= 0.0f;
    bool _1699;
    if (!_1692)
    {
        _1699 = size.y <= 0.0f;
    }
    else
    {
        _1699 = _1692;
    }
    if (_1699)
    {
        return fallback;
    }
    int orientation = int(ambient_clouds.z + 0.5f);
    float2 _1712;
    if (orientation == 1)
    {
        _1712 = float2(_point.y, size.y - _point.x);
    }
    else
    {
        float2 _1726;
        if (orientation == 2)
        {
            _1726 = size - _point;
        }
        else
        {
            float2 _1735;
            if (orientation == 3)
            {
                _1735 = float2(size.x - _point.y, _point.x);
            }
            else
            {
                _1735 = _point;
            }
            _1726 = _1735;
        }
        _1712 = _1726;
    }
    float2 source = _1712;
    uint _1754_dummy_parameter;
    int2 mapSize = int2(spvTextureSize(overheadMap, uint(0), _1754_dummy_parameter));
    bool _1761 = mapSize.y >= (mapSize.x * 2);
    bool _1767;
    if (_1761)
    {
        _1767 = mapSize.x > 1;
    }
    else
    {
        _1767 = _1761;
    }
    int2 _1768;
    if (_1767)
    {
        _1768 = int2(mapSize.x, mapSize.x);
    }
    else
    {
        _1768 = mapSize;
    }
    int2 baseSize = _1768;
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
    float2 _1557;
    if (orientation == 1)
    {
        _1557 = float2(_point.y, size.y - _point.x);
    }
    else
    {
        float2 _1571;
        if (orientation == 2)
        {
            _1571 = size - _point;
        }
        else
        {
            float2 _1580;
            if (orientation == 3)
            {
                _1580 = float2(size.x - _point.y, _point.x);
            }
            else
            {
                _1580 = _point;
            }
            _1571 = _1580;
        }
        _1557 = _1571;
    }
    float2 source = _1557;
    bool _1598 = any(bool2(source.x < 0.0f.xx.x, source.y < 0.0f.xx.y));
    bool _1606;
    if (!_1598)
    {
        _1606 = any(bool2(source.x >= size.x, source.y >= size.y));
    }
    else
    {
        _1606 = _1598;
    }
    if (_1606)
    {
        return fallback;
    }
    uint _1614_dummy_parameter;
    int2 mapSize = int2(spvTextureSize(overheadMap, uint(0), _1614_dummy_parameter));
    bool _1621 = mapSize.y >= (mapSize.x * 2);
    bool _1627;
    if (_1621)
    {
        _1627 = mapSize.x > 1;
    }
    else
    {
        _1627 = _1621;
    }
    int2 _1628;
    if (_1627)
    {
        _1628 = int2(mapSize.x, mapSize.x);
    }
    else
    {
        _1628 = mapSize;
    }
    int2 baseSize = _1628;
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
    float _1867;
    if (slope > 0.100000001490116119384765625f)
    {
        _1867 = max(0.0f, (z - ground) / ((slope * 4.0f) / 3.0f));
    }
    else
    {
        _1867 = 0.0f;
    }
    return _1867;
}

int indoorBandH(int2 size)
{
    if (size.x <= 1)
    {
        return max(1, (size.y / 10));
    }
    int orient = int(ambient_clouds.z + 0.5f);
    int _775;
    if ((orient & 1) == 0)
    {
        _775 = int(ambient_drift.w + 0.5f);
    }
    else
    {
        _775 = int(ambient_drift.z + 0.5f);
    }
    int hTiles = _775;
    int margin = int(ambient_frame.w + 0.5f);
    int _796;
    if (hTiles > 0)
    {
        _796 = hTiles + (2 * margin);
    }
    else
    {
        _796 = size.x;
    }
    return _796;
}

int indoorStories()
{
    uint _814_dummy_parameter;
    int2 size = int2(spvTextureSize(indoorMap, uint(0), _814_dummy_parameter));
    int2 param = size;
    int bandH = indoorBandH(param);
    return max(1, (size.y / max(1, (5 * bandH))));
}

int maskCatFast(int2 at, int cat, int row, int2 size, int bandH, int stories)
{
    bool _905 = (row < 0) || (row >= stories);
    bool _912;
    if (!_905)
    {
        _912 = at.x < 0;
    }
    else
    {
        _912 = _905;
    }
    bool _919;
    if (!_912)
    {
        _919 = at.y < 0;
    }
    else
    {
        _919 = _912;
    }
    bool _928;
    if (!_919)
    {
        _928 = at.x >= size.x;
    }
    else
    {
        _928 = _919;
    }
    bool _936;
    if (!_928)
    {
        _936 = at.y >= bandH;
    }
    else
    {
        _936 = _928;
    }
    if (_936)
    {
        return 0;
    }
    int band = (cat * stories) + row;
    bool _947 = band < 0;
    bool _958;
    if (!_947)
    {
        _958 = ((band + 1) * bandH) > size.y;
    }
    else
    {
        _958 = _947;
    }
    if (_958)
    {
        return 0;
    }
    return int((indoorMap.Load(int3(int2(at.x, at.y + (band * bandH)), 0)).x * 255.0f) + 0.5f);
}

int maskCatAt(int2 at, int cat, int row)
{
    uint _983_dummy_parameter;
    int2 size = int2(spvTextureSize(indoorMap, uint(0), _983_dummy_parameter));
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
    float _1020;
    if (code == 0)
    {
        _1020 = fallback;
    }
    else
    {
        _1020 = (ambient_contact.w + (float(row) * 2.9500000476837158203125f)) + (float(code - 1) / 8.0f);
    }
    return _1020;
}

float matchArchWall(float3 rawHere, float2 sceneXY, float rawKey, float nSurfX, out float3 outWallPos, out float2 outWallN)
{
    outWallPos = rawHere;
    outWallN = 0.0f.xx;
    uint _8864_dummy_parameter;
    int2 mSize = int2(spvTextureSize(indoorMap, uint(0), _8864_dummy_parameter));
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
    float _9000;
    int _9048;
    int _9055;
    int _9077;
    float _9098;
    float _9214;
    float _9235;
    float2 _9255;
    float2 _9262;
    float2 _9273;
    float2 _9289;
    float2 _9300;
    float2 _9307;
    bool _9461;
    float _9621;
    for (int cy = 0; cy <= 1; cy++)
    {
        for (int cx = 0; cx <= 1; cx++)
        {
            int2 cell = baseCell + int2(cx, cy);
            bool _8957 = cell.x < 0;
            bool _8964;
            if (!_8957)
            {
                _8964 = cell.y < 0;
            }
            else
            {
                _8964 = _8957;
            }
            bool _8973;
            if (!_8964)
            {
                _8973 = cell.x >= mSize.x;
            }
            else
            {
                _8973 = _8964;
            }
            bool _8981;
            if (!_8973)
            {
                _8981 = cell.y >= bandH;
            }
            else
            {
                _8981 = _8973;
            }
            if (_8981)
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
                _9000 = terrainBaseAt(param_11, param_12);
            }
            else
            {
                _9000 = ambient_contact.w + (float(baseCode - 1) / 8.0f);
            }
            float base0 = _9000;
            int rBase = clamp(int(floor((shifted.z - base0) / 2.9500000476837158203125f)), 0, stories - 1);
            int wBits = 0;
            for (int rOff = 0; rOff <= 2; rOff++)
            {
                if (rOff == 0)
                {
                    _9048 = rBase;
                }
                else
                {
                    if (rOff == 1)
                    {
                        _9055 = rBase - 1;
                    }
                    else
                    {
                        _9055 = rBase + 1;
                    }
                    _9048 = _9055;
                }
                int r = _9048;
                if ((r < 0) || (r >= stories))
                {
                    continue;
                }
                if (r == 0)
                {
                    _9077 = baseCode;
                }
                else
                {
                    int2 param_13 = cell;
                    int param_14 = 1;
                    int param_15 = r;
                    int2 param_16 = mSize;
                    int param_17 = bandH;
                    int param_18 = stories;
                    _9077 = maskCatFast(param_13, param_14, param_15, param_16, param_17, param_18);
                }
                int rowCode = _9077;
                if (rowCode == 0)
                {
                    _9098 = base0 + (float(r) * 2.9500000476837158203125f);
                }
                else
                {
                    _9098 = (ambient_contact.w + (float(r) * 2.9500000476837158203125f)) + (float(rowCode - 1) / 8.0f);
                }
                float floorZ = _9098;
                bool _9123 = shifted.z < (floorZ - 0.1599999964237213134765625f);
                bool _9133;
                if (!_9123)
                {
                    _9133 = shifted.z > ((floorZ + 2.9500000476837158203125f) + 0.07999999821186065673828125f);
                }
                else
                {
                    _9133 = _9123;
                }
                if (_9133)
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
                bool2 _9209 = (d <= 1).xx;
                float2 wn = float2(_9209.x ? float2(1.0f, 0.0f).x : float2(0.0f, 1.0f).x, _9209.y ? float2(1.0f, 0.0f).y : float2(0.0f, 1.0f).y);
                if (d <= 1)
                {
                    _9214 = clamp(atS.y - cMin.y, -0.20000000298023223876953125f, 1.0f);
                }
                else
                {
                    _9214 = clamp(atS.x - cMin.x, -0.20000000298023223876953125f, 1.0f);
                }
                float pS = _9214;
                if (d <= 1)
                {
                    _9235 = clamp(atR.y - cMin.y, -0.20000000298023223876953125f, 1.0f);
                }
                else
                {
                    _9235 = clamp(atR.x - cMin.x, -0.20000000298023223876953125f, 1.0f);
                }
                float pR = _9235;
                if (d == 0)
                {
                    _9255 = cMin;
                }
                else
                {
                    if (d == 1)
                    {
                        _9262 = float2(cMax.x, cMin.y);
                    }
                    else
                    {
                        if (d == 2)
                        {
                            _9273 = cMin;
                        }
                        else
                        {
                            _9273 = float2(cMin.x, cMax.y);
                        }
                        _9262 = _9273;
                    }
                    _9255 = _9262;
                }
                float2 segA = _9255;
                if (d == 0)
                {
                    _9289 = float2(cMin.x, cMax.y);
                }
                else
                {
                    if (d == 1)
                    {
                        _9300 = cMax;
                    }
                    else
                    {
                        if (d == 2)
                        {
                            _9307 = float2(cMax.x, cMin.y);
                        }
                        else
                        {
                            _9307 = cMax;
                        }
                        _9300 = _9307;
                    }
                    _9289 = _9300;
                }
                float2 segB = _9289;
                float2 clS = lerp(segA, segB, pS.xx);
                float2 clR = lerp(segA, segB, pR.xx);
                float dS = length(atS - clS);
                float dR = length(atR - clR);
                bool useR = (dot(atR - clR, wn) >= (-0.0199999995529651641845703125f)) && (dR < dS);
                float dist = useR ? dR : dS;
                float w = 1.0f - smoothstep(0.07999999821186065673828125f, 0.1599999964237213134765625f, dist);
                if (w > 0.0f)
                {
                    bool2 _9371 = useR.xx;
                    float2 closest = float2(_9371.x ? clR.x : clS.x, _9371.y ? clR.y : clS.y);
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
                            _9461 = (column > 0.0f) || (column < (-1.0f));
                        }
                        else
                        {
                            _9461 = (column < 0.0f) || (column > 1.0f);
                        }
                        bestOverhangs = _9461;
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
                    bool2 _9578 = useR_1.xx;
                    float2 closest_1 = float2(_9578.x ? clR_1.x : clS_1.x, _9578.y ? clR_1.y : clS_1.y);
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
                        _9621 = (camDelta_1 < (-0.20000000298023223876953125f)) ? 0.449999988079071044921875f : 0.14000000059604644775390625f;
                    }
                    else
                    {
                        _9621 = 0.0f;
                    }
                    float endPen_1 = _9621;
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
                    bool2 _9759 = useR_2.xx;
                    float2 closest_2 = float2(_9759.x ? clR_2.x : clS_2.x, _9759.y ? clR_2.y : clS_2.y);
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
    bool _3640 = any(bool2(op0.x < 0.0f.xx.x, op0.y < 0.0f.xx.y));
    bool _3650;
    if (!_3640)
    {
        _3650 = op0.x >= float(oSize.x);
    }
    else
    {
        _3650 = _3640;
    }
    bool _3659;
    if (!_3650)
    {
        _3659 = op0.y >= float(halfH);
    }
    else
    {
        _3659 = _3650;
    }
    if (_3659)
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
    bool _3723 = any(bool2(op1.x < 0.0f.xx.x, op1.y < 0.0f.xx.y));
    bool _3733;
    if (!_3723)
    {
        _3733 = op1.x >= float(oSize.x);
    }
    else
    {
        _3733 = _3723;
    }
    bool _3742;
    if (!_3733)
    {
        _3742 = op1.y >= float(halfH);
    }
    else
    {
        _3742 = _3733;
    }
    if (_3742)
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
    uint _1044_dummy_parameter;
    int2 mSize = int2(spvTextureSize(indoorMap, uint(0), _1044_dummy_parameter));
    int2 param = mSize;
    int bandH = indoorBandH(param);
    int stories = max(1, (mSize.y / max(1, (5 * bandH))));
    float2 cell = (lot.xy + ambient_frame.w.xx) - 0.5f.xx;
    int2 base = int2(floor(cell));
    float2 f = clamp(((frac(cell) - 0.5f.xx) / 0.20000000298023223876953125f.xx) + 0.5f.xx, 0.0f.xx, 1.0f.xx);
    float sum = 0.0f;
    float _1097;
    float _1110;
    float2 _1231;
    float2 _1239;
    for (int i = 0; i < 4; i++)
    {
        if ((i & 1) == 1)
        {
            _1097 = f.x;
        }
        else
        {
            _1097 = 1.0f - f.x;
        }
        if ((i >> 1) == 1)
        {
            _1110 = f.y;
        }
        else
        {
            _1110 = 1.0f - f.y;
        }
        float weight = _1097 * _1110;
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
            _1231 = float2(1.0f, -1.0f);
        }
        else
        {
            if (part == 2)
            {
                _1239 = float2(-1.0f, 1.0f);
            }
            else
            {
                bool2 _1249 = (part == 3).xx;
                _1239 = float2(_1249.x ? (-1.0f).xx.x : 1.0f.xx.x, _1249.y ? (-1.0f).xx.y : 1.0f.xx.y);
            }
            _1231 = _1239;
        }
        float2 toward = _1231;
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
    float2 _2408;
    if (part == 1)
    {
        _2408 = float2(1.0f, -1.0f);
    }
    else
    {
        float2 _2414;
        if (part == 2)
        {
            _2414 = float2(-1.0f, 1.0f);
        }
        else
        {
            bool2 _2420 = (part == 3).xx;
            _2414 = float2(_2420.x ? (-1.0f).xx.x : 1.0f.xx.x, _2420.y ? (-1.0f).xx.y : 1.0f.xx.y);
        }
        _2408 = _2414;
    }
    float2 toward = _2408;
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
    uint _8252_dummy_parameter;
    float2 gridSize = float2(int2(spvTextureSize(heightMap, uint(0), _8252_dummy_parameter)));
    float occ = 0.0f;
    float _8266;
    float _8274;
    float _8283;
    int2 _8381;
    int2 _8387;
    float2 _8400;
    float2 _8409;
    float2 _8418;
    float2 _8459;
    float2 _8468;
    float2 _8477;
    for (int d = 0; d < 4; d++)
    {
        if (d == 0)
        {
            _8266 = u.x;
        }
        else
        {
            if (d == 1)
            {
                _8274 = 1.0f - u.x;
            }
            else
            {
                if (d == 2)
                {
                    _8283 = u.y;
                }
                else
                {
                    _8283 = 1.0f - u.y;
                }
                _8274 = _8283;
            }
            _8266 = _8274;
        }
        float dist = _8266;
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
                _8381 = int2(-1, 0);
            }
            else
            {
                if (d == 1)
                {
                    _8387 = int2(1, 0);
                }
                else
                {
                    bool2 _8393 = (d == 2).xx;
                    _8387 = int2(_8393.x ? int2(0, -1).x : int2(0, 1).x, _8393.y ? int2(0, -1).y : int2(0, 1).y);
                }
                _8381 = _8387;
            }
            int2 _step = _8381;
            if (d == 0)
            {
                _8400 = float2(0.9900000095367431640625f, u.y);
            }
            else
            {
                if (d == 1)
                {
                    _8409 = float2(0.00999999977648258209228515625f, u.y);
                }
                else
                {
                    if (d == 2)
                    {
                        _8418 = float2(u.x, 0.9900000095367431640625f);
                    }
                    else
                    {
                        _8418 = float2(u.x, 0.00999999977648258209228515625f);
                    }
                    _8409 = _8418;
                }
                _8400 = _8409;
            }
            float2 nbrU = _8400;
            int2 param_13 = cell + _step;
            int param_14 = row;
            float2 param_15 = nbrU;
            int rNbr = effectiveRoomAt(param_13, param_14, param_15);
            bool _8443 = rHere == rNbr;
            bool _8452;
            if (!_8443)
            {
                _8452 = (rHere == 0) && (rNbr == 0);
            }
            else
            {
                _8452 = _8443;
            }
            if (_8452)
            {
                continue;
            }
            if (d == 0)
            {
                _8459 = float2(0.0f, u.y);
            }
            else
            {
                if (d == 1)
                {
                    _8468 = float2(1.0f, u.y);
                }
                else
                {
                    if (d == 2)
                    {
                        _8477 = float2(u.x, 0.0f);
                    }
                    else
                    {
                        _8477 = float2(u.x, 1.0f);
                    }
                    _8468 = _8477;
                }
                _8459 = _8468;
            }
            float2 edgeLocal = _8459;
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
                float _8755;
                if (part <= 2)
                {
                    _8755 = abs(u.x - u.y) * 0.707106769084930419921875f;
                }
                else
                {
                    _8755 = abs((u.x + u.y) - 1.0f) * 0.707106769084930419921875f;
                }
                float dist_5 = _8755;
                if (dist_5 < 0.560000002384185791015625f)
                {
                    float2 _8782;
                    if (part <= 2)
                    {
                        _8782 = (0.5f * (u.x + u.y)).xx;
                    }
                    else
                    {
                        _8782 = float2(0.5f * ((u.x - u.y) + 1.0f), 0.5f * ((u.y - u.x) + 1.0f));
                    }
                    float2 edgeLocal_1 = _8782;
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
    bool _10540 = p.x < (-0.5f);
    bool _10547;
    if (!_10540)
    {
        _10547 = p.y < (-0.5f);
    }
    else
    {
        _10547 = _10540;
    }
    bool _10556;
    if (!_10547)
    {
        _10556 = p.x >= float(aoSize);
    }
    else
    {
        _10556 = _10547;
    }
    bool _10565;
    if (!_10556)
    {
        _10565 = p.y >= float(aoSize);
    }
    else
    {
        _10565 = _10556;
    }
    if (_10565)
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
    uint _3391_dummy_parameter;
    float2 wSize = float2(int2(spvTextureSize(worldDepthMap, uint(0), _3391_dummy_parameter)));
    float2 wp = ambient_shadowView.xy + (scene * ambient_shadowView.z);
    bool _3405 = any(bool2(wp.x < 0.5f.xx.x, wp.y < 0.5f.xx.y));
    bool _3415;
    if (!_3405)
    {
        float2 _3412 = wSize - 0.5f.xx;
        _3415 = any(bool2(wp.x >= _3412.x, wp.y >= _3412.y));
    }
    else
    {
        _3415 = _3405;
    }
    if (_3415)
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
    bool _10734 = wpC.x < (ambient_dynShadowBounds.x - 8.0f);
    bool _10744;
    if (!_10734)
    {
        _10744 = wpC.y < (ambient_dynShadowBounds.y - 8.0f);
    }
    else
    {
        _10744 = _10734;
    }
    bool _10754;
    if (!_10744)
    {
        _10754 = wpC.x > (ambient_dynShadowBounds.z + 8.0f);
    }
    else
    {
        _10754 = _10744;
    }
    bool _10764;
    if (!_10754)
    {
        _10764 = wpC.y > (ambient_dynShadowBounds.w + 8.0f);
    }
    else
    {
        _10764 = _10754;
    }
    if (_10764)
    {
        return 0.0f;
    }
    uint _10771_dummy_parameter;
    float2 wSize = float2(int2(spvTextureSize(worldDepthMap, uint(0), _10771_dummy_parameter)));
    bool _10776 = any(bool2(wpC.x < 8.0f.xx.x, wpC.y < 8.0f.xx.y));
    bool _10786;
    if (!_10776)
    {
        float2 _10783 = wSize - 8.0f.xx;
        _10786 = any(bool2(wpC.x >= _10783.x, wpC.y >= _10783.y));
    }
    else
    {
        _10786 = _10776;
    }
    if (_10786)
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
        float wy = _10858[iy + 2];
        for (int ix = -2; ix <= 2; ix++)
        {
            float3 q = float3(here.xy + (float2(float(ix), float(iy)) * 0.034000001847743988037109375f), here.z + 0.054999999701976776123046875f);
            float3 param = q;
            float param_1 = 0.100000001490116119384765625f;
            acc += (dynamicSimOccAt(param, param_1) * (_10858[ix + 2] * wy));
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
        float sy = ambient_view.y + ((snapScene.y + _10952[r]) * scale);
        bool _10963 = sy < 0.0f;
        bool _10972;
        if (!_10963)
        {
            _10972 = sy > float(limit.y);
        }
        else
        {
            _10972 = _10963;
        }
        if (_10972)
        {
            continue;
        }
        int iy = int(floor(sy));
        for (int c = -6; c <= 6; c++)
        {
            float sx = ambient_view.x + ((snapScene.x + (float(c) * 2.5f)) * scale);
            bool _11002 = sx < 0.0f;
            bool _11011;
            if (!_11002)
            {
                _11011 = sx > float(limit.x);
            }
            else
            {
                _11011 = _11002;
            }
            if (_11011)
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
    int2 _10107;
    int2 _10113;
    float2 _10140;
    float2 _10147;
    float2 _10158;
    float2 _10174;
    float2 _10185;
    float2 _10192;
    float2 _10226;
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
                    _10107 = int2(-1, 0);
                }
                else
                {
                    if (d == 1)
                    {
                        _10113 = int2(1, 0);
                    }
                    else
                    {
                        bool2 _10119 = (d == 2).xx;
                        _10113 = int2(_10119.x ? int2(0, -1).x : int2(0, 1).x, _10119.y ? int2(0, -1).y : int2(0, 1).y);
                    }
                    _10107 = _10113;
                }
                int2 _step = _10107;
                float perpWeight = 1.0f - smoothstep(0.7599999904632568359375f, 0.949999988079071044921875f, -dot(float2(_step), horizN));
                if (perpWeight <= 0.001000000047497451305389404296875f)
                {
                    continue;
                }
                if (d == 0)
                {
                    _10140 = cMin;
                }
                else
                {
                    if (d == 1)
                    {
                        _10147 = float2(cMax.x, cMin.y);
                    }
                    else
                    {
                        if (d == 2)
                        {
                            _10158 = cMin;
                        }
                        else
                        {
                            _10158 = float2(cMin.x, cMax.y);
                        }
                        _10147 = _10158;
                    }
                    _10140 = _10147;
                }
                float2 segA = _10140;
                if (d == 0)
                {
                    _10174 = float2(cMin.x, cMax.y);
                }
                else
                {
                    if (d == 1)
                    {
                        _10185 = cMax;
                    }
                    else
                    {
                        if (d == 2)
                        {
                            _10192 = float2(cMax.x, cMin.y);
                        }
                        else
                        {
                            _10192 = cMax;
                        }
                        _10185 = _10192;
                    }
                    _10174 = _10185;
                }
                float2 segB = _10174;
                float frontHemi = smoothstep(0.14000000059604644775390625f, 0.449999988079071044921875f, max(dot(segA - planePos, horizN), dot(segB - planePos, horizN)));
                if (frontHemi <= 0.001000000047497451305389404296875f)
                {
                    continue;
                }
                if (d <= 1)
                {
                    _10226 = float2(segA.x, clamp(at.y, cMin.y, cMax.y));
                }
                else
                {
                    _10226 = float2(clamp(at.x, cMin.x, cMax.x), segA.y);
                }
                float2 closest = _10226;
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
    float _3034;
    if (f00 == 0)
    {
        _3034 = 0.0f;
    }
    else
    {
        _3034 = smoothstep(-pad, 0.039999999105930328369140625f, ((float(f00) / 256.0f) - 16.0f) - key) * smoothstep(-pad, 0.039999999105930328369140625f, key - ((float((r00.z * 256) + r00.w) / 256.0f) - 16.0f));
    }
    float v00 = _3034;
    float _3067;
    if (f10 == 0)
    {
        _3067 = 0.0f;
    }
    else
    {
        _3067 = smoothstep(-pad, 0.039999999105930328369140625f, ((float(f10) / 256.0f) - 16.0f) - key) * smoothstep(-pad, 0.039999999105930328369140625f, key - ((float((r10.z * 256) + r10.w) / 256.0f) - 16.0f));
    }
    float v10 = _3067;
    float _3099;
    if (f01 == 0)
    {
        _3099 = 0.0f;
    }
    else
    {
        _3099 = smoothstep(-pad, 0.039999999105930328369140625f, ((float(f01) / 256.0f) - 16.0f) - key) * smoothstep(-pad, 0.039999999105930328369140625f, key - ((float((r01.z * 256) + r01.w) / 256.0f) - 16.0f));
    }
    float v01 = _3099;
    float _3131;
    if (f11 == 0)
    {
        _3131 = 0.0f;
    }
    else
    {
        _3131 = smoothstep(-pad, 0.039999999105930328369140625f, ((float(f11) / 256.0f) - 16.0f) - key) * smoothstep(-pad, 0.039999999105930328369140625f, key - ((float((r11.z * 256) + r11.w) / 256.0f) - 16.0f));
    }
    float v11 = _3131;
    return lerp(lerp(v00, v10, f.x), lerp(v01, v11, f.x), f.y);
}

float dualViewHullAtPrecomp(float3 q, int2 oSize, int halfH, float topMarginHalf, int2 sliceMax, float2 lotSz, float spreadPx)
{
    float pad = 0.180000007152557373046875f + (0.0199999995529651641845703125f * spreadPx);
    float2 op0 = float2(((q.x - q.y) + lotSz.x) * 16.0f, (((q.x + q.y) * 8.0f) - (q.z * 20.0f)) + topMarginHalf);
    bool _3224 = any(bool2(op0.x < 0.0f.xx.x, op0.y < 0.0f.xx.y));
    bool _3234;
    if (!_3224)
    {
        _3234 = op0.x >= float(oSize.x);
    }
    else
    {
        _3234 = _3224;
    }
    bool _3243;
    if (!_3234)
    {
        _3243 = op0.y >= float(halfH);
    }
    else
    {
        _3243 = _3234;
    }
    if (_3243)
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
    bool _3310 = any(bool2(op1.x < 0.0f.xx.x, op1.y < 0.0f.xx.y));
    bool _3320;
    if (!_3310)
    {
        _3320 = op1.x >= float(oSize.x);
    }
    else
    {
        _3320 = _3310;
    }
    bool _3329;
    if (!_3320)
    {
        _3329 = op1.y >= float(halfH);
    }
    else
    {
        _3329 = _3320;
    }
    if (_3329)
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
    float _11377;
    for (int i = 0; i < 8; i++)
    {
        float3 o = _11301[i];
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
            _11377 = dualViewHullAtPrecomp(param_10, param_11, param_12, param_13, param_14, param_15, param_16);
        }
        else
        {
            _11377 = 0.0f;
        }
        float occ = _11377;
        sum += (occ * _11398[i]);
        wSum += _11398[i];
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
    bool _11462 = wp.x < (ambient_dynShadowBounds.x - 8.0f);
    bool _11472;
    if (!_11462)
    {
        _11472 = wp.y < (ambient_dynShadowBounds.y - 8.0f);
    }
    else
    {
        _11472 = _11462;
    }
    bool _11482;
    if (!_11472)
    {
        _11482 = wp.x > (ambient_dynShadowBounds.z + 8.0f);
    }
    else
    {
        _11482 = _11472;
    }
    bool _11492;
    if (!_11482)
    {
        _11492 = wp.y > (ambient_dynShadowBounds.w + 8.0f);
    }
    else
    {
        _11492 = _11482;
    }
    if (_11492)
    {
        return 0.0f;
    }
    uint _11499_dummy_parameter;
    float2 wSize = float2(int2(spvTextureSize(worldDepthMap, uint(0), _11499_dummy_parameter)));
    bool _11504 = any(bool2(wp.x < 6.0f.xx.x, wp.y < 6.0f.xx.y));
    bool _11514;
    if (!_11504)
    {
        float2 _11511 = wSize - 6.0f.xx;
        _11514 = any(bool2(wp.x >= _11511.x, wp.y >= _11511.y));
    }
    else
    {
        _11514 = _11504;
    }
    if (_11514)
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
    float _9911;
    float _9919;
    float _9928;
    for (int d = 0; d < 4; d++)
    {
        if ((wEdges & (1 << d)) == 0)
        {
            continue;
        }
        if (d == 0)
        {
            _9911 = u.x;
        }
        else
        {
            if (d == 1)
            {
                _9919 = 1.0f - u.x;
            }
            else
            {
                if (d == 2)
                {
                    _9928 = u.y;
                }
                else
                {
                    _9928 = 1.0f - u.y;
                }
                _9919 = _9928;
            }
            _9911 = _9919;
        }
        float dist = _9911;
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
    float2 _5393;
    if (part == 1)
    {
        _5393 = float2(1.0f, -1.0f);
    }
    else
    {
        float2 _5399;
        if (part == 2)
        {
            _5399 = float2(-1.0f, 1.0f);
        }
        else
        {
            bool2 _5405 = (part == 3).xx;
            _5399 = float2(_5405.x ? (-1.0f).xx.x : 1.0f.xx.x, _5405.y ? (-1.0f).xx.y : 1.0f.xx.y);
        }
        _5393 = _5399;
    }
    float2 toward = _5393;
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
    float _5557;
    for (int s = sMin; s <= sMax; s++)
    {
        float nomZ = base0 + (float(s) * 2.9500000476837158203125f);
        bool _5516 = nomZ > (zMin + 0.0500000007450580596923828125f);
        bool _5523;
        if (_5516)
        {
            _5523 = nomZ < (zMax - 0.0500000007450580596923828125f);
        }
        else
        {
            _5523 = _5516;
        }
        bool between = _5523;
        bool _5526 = onFlatFloor > 0.5f;
        bool _5535;
        if (_5526)
        {
            _5535 = lampLot.z < (here.z - 0.20000000298023223876953125f);
        }
        else
        {
            _5535 = _5526;
        }
        bool _5544;
        if (_5535)
        {
            _5544 = abs(here.z - nomZ) < 0.23999999463558197021484375f;
        }
        else
        {
            _5544 = _5535;
        }
        bool underReceiverFloor = _5544;
        if ((!between) && (!underReceiverFloor))
        {
            continue;
        }
        if (abs(dz) > 9.9999997473787516355514526367188e-05f)
        {
            _5557 = clamp((nomZ - lampLot.z) / dz, 0.0f, 1.0f);
        }
        else
        {
            _5557 = 1.0f;
        }
        float t = _5557;
        float2 p = lerp(lampLot.xy, here.xy, t.xx) + ambient_frame.w.xx;
        int2 c = int2(floor(p));
        int2 param_6 = c;
        int param_7 = s;
        float param_8 = nomZ;
        float slabZ = floorAt(param_6, param_7, param_8);
        bool _5597 = slabZ > (zMin + 0.0500000007450580596923828125f);
        bool _5604;
        if (_5597)
        {
            _5604 = slabZ < (zMax - 0.0500000007450580596923828125f);
        }
        else
        {
            _5604 = _5597;
        }
        bool slabBetween = _5604;
        bool _5607 = onFlatFloor > 0.5f;
        bool _5615;
        if (_5607)
        {
            _5615 = lampLot.z < (slabZ - 0.20000000298023223876953125f);
        }
        else
        {
            _5615 = _5607;
        }
        bool _5624;
        if (_5615)
        {
            _5624 = abs(here.z - slabZ) < 0.23999999463558197021484375f;
        }
        else
        {
            _5624 = _5615;
        }
        bool slabUnderFloor = _5624;
        bool _5627 = slabBetween || slabUnderFloor;
        bool _5640;
        if (_5627)
        {
            int2 param_9 = c;
            int param_10 = s;
            float2 param_11 = p - float2(c);
            _5640 = hasFloorSlabAt(param_9, param_10, param_11);
        }
        else
        {
            _5640 = _5627;
        }
        if (_5640)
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
    uint _5684_dummy_parameter;
    int2 maskTexSize = int2(spvTextureSize(indoorMap, uint(0), _5684_dummy_parameter));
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
    float _5822;
    float _5893;
    float _5916;
    float _5993;
    int2 _6069;
    float _6103;
    float2 _6141;
    int _6157;
    int _6178;
    float _6212;
    int2 _6278;
    for (int i = 0; i < 28; i++)
    {
        bool _5762 = cell.x < 0;
        bool _5768;
        if (_5762)
        {
            _5768 = stepDir.x <= 0;
        }
        else
        {
            _5768 = _5762;
        }
        bool _5783;
        if (!_5768)
        {
            bool _5776 = cell.x >= maskTexSize.x;
            bool _5782;
            if (_5776)
            {
                _5782 = stepDir.x >= 0;
            }
            else
            {
                _5782 = _5776;
            }
            _5783 = _5782;
        }
        else
        {
            _5783 = _5768;
        }
        bool _5796;
        if (!_5783)
        {
            bool _5789 = cell.y < 0;
            bool _5795;
            if (_5789)
            {
                _5795 = stepDir.y <= 0;
            }
            else
            {
                _5795 = _5789;
            }
            _5796 = _5795;
        }
        else
        {
            _5796 = _5783;
        }
        bool _5810;
        if (!_5796)
        {
            bool _5803 = cell.y >= maskBandH;
            bool _5809;
            if (_5803)
            {
                _5809 = stepDir.y >= 0;
            }
            else
            {
                _5809 = _5803;
            }
            _5810 = _5809;
        }
        else
        {
            _5810 = _5796;
        }
        if (_5810)
        {
            break;
        }
        bool alongX = next.x < next.y;
        if (alongX)
        {
            _5822 = next.x;
        }
        else
        {
            _5822 = next.y;
        }
        float t = _5822;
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
                    _5893 = direction.x - direction.y;
                }
                else
                {
                    _5893 = direction.x + direction.y;
                }
                float denom = _5893;
                if (abs(denom) > 9.9999997473787516355514526367188e-05f)
                {
                    if (part <= 2)
                    {
                        _5916 = ((start.y - float(cell.y)) - (start.x - float(cell.x))) / denom;
                    }
                    else
                    {
                        _5916 = ((1.0f - (start.x - float(cell.x))) - (start.y - float(cell.y))) / denom;
                    }
                    float tDiag = _5916;
                    bool _5956 = tDiag > max(tPrev, 0.02999999932944774627685546875f);
                    bool _5963;
                    if (_5956)
                    {
                        _5963 = tDiag <= (segEnd + 9.9999997473787516355514526367188e-05f);
                    }
                    else
                    {
                        _5963 = _5956;
                    }
                    if (_5963)
                    {
                        float2 uDiag = (start + (direction * tDiag)) - float2(cell);
                        bool _5979 = all(bool2(uDiag.x >= (-0.00999999977648258209228515625f).xx.x, uDiag.y >= (-0.00999999977648258209228515625f).xx.y));
                        bool _5987;
                        if (_5979)
                        {
                            _5987 = all(bool2(uDiag.x <= 1.0099999904632568359375f.xx.x, uDiag.y <= 1.0099999904632568359375f.xx.y));
                        }
                        else
                        {
                            _5987 = _5979;
                        }
                        if (_5987)
                        {
                            if (rowCell == 0)
                            {
                                _5993 = cellBase0;
                            }
                            else
                            {
                                int2 param_7 = cell;
                                int param_8 = rowCell;
                                float param_9 = cellBase0 + (float(rowCell) * 2.9500000476837158203125f);
                                _5993 = floorAt(param_7, param_8, param_9);
                            }
                            float floorH = _5993;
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
                _6069 = int2(stepDir.x, 0);
            }
            else
            {
                _6069 = int2(0, stepDir.y);
            }
            int2 to = cell + _6069;
            int2 param_10 = to;
            int param_11 = 1;
            int param_12 = 0;
            int toCode0 = maskCatAt(param_10, param_11, param_12);
            if ((cellCode0 | toCode0) != 0)
            {
                float zCross = here.z + (t * rise);
                if (cellCode0 != 0)
                {
                    _6103 = ambient_contact.w + (float(cellCode0 - 1) / 8.0f);
                }
                else
                {
                    _6103 = ambient_contact.w + (float(toCode0 - 1) / 8.0f);
                }
                float base0 = _6103;
                int row = clamp(int(floor(((zCross - base0) + 0.0500000007450580596923828125f) / 2.9500000476837158203125f)), 0, stories - 1);
                float2 crossing = start + (direction * t);
                if (alongX)
                {
                    _6141 = float2(float(stepDir.x), 0.0f);
                }
                else
                {
                    _6141 = float2(0.0f, float(stepDir.y));
                }
                float2 edgeStep = _6141;
                if (cellCode0 != 0)
                {
                    int2 param_13 = cell;
                    int param_14 = row;
                    float2 param_15 = (crossing - float2(cell)) - (edgeStep * 0.00999999977648258209228515625f);
                    _6157 = effectiveRoomAt(param_13, param_14, param_15);
                }
                else
                {
                    _6157 = 0;
                }
                int roomA = _6157;
                if (toCode0 != 0)
                {
                    int2 param_16 = to;
                    int param_17 = row;
                    float2 param_18 = (crossing - float2(to)) + (edgeStep * 0.00999999977648258209228515625f);
                    _6178 = effectiveRoomAt(param_16, param_17, param_18);
                }
                else
                {
                    _6178 = 0;
                }
                int roomB = _6178;
                bool _6198 = roomA != roomB;
                bool _6206;
                if (_6198)
                {
                    _6206 = (roomA > 0) || (roomB > 0);
                }
                else
                {
                    _6206 = _6198;
                }
                if (_6206)
                {
                    if (row == 0)
                    {
                        _6212 = base0;
                    }
                    else
                    {
                        int2 param_19 = to;
                        int param_20 = row;
                        float param_21 = base0 + (float(row) * 2.9500000476837158203125f);
                        int2 param_22 = cell;
                        int param_23 = row;
                        float param_24 = floorAt(param_19, param_20, param_21);
                        _6212 = floorAt(param_22, param_23, param_24);
                    }
                    float floorH_1 = _6212;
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
                _6278 = int2(stepDir.x, 0);
            }
            else
            {
                _6278 = int2(0, stepDir.y);
            }
            cell += _6278;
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
    bool _4850 = xy.x < (-0.449999988079071044921875f);
    bool _4857;
    if (!_4850)
    {
        _4857 = xy.y < (-0.449999988079071044921875f);
    }
    else
    {
        _4857 = _4850;
    }
    bool _4867;
    if (!_4857)
    {
        _4867 = xy.x > (lotSz.x + 0.449999988079071044921875f);
    }
    else
    {
        _4867 = _4857;
    }
    bool _4877;
    if (!_4867)
    {
        _4877 = xy.y > (lotSz.y + 0.449999988079071044921875f);
    }
    else
    {
        _4877 = _4867;
    }
    if (_4877)
    {
        return false;
    }
    int2 cg = clamp(int2(floor(xy * 8.0f)), int2(0, 0), (vAoSize - 1).xx);
    int y = vAoYBase + cg.y;
    int allMaxB = int((voxelMap.Load(int3(int2(cg.x, y), 0)).w * 255.0f) + 0.5f);
    bool _4908 = allMaxB == 0;
    bool _4921;
    if (!_4908)
    {
        _4921 = qMinZ > ((float(allMaxB - 1) * 0.125f) - 3.61999988555908203125f);
    }
    else
    {
        _4921 = _4908;
    }
    if (_4921)
    {
        return false;
    }
    int allMinB = int((voxelMap.Load(int3(int2(vAoSize + cg.x, y), 0)).w * 255.0f) + 0.5f);
    bool _4940 = allMinB > 0;
    bool _4951;
    if (_4940)
    {
        _4951 = qMaxZ < ((float(allMinB - 1) * 0.125f) - 4.38000011444091796875f);
    }
    else
    {
        _4951 = _4940;
    }
    if (_4951)
    {
        return false;
    }
    int s1MaxB = int((voxelMap.Load(int3(int2((2 * vAoSize) + cg.x, y), 0)).w * 255.0f) + 0.5f);
    bool _4971 = s1MaxB == 0;
    bool _4982;
    if (!_4971)
    {
        _4982 = qMinZ > ((float(s1MaxB - 1) * 0.125f) - 3.61999988555908203125f);
    }
    else
    {
        _4982 = _4971;
    }
    if (_4982)
    {
        int upMinB = int((voxelMap.Load(int3(int2((3 * vAoSize) + cg.x, y), 0)).w * 255.0f) + 0.5f);
        bool _5001 = upMinB == 0;
        bool _5012;
        if (!_5001)
        {
            _5012 = qMaxZ < ((float(upMinB - 1) * 0.125f) - 4.38000011444091796875f);
        }
        else
        {
            _5012 = _5001;
        }
        if (_5012)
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
    bool _4148 = maxR < 0.5f;
    bool _4159;
    if (!_4148)
    {
        _4159 = (maxR - 14.8999996185302734375f) < (kMin - pad);
    }
    else
    {
        _4159 = _4148;
    }
    if (_4159)
    {
        return 0.0f;
    }
    float4 gB = voxelMap.GatherBlue(_voxelMap_sampler, gUv) * 255.0f;
    bool _4173 = gR.x > 0.5f;
    bool _4183;
    if (_4173)
    {
        _4183 = (gR.x - 14.8999996185302734375f) >= (kMin - pad);
    }
    else
    {
        _4183 = _4173;
    }
    bool _4194;
    if (_4183)
    {
        _4194 = (gB.x - 16.1000003814697265625f) <= (kMax + pad);
    }
    else
    {
        _4194 = _4183;
    }
    bool _4197 = gR.y > 0.5f;
    bool _4207;
    if (_4197)
    {
        _4207 = (gR.y - 14.8999996185302734375f) >= (kMin - pad);
    }
    else
    {
        _4207 = _4197;
    }
    bool _4217;
    if (_4207)
    {
        _4217 = (gB.y - 16.1000003814697265625f) <= (kMax + pad);
    }
    else
    {
        _4217 = _4207;
    }
    bool _4220 = gR.z > 0.5f;
    bool _4230;
    if (_4220)
    {
        _4230 = (gR.z - 14.8999996185302734375f) >= (kMin - pad);
    }
    else
    {
        _4230 = _4220;
    }
    bool _4240;
    if (_4230)
    {
        _4240 = (gB.z - 16.1000003814697265625f) <= (kMax + pad);
    }
    else
    {
        _4240 = _4230;
    }
    bool _4243 = gR.w > 0.5f;
    bool _4253;
    if (_4243)
    {
        _4253 = (gR.w - 14.8999996185302734375f) >= (kMin - pad);
    }
    else
    {
        _4253 = _4243;
    }
    bool _4263;
    if (_4253)
    {
        _4263 = (gB.w - 16.1000003814697265625f) <= (kMax + pad);
    }
    else
    {
        _4263 = _4253;
    }
    bool4 cand = bool4(_4194, _4217, _4240, _4263);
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
    float _4495;
    if (f00 == 0)
    {
        _4495 = 0.0f;
    }
    else
    {
        _4495 = smoothstep(-pad, kTop, ((float(f00) / 256.0f) - 16.0f) - kMin) * smoothstep(-pad, kTop, kMax - ((float((r00.z * 256) + r00.w) / 256.0f) - 16.0f));
    }
    float v00 = _4495;
    float _4529;
    if (f10 == 0)
    {
        _4529 = 0.0f;
    }
    else
    {
        _4529 = smoothstep(-pad, kTop, ((float(f10) / 256.0f) - 16.0f) - kMin) * smoothstep(-pad, kTop, kMax - ((float((r10.z * 256) + r10.w) / 256.0f) - 16.0f));
    }
    float v10 = _4529;
    float _4563;
    if (f01 == 0)
    {
        _4563 = 0.0f;
    }
    else
    {
        _4563 = smoothstep(-pad, kTop, ((float(f01) / 256.0f) - 16.0f) - kMin) * smoothstep(-pad, kTop, kMax - ((float((r01.z * 256) + r01.w) / 256.0f) - 16.0f));
    }
    float v01 = _4563;
    float _4597;
    if (f11 == 0)
    {
        _4597 = 0.0f;
    }
    else
    {
        _4597 = smoothstep(-pad, kTop, ((float(f11) / 256.0f) - 16.0f) - kMin) * smoothstep(-pad, kTop, kMax - ((float((r11.z * 256) + r11.w) / 256.0f) - 16.0f));
    }
    float v11 = _4597;
    return lerp(lerp(v00, v10, f.x), lerp(v01, v11, f.x), f.y);
}

float evalHullInterval3D(float3 qSub, float3 halfStepQ, float pad, float kTop, int2 oSize, int halfH, float topMarginHalf, int2 sliceMax, float2 lotSz, float2 invVSize)
{
    float2 op0 = float2(((qSub.x - qSub.y) + lotSz.x) * 16.0f, (((qSub.x + qSub.y) * 8.0f) - (qSub.z * 20.0f)) + topMarginHalf);
    bool _4668 = any(bool2(op0.x < 0.0f.xx.x, op0.y < 0.0f.xx.y));
    bool _4678;
    if (!_4668)
    {
        _4678 = op0.x >= float(oSize.x);
    }
    else
    {
        _4678 = _4668;
    }
    bool _4687;
    if (!_4678)
    {
        _4687 = op0.y >= float(halfH);
    }
    else
    {
        _4687 = _4678;
    }
    if (_4687)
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
    bool _4775 = any(bool2(op1.x < 0.0f.xx.x, op1.y < 0.0f.xx.y));
    bool _4785;
    if (!_4775)
    {
        _4785 = op1.x >= float(oSize.x);
    }
    else
    {
        _4785 = _4775;
    }
    bool _4794;
    if (!_4785)
    {
        _4794 = op1.y >= float(halfH);
    }
    else
    {
        _4794 = _4785;
    }
    if (_4794)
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
    float2 _5049 = (-marginPx).xx;
    bool _5051 = any(bool2(op0Mid.x < _5049.x, op0Mid.y < _5049.y));
    bool _5063;
    if (!_5051)
    {
        _5063 = op0Mid.x >= (float(oSize.x) + marginPx);
    }
    else
    {
        _5063 = _5051;
    }
    bool _5074;
    if (!_5063)
    {
        _5074 = op0Mid.y >= (float(halfH) + marginPx);
    }
    else
    {
        _5074 = _5063;
    }
    if (_5074)
    {
        return;
    }
    float3 qBMid = float3(lotSz.y - qMid.y, qMid.x, qMid.z);
    float2 op1Mid = float2(((qBMid.x - qBMid.y) + lotSz.x) * 16.0f, (((qBMid.x + qBMid.y) * 8.0f) - (qBMid.z * 20.0f)) + topMarginHalf);
    float2 _5115 = (-marginPx).xx;
    bool _5117 = any(bool2(op1Mid.x < _5115.x, op1Mid.y < _5115.y));
    bool _5129;
    if (!_5117)
    {
        _5129 = op1Mid.x >= (float(oSize.x) + marginPx);
    }
    else
    {
        _5129 = _5117;
    }
    bool _5140;
    if (!_5129)
    {
        _5140 = op1Mid.y >= (float(halfH) + marginPx);
    }
    else
    {
        _5140 = _5129;
    }
    if (_5140)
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
    bool _3773 = any(bool2(wp.x < 0.5f.xx.x, wp.y < 0.5f.xx.y));
    bool _3783;
    if (!_3773)
    {
        float2 _3780 = wSize - 0.5f.xx;
        _3783 = any(bool2(wp.x >= _3780.x, wp.y >= _3780.y));
    }
    else
    {
        _3783 = _3773;
    }
    if (_3783)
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
    bool _3926 = wpMid.x < (ambient_dynShadowBounds.x - rBound);
    bool _3937;
    if (!_3926)
    {
        _3937 = wpMid.y < (ambient_dynShadowBounds.y - rBound);
    }
    else
    {
        _3937 = _3926;
    }
    bool _3948;
    if (!_3937)
    {
        _3948 = wpMid.x > (ambient_dynShadowBounds.z + rBound);
    }
    else
    {
        _3948 = _3937;
    }
    bool _3959;
    if (!_3948)
    {
        _3959 = wpMid.y > (ambient_dynShadowBounds.w + rBound);
    }
    else
    {
        _3959 = _3948;
    }
    if (_3959)
    {
        return;
    }
    bool _3967 = any(bool2(wpMid.x < (-3.0f).xx.x, wpMid.y < (-3.0f).xx.y));
    bool _3977;
    if (!_3967)
    {
        float2 _3974 = wSize + 3.0f.xx;
        _3977 = any(bool2(wpMid.x >= _3974.x, wpMid.y >= _3974.y));
    }
    else
    {
        _3977 = _3967;
    }
    if (_3977)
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
    bool _1936 = any(bool2(wp.x < 1.0f.xx.x, wp.y < 1.0f.xx.y));
    bool _1946;
    if (!_1936)
    {
        float2 _1943 = wSize - 1.0f.xx;
        _1946 = any(bool2(wp.x >= _1943.x, wp.y >= _1943.y));
    }
    else
    {
        _1946 = _1936;
    }
    if (_1946)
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
        uint _2192_dummy_parameter;
        float2 wSize = float2(int2(spvTextureSize(worldDepthMap, uint(0), _2192_dummy_parameter)));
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
    bool _2264 = any(bool2(pixel.x < 0.0f.xx.x, pixel.y < 0.0f.xx.y));
    bool _2273;
    if (!_2264)
    {
        _2273 = pixel.x >= ambient_extent.x;
    }
    else
    {
        _2273 = _2264;
    }
    bool _2282;
    if (!_2273)
    {
        _2282 = pixel.y >= ambient_extent.y;
    }
    else
    {
        _2282 = _2273;
    }
    if (_2282)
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
    uint _6378_dummy_parameter;
    float2 gridSize = float2(int2(spvTextureSize(heightMap, uint(0), _6378_dummy_parameter)));
    int2 hMax = int2(gridSize) - int2(1, 1);
    uint _6388_dummy_parameter;
    int2 vSize = int2(spvTextureSize(voxelMap, uint(0), _6388_dummy_parameter));
    bool hasVoxels = vSize.x > 1;
    float2 invVSize = 1.0f.xx / float2(max(vSize, int2(1, 1)));
    uint _6402_dummy_parameter;
    float2 wSize = float2(int2(spvTextureSize(worldDepthMap, uint(0), _6402_dummy_parameter)));
    int _6406;
    if (hasVoxels)
    {
        int2 param = vSize;
        _6406 = voxelAoRows(param);
    }
    else
    {
        _6406 = 1;
    }
    int vAoRows = _6406;
    int vHalfH = ((vSize.x / 2) + 128) + (256 * vAoRows);
    int vAoSize = vSize.x / 4;
    int vAoYBase = vHalfH * 2;
    bool _6434 = hasVoxels && (vAoSize > 0);
    bool _6443;
    if (_6434)
    {
        _6443 = vSize.y >= (vAoYBase + vAoSize);
    }
    else
    {
        _6443 = _6434;
    }
    bool hasColBounds = _6443;
    float vTopMarginHalf = float(64 + (256 * vAoRows));
    int2 vSliceMax = int2(vSize.x - 1, vHalfH - 1);
    float2 lotSz = max(ambient_drift.zw, 1.0f.xx);
    float2 rayProj = float2(32.0f * (outDir.x - outDir.y), (16.0f * (outDir.x + outDir.y)) - (40.0f * outDir.z));
    float projLen = length(rayProj);
    float2 _6486;
    if (projLen > 0.001000000047497451305389404296875f)
    {
        _6486 = rayProj / projLen.xx;
    }
    else
    {
        _6486 = float2(1.0f, 0.0f);
    }
    float2 rayDirPx = _6486;
    float2 rayPerp = float2(-rayDirPx.y, rayDirPx.x);
    float wScale = max(ambient_shadowView.z, 0.5f);
    float drBase = clamp(1.5f / max(projLen, 20.0f), 0.05200000107288360595703125f, 0.0719999969005584716796875f);
    float spanR = rEnd - rStart;
    float farAccel = max(0.0f, (spanR - (32.0f * drBase)) / 496.0f);
    float signedKeyRate = (outDir.x + outDir.y) + (0.800000011920928955078125f * outDir.z);
    float keyRate = abs(signedKeyRate);
    float keyPerPx = signedKeyRate / max(projLen * wScale, 1.0f);
    float horizLen = length(outDir.xy);
    float2 _6552;
    if (horizLen > 9.9999997473787516355514526367188e-05f)
    {
        _6552 = (float2(-outDir.y, outDir.x) / horizLen.xx) * 1.4500000476837158203125f;
    }
    else
    {
        _6552 = float2(1.4500000476837158203125f, 0.0f);
    }
    float2 perpTexel = _6552;
    float lightRadiusScenePx = isFire ? 11.0f : 7.0f;
    float2 diskJitter = 0.0f.xx;
    bool3 _6583 = (abs(outDir.z) < 0.920000016689300537109375f).xxx;
    float3 refAxis = float3(_6583.x ? float3(0.0f, 0.0f, 1.0f).x : float3(1.0f, 0.0f, 0.0f).x, _6583.y ? float3(0.0f, 0.0f, 1.0f).y : float3(1.0f, 0.0f, 0.0f).y, _6583.z ? float3(0.0f, 0.0f, 1.0f).z : float3(1.0f, 0.0f, 0.0f).z);
    float3 coneU = normalize(cross(outDir, refAxis));
    float3 coneV = cross(outDir, coneU);
    float4 laneLit = 1.0f.xxxx;
    float2 simLaneLit = 1.0f.xx;
    bool hasSimInLampRay = false;
    bool _6600 = ambient_shadowView.w > 0.5f;
    bool _6608;
    if (_6600)
    {
        _6608 = ambient_dynShadowBounds.x <= ambient_dynShadowBounds.z;
    }
    else
    {
        _6608 = _6600;
    }
    if (_6608)
    {
        float3 param_1 = lampLot;
        float2 wpA = ambient_shadowView.xy + (sceneOf(param_1) * ambient_shadowView.z);
        float3 param_2 = origin;
        float2 wpB = ambient_shadowView.xy + (sceneOf(param_2) * ambient_shadowView.z);
        float padS = (2.599999904632568359375f * wScale) + 4.0f;
        float2 segMin = min(wpA, wpB) - padS.xx;
        float2 segMax = max(wpA, wpB) + padS.xx;
        bool _6655 = segMax.x >= ambient_dynShadowBounds.x;
        bool _6663;
        if (_6655)
        {
            _6663 = segMin.x <= ambient_dynShadowBounds.z;
        }
        else
        {
            _6663 = _6655;
        }
        bool _6671;
        if (_6663)
        {
            _6671 = segMax.y >= ambient_dynShadowBounds.y;
        }
        else
        {
            _6671 = _6663;
        }
        bool _6679;
        if (_6671)
        {
            _6679 = segMin.y <= ambient_dynShadowBounds.w;
        }
        else
        {
            _6679 = _6671;
        }
        hasSimInLampRay = _6679;
    }
    float lampChebRate = max(max(abs(outDir.x), abs(outDir.y)), 9.9999997473787516355514526367188e-05f);
    float r = rStart;
    float solidRun = 0.0f;
    float lit = 1.0f;
    float _6831;
    float _7035;
    float _7218;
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
            bool _6753 = length(qStart.xy - lampLot.xy) >= (isFire ? 0.449999988079071044921875f : 0.4199999868869781494140625f);
            bool _6759;
            if (_6753)
            {
                _6759 = qStart.x >= 0.0f;
            }
            else
            {
                _6759 = _6753;
            }
            bool _6765;
            if (_6759)
            {
                _6765 = qStart.y >= 0.0f;
            }
            else
            {
                _6765 = _6759;
            }
            bool _6773;
            if (_6765)
            {
                _6773 = qStart.x < lotSz.x;
            }
            else
            {
                _6773 = _6765;
            }
            bool _6781;
            if (_6773)
            {
                _6781 = qStart.y < lotSz.y;
            }
            else
            {
                _6781 = _6773;
            }
            if (_6781)
            {
                int2 cg0 = clamp(int2(floor(qStart.xy * 8.0f)), int2(0, 0), (vAoSize - 1).xx);
                int y0 = vAoYBase + cg0.y;
                int m0 = int((voxelMap.Load(int3(int2(cg0.x, y0), 0)).w * 255.0f) + 0.5f);
                if (m0 == 0)
                {
                    int dCheb = int((voxelMap.Load(int3(int2(vAoSize + cg0.x, y0), 0)).w * 255.0f) + 0.5f);
                    if (dCheb >= 2)
                    {
                        _6831 = min(r + max(dr, (float(dCheb - 1) * 0.125f) / lampChebRate), rEnd);
                    }
                    else
                    {
                        _6831 = rNext;
                    }
                    r = _6831;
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
            bool _6886 = all(bool2(texel.x >= 1.0f.xx.x, texel.y >= 1.0f.xx.y));
            bool _6895;
            if (_6886)
            {
                float2 _6892 = gridSize - 1.0f.xx;
                _6895 = all(bool2(texel.x <= _6892.x, texel.y <= _6892.y));
            }
            else
            {
                _6895 = _6886;
            }
            if (_6895)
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
                    bool _6949 = !hasColBounds;
                    bool _6973;
                    if (!_6949)
                    {
                        float2 param_3 = q.xy;
                        float param_4 = q.z - halfDz;
                        float param_5 = q.z + halfDz;
                        int param_6 = vAoSize;
                        int param_7 = vAoYBase;
                        float2 param_8 = lotSz;
                        _6973 = voxelColumnOverlap(param_3, param_4, param_5, param_6, param_7, param_8);
                    }
                    else
                    {
                        _6973 = _6949;
                    }
                    bool checkLampHull = _6973;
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
                            _7035 = smoothstep(0.4000000059604644775390625f, 0.64999997615814208984375f, dToReceiver);
                        }
                        else
                        {
                            _7035 = 1.0f;
                        }
                        float simLampGuard = _7035;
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
                                _7218 = solidRun + stepLen;
                            }
                            else
                            {
                                _7218 = max(0.0f, solidRun - (2.0f * stepLen));
                            }
                            solidRun = _7218;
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
    float3 _11716;
    if (tap.w > 0.0199999995529651641845703125f)
    {
        _11716 = tap.xyz / max(tap.w, 0.0500000007450580596923828125f).xxx;
    }
    else
    {
        _11716 = 0.0f.xxx;
    }
    return _11716;
}

float3 gatherRoomBounceGI(float3 here, float2 horizN, float2 nLotXY, float isVertical, float onFlatFloor, float onDynamicSim, int storiesCount)
{
    uint _11733_dummy_parameter;
    int2 bSize = int2(spvTextureSize(bounceMap, uint(0), _11733_dummy_parameter));
    bool _11736 = bSize.x <= 1;
    bool _11744;
    if (!_11736)
    {
        _11744 = ambient_skyExtra.w <= 0.001000000047497451305389404296875f;
    }
    else
    {
        _11744 = _11736;
    }
    if (_11744)
    {
        return 0.0f.xxx;
    }
    int orient = int(ambient_clouds.z + 0.5f);
    float2 _11757;
    if ((orient & 1) == 0)
    {
        _11757 = ambient_drift.zw;
    }
    else
    {
        _11757 = ambient_drift.wz;
    }
    float2 camLotSz = max(_11757, 1.0f.xx);
    bool2 _11774 = (length(horizN) > 0.1500000059604644775390625f).xx;
    float2 surfFwd = normalize(lerp(0.707106769084930419921875f.xx, float2(_11774.x ? horizN.x : 0.707106769084930419921875f.xx.x, _11774.y ? horizN.y : 0.707106769084930419921875f.xx.y), isVertical.xx));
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
    float2 _11924;
    float2 _11931;
    float2 _11938;
    float _11955;
    float _11962;
    float _11970;
    float _11978;
    for (int k = 0; k < 5; k++)
    {
        if (k == 0)
        {
            _11924 = off0;
        }
        else
        {
            if (k == 1)
            {
                _11931 = off1;
            }
            else
            {
                if (k == 2)
                {
                    _11938 = off2;
                }
                else
                {
                    bool2 _11947 = (k == 3).xx;
                    _11938 = float2(_11947.x ? off3.x : off4.x, _11947.y ? off3.y : off4.y);
                }
                _11931 = _11938;
            }
            _11924 = _11931;
        }
        float2 offK = _11924;
        if (k == 0)
        {
            _11955 = w0;
        }
        else
        {
            if (k == 1)
            {
                _11962 = w14.x;
            }
            else
            {
                if (k == 2)
                {
                    _11970 = w14.y;
                }
                else
                {
                    if (k == 3)
                    {
                        _11978 = w14.z;
                    }
                    else
                    {
                        _11978 = w14.w;
                    }
                    _11970 = _11978;
                }
                _11962 = _11970;
            }
            _11955 = _11962;
        }
        float wK = _11955;
        float2 qXY = probeXY + offK;
        bool _11996 = any(bool2(qXY.x < 0.0f.xx.x, qXY.y < 0.0f.xx.y));
        bool _12004;
        if (!_11996)
        {
            _12004 = any(bool2(qXY.x >= camLotSz.x, qXY.y >= camLotSz.y));
        }
        else
        {
            _12004 = _11996;
        }
        if (_12004)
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
    float3 _12059;
    if (wSum > 0.00999999977648258209228515625f)
    {
        _12059 = acc / wSum.xxx;
    }
    else
    {
        _12059 = 0.0f.xxx;
    }
    return _12059;
}

int maskAt(int2 at, int band)
{
    uint _832_dummy_parameter;
    int2 size = int2(spvTextureSize(indoorMap, uint(0), _832_dummy_parameter));
    int2 param = size;
    int bandH = indoorBandH(param);
    bool _839 = at.x < 0;
    bool _846;
    if (!_839)
    {
        _846 = at.y < 0;
    }
    else
    {
        _846 = _839;
    }
    bool _855;
    if (!_846)
    {
        _855 = at.x >= size.x;
    }
    else
    {
        _855 = _846;
    }
    bool _863;
    if (!_855)
    {
        _863 = at.y >= bandH;
    }
    else
    {
        _863 = _855;
    }
    bool _866 = _863 || (band < 0);
    bool _877;
    if (!_866)
    {
        _877 = ((band + 1) * bandH) > size.y;
    }
    else
    {
        _877 = _866;
    }
    if (_877)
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
    float _2529;
    if (best > 9.9999997473787516355514526367188e-05f)
    {
        _2529 = clamp(bestFire / best, 0.0f, 1.0f);
    }
    else
    {
        _2529 = 0.0f;
    }
    return float2(clamp(best * 2.0f, 0.0f, 1.0f), _2529);
}

float2 windowSpillInfo(float3 here, float onGround)
{
    float2 at = here.xy + ambient_frame.w.xx;
    int2 cell = int2(floor(at));
    int2 param = cell;
    int param_1 = 0;
    float param_2 = here.z;
    float ground = floorAt(param, param_1, param_2);
    bool _2561 = onGround <= 0.5f;
    bool _2571;
    if (!_2561)
    {
        _2571 = here.z > ((ground + 2.9500000476837158203125f) - 0.100000001490116119384765625f);
    }
    else
    {
        _2571 = _2561;
    }
    bool _2580;
    if (!_2571)
    {
        int2 param_3 = cell;
        int param_4 = 0;
        _2580 = maskAt(param_3, param_4) >= 2;
    }
    else
    {
        _2580 = _2571;
    }
    if (_2580)
    {
        return 0.0f.xx;
    }
    float best = 0.0f;
    float3 source = 0.0f.xxx;
    float3 glass = 0.0f.xxx;
    int2 _2639;
    int2 _2646;
    for (int y = -3; y <= 3; y++)
    {
        for (int x = -3; x <= 3; x++)
        {
            int2 room = cell + int2(x, y);
            int2 param_5 = room;
            int param_6 = 0;
            int code = maskAt(param_5, param_6);
            bool _2617 = code < 2;
            bool _2624;
            if (!_2617)
            {
                _2624 = (code & 1) == 0;
            }
            else
            {
                _2624 = _2617;
            }
            if (_2624)
            {
                continue;
            }
            for (int d = 0; d < 4; d++)
            {
                if (d == 0)
                {
                    _2639 = int2(1, 0);
                }
                else
                {
                    if (d == 1)
                    {
                        _2646 = int2(-1, 0);
                    }
                    else
                    {
                        bool2 _2656 = (d == 2).xx;
                        _2646 = int2(_2656.x ? int2(0, 1).x : int2(0, -1).x, _2656.y ? int2(0, 1).y : int2(0, -1).y);
                    }
                    _2639 = _2646;
                }
                int2 _step = _2639;
                int2 param_7 = room + _step;
                int param_8 = 0;
                int outside = maskAt(param_7, param_8);
                bool _2668 = outside >= 2;
                bool _2675;
                if (!_2668)
                {
                    _2675 = (outside & 1) == 0;
                }
                else
                {
                    _2675 = _2668;
                }
                if (_2675)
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
    uint _2791_dummy_parameter;
    float2 gridSize = float2(int2(spvTextureSize(heightMap, uint(0), _2791_dummy_parameter)));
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
    float2 _1342;
    if (orientation == 1)
    {
        _1342 = float2(_point.y, size.y - _point.x);
    }
    else
    {
        float2 _1356;
        if (orientation == 2)
        {
            _1356 = size - _point.xy;
        }
        else
        {
            float2 _1366;
            if (orientation == 3)
            {
                _1366 = float2(size.x - _point.y, _point.x);
            }
            else
            {
                _1366 = _point.xy;
            }
            _1356 = _1366;
        }
        _1342 = _1356;
    }
    float2 source = _1342;
    bool _1386 = any(bool2(source.x < 0.0f.xx.x, source.y < 0.0f.xx.y));
    bool _1394;
    if (!_1386)
    {
        _1394 = any(bool2(source.x >= size.x, source.y >= size.y));
    }
    else
    {
        _1394 = _1386;
    }
    if (_1394)
    {
        return 1.0f;
    }
    uint _1402_dummy_parameter;
    int2 mapSize = int2(spvTextureSize(overheadMap, uint(0), _1402_dummy_parameter));
    bool _1409 = mapSize.y >= (mapSize.x * 2);
    bool _1415;
    if (_1409)
    {
        _1415 = mapSize.x > 1;
    }
    else
    {
        _1415 = _1409;
    }
    bool hasBand1 = _1415;
    int2 _1418;
    if (hasBand1)
    {
        _1418 = int2(mapSize.x, mapSize.x);
    }
    else
    {
        _1418 = mapSize;
    }
    int2 baseSize = _1418;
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
        bool _7512 = length(pT - pixel) < (0.699999988079071044921875f * rP);
        bool _7523;
        if (!_7512)
        {
            _7523 = length(pL - pR) < (0.75f * wP);
        }
        else
        {
            _7523 = _7512;
        }
        if (_7523)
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
        bool _7549 = qML.w < 0.25f;
        bool _7560;
        if (_7549)
        {
            _7560 = abs(qML.z - p0.z) < 14.0f;
        }
        else
        {
            _7560 = _7549;
        }
        bool _7566;
        if (_7560)
        {
            _7566 = qMR.w < 0.25f;
        }
        else
        {
            _7566 = _7560;
        }
        bool _7576;
        if (_7566)
        {
            _7576 = abs(qMR.z - p0.z) < 14.0f;
        }
        else
        {
            _7576 = _7566;
        }
        bool _7582;
        if (_7576)
        {
            _7582 = qT.w < 0.25f;
        }
        else
        {
            _7582 = _7576;
        }
        bool _7593;
        if (_7582)
        {
            _7593 = abs(qT.z - p0.z) < 22.0f;
        }
        else
        {
            _7593 = _7582;
        }
        bool _7599;
        if (_7593)
        {
            _7599 = qL.w < 0.25f;
        }
        else
        {
            _7599 = _7593;
        }
        bool _7609;
        if (_7599)
        {
            _7609 = abs(qL.z - p0.z) < 22.0f;
        }
        else
        {
            _7609 = _7599;
        }
        bool _7615;
        if (_7609)
        {
            _7615 = qR.w < 0.25f;
        }
        else
        {
            _7615 = _7609;
        }
        bool _7625;
        if (_7615)
        {
            _7625 = abs(qR.z - p0.z) < 22.0f;
        }
        else
        {
            _7625 = _7615;
        }
        bool _7636;
        if (_7625)
        {
            _7636 = abs(qL.z - qR.z) < 7.5f;
        }
        else
        {
            _7636 = _7625;
        }
        if (_7636)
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
                bool _7675 = (wFacing > 0.319999992847442626953125f) && (wFacing < 0.89999997615814208984375f);
                bool _7681;
                if (_7675)
                {
                    _7681 = nW.z > 0.3499999940395355224609375f;
                }
                else
                {
                    _7681 = _7675;
                }
                bool _7689;
                if (_7681)
                {
                    _7689 = abs(nW.x) > 0.1500000059604644775390625f;
                }
                else
                {
                    _7689 = _7681;
                }
                if (_7689)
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
            bool _7830 = any(bool2(pML_1.x < 0.5f.xx.x, pML_1.y < 0.5f.xx.y));
            bool _7838;
            if (!_7830)
            {
                _7838 = any(bool2(pML_1.x > maxPx.x, pML_1.y > maxPx.y));
            }
            else
            {
                _7838 = _7830;
            }
            bool _7845;
            if (!_7838)
            {
                _7845 = any(bool2(pMR_1.x < 0.5f.xx.x, pMR_1.y < 0.5f.xx.y));
            }
            else
            {
                _7845 = _7838;
            }
            bool _7853;
            if (!_7845)
            {
                _7853 = any(bool2(pMR_1.x > maxPx.x, pMR_1.y > maxPx.y));
            }
            else
            {
                _7853 = _7845;
            }
            bool _7860;
            if (!_7853)
            {
                _7860 = any(bool2(pT_1.x < 0.5f.xx.x, pT_1.y < 0.5f.xx.y));
            }
            else
            {
                _7860 = _7853;
            }
            bool _7868;
            if (!_7860)
            {
                _7868 = any(bool2(pT_1.x > maxPx.x, pT_1.y > maxPx.y));
            }
            else
            {
                _7868 = _7860;
            }
            bool _7875;
            if (!_7868)
            {
                _7875 = any(bool2(pL_1.x < 0.5f.xx.x, pL_1.y < 0.5f.xx.y));
            }
            else
            {
                _7875 = _7868;
            }
            bool _7883;
            if (!_7875)
            {
                _7883 = any(bool2(pL_1.x > maxPx.x, pL_1.y > maxPx.y));
            }
            else
            {
                _7883 = _7875;
            }
            bool _7890;
            if (!_7883)
            {
                _7890 = any(bool2(pR_1.x < 0.5f.xx.x, pR_1.y < 0.5f.xx.y));
            }
            else
            {
                _7890 = _7883;
            }
            bool _7898;
            if (!_7890)
            {
                _7898 = any(bool2(pR_1.x > maxPx.x, pR_1.y > maxPx.y));
            }
            else
            {
                _7898 = _7890;
            }
            if (_7898)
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
            bool _7924 = qML_1.w < 0.25f;
            bool _7935;
            if (_7924)
            {
                _7935 = abs(qML_1.z - p0.z) < 28.0f;
            }
            else
            {
                _7935 = _7924;
            }
            bool _7941;
            if (_7935)
            {
                _7941 = qMR_1.w < 0.25f;
            }
            else
            {
                _7941 = _7935;
            }
            bool _7951;
            if (_7941)
            {
                _7951 = abs(qMR_1.z - p0.z) < 28.0f;
            }
            else
            {
                _7951 = _7941;
            }
            bool _7957;
            if (_7951)
            {
                _7957 = qT_1.w < 0.25f;
            }
            else
            {
                _7957 = _7951;
            }
            bool _7968;
            if (_7957)
            {
                _7968 = abs(qT_1.z - p0.z) < 48.0f;
            }
            else
            {
                _7968 = _7957;
            }
            bool _7974;
            if (_7968)
            {
                _7974 = qL_1.w < 0.25f;
            }
            else
            {
                _7974 = _7968;
            }
            bool _7984;
            if (_7974)
            {
                _7984 = abs(qL_1.z - p0.z) < 48.0f;
            }
            else
            {
                _7984 = _7974;
            }
            bool _7990;
            if (_7984)
            {
                _7990 = qR_1.w < 0.25f;
            }
            else
            {
                _7990 = _7984;
            }
            bool _8000;
            if (_7990)
            {
                _8000 = abs(qR_1.z - p0.z) < 48.0f;
            }
            else
            {
                _8000 = _7990;
            }
            bool _8010;
            if (_8000)
            {
                _8010 = abs(qL_1.z - qR_1.z) < 20.0f;
            }
            else
            {
                _8010 = _8000;
            }
            if (_8010)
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
                    bool _8046 = wFacing_1 >= 0.920000016689300537109375f;
                    bool _8052;
                    if (_8046)
                    {
                        _8052 = nW_1.z > 0.3499999940395355224609375f;
                    }
                    else
                    {
                        _8052 = _8046;
                    }
                    if (_8052)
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
    float2 _1289;
    if (orientation == 1)
    {
        _1289 = float2(camera.y, size.y - camera.x);
    }
    else
    {
        float2 _1303;
        if (orientation == 2)
        {
            _1303 = size - camera;
        }
        else
        {
            float2 _1312;
            if (orientation == 3)
            {
                _1312 = float2(size.x - camera.y, camera.x);
            }
            else
            {
                _1312 = camera;
            }
            _1303 = _1312;
        }
        _1289 = _1303;
    }
    return _1289;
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
    float _12303;
    if (ambient_extent.w > 0.5f)
    {
        _12303 = ambient_extent.w;
    }
    else
    {
        _12303 = 1.0f;
    }
    float ambScale = _12303;
    float2 param = floor(gl_FragCoord.xy);
    float param_1 = ambScale;
    float2 rawPx = termPixel(param, param_1);
    bool _12326 = rawPx.x >= (ambient_extent.x + ambScale);
    bool _12337;
    if (!_12326)
    {
        _12337 = rawPx.y >= (ambient_extent.y + ambScale);
    }
    else
    {
        _12337 = _12326;
    }
    if (_12337)
    {
        color = float4(0.5f, 0.5f, 0.5f, 1.0f);
        return;
    }
    int2 limitPx = max((int2(ambient_extent.xy) - int2(1, 1)), int2(0, 0));
    int2 fullPx = clamp(int2(floor(rawPx)), int2(0, 0), limitPx);
    float2 pixel = float2(fullPx) + 0.5f.xx;
    float2 param_2 = pixel;
    float4 centre = positionAt(param_2);
    bool _12370 = centre.w > 0.25f;
    bool _12376;
    if (_12370)
    {
        _12376 = centre.w < 0.75f;
    }
    else
    {
        _12376 = _12370;
    }
    bool _12390;
    if (_12376)
    {
        _12390 = int((builtSurfaceMap.Load(int3(int2(pixel), 0)).w * 4.0f) + 0.5f) == 2;
    }
    else
    {
        _12390 = _12376;
    }
    bool builtMeshFace = _12390;
    if (centre.w > 0.75f)
    {
        color = float4(0.5f, 0.5f, 0.5f, 1.0f);
        return;
    }
    float scale = ambient_view.z;
    float _12402;
    if (builtMeshFace)
    {
        _12402 = groundMap.Load(int3(fullPx, 0)).x - (0.0030000000260770320892333984375f * ambient_view.w);
    }
    else
    {
        int2 param_3 = fullPx;
        float param_4 = depthMap.Load(int3(fullPx, 0)).x;
        float param_5 = scale;
        int2 param_6 = limitPx;
        _12402 = closeSpritePinholesDepth(param_3, param_4, param_5, param_6);
    }
    float closedCentreDepth = _12402;
    if (closedCentreDepth < 1.0f)
    {
        centre.z = ((0.62000000476837158203125f - closedCentreDepth) / 0.0030000000260770320892333984375f) * 27.7128124237060546875f;
        centre.w = 0.0f;
    }
    float3 p = centre.xyz;
    float3 pSmooth = p;
    bool hasVertGrad = true;
    bool isSprite = centre.w < 0.25f;
    float _12451;
    if (isSprite)
    {
        _12451 = clamp(2.599999904632568359375f * scale, max(2.599999904632568359375f, ambScale * 1.35000002384185791015625f), max(5.5f, 2.599999904632568359375f * scale));
    }
    else
    {
        _12451 = clamp(1.75f * scale, max(1.75f, ambScale), max(4.0f, 1.75f * scale));
    }
    float _step = _12451;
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
    bool _12526 = leftP.w < 0.75f;
    bool _12534;
    if (_12526)
    {
        _12534 = (leftP.w < 0.25f) == isSprite;
    }
    else
    {
        _12534 = _12526;
    }
    bool _12545;
    if (_12534)
    {
        _12545 = abs(p.z - left.z) < maxCont;
    }
    else
    {
        _12545 = _12534;
    }
    bool lOk = _12545;
    bool _12549 = rightP.w < 0.75f;
    bool _12557;
    if (_12549)
    {
        _12557 = (rightP.w < 0.25f) == isSprite;
    }
    else
    {
        _12557 = _12549;
    }
    bool _12568;
    if (_12557)
    {
        _12568 = abs(right.z - p.z) < maxCont;
    }
    else
    {
        _12568 = _12557;
    }
    bool rOk = _12568;
    bool _12572 = upP.w < 0.75f;
    bool _12580;
    if (_12572)
    {
        _12580 = (upP.w < 0.25f) == isSprite;
    }
    else
    {
        _12580 = _12572;
    }
    bool _12591;
    if (_12580)
    {
        _12591 = abs(p.z - up.z) < maxCont;
    }
    else
    {
        _12591 = _12580;
    }
    bool uOk = _12591;
    bool _12595 = downP.w < 0.75f;
    bool _12603;
    if (_12595)
    {
        _12603 = (downP.w < 0.25f) == isSprite;
    }
    else
    {
        _12603 = _12595;
    }
    bool _12614;
    if (_12603)
    {
        _12614 = abs(down.z - p.z) < maxCont;
    }
    else
    {
        _12614 = _12603;
    }
    bool dOk = _12614;
    float creaseTol = max(2.2000000476837158203125f, (0.550000011920928955078125f * _step) / max(scale, 0.25f));
    float dLx = p.z - left.z;
    float dRx = right.z - p.z;
    float dUy = p.z - up.z;
    float dDy = down.z - p.z;
    bool _12650 = lOk && rOk;
    bool _12659;
    if (_12650)
    {
        _12659 = abs(dRx - dLx) < creaseTol;
    }
    else
    {
        _12659 = _12650;
    }
    bool _12667;
    if (_12659)
    {
        _12667 = (dRx * dLx) >= (-0.0500000007450580596923828125f);
    }
    else
    {
        _12667 = _12659;
    }
    bool xSmooth = _12667;
    bool _12671 = uOk && dOk;
    bool _12680;
    if (_12671)
    {
        _12680 = abs(dDy - dUy) < creaseTol;
    }
    else
    {
        _12680 = _12671;
    }
    bool _12687;
    if (_12680)
    {
        _12687 = (dDy * dUy) >= (-0.0500000007450580596923828125f);
    }
    else
    {
        _12687 = _12680;
    }
    bool ySmooth = _12687;
    float dxSpan = _step;
    float dySpan = _step;
    float3 _12694;
    if (xSmooth)
    {
        _12694 = (right - left) * 0.5f;
    }
    else
    {
        float3 _12703;
        if (lOk)
        {
            _12703 = p - left;
        }
        else
        {
            float3 _12711;
            if (rOk)
            {
                _12711 = right - p;
            }
            else
            {
                _12711 = float3(_step / max(scale, 0.25f), 0.0f, 0.0f);
            }
            _12703 = _12711;
        }
        _12694 = _12703;
    }
    float3 dx = _12694;
    float3 _12728;
    if (ySmooth)
    {
        _12728 = (down - up) * 0.5f;
    }
    else
    {
        float3 _12737;
        if (uOk)
        {
            _12737 = p - up;
        }
        else
        {
            float3 _12745;
            if (dOk)
            {
                _12745 = down - p;
            }
            else
            {
                _12745 = float3(0.0f, _step / max(scale, 0.25f), 0.0f);
            }
            _12737 = _12745;
        }
        _12728 = _12737;
    }
    float3 dy = _12728;
    float fineStep = max(1.0f, ambScale);
    bool _12767 = (!lOk) && (!rOk);
    bool _12774;
    if (_12767)
    {
        _12774 = _step > (fineStep + 0.5f);
    }
    else
    {
        _12774 = _12767;
    }
    if (_12774)
    {
        float fineMaxCont = max(1.7999999523162841796875f, (1.35000002384185791015625f * fineStep) / max(scale, 0.25f));
        float2 param_11 = pixel - float2(fineStep, 0.0f);
        float4 lfP = positionAt(param_11);
        float2 param_12 = pixel + float2(fineStep, 0.0f);
        float4 rfP = positionAt(param_12);
        bool _12802 = lfP.w < 0.75f;
        bool _12810;
        if (_12802)
        {
            _12810 = (lfP.w < 0.25f) == isSprite;
        }
        else
        {
            _12810 = _12802;
        }
        bool _12821;
        if (_12810)
        {
            _12821 = abs(p.z - lfP.z) < fineMaxCont;
        }
        else
        {
            _12821 = _12810;
        }
        bool lfOk = _12821;
        bool _12825 = rfP.w < 0.75f;
        bool _12833;
        if (_12825)
        {
            _12833 = (rfP.w < 0.25f) == isSprite;
        }
        else
        {
            _12833 = _12825;
        }
        bool _12844;
        if (_12833)
        {
            _12844 = abs(rfP.z - p.z) < fineMaxCont;
        }
        else
        {
            _12844 = _12833;
        }
        bool rfOk = _12844;
        if (lfOk || rfOk)
        {
            dxSpan = fineStep;
            float3 _12854;
            if (lfOk && rfOk)
            {
                _12854 = (rfP.xyz - lfP.xyz) * 0.5f;
            }
            else
            {
                float3 _12865;
                if (lfOk)
                {
                    _12865 = p - lfP.xyz;
                }
                else
                {
                    _12865 = rfP.xyz - p;
                }
                _12854 = _12865;
            }
            dx = _12854;
        }
    }
    hasVertGrad = uOk || dOk;
    bool _12886 = (!uOk) && (!dOk);
    bool _12893;
    if (_12886)
    {
        _12893 = _step > (fineStep + 0.5f);
    }
    else
    {
        _12893 = _12886;
    }
    if (_12893)
    {
        float fineMaxCont_1 = max(1.7999999523162841796875f, (1.35000002384185791015625f * fineStep) / max(scale, 0.25f));
        float2 param_13 = pixel - float2(0.0f, fineStep);
        float4 ufP = positionAt(param_13);
        float2 param_14 = pixel + float2(0.0f, fineStep);
        float4 dfP = positionAt(param_14);
        bool _12920 = ufP.w < 0.75f;
        bool _12928;
        if (_12920)
        {
            _12928 = (ufP.w < 0.25f) == isSprite;
        }
        else
        {
            _12928 = _12920;
        }
        bool _12939;
        if (_12928)
        {
            _12939 = abs(p.z - ufP.z) < fineMaxCont_1;
        }
        else
        {
            _12939 = _12928;
        }
        bool ufOk = _12939;
        bool _12943 = dfP.w < 0.75f;
        bool _12951;
        if (_12943)
        {
            _12951 = (dfP.w < 0.25f) == isSprite;
        }
        else
        {
            _12951 = _12943;
        }
        bool _12962;
        if (_12951)
        {
            _12962 = abs(dfP.z - p.z) < fineMaxCont_1;
        }
        else
        {
            _12962 = _12951;
        }
        bool dfOk = _12962;
        hasVertGrad = ufOk || dfOk;
        if (hasVertGrad)
        {
            dySpan = fineStep;
            float3 _12973;
            if (ufOk && dfOk)
            {
                _12973 = (dfP.xyz - ufP.xyz) * 0.5f;
            }
            else
            {
                float3 _12984;
                if (ufOk)
                {
                    _12984 = p - ufP.xyz;
                }
                else
                {
                    _12984 = dfP.xyz - p;
                }
                _12973 = _12984;
            }
            dy = _12973;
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
        bool _13059;
        if (lOk)
        {
            _13059 = l2P.w < 0.25f;
        }
        else
        {
            _13059 = lOk;
        }
        bool _13070;
        if (_13059)
        {
            _13070 = abs(left.z - l2.z) < maxCont;
        }
        else
        {
            _13070 = _13059;
        }
        bool _13081;
        if (_13070)
        {
            _13081 = abs(p.z - l2.z) < maxCont2;
        }
        else
        {
            _13081 = _13070;
        }
        bool _13098;
        if (_13081)
        {
            _13098 = abs((p.z - left.z) - (left.z - l2.z)) < creaseTol;
        }
        else
        {
            _13098 = _13081;
        }
        bool l2Ok = _13098;
        bool _13106;
        if (rOk)
        {
            _13106 = r2P.w < 0.25f;
        }
        else
        {
            _13106 = rOk;
        }
        bool _13117;
        if (_13106)
        {
            _13117 = abs(r2.z - right.z) < maxCont;
        }
        else
        {
            _13117 = _13106;
        }
        bool _13128;
        if (_13117)
        {
            _13128 = abs(r2.z - p.z) < maxCont2;
        }
        else
        {
            _13128 = _13117;
        }
        bool _13145;
        if (_13128)
        {
            _13145 = abs((r2.z - right.z) - (right.z - p.z)) < creaseTol;
        }
        else
        {
            _13145 = _13128;
        }
        bool r2Ok = _13145;
        bool _13153;
        if (uOk)
        {
            _13153 = u2P.w < 0.25f;
        }
        else
        {
            _13153 = uOk;
        }
        bool _13164;
        if (_13153)
        {
            _13164 = abs(up.z - u2.z) < maxCont;
        }
        else
        {
            _13164 = _13153;
        }
        bool _13175;
        if (_13164)
        {
            _13175 = abs(p.z - u2.z) < maxCont2;
        }
        else
        {
            _13175 = _13164;
        }
        bool _13192;
        if (_13175)
        {
            _13192 = abs((p.z - up.z) - (up.z - u2.z)) < creaseTol;
        }
        else
        {
            _13192 = _13175;
        }
        bool u2Ok = _13192;
        bool _13200;
        if (dOk)
        {
            _13200 = d2P.w < 0.25f;
        }
        else
        {
            _13200 = dOk;
        }
        bool _13211;
        if (_13200)
        {
            _13211 = abs(d2.z - down.z) < maxCont;
        }
        else
        {
            _13211 = _13200;
        }
        bool _13222;
        if (_13211)
        {
            _13222 = abs(d2.z - p.z) < maxCont2;
        }
        else
        {
            _13222 = _13211;
        }
        bool _13239;
        if (_13222)
        {
            _13239 = abs((d2.z - down.z) - (down.z - p.z)) < creaseTol;
        }
        else
        {
            _13239 = _13222;
        }
        bool d2Ok = _13239;
        if ((xSmooth && l2Ok) && r2Ok)
        {
            dx = (r2 - l2) * 0.25f;
        }
        else
        {
            if (((!xSmooth) && lOk) && rOk)
            {
                float _13262;
                if (l2Ok)
                {
                    _13262 = abs((p.z - left.z) - (left.z - l2.z));
                }
                else
                {
                    _13262 = 10000.0f;
                }
                float errL = _13262;
                float _13282;
                if (r2Ok)
                {
                    _13282 = abs((r2.z - right.z) - (right.z - p.z));
                }
                else
                {
                    _13282 = 10000.0f;
                }
                float errR = _13282;
                float3 _13302;
                if (errR < errL)
                {
                    float3 _13306;
                    if (r2Ok)
                    {
                        _13306 = (r2 - p) * 0.5f;
                    }
                    else
                    {
                        _13306 = right - p;
                    }
                    _13302 = _13306;
                }
                else
                {
                    float3 _13320;
                    if (l2Ok)
                    {
                        _13320 = (p - l2) * 0.5f;
                    }
                    else
                    {
                        _13320 = p - left;
                    }
                    _13302 = _13320;
                }
                dx = _13302;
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
                float _13355;
                if (u2Ok)
                {
                    _13355 = abs((p.z - up.z) - (up.z - u2.z));
                }
                else
                {
                    _13355 = 10000.0f;
                }
                float errU = _13355;
                float _13374;
                if (d2Ok)
                {
                    _13374 = abs((d2.z - down.z) - (down.z - p.z));
                }
                else
                {
                    _13374 = 10000.0f;
                }
                float errD = _13374;
                float3 _13394;
                if (errD < errU)
                {
                    float3 _13398;
                    if (d2Ok)
                    {
                        _13398 = (d2 - p) * 0.5f;
                    }
                    else
                    {
                        _13398 = down - p;
                    }
                    _13394 = _13398;
                }
                else
                {
                    float3 _13412;
                    if (u2Ok)
                    {
                        _13412 = (p - u2) * 0.5f;
                    }
                    else
                    {
                        _13412 = p - up;
                    }
                    _13394 = _13412;
                }
                dy = _13394;
            }
        }
        float zSum = p.z * 2.0f;
        float zW = 2.0f;
        bool _13437;
        if (lOk)
        {
            _13437 = xSmooth || (!rOk);
        }
        else
        {
            _13437 = lOk;
        }
        bool _13447;
        if (_13437)
        {
            _13447 = abs(left.z - p.z) < 2.2000000476837158203125f;
        }
        else
        {
            _13447 = _13437;
        }
        if (_13447)
        {
            zSum += left.z;
            zW += 1.0f;
        }
        bool _13463;
        if (rOk)
        {
            _13463 = xSmooth || (!lOk);
        }
        else
        {
            _13463 = rOk;
        }
        bool _13473;
        if (_13463)
        {
            _13473 = abs(right.z - p.z) < 2.2000000476837158203125f;
        }
        else
        {
            _13473 = _13463;
        }
        if (_13473)
        {
            zSum += right.z;
            zW += 1.0f;
        }
        bool _13489;
        if (uOk)
        {
            _13489 = ySmooth || (!dOk);
        }
        else
        {
            _13489 = uOk;
        }
        bool _13499;
        if (_13489)
        {
            _13499 = abs(up.z - p.z) < 2.2000000476837158203125f;
        }
        else
        {
            _13499 = _13489;
        }
        if (_13499)
        {
            zSum += up.z;
            zW += 1.0f;
        }
        bool _13515;
        if (dOk)
        {
            _13515 = ySmooth || (!uOk);
        }
        else
        {
            _13515 = dOk;
        }
        bool _13525;
        if (_13515)
        {
            _13525 = abs(down.z - p.z) < 2.2000000476837158203125f;
        }
        else
        {
            _13525 = _13515;
        }
        if (_13525)
        {
            zSum += down.z;
            zW += 1.0f;
        }
        bool _13536 = xSmooth && l2Ok;
        bool _13547;
        if (_13536)
        {
            _13547 = abs(l2.z - p.z) < 3.0799999237060546875f;
        }
        else
        {
            _13547 = _13536;
        }
        if (_13547)
        {
            zSum += (l2.z * 0.5f);
            zW += 0.5f;
        }
        bool _13559 = xSmooth && r2Ok;
        bool _13569;
        if (_13559)
        {
            _13569 = abs(r2.z - p.z) < 3.0799999237060546875f;
        }
        else
        {
            _13569 = _13559;
        }
        if (_13569)
        {
            zSum += (r2.z * 0.5f);
            zW += 0.5f;
        }
        bool _13581 = ySmooth && u2Ok;
        bool _13591;
        if (_13581)
        {
            _13591 = abs(u2.z - p.z) < 3.0799999237060546875f;
        }
        else
        {
            _13591 = _13581;
        }
        if (_13591)
        {
            zSum += (u2.z * 0.5f);
            zW += 0.5f;
        }
        bool _13603 = ySmooth && d2Ok;
        bool _13613;
        if (_13603)
        {
            _13613 = abs(d2.z - p.z) < 3.0799999237060546875f;
        }
        else
        {
            _13613 = _13603;
        }
        if (_13613)
        {
            zSum += (d2.z * 0.5f);
            zW += 0.5f;
        }
        pSmooth.z = zSum / zW;
    }
    float3 rawCross = cross(dy, dx);
    float rawLen = length(rawCross);
    float3 _13637;
    if (rawLen > 9.9999997473787516355514526367188e-06f)
    {
        _13637 = rawCross / rawLen.xxx;
    }
    else
    {
        _13637 = float3(0.0f, 0.0f, 1.0f);
    }
    float3 n = _13637;
    if (n.z < 0.0f)
    {
        n = -n;
    }
    float3 nSurf = n;
    float gradJump = max(abs(dx.z) / max(dxSpan / scale, 0.5f), abs(dy.z) / max(dySpan / scale, 0.5f));
    float3 _13677;
    if (centre.w > 0.25f)
    {
        _13677 = n;
    }
    else
    {
        _13677 = normalize(lerp(n, float3(0.0f, 0.0f, 1.0f), 0.25f.xxx));
    }
    float3 normal = _13677;
    uint _13690_dummy_parameter;
    int2 vSize = int2(spvTextureSize(voxelMap, uint(0), _13690_dummy_parameter));
    bool hasVoxels = vSize.x > 1;
    int _13697;
    if (hasVoxels)
    {
        int2 param_19 = vSize;
        _13697 = voxelAoRows(param_19);
    }
    else
    {
        _13697 = 1;
    }
    int vAoRows = _13697;
    int vHalfH = ((vSize.x / 2) + 128) + (256 * vAoRows);
    int vAoSize = vSize.x / 4;
    int vAoYBase = vHalfH * 2;
    bool _13724 = hasVoxels && (vAoSize > 0);
    bool _13733;
    if (_13724)
    {
        _13733 = vSize.y >= (vAoYBase + vAoSize);
    }
    else
    {
        _13733 = _13724;
    }
    bool hasColBounds = _13733;
    float vTopMarginHalf = float(64 + (256 * vAoRows));
    int2 vSliceMax = int2(vSize.x - 1, vHalfH - 1);
    float2 lotSz = max(ambient_drift.zw, 1.0f.xx);
    bool _13754 = centre.w < 0.25f;
    bool _13763;
    if (_13754)
    {
        uint _13760_dummy_parameter;
        _13763 = int2(spvTextureSize(simMaskMap, uint(0), _13760_dummy_parameter)).x > 1;
    }
    else
    {
        _13763 = _13754;
    }
    float _13764;
    if (_13763)
    {
        _13764 = simMaskMap.Sample(_simMaskMap_sampler, pixel / ambient_extent.xy).x;
    }
    else
    {
        _13764 = 0.0f;
    }
    float simMaskVal = _13764;
    float onAvatarMask = smoothstep(0.100000001490116119384765625f, 0.449999988079071044921875f, simMaskVal);
    float occlusion = 1.0f;
    float3 bentNormal = normal;
    bool hasObjectGTAO = false;
    bool worldSpaceAO = true;
    float _13789;
    if (centre.w < 0.25f)
    {
        _13789 = (0.62000000476837158203125f - closedCentreDepth) / 0.0030000000260770320892333984375f;
    }
    else
    {
        _13789 = ((0.62000000476837158203125f - groundMap.Load(int3(fullPx, 0)).x) / 0.0030000000260770320892333984375f) + ambient_view.w;
    }
    float key = _13789;
    float2 param_20 = p.xy;
    float param_21 = key;
    bool param_22 = centre.w > 0.25f;
    float2 param_23 = ambient_frame.xy;
    float3 here = lotPoint(param_20, param_21, param_22, param_23);
    float riseHere;
    if (centre.w > 0.25f)
    {
        riseHere = 0.0f;
    }
    else
    {
        bool _13831 = ambient_sunLot.w > 0.0f;
        bool _13839;
        if (_13831)
        {
            uint _13836_dummy_parameter;
            _13839 = int2(spvTextureSize(overheadMap, uint(0), _13836_dummy_parameter)).x > 1;
        }
        else
        {
            _13839 = _13831;
        }
        if (_13839)
        {
            float2 param_24 = pixel;
            float gAtHere = groundAt(param_24);
            float _13849;
            if (gAtHere > (-10000.0f))
            {
                float2 param_25 = p.xy;
                float param_26 = gAtHere / 27.7128124237060546875f;
                bool param_27 = true;
                float2 param_28 = ambient_frame.xy;
                _13849 = lotPoint(param_25, param_26, param_27, param_28).z;
            }
            else
            {
                float2 param_29 = here.xy;
                float param_30 = ambient_contact.w;
                _13849 = terrainBaseClamped(param_29, param_30);
            }
            float fallbackBaseZ = _13849;
            float2 param_31 = here.xy;
            float param_32 = fallbackBaseZ;
            float groundBaseZ = terrainBaseAt(param_31, param_32);
            riseHere = max(0.0f, here.z - groundBaseZ) * 40.0f;
        }
        else
        {
            float2 param_33 = pixel;
            bool _13891 = groundAt(param_33) < (-10000.0f);
            bool _13900;
            if (!_13891)
            {
                float2 param_34 = pixel + float2(0.0f, 4.0f);
                _13900 = groundAt(param_34) < (-10000.0f);
            }
            else
            {
                _13900 = _13891;
            }
            float _13901;
            if (_13900)
            {
                _13901 = max(20.0f, (here.z - ambient_contact.w) * 40.0f);
            }
            else
            {
                float2 param_35 = pixel;
                float param_36 = p.z;
                _13901 = riseAt(param_35, param_36);
            }
            riseHere = _13901;
        }
    }
    float _13926;
    if (centre.w > 0.25f)
    {
        _13926 = 1.0f;
    }
    else
    {
        _13926 = smoothstep(0.449999988079071044921875f, 0.75f, dot(nSurf, float3(0.0f, -0.866025388240814208984375f, 0.5f)));
    }
    float onGround = (1.0f - smoothstep(2.0f, 6.0f, riseHere)) * _13926;
    uint _13939_dummy_parameter;
    float4 _13942;
    if (int2(spvTextureSize(liftMap, uint(0), _13939_dummy_parameter)).x > 1)
    {
        _13942 = liftMap.Load(int3(fullPx, 0));
    }
    else
    {
        _13942 = 0.0f.xxxx;
    }
    float4 lift = _13942;
    bool onSnow = lift.z > 0.5f;
    if (onSnow)
    {
        here += float3(0.5f * lift.x, 0.5f * lift.x, lift.y);
        onGround = 1.0f;
        occlusion = 1.0f;
    }
    int2 hereCell = int2(floor(here.xy + ambient_frame.w.xx));
    int storiesCount = indoorStories();
    int2 param_37 = hereCell;
    int param_38 = 0;
    float param_39 = here.z;
    float hereBase0 = floorAt(param_37, param_38, param_39);
    int candUpperRow = clamp(int(floor(((here.z - hereBase0) / 2.9500000476837158203125f) + 0.5f)), 1, max(1, (storiesCount - 1)));
    float _14006;
    if (candUpperRow < storiesCount)
    {
        int2 param_40 = hereCell;
        int param_41 = candUpperRow;
        float param_42 = -100.0f;
        _14006 = floorAt(param_40, param_41, param_42);
    }
    else
    {
        _14006 = -100.0f;
    }
    float floor2Z = _14006;
    float _14022;
    if (floor2Z > (-50.0f))
    {
        _14022 = (1.0f - smoothstep(0.07999999821186065673828125f, 0.2199999988079071044921875f, abs(here.z - floor2Z))) * smoothstep(0.550000011920928955078125f, 0.819999992847442626953125f, dot(nSurf, float3(0.0f, -0.866025388240814208984375f, 0.5f)));
    }
    else
    {
        _14022 = 0.0f;
    }
    float onLevel2Floor = _14022;
    float _14041;
    if (floor2Z > (-50.0f))
    {
        _14041 = floor2Z;
    }
    else
    {
        float _14049;
        if (candUpperRow < storiesCount)
        {
            _14049 = hereBase0 + (float(candUpperRow) * 2.9500000476837158203125f);
        }
        else
        {
            _14049 = -100.0f;
        }
        _14041 = _14049;
    }
    float seamZ = _14041;
    float rimKeyShift = smoothstep(0.449999988079071044921875f, 0.75f, dot(nSurf, float3(0.0f, -0.866025388240814208984375f, 0.5f))) * 0.100000001490116119384765625f;
    float4 built = builtSurfaceMap.Load(int3(int2(pixel), 0));
    int _14078;
    if ((centre.w < 0.25f) && (!onSnow))
    {
        _14078 = int((built.w * 4.0f) + 0.5f);
    }
    else
    {
        _14078 = 0;
    }
    int builtKind = _14078;
    bool _14090 = builtKind == 1;
    bool _14099;
    if (_14090)
    {
        int2 param_43 = hereCell;
        int param_44 = 1;
        int param_45 = 0;
        _14099 = maskCatAt(param_43, param_44, param_45) != 0;
    }
    else
    {
        _14099 = _14090;
    }
    bool _14108;
    if (_14099)
    {
        _14108 = abs(here.z - hereBase0) < 0.1500000059604644775390625f;
    }
    else
    {
        _14108 = _14099;
    }
    float _14109;
    if (_14108)
    {
        _14109 = smoothstep(0.550000011920928955078125f, 0.819999992847442626953125f, dot(nSurf, float3(0.0f, -0.866025388240814208984375f, 0.5f)));
    }
    else
    {
        _14109 = 0.0f;
    }
    float onRaisedFloor = _14109;
    onGround = max(onGround, onRaisedFloor);
    float slabRim = 0.0f;
    float slabDz = 0.0f;
    bool _14129 = ((builtKind == 0) || (builtKind == 1)) && (!onSnow);
    bool _14135;
    if (_14129)
    {
        _14135 = centre.w < 0.25f;
    }
    else
    {
        _14135 = _14129;
    }
    bool _14138 = _14135 && (seamZ > (-50.0f));
    bool _14146;
    if (_14138)
    {
        _14146 = here.z >= (seamZ - 0.0599999986588954925537109375f);
    }
    else
    {
        _14146 = _14138;
    }
    bool _14154;
    if (_14146)
    {
        _14154 = here.z <= (seamZ + 0.23999999463558197021484375f);
    }
    else
    {
        _14154 = _14146;
    }
    if (_14154)
    {
        float rimStep = max(max(4.0f, ambScale * 1.75f), ((max(0.0f, here.z - seamZ) * 40.0f) + 6.5f) * scale);
        float2 param_46 = pixel + float2(0.0f, rimStep);
        float4 belowP = positionAt(param_46);
        bool dropsBelow = belowP.w >= 0.25f;
        if (!dropsBelow)
        {
            float2 param_47 = belowP.xy;
            float param_48 = belowP.z / 27.7128124237060546875f;
            bool param_49 = false;
            float2 param_50 = ambient_frame.xy;
            float3 belowLot = lotPoint(param_47, param_48, param_49, param_50);
            dropsBelow = belowLot.z < (seamZ - 0.070000000298023223876953125f);
        }
        if (dropsBelow)
        {
            float testDz = max(0.0f, (seamZ + 0.180000007152557373046875f) - here.z);
            float3 param_51 = here + float3(0.0f, 0.0f, testDz);
            float2 param_52 = p.xy - float2(0.0f, 40.0f * testDz);
            float param_53 = (key - rimKeyShift) + (0.800000011920928955078125f * testDz);
            float param_54 = 0.0f;
            float3 param_55;
            float2 param_56;
            float _14241 = matchArchWall(param_51, param_52, param_53, param_54, param_55, param_56);
            float3 tmpPos = param_55;
            float2 tmpN = param_56;
            float rimWall = _14241;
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
    uint _14261_dummy_parameter;
    bool _14268 = ((int2(spvTextureSize(simMaskMap, uint(0), _14261_dummy_parameter)).x <= 1) && (onDynamicSim < 0.9900000095367431640625f)) && hasVoxels;
    bool _14274;
    if (_14268)
    {
        _14274 = ambient_shadowView.w > 0.5f;
    }
    else
    {
        _14274 = _14268;
    }
    bool _14280;
    if (_14274)
    {
        _14280 = centre.w < 0.25f;
    }
    else
    {
        _14280 = _14274;
    }
    if (_14280)
    {
        float2 wpSelf = ambient_shadowView.xy + (p.xy * ambient_shadowView.z);
        bool _14297 = wpSelf.x >= ambient_dynShadowBounds.x;
        bool _14305;
        if (_14297)
        {
            _14305 = wpSelf.y >= ambient_dynShadowBounds.y;
        }
        else
        {
            _14305 = _14297;
        }
        bool _14313;
        if (_14305)
        {
            _14313 = wpSelf.x <= ambient_dynShadowBounds.z;
        }
        else
        {
            _14313 = _14305;
        }
        bool _14321;
        if (_14313)
        {
            _14321 = wpSelf.y <= ambient_dynShadowBounds.w;
        }
        else
        {
            _14321 = _14313;
        }
        if (_14321)
        {
            uint _14327_dummy_parameter;
            float2 wSize = float2(int2(spvTextureSize(worldDepthMap, uint(0), _14327_dummy_parameter)));
            bool _14331 = all(bool2(wpSelf.x >= 0.0f.xx.x, wpSelf.y >= 0.0f.xx.y));
            bool _14338;
            if (_14331)
            {
                _14338 = all(bool2(wpSelf.x < wSize.x, wpSelf.y < wSize.y));
            }
            else
            {
                _14338 = _14331;
            }
            if (_14338)
            {
                float wSelf = worldDepthMap.Load(int3(clamp(int2(floor(wpSelf)), int2(0, 0), int2(wSize) - int2(1, 1)), 0)).x;
                bool _14355 = wSelf < 0.99989998340606689453125f;
                bool _14365;
                if (_14355)
                {
                    _14365 = abs(((0.62000000476837158203125f - wSelf) / 0.0030000000260770320892333984375f) - key) < 0.07999999821186065673828125f;
                }
                else
                {
                    _14365 = _14355;
                }
                if (_14365)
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
        float2 param_57 = p.xy;
        float param_58 = key;
        float2 param_59 = matchedWallN;
        matchedWallPos = builtWallPoint(param_57, param_58, param_59);
        archWallMatch = 1.0f;
    }
    else
    {
        bool _14400 = builtKind == 0;
        bool _14409;
        if (!_14400)
        {
            _14409 = (builtKind == 1) && (slabRim > 0.5f);
        }
        else
        {
            _14409 = _14400;
        }
        bool _14414 = (_14409 && worldSpaceAO) && (!onSnow);
        bool _14420;
        if (_14414)
        {
            _14420 = centre.w < 0.25f;
        }
        else
        {
            _14420 = _14414;
        }
        if (((_14420 && (onFlatFloor < 0.5f)) && (onDynamicSim < 0.5f)) && (roofSnow < 0.5f))
        {
            float _14437;
            if (hasVertGrad && (slabRim < 0.5f))
            {
                _14437 = dot(nSurf, float3(0.0f, -0.866025388240814208984375f, 0.5f));
            }
            else
            {
                _14437 = 0.0f;
            }
            float upCheck = _14437;
            float wallStoryRel = max(0.0f, (here.z - hereBase0) - (floor(max(0.0f, (here.z - hereBase0) + 0.0500000007450580596923828125f) / 2.9500000476837158203125f) * 2.9500000476837158203125f));
            float midWallBand = smoothstep(0.4600000083446502685546875f, 0.60000002384185791015625f, wallStoryRel) * (1.0f - smoothstep(2.6700000762939453125f, 2.809999942779541015625f, wallStoryRel));
            float upLo = lerp(0.2800000011920928955078125f, 0.560000002384185791015625f, midWallBand);
            float upHi = lerp(0.439999997615814208984375f, 0.7200000286102294921875f, midWallBand);
            if (upCheck < upHi)
            {
                float wallKey = key - (slabRim * rimKeyShift);
                float _14502;
                if (slabRim > 0.5f)
                {
                    _14502 = 0.0f;
                }
                else
                {
                    _14502 = nSurf.x;
                }
                float3 param_60 = here + float3(0.0f, 0.0f, slabDz);
                float2 param_61 = p.xy - float2(0.0f, 40.0f * slabDz);
                float param_62 = wallKey + (0.800000011920928955078125f * slabDz);
                float param_63 = _14502;
                float3 param_64;
                float2 param_65;
                float _14515 = matchArchWall(param_60, param_61, param_62, param_63, param_64, param_65);
                matchedWallPos = param_64;
                matchedWallN = param_65;
                archWallMatch = _14515;
                if (archWallMatch > 0.001000000047497451305389404296875f)
                {
                    if (slabRim > 0.5f)
                    {
                        matchedWallPos.z = here.z;
                    }
                    archWallMatch *= (1.0f - smoothstep(upLo, upHi, upCheck));
                    float _14539;
                    if (slabRim > 0.5f)
                    {
                        _14539 = 0.0f;
                    }
                    else
                    {
                        _14539 = smoothstep(0.02999999932944774627685546875f, 0.100000001490116119384765625f, dot(here.xy - matchedWallPos.xy, matchedWallN));
                    }
                    float frontOfWall = _14539;
                    if (hasVoxels && (frontOfWall > 0.001000000047497451305389404296875f))
                    {
                        float3 param_66 = here;
                        int2 param_67 = vSize;
                        int param_68 = vHalfH;
                        float param_69 = vTopMarginHalf;
                        int2 param_70 = vSliceMax;
                        float2 param_71 = lotSz;
                        float param_72 = 0.07999999821186065673828125f;
                        float selfHull = frontOfWall * dualViewHullSolid(param_66, param_67, param_68, param_69, param_70, param_71, param_72);
                        archWallMatch *= (1.0f - smoothstep(0.180000007152557373046875f, 0.579999983310699462890625f, selfHull));
                    }
                }
            }
        }
    }
    bool _14587 = ((!onSnow) && hasVertGrad) && (archWallMatch < 0.5f);
    bool _14593;
    if (_14587)
    {
        _14593 = centre.w < 0.25f;
    }
    else
    {
        _14593 = _14587;
    }
    bool _14596 = _14593 && (onLevel2Floor < 0.25f);
    bool _14602;
    if (_14596)
    {
        _14602 = ambient_sunLot.w > 0.0f;
    }
    else
    {
        _14602 = _14596;
    }
    bool _14606 = _14602 && (riseHere > 108.0f);
    bool _14613;
    if (_14606)
    {
        float3 param_73 = here;
        _14613 = indoors(param_73) < 0.20000000298023223876953125f;
    }
    else
    {
        _14613 = _14606;
    }
    float _14614;
    if (_14613)
    {
        _14614 = (smoothstep(108.0f, 116.0f, riseHere) * smoothstep(0.319999992847442626953125f, 0.60000002384185791015625f, dot(normal, float3(0.0f, -0.866025388240814208984375f, 0.5f)))) * (1.0f - archWallMatch);
    }
    else
    {
        _14614 = 0.0f;
    }
    float highRoof = _14614;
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
    bool _14658 = (onFlatFloor > 0.5f) && worldSpaceAO;
    bool _14675;
    if (_14658)
    {
        bool _14663 = ambient_params.y > 0.001000000047497451305389404296875f;
        bool _14674;
        if (!_14663)
        {
            bool _14673;
            if (onSnow)
            {
                _14673 = ambient_contact.y > 0.0f;
            }
            else
            {
                _14673 = onSnow;
            }
            _14674 = _14673;
        }
        else
        {
            _14674 = _14663;
        }
        _14675 = _14674;
    }
    else
    {
        _14675 = _14658;
    }
    if (_14675)
    {
        float3 param_74 = here;
        wallFloor = floorWallAO(param_74);
        bool _14682 = !onSnow;
        bool _14688;
        if (_14682)
        {
            _14688 = ambient_params.y > 0.001000000047497451305389404296875f;
        }
        else
        {
            _14688 = _14682;
        }
        if (_14688)
        {
            occlusion *= (1.0f - ((0.4199999868869781494140625f * clamp(ambient_params.y, 0.0f, 1.0f)) * clamp(wallFloor, 0.0f, 1.35000002384185791015625f)));
        }
    }
    float contact = 1.0f;
    if (worldSpaceAO)
    {
        bool _14715 = (((centre.w > 0.25f) || onSnow) || (onLevel2Floor > 0.5f)) || (onRaisedFloor > 0.5f);
        bool _14735;
        if (_14715)
        {
            bool _14720 = ambient_contact.y > 0.0f;
            bool _14734;
            if (!_14720)
            {
                bool _14727 = (!onSnow) && hasVoxels;
                bool _14733;
                if (_14727)
                {
                    _14733 = ambient_params.y > 0.001000000047497451305389404296875f;
                }
                else
                {
                    _14733 = _14727;
                }
                _14734 = _14733;
            }
            else
            {
                _14734 = _14720;
            }
            _14735 = _14734;
        }
        else
        {
            _14735 = _14715;
        }
        if (_14735)
        {
            if (hasVoxels)
            {
                int levelRow = (onLevel2Floor > 0.5f) ? candUpperRow : 0;
                float voxelContact = 0.0f;
                float3 param_75 = here;
                int param_76 = levelRow;
                int2 param_77 = vSize;
                float param_78;
                float _14755 = voxelGroundAO(param_75, param_76, param_77, param_78);
                voxelContact = param_78;
                float voxelHemi = _14755;
                float borderDist = min(min(here.x, lotSz.x - here.x), min(here.y, lotSz.y - here.y));
                if ((onLevel2Floor <= 0.5f) && (borderDist < 0.3499999940395355224609375f))
                {
                    float wOff = 1.0f - smoothstep(-0.0500000007450580596923828125f, 0.3499999940395355224609375f, borderDist);
                    float offContact = 0.0f;
                    float3 param_79 = here;
                    float param_80 = scale;
                    float param_81;
                    float _14793 = offLotGroundAO(param_79, param_80, param_81);
                    offContact = param_81;
                    float offHemi = _14793;
                    voxelContact = max(voxelContact, offContact * wOff);
                    voxelHemi = max(voxelHemi, offHemi * wOff);
                }
                bool _14806 = !onSnow;
                bool _14812;
                if (_14806)
                {
                    _14812 = ambient_params.y > 0.001000000047497451305389404296875f;
                }
                else
                {
                    _14812 = _14806;
                }
                if (_14812)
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
                    uint _14861_dummy_parameter;
                    int2 footSize = int2(spvTextureSize(footMap, uint(0), _14861_dummy_parameter));
                    float2 invFootSize = 1.0f.xx / float2(footSize);
                    float2 at = (here.xy + ambient_frame.w.xx) * detail;
                    float best = 0.0f;
                    float sum = 0.0f;
                    int2 base = int2(floor(at - 1.5f.xx));
                    float _14974;
                    float _14982;
                    float _14990;
                    int2 _15009;
                    int2 _15015;
                    for (int qy = 0; qy < 4; qy += 2)
                    {
                        for (int qx = 0; qx < 4; qx += 2)
                        {
                            int2 qb = base + int2(qx, qy);
                            bool _14909 = (qb.x + 1) < 0;
                            bool _14917;
                            if (!_14909)
                            {
                                _14917 = (qb.y + 1) < 0;
                            }
                            else
                            {
                                _14917 = _14909;
                            }
                            bool _14926;
                            if (!_14917)
                            {
                                _14926 = qb.x >= footSize.x;
                            }
                            else
                            {
                                _14926 = _14917;
                            }
                            bool _14935;
                            if (!_14926)
                            {
                                _14935 = qb.y >= footSize.y;
                            }
                            else
                            {
                                _14935 = _14926;
                            }
                            if (_14935)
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
                                    _14974 = g.x;
                                }
                                else
                                {
                                    if (k == 1)
                                    {
                                        _14982 = g.y;
                                    }
                                    else
                                    {
                                        if (k == 2)
                                        {
                                            _14990 = g.z;
                                        }
                                        else
                                        {
                                            _14990 = g.w;
                                        }
                                        _14982 = _14990;
                                    }
                                    _14974 = _14982;
                                }
                                float stored = _14974;
                                if (stored >= 1.0f)
                                {
                                    continue;
                                }
                                if (k == 0)
                                {
                                    _15009 = int2(0, 1);
                                }
                                else
                                {
                                    if (k == 1)
                                    {
                                        _15015 = int2(1, 1);
                                    }
                                    else
                                    {
                                        bool2 _15021 = (k == 2).xx;
                                        _15015 = int2(_15021.x ? int2(1, 0).x : int2(0, 0).x, _15021.y ? int2(1, 0).y : int2(0, 0).y);
                                    }
                                    _15009 = _15015;
                                }
                                int2 qo = _15009;
                                int2 texel = qb + qo;
                                bool _15031 = any(bool2(texel.x < int2(0, 0).x, texel.y < int2(0, 0).y));
                                bool _15039;
                                if (!_15031)
                                {
                                    _15039 = any(bool2(texel.x >= footSize.x, texel.y >= footSize.y));
                                }
                                else
                                {
                                    _15039 = _15031;
                                }
                                if (_15039)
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
                    float3 param_82 = here;
                    float feet = max(clamp((0.819999992847442626953125f * best) + (0.0350000001490116119384765625f * sum), 0.0f, 1.0f), simFootAO(param_82));
                    uint _15099_dummy_parameter;
                    float2 gridSize = float2(int2(spvTextureSize(heightMap, uint(0), _15099_dummy_parameter)));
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
        bool _15141 = onGround > 0.0f;
        bool _15147;
        if (_15141)
        {
            _15147 = ambient_contact.y > 0.0f;
        }
        else
        {
            _15147 = _15141;
        }
        if (_15147)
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
                    bool _15215 = any(bool2(samplePixel.x < 0.0f.xx.x, samplePixel.y < 0.0f.xx.y));
                    bool _15224;
                    if (!_15215)
                    {
                        _15224 = samplePixel.x >= ambient_extent.x;
                    }
                    else
                    {
                        _15224 = _15215;
                    }
                    bool _15233;
                    if (!_15224)
                    {
                        _15233 = samplePixel.y >= ambient_extent.y;
                    }
                    else
                    {
                        _15233 = _15224;
                    }
                    if (_15233)
                    {
                        break;
                    }
                    float2 param_83 = samplePixel;
                    float4 q = positionAt(param_83);
                    if (q.w > 0.75f)
                    {
                        continue;
                    }
                    float2 param_84 = samplePixel;
                    float param_85 = q.z;
                    float rise = riseAt(param_84, param_85);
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
    float2 _15339;
    if (length(nLot.xy) > 0.1500000059604644775390625f)
    {
        _15339 = normalize(nLot.xy);
    }
    else
    {
        _15339 = 0.0f.xx;
    }
    float2 horizN = _15339;
    float gableWall = 0.0f;
    bool _15356 = ((worldSpaceAO && (!onSnow)) && hasVertGrad) && (archWallMatch < 0.9900000095367431640625f);
    bool _15362;
    if (_15356)
    {
        _15362 = centre.w < 0.25f;
    }
    else
    {
        _15362 = _15356;
    }
    bool _15371 = ((_15362 && (onFlatFloor < 0.5f)) && (onDynamicSim < 0.5f)) && (roofSnow < 0.5f);
    bool _15377;
    if (_15371)
    {
        _15377 = ambient_sunLot.w > 0.0f;
    }
    else
    {
        _15377 = _15371;
    }
    bool _15381 = _15377 && (riseHere > 102.0f);
    bool _15388;
    if (_15381)
    {
        float3 param_86 = here;
        _15388 = indoors(param_86) < 0.20000000298023223876953125f;
    }
    else
    {
        _15388 = _15381;
    }
    if (_15388)
    {
        float upAbs = abs(nUp);
        bool _15395 = upAbs < 0.319999992847442626953125f;
        bool _15402;
        if (_15395)
        {
            _15402 = length(nLot.xy) > 0.5f;
        }
        else
        {
            _15402 = _15395;
        }
        if (_15402)
        {
            gableWall = (smoothstep(102.0f, 112.0f, riseHere) * (1.0f - smoothstep(0.180000007152557373046875f, 0.319999992847442626953125f, upAbs))) * (1.0f - archWallMatch);
            if (hasVoxels && (gableWall > 0.001000000047497451305389404296875f))
            {
                float3 param_87 = here;
                int2 param_88 = vSize;
                int param_89 = vHalfH;
                float param_90 = vTopMarginHalf;
                int2 param_91 = vSliceMax;
                float2 param_92 = lotSz;
                float param_93 = 0.1599999964237213134765625f;
                float gHull = dualViewHullSolid(param_87, param_88, param_89, param_90, param_91, param_92, param_93);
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
        float3 param_94 = hereSurf + float3(insideOffset, 0.0f);
        inside = indoors(param_94);
    }
    float2 param_95 = hereSurf.xy;
    float param_96 = hereSurf.z;
    float hereRelZ = hereSurf.z - terrainBaseAt(param_95, param_96);
    float vertSkyLift = 1.0f;
    bool _15592 = ((isVertical > 0.00999999977648258209228515625f) && (!onSnow)) && (onDynamicSim < 0.5f);
    bool _15598;
    if (_15592)
    {
        _15598 = ambient_params.y > 0.001000000047497451305389404296875f;
    }
    else
    {
        _15598 = _15592;
    }
    if (_15598)
    {
        float3 _15608;
        if ((centre.w < 0.25f) && (!worldSpaceAO))
        {
            float2 param_97 = p.xy;
            float param_98 = pSmooth.z / 27.7128124237060546875f;
            bool param_99 = false;
            float2 param_100 = ambient_frame.xy;
            _15608 = lotPoint(param_97, param_98, param_99, param_100);
        }
        else
        {
            _15608 = hereSurf;
        }
        float3 hereWall = _15608;
        float2 param_101 = hereWall.xy;
        float param_102 = hereWall.z;
        float wallRelZ = hereWall.z - terrainBaseAt(param_101, param_102);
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
        float _15708;
        if (worldSpaceAO)
        {
            float3 param_103 = hereWall;
            float2 param_104 = horizN;
            _15708 = wallCornerAO(param_103, param_104);
        }
        else
        {
            _15708 = 0.0f;
        }
        float cornerOcc = _15708;
        float cornerAO = 1.0f - ((0.3400000035762786865234375f * aoStr) * cornerOcc);
        float wallFloorZ = (hereWall.z - wallRelZ) + (storyIdx * 2.9500000476837158203125f);
        float _15736;
        if (hasVoxels && worldSpaceAO)
        {
            float3 param_105 = hereWall;
            float2 param_106 = horizN;
            float param_107 = wallFloorZ;
            int2 param_108 = vSize;
            int param_109 = vHalfH;
            float param_110 = vTopMarginHalf;
            int2 param_111 = vSliceMax;
            float2 param_112 = lotSz;
            _15736 = voxelWallAO(param_105, param_106, param_107, param_108, param_109, param_110, param_111, param_112) * (1.0f - (0.7200000286102294921875f * cornerOcc));
        }
        else
        {
            _15736 = 0.0f;
        }
        float staticWallOcc = _15736;
        float _15764;
        if (worldSpaceAO)
        {
            float3 param_113 = hereWall;
            float2 param_114 = horizN;
            _15764 = simWallProximityAO(param_113, param_114) * (1.0f - (0.64999997615814208984375f * cornerOcc));
        }
        else
        {
            _15764 = 0.0f;
        }
        float simWallOcc = _15764;
        float combinedWallOcc = max(staticWallOcc, simWallOcc);
        float vWallOcc = staticWallOcc + ((combinedWallOcc - staticWallOcc) * 0.5f);
        float vWallAO = 1.0f - ((0.439999997615814208984375f * aoStr) * vWallOcc);
        occlusion = lerp(occlusion, 1.0f, (0.7200000286102294921875f * isVertical) * cornerOcc);
        occlusion = max(((occlusion * baseAO) * cornerAO) * vWallAO, 0.2199999988079071044921875f);
    }
    float isObjectSprite = (((float(centre.w < 0.25f) * (1.0f - onFlatFloor)) * (1.0f - isVertical)) * (1.0f - roofCalm)) * (1.0f - onDynamicSim);
    bool _15832 = ((!onSnow) && (isObjectSprite > 0.00999999977648258209228515625f)) && worldSpaceAO;
    bool _15838;
    if (_15832)
    {
        _15838 = ambient_params.y > 0.001000000047497451305389404296875f;
    }
    else
    {
        _15838 = _15832;
    }
    if (_15838)
    {
        float aoParam = clamp(ambient_params.y, 0.0f, 1.0f);
        uint _15849_dummy_parameter;
        float _15852;
        if (int2(spvTextureSize(objectAoMap, uint(0), _15849_dummy_parameter)).x > 1)
        {
            _15852 = (1.0f - objectAoMap.Load(int3(int2(gl_FragCoord.xy), 0)).x) * isObjectSprite;
        }
        else
        {
            _15852 = 0.0f;
        }
        float creviceOcc = _15852;
        float2 fineScene = (pixel - ambient_view.xy) / max(scale, 0.25f).xx;
        float2 param_115 = fineScene;
        float param_116 = pSmooth.z / 27.7128124237060546875f;
        bool param_117 = false;
        float2 param_118 = ambient_frame.xy;
        float3 hereObj = lotPoint(param_115, param_116, param_117, param_118);
        float2 param_119 = hereObj.xy;
        float param_120 = hereObj.z;
        float hereObjRelZ = hereObj.z - terrainBaseAt(param_119, param_120);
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
            bool _15952;
            if (hasVoxels)
            {
                _15952 = all(bool2(hereObj.xy.x >= 0.0f.xx.x, hereObj.xy.y >= 0.0f.xx.y));
            }
            else
            {
                _15952 = hasVoxels;
            }
            bool _15960;
            if (_15952)
            {
                _15960 = all(bool2(hereObj.xy.x < lotSz.x, hereObj.xy.y < lotSz.y));
            }
            else
            {
                _15960 = _15952;
            }
            if (_15960)
            {
                float2 param_121 = hereObj.xy;
                int param_122 = spriteRow;
                int2 param_123 = vSize;
                float3 selfGround = sampleBakedGroundAO(param_121, param_122, param_123);
                selfBase = clamp((0.23999999463558197021484375f + (selfGround.x * 0.579999983310699462890625f)) + (selfGround.y * 0.36000001430511474609375f), 0.0f, 1.0f);
            }
            float rootFade = 1.0f - smoothstep(0.0199999995529651641845703125f, 0.2599999904632568359375f, storySpriteZ);
            worldSpriteOcc += ((0.25f * selfBase) * rootFade);
        }
        float3 param_124 = hereObj;
        int param_125 = spriteRow;
        float param_126 = storySpriteZ;
        float wallCrevice = spriteWallProximityAO(param_124, param_125, param_126) * (1.0f - smoothstep(2.599999904632568359375f, 2.9500000476837158203125f, storySpriteZ));
        worldSpriteOcc += (0.25f * wallCrevice);
        worldSpriteOcc = clamp(worldSpriteOcc, 0.0f, 0.439999997615814208984375f) * isObjectSprite;
        float combinedObjOcc = 1.0f - ((1.0f - creviceOcc) * (1.0f - (worldSpriteOcc * (1.0f - (0.449999988079071044921875f * creviceOcc)))));
        occlusion = max(occlusion * (1.0f - (aoParam * combinedObjOcc)), 0.2199999988079071044921875f);
    }
    float lit = 1.0f;
    float litColumn = 1.0f;
    float litShell = 1.0f;
    float window = 0.0f;
    bool _16035 = ambient_sunLot.w > 0.0f;
    bool _16041;
    if (_16035)
    {
        _16041 = ambient_params.z > 0.001000000047497451305389404296875f;
    }
    else
    {
        _16041 = _16035;
    }
    bool _16050;
    if (_16041)
    {
        uint _16047_dummy_parameter;
        _16050 = int2(spvTextureSize(sunShadowMap, uint(0), _16047_dummy_parameter)).x > 1;
    }
    else
    {
        _16050 = _16041;
    }
    if (_16050)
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
    float3 _16137;
    if (centre.w > 0.25f)
    {
        _16137 = nSurf;
    }
    else
    {
        _16137 = normalize(lerp(spriteLampNormal, nSurf, onLevel2Floor.xxx));
    }
    float3 lampNormal = _16137;
    float fireGainEst = ambient_lamp.z * lerp(2.349999904632568359375f, 1.14999997615814208984375f, smoothstep(0.3499999940395355224609375f, 1.35000002384185791015625f, ambient_lamp.z));
    bool _16159 = lampCount > 0;
    bool _16172;
    if (_16159)
    {
        bool _16164 = ambient_lamp.z > 0.001000000047497451305389404296875f;
        bool _16171;
        if (!_16164)
        {
            _16171 = ambient_extent.z > 5.5f;
        }
        else
        {
            _16171 = _16164;
        }
        _16172 = _16171;
    }
    else
    {
        _16172 = _16159;
    }
    if (_16172)
    {
        float _16266;
        float _16322;
        float _16363;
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
                _16266 = reach * (1.41999995708465576171875f + (0.07999999821186065673828125f * flicker01));
            }
            else
            {
                _16266 = reach * 1.35000002384185791015625f;
            }
            float lampReach = _16266;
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
                _16322 = clamp((dot(lampNormal, direction_1) * 0.64999997615814208984375f) + 0.3499999940395355224609375f, 0.0f, 1.0f);
            }
            else
            {
                _16322 = clamp((dot(lampNormal, direction_1) * 0.7200000286102294921875f) + 0.2800000011920928955078125f, 0.0f, 1.0f);
            }
            float facing = _16322;
            facing = lerp(facing, 1.0f, nearBulb);
            float rawContrib = ((strength * flicker) * falloff) * facing;
            if (rawContrib < 0.00120000005699694156646728515625f)
            {
                continue;
            }
            bool _16358 = ambient_extent.z < 0.5f;
            bool _16374;
            if (_16358)
            {
                if (isFire)
                {
                    _16363 = fireGainEst;
                }
                else
                {
                    _16363 = ambient_lamp.z;
                }
                _16374 = (rawContrib * _16363) < 0.0005000000237487256526947021484375f;
            }
            else
            {
                _16374 = _16358;
            }
            if (_16374)
            {
                continue;
            }
            float3 lampLot = 0.0f.xxx;
            float sameSide = 1.0f;
            if (sides)
            {
                float2 param_127 = lamp.xy;
                float param_128 = lamp.z;
                bool param_129 = false;
                float2 param_130 = ambient_frame.xy;
                lampLot = lotPoint(param_127, param_128, param_129, param_130);
                float3 param_131 = lampLot;
                bool _16398 = indoors(param_131) > 0.25f;
                bool _16418;
                if (_16398)
                {
                    bool _16402 = roofCalm > 0.20000000298023223876953125f;
                    bool _16417;
                    if (!_16402)
                    {
                        bool _16407 = inside < 0.25f;
                        bool _16416;
                        if (_16407)
                        {
                            _16416 = hereSurf.z > (lampLot.z + 1.0f);
                        }
                        else
                        {
                            _16416 = _16407;
                        }
                        _16417 = _16416;
                    }
                    else
                    {
                        _16417 = _16402;
                    }
                    _16418 = _16417;
                }
                else
                {
                    _16418 = _16398;
                }
                if (_16418)
                {
                    continue;
                }
                float3 param_132 = hereSurf;
                float3 param_133 = lampLot;
                float param_134 = onFlatFloor;
                sameSide = lampFloorVis(param_132, param_133, param_134);
                if (sameSide <= 0.00999999977648258209228515625f)
                {
                    continue;
                }
                float3 param_135 = hereSurf;
                float3 param_136 = lampLot;
                float param_137 = onFlatFloor;
                float2 param_138 = horizN;
                sameSide *= lampWallVis(param_135, param_136, param_137, param_138);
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
            float3 param_139 = hereSurf;
            float3 param_140 = lampLot;
            float param_141 = onFlatFloor;
            float param_142 = isVertical;
            float param_143 = nUp;
            float2 param_144 = lerp(horizN, 0.0f.xx, onDynamicSim.xx);
            bool param_145 = isFire;
            float param_146 = onDynamicSim;
            float open = lampMarch(param_139, param_140, param_141, param_142, param_143, param_144, param_145, param_146);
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
    float _16558;
    if (ambient_tone.w >= 0.0f)
    {
        _16558 = clamp(ambient_tone.w, 0.0f, 1.0f);
    }
    else
    {
        _16558 = 0.5f + (0.449999988079071044921875f * lowSun);
    }
    float dayProgress = _16558;
    float param_147 = dayProgress;
    float3 param_148;
    float3 param_149;
    float3 param_150;
    dayPalette(param_147, param_148, param_149, param_150);
    float3 warmSun = param_148;
    float3 coolShade = param_149;
    float3 dayWindowColor = param_150;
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
    float _16657;
    if (hasObjectGTAO)
    {
        _16657 = lerp(1.0f, smoothstep(-0.4199999868869781494140625f, 0.519999980926513671875f, dot(bentNormal, sunViewDir)), 0.4199999868869781494140625f * isObjectSprite);
    }
    else
    {
        _16657 = 1.0f;
    }
    float bentSunOcc = _16657;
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
    bool _16798 = !onSnow;
    bool _16807;
    if (_16798)
    {
        uint _16804_dummy_parameter;
        _16807 = int2(spvTextureSize(sceneColorMap, uint(0), _16804_dummy_parameter)).x > 1;
    }
    else
    {
        _16807 = _16798;
    }
    if (_16807)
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
    float3 _16848;
    if (((!onSnow) && hasSceneAlbedo) && (occlusion < 0.999000012874603271484375f))
    {
        float param_151 = occlusion;
        float3 param_152 = bounceAlbedo;
        _16848 = lerp(occlusion.xxx, multiBounceAO(param_151, param_152), lerp(0.63999998569488525390625f, 0.2599999904632568359375f, isObjectSprite).xxx);
    }
    else
    {
        _16848 = occlusion.xxx;
    }
    float3 mbOcc = _16848;
    bool _16871 = (!onSnow) && worldSpaceAO;
    bool _16877;
    if (_16871)
    {
        _16877 = ambient_params.y > 0.001000000047497451305389404296875f;
    }
    else
    {
        _16877 = _16871;
    }
    float3 _16878;
    if (_16877)
    {
        float3 param_153 = hereSurf;
        float2 param_154 = horizN;
        float2 param_155 = nLot.xy;
        float param_156 = isVertical;
        float param_157 = onFlatFloor;
        float param_158 = onDynamicSim;
        int param_159 = storiesCount;
        _16878 = gatherRoomBounceGI(param_153, param_154, param_155, param_156, param_157, param_158, param_159);
    }
    else
    {
        _16878 = 0.0f.xxx;
    }
    float3 roomBounceGI = _16878;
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
    float _17059;
    if (dayProgress < 0.5f)
    {
        _17059 = smoothstep(0.550000011920928955078125f, 0.800000011920928955078125f, nightFactor) * (1.0f - smoothstep(0.85000002384185791015625f, 0.980000019073486328125f, nightFactor));
    }
    else
    {
        _17059 = smoothstep(0.2800000011920928955078125f, 0.579999983310699462890625f, nightFactor) * (1.0f - smoothstep(0.7200000286102294921875f, 0.959999978542327880859375f, nightFactor));
    }
    float twilight = _17059;
    float3 blueHour = float3(0.863165557384490966796875f, 0.99945485591888427734375f, 1.40832269191741943359375f);
    float lampShare = dot(totalLamps, float3(0.2125999927520751953125f, 0.715200006961822509765625f, 0.072200000286102294921875f)) / ((ambient_lamp.w + dot(totalLamps, float3(0.2125999927520751953125f, 0.715200006961822509765625f, 0.072200000286102294921875f))) + 9.9999997473787516355514526367188e-05f);
    tint = lerp(tint, blueHour, ((((twilight * lerp(1.0f, 0.3499999940395355224609375f, inside)) * ambient_tone.x) * 0.699999988079071044921875f) * (1.0f - lampShare)).xxx);
    float3 moonLit = float3(0.63999998569488525390625f, 0.819999992847442626953125f, 1.37999999523162841796875f);
    float3 moonShade = float3(0.540000021457672119140625f, 0.7200000286102294921875f, 1.440000057220458984375f);
    float3 moon = lerp(moonShade, moonLit, lit.xxx);
    tint = lerp(tint, moon, (((nightFactor * lerp(1.0f, 0.4199999868869781494140625f, inside)) * 0.87999999523162841796875f) * (1.0f - lampShare)).xxx);
    light *= tint;
    bool _17134 = nightFactor > 0.0500000007450580596923828125f;
    bool _17140;
    if (_17134)
    {
        _17140 = ambient_sunLot.w > 0.0f;
    }
    else
    {
        _17140 = _17134;
    }
    bool _17146;
    if (_17140)
    {
        _17146 = centre.w > 0.25f;
    }
    else
    {
        _17146 = _17140;
    }
    if (_17146)
    {
        float3 param_160 = here;
        float param_161 = onGround;
        float2 spill = windowSpillInfo(param_160, param_161);
        float3 spillColor = lerp(float3(1.0f, 0.819999992847442626953125f, 0.579999983310699462890625f), float3(1.0f, 0.3400000035762786865234375f, 0.0500000007450580596923828125f), spill.y.xxx);
        light += (spillColor * (((occlusion * 0.699999988079071044921875f) * nightFactor) * spill.x));
    }
    bool _17174 = ambient_weather.x > 0.60000002384185791015625f;
    bool _17181;
    if (!_17174)
    {
        _17181 = ambient_skyExtra.z > 0.5f;
    }
    else
    {
        _17181 = _17174;
    }
    bool _17187;
    if (_17181)
    {
        _17187 = ambient_skyExtra.y < 0.5f;
    }
    else
    {
        _17187 = _17181;
    }
    if (_17187)
    {
        float lSlot = floor(ambient_weather.z / 7.0f);
        float _17199;
        if (ambient_skyExtra.z > 0.5f)
        {
            _17199 = 0.550000011920928955078125f;
        }
        else
        {
            _17199 = (ambient_weather.x - 0.60000002384185791015625f) * 1.60000002384185791015625f;
        }
        float lChance = _17199;
        float2 param_162 = float2(lSlot, 3.0f);
        float lStrikes = step(hash12(param_162), lChance);
        float2 param_163 = float2(lSlot, 7.0f);
        float lDt = ((ambient_weather.z - (lSlot * 7.0f)) - 1.0f) - (4.0f * hash12(param_163));
        float _17231;
        if (lDt < 0.0f)
        {
            _17231 = 0.0f;
        }
        else
        {
            float _17241;
            if (lDt < 0.180000007152557373046875f)
            {
                _17241 = 0.0f;
            }
            else
            {
                _17241 = 0.699999988079071044921875f * exp((-(lDt - 0.180000007152557373046875f)) * 9.0f);
            }
            _17231 = exp((-lDt) * 10.0f) + _17241;
        }
        float lFlash = _17231;
        lFlash = clamp(lFlash * lStrikes, 0.0f, 1.0f);
        light += ((float3(0.85000002384185791015625f, 0.949999988079071044921875f, 1.25f) * occlusion) * ((lFlash * 0.75f) * lerp(0.550000011920928955078125f, 1.0f, outdoor)));
    }
    float _17274;
    if (ambient_skyExtra.x > 0.5f)
    {
        _17274 = 0.0f;
    }
    else
    {
        _17274 = ambient_weather.y * outdoor;
    }
    float rawWet = _17274;
    float3 param_164 = here;
    float wet = rawWet * architecturalExposure(param_164);
    float standing = 0.0f;
    if (rawWet > 0.0f)
    {
        bool _17297 = centre.w < 0.25f;
        bool _17303;
        if (_17297)
        {
            _17303 = ambient_sunLot.w > 0.0f;
        }
        else
        {
            _17303 = _17297;
        }
        bool _17315;
        if (_17303)
        {
            float2 param_165 = pixel;
            float3 param_166 = p;
            float3 param_167 = here;
            float3 param_168 = nSurf;
            _17315 = isRainRoofPixel(param_165, param_166, param_167, param_168);
        }
        else
        {
            _17315 = _17303;
        }
        bool onRoof = _17315;
        if (onRoof)
        {
            float3 param_169 = here + float3(0.0f, 0.0f, 0.449999988079071044921875f);
            float roofWet = rawWet * architecturalExposure(param_169);
            float2 param_170 = here.xy;
            float2 source = lotSource(param_170);
            float2 a = mul(source, float2x2(float2(0.800000011920928955078125f, 0.60000002384185791015625f), float2(-0.60000002384185791015625f, 0.800000011920928955078125f)));
            float2 b = mul(source, float2x2(float2(0.2800000011920928955078125f, -0.959999978542327880859375f), float2(0.959999978542327880859375f, 0.2800000011920928955078125f)));
            float2 param_171 = (a / 1.89999997615814208984375f.xx) + 5.30000019073486328125f.xx;
            float2 param_172 = (b / 0.85000002384185791015625f.xx) + 19.700000762939453125f.xx;
            float2 param_173 = float2((source.x * 2.599999904632568359375f) + (here.z * 0.4000000059604644775390625f), (source.y * 2.599999904632568359375f) - (here.z * 0.4000000059604644775390625f));
            float roofField = ((0.550000011920928955078125f * smoothNoise(param_171)) + (0.300000011920928955078125f * smoothNoise(param_172))) + (0.1500000059604644775390625f * smoothNoise(param_173));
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
                float2 param_174 = rid + 11.30000019073486328125f.xx;
                float2 param_175 = rid + 23.700000762939453125f.xx;
                float2 rdrop = (rid + 0.25f.xx) + (float2(hash12(param_174), hash12(param_175)) * 0.5f);
                float2 param_176 = rid + 5.099999904632568359375f.xx;
                float rage = frac((ambient_weather.z * (1.10000002384185791015625f + (0.64999997615814208984375f * ambient_weather.x))) + hash12(param_176));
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
                    float2 param_177 = here.xy;
                    float2 source_1 = lotSource(param_177);
                    float2 a_1 = mul(source_1, float2x2(float2(0.800000011920928955078125f, 0.60000002384185791015625f), float2(-0.60000002384185791015625f, 0.800000011920928955078125f)));
                    float2 b_1 = mul(source_1, float2x2(float2(0.2800000011920928955078125f, -0.959999978542327880859375f), float2(0.959999978542327880859375f, 0.2800000011920928955078125f)));
                    float2 c = mul(source_1, float2x2(float2(-0.60000002384185791015625f, 0.800000011920928955078125f), float2(-0.800000011920928955078125f, -0.60000002384185791015625f)));
                    float2 param_178 = a_1 / 2.400000095367431640625f.xx;
                    float2 param_179 = (b_1 / 1.14999997615814208984375f.xx) + 13.0f.xx;
                    float2 param_180 = (c / 0.550000011920928955078125f.xx) + 29.0f.xx;
                    float field = ((0.519999980926513671875f * smoothNoise(param_178)) + (0.3300000131130218505859375f * smoothNoise(param_179))) + (0.1500000059604644775390625f * smoothNoise(param_180));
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
