static const float _10643[5] = { 0.0625f, 0.25f, 0.375f, 0.25f, 0.0625f };
static const float _10737[3] = { -8.5f, -3.5f, 2.0f };
static const float3 _11087[8] = { float3(0.2199999988079071044921875f, -0.100000001490116119384765625f, 0.039999999105930328369140625f), float3(0.23000000417232513427734375f, 0.100000001490116119384765625f, 0.039999999105930328369140625f), float3(0.25f, 0.0f, 0.14000000059604644775390625f), float3(0.319999992847442626953125f, 0.0f, 0.07999999821186065673828125f), float3(0.2800000011920928955078125f, 0.0f, 0.3400000035762786865234375f), float3(0.449999988079071044921875f, 0.0f, 0.5f), float3(0.300000011920928955078125f, -0.14000000059604644775390625f, -0.2199999988079071044921875f), float3(0.300000011920928955078125f, 0.14000000059604644775390625f, -0.2199999988079071044921875f) };
static const float _11184[8] = { 1.0f, 1.0f, 0.85000002384185791015625f, 0.60000002384185791015625f, 0.7200000286102294921875f, 0.5f, 0.62000000476837158203125f, 0.62000000476837158203125f };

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
        bool _11972 = (hMax < 1.0f) && (vMax < 1.0f);
        bool _11981;
        if (_11972)
        {
            _11981 = abs(dL2 - dR2) < 0.00179999996908009052276611328125f;
        }
        else
        {
            _11981 = _11972;
        }
        bool _11989;
        if (_11981)
        {
            _11989 = abs(dU2 - dD2) < 0.00179999996908009052276611328125f;
        }
        else
        {
            _11989 = _11981;
        }
        if (_11989)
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
    bool _12071 = bridge < 1.0f;
    bool _12079;
    if (_12071)
    {
        _12079 = (rawDepth - bridge) > 0.000349999987520277500152587890625f;
    }
    else
    {
        _12079 = _12071;
    }
    return _12079 ? bridge : rawDepth;
}

int voxelAoRows(int2 oSize)
{
    int aoSize = max(1, (oSize.x / 4));
    return max(1, (((oSize.y - oSize.x) - 256) / (512 + aoSize)));
}

float3 lotPoint(float2 scene, float key, bool terrain, float2 frame)
{
    float2 local = scene - frame;
    float _393;
    if (terrain)
    {
        _393 = ((16.0f * key) - local.y) / 40.0f;
    }
    else
    {
        _393 = ((16.0f * key) - local.y) / 52.799999237060546875f;
    }
    float h = _393;
    float _417;
    if (terrain)
    {
        _417 = key;
    }
    else
    {
        _417 = key - (0.800000011920928955078125f * h);
    }
    float s = _417;
    float u = local.x / 32.0f;
    return float3(0.5f * (s + u), 0.5f * (s - u), h);
}

float groundAt(float2 pixel)
{
    int2 ip = clamp(int2(floor(pixel)), int2(0, 0), max((int2(ambient_extent.xy) - int2(1, 1)), int2(0, 0)));
    float ground = groundMap.Load(int3(ip, 0)).x;
    float _614;
    if (ground < 1.0f)
    {
        _614 = (((0.62000000476837158203125f - ground) / 0.0030000000260770320892333984375f) + ambient_view.w) * 27.7128124237060546875f;
    }
    else
    {
        _614 = -100000.0f;
    }
    return _614;
}

float terrainBaseClamped(float2 _point, float fallback)
{
    float2 size = ambient_drift.zw;
    bool _1557 = size.x <= 0.0f;
    bool _1564;
    if (!_1557)
    {
        _1564 = size.y <= 0.0f;
    }
    else
    {
        _1564 = _1557;
    }
    if (_1564)
    {
        return fallback;
    }
    int orientation = int(ambient_clouds.z + 0.5f);
    float2 _1577;
    if (orientation == 1)
    {
        _1577 = float2(_point.y, size.y - _point.x);
    }
    else
    {
        float2 _1591;
        if (orientation == 2)
        {
            _1591 = size - _point;
        }
        else
        {
            float2 _1600;
            if (orientation == 3)
            {
                _1600 = float2(size.x - _point.y, _point.x);
            }
            else
            {
                _1600 = _point;
            }
            _1591 = _1600;
        }
        _1577 = _1591;
    }
    float2 source = _1577;
    uint _1619_dummy_parameter;
    int2 mapSize = int2(spvTextureSize(overheadMap, uint(0), _1619_dummy_parameter));
    bool _1626 = mapSize.y >= (mapSize.x * 2);
    bool _1632;
    if (_1626)
    {
        _1632 = mapSize.x > 1;
    }
    else
    {
        _1632 = _1626;
    }
    int2 _1633;
    if (_1632)
    {
        _1633 = int2(mapSize.x, mapSize.x);
    }
    else
    {
        _1633 = mapSize;
    }
    int2 baseSize = _1633;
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
    float2 _1422;
    if (orientation == 1)
    {
        _1422 = float2(_point.y, size.y - _point.x);
    }
    else
    {
        float2 _1436;
        if (orientation == 2)
        {
            _1436 = size - _point;
        }
        else
        {
            float2 _1445;
            if (orientation == 3)
            {
                _1445 = float2(size.x - _point.y, _point.x);
            }
            else
            {
                _1445 = _point;
            }
            _1436 = _1445;
        }
        _1422 = _1436;
    }
    float2 source = _1422;
    bool _1463 = any(bool2(source.x < 0.0f.xx.x, source.y < 0.0f.xx.y));
    bool _1471;
    if (!_1463)
    {
        _1471 = any(bool2(source.x >= size.x, source.y >= size.y));
    }
    else
    {
        _1471 = _1463;
    }
    if (_1471)
    {
        return fallback;
    }
    uint _1479_dummy_parameter;
    int2 mapSize = int2(spvTextureSize(overheadMap, uint(0), _1479_dummy_parameter));
    bool _1486 = mapSize.y >= (mapSize.x * 2);
    bool _1492;
    if (_1486)
    {
        _1492 = mapSize.x > 1;
    }
    else
    {
        _1492 = _1486;
    }
    int2 _1493;
    if (_1492)
    {
        _1493 = int2(mapSize.x, mapSize.x);
    }
    else
    {
        _1493 = mapSize;
    }
    int2 baseSize = _1493;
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
    float _1732;
    if (slope > 0.100000001490116119384765625f)
    {
        _1732 = max(0.0f, (z - ground) / ((slope * 4.0f) / 3.0f));
    }
    else
    {
        _1732 = 0.0f;
    }
    return _1732;
}

int indoorBandH(int2 size)
{
    if (size.x <= 1)
    {
        return max(1, (size.y / 10));
    }
    int orient = int(ambient_clouds.z + 0.5f);
    int _649;
    if ((orient & 1) == 0)
    {
        _649 = int(ambient_drift.w + 0.5f);
    }
    else
    {
        _649 = int(ambient_drift.z + 0.5f);
    }
    int hTiles = _649;
    int margin = int(ambient_frame.w + 0.5f);
    int _670;
    if (hTiles > 0)
    {
        _670 = hTiles + (2 * margin);
    }
    else
    {
        _670 = size.x;
    }
    return _670;
}

int indoorStories()
{
    uint _688_dummy_parameter;
    int2 size = int2(spvTextureSize(indoorMap, uint(0), _688_dummy_parameter));
    int2 param = size;
    int bandH = indoorBandH(param);
    return max(1, (size.y / max(1, (5 * bandH))));
}

int maskCatFast(int2 at, int cat, int row, int2 size, int bandH, int stories)
{
    bool _779 = (row < 0) || (row >= stories);
    bool _786;
    if (!_779)
    {
        _786 = at.x < 0;
    }
    else
    {
        _786 = _779;
    }
    bool _793;
    if (!_786)
    {
        _793 = at.y < 0;
    }
    else
    {
        _793 = _786;
    }
    bool _802;
    if (!_793)
    {
        _802 = at.x >= size.x;
    }
    else
    {
        _802 = _793;
    }
    bool _810;
    if (!_802)
    {
        _810 = at.y >= bandH;
    }
    else
    {
        _810 = _802;
    }
    if (_810)
    {
        return 0;
    }
    int band = (cat * stories) + row;
    bool _821 = band < 0;
    bool _832;
    if (!_821)
    {
        _832 = ((band + 1) * bandH) > size.y;
    }
    else
    {
        _832 = _821;
    }
    if (_832)
    {
        return 0;
    }
    return int((indoorMap.Load(int3(int2(at.x, at.y + (band * bandH)), 0)).x * 255.0f) + 0.5f);
}

int maskCatAt(int2 at, int cat, int row)
{
    uint _857_dummy_parameter;
    int2 size = int2(spvTextureSize(indoorMap, uint(0), _857_dummy_parameter));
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
    float _894;
    if (code == 0)
    {
        _894 = fallback;
    }
    else
    {
        _894 = (ambient_contact.w + (float(row) * 2.9500000476837158203125f)) + (float(code - 1) / 8.0f);
    }
    return _894;
}

float matchArchWall(float3 rawHere, float2 sceneXY, float rawKey, float nSurfX, out float3 outWallPos, out float2 outWallN)
{
    outWallPos = rawHere;
    outWallN = 0.0f.xx;
    uint _8734_dummy_parameter;
    int2 mSize = int2(spvTextureSize(indoorMap, uint(0), _8734_dummy_parameter));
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
    float _8866;
    int _8903;
    int _8910;
    int _8932;
    float _8953;
    float _9069;
    float _9089;
    float2 _9109;
    float2 _9116;
    float2 _9127;
    float2 _9143;
    float2 _9154;
    float2 _9161;
    float _9257;
    float _9433;
    float _9599;
    for (int cy = 0; cy <= 1; cy++)
    {
        for (int cx = 0; cx <= 1; cx++)
        {
            int2 cell = baseCell + int2(cx, cy);
            bool _8823 = cell.x < 0;
            bool _8830;
            if (!_8823)
            {
                _8830 = cell.y < 0;
            }
            else
            {
                _8830 = _8823;
            }
            bool _8839;
            if (!_8830)
            {
                _8839 = cell.x >= mSize.x;
            }
            else
            {
                _8839 = _8830;
            }
            bool _8847;
            if (!_8839)
            {
                _8847 = cell.y >= bandH;
            }
            else
            {
                _8847 = _8839;
            }
            if (_8847)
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
                _8866 = shifted.z;
            }
            else
            {
                _8866 = ambient_contact.w + (float(baseCode - 1) / 8.0f);
            }
            float base0 = _8866;
            int rBase = clamp(int(floor((shifted.z - base0) / 2.9500000476837158203125f)), 0, stories - 1);
            int wBits = 0;
            for (int rOff = 0; rOff <= 2; rOff++)
            {
                if (rOff == 0)
                {
                    _8903 = rBase;
                }
                else
                {
                    if (rOff == 1)
                    {
                        _8910 = rBase - 1;
                    }
                    else
                    {
                        _8910 = rBase + 1;
                    }
                    _8903 = _8910;
                }
                int r = _8903;
                if ((r < 0) || (r >= stories))
                {
                    continue;
                }
                if (r == 0)
                {
                    _8932 = baseCode;
                }
                else
                {
                    int2 param_11 = cell;
                    int param_12 = 1;
                    int param_13 = r;
                    int2 param_14 = mSize;
                    int param_15 = bandH;
                    int param_16 = stories;
                    _8932 = maskCatFast(param_11, param_12, param_13, param_14, param_15, param_16);
                }
                int rowCode = _8932;
                if (rowCode == 0)
                {
                    _8953 = base0 + (float(r) * 2.9500000476837158203125f);
                }
                else
                {
                    _8953 = (ambient_contact.w + (float(r) * 2.9500000476837158203125f)) + (float(rowCode - 1) / 8.0f);
                }
                float floorZ = _8953;
                bool _8978 = shifted.z < (floorZ - 0.1599999964237213134765625f);
                bool _8988;
                if (!_8978)
                {
                    _8988 = shifted.z > ((floorZ + 2.9500000476837158203125f) + 0.07999999821186065673828125f);
                }
                else
                {
                    _8988 = _8978;
                }
                if (_8988)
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
                bool2 _9064 = (d <= 1).xx;
                float2 wn = float2(_9064.x ? float2(1.0f, 0.0f).x : float2(0.0f, 1.0f).x, _9064.y ? float2(1.0f, 0.0f).y : float2(0.0f, 1.0f).y);
                if (d <= 1)
                {
                    _9069 = clamp(atS.y - cMin.y, 0.0f, 1.0f);
                }
                else
                {
                    _9069 = clamp(atS.x - cMin.x, 0.0f, 1.0f);
                }
                float pS = _9069;
                if (d <= 1)
                {
                    _9089 = clamp(atR.y - cMin.y, 0.0f, 1.0f);
                }
                else
                {
                    _9089 = clamp(atR.x - cMin.x, 0.0f, 1.0f);
                }
                float pR = _9089;
                if (d == 0)
                {
                    _9109 = cMin;
                }
                else
                {
                    if (d == 1)
                    {
                        _9116 = float2(cMax.x, cMin.y);
                    }
                    else
                    {
                        if (d == 2)
                        {
                            _9127 = cMin;
                        }
                        else
                        {
                            _9127 = float2(cMin.x, cMax.y);
                        }
                        _9116 = _9127;
                    }
                    _9109 = _9116;
                }
                float2 segA = _9109;
                if (d == 0)
                {
                    _9143 = float2(cMin.x, cMax.y);
                }
                else
                {
                    if (d == 1)
                    {
                        _9154 = cMax;
                    }
                    else
                    {
                        if (d == 2)
                        {
                            _9161 = float2(cMax.x, cMin.y);
                        }
                        else
                        {
                            _9161 = cMax;
                        }
                        _9154 = _9161;
                    }
                    _9143 = _9154;
                }
                float2 segB = _9143;
                float2 clS = lerp(segA, segB, pS.xx);
                float2 clR = lerp(segA, segB, pR.xx);
                float dS = length(atS - clS);
                float dR = length(atR - clR);
                bool useR = (dot(atR - clR, wn) >= (-0.0199999995529651641845703125f)) && (dR < dS);
                float dist = useR ? dR : dS;
                float w = 1.0f - smoothstep(0.07999999821186065673828125f, 0.1599999964237213134765625f, dist);
                if (w > 0.0f)
                {
                    bool2 _9225 = useR.xx;
                    float2 closest = float2(_9225.x ? clR.x : clS.x, _9225.y ? clR.y : clS.y);
                    float pSeg = useR ? pR : pS;
                    float2 segMid = (segA + segB) * 0.5f;
                    float camDelta = (segMid.x + segMid.y) - (closest.x + closest.y);
                    if ((pSeg <= 0.00200000009499490261077880859375f) || (pSeg >= 0.99800002574920654296875f))
                    {
                        _9257 = (camDelta < (-0.20000000298023223876953125f)) ? 0.449999988079071044921875f : 0.14000000059604644775390625f;
                    }
                    else
                    {
                        _9257 = 0.0f;
                    }
                    float endPen = _9257;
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
                    bool2 _9403 = useR_1.xx;
                    float2 closest_1 = float2(_9403.x ? clR_1.x : clS_1.x, _9403.y ? clR_1.y : clS_1.y);
                    float pSeg_1 = useR_1 ? pR_1 : pS_1;
                    float2 segMid_1 = (segA_1 + segB_1) * 0.5f;
                    float camDelta_1 = (segMid_1.x + segMid_1.y) - (closest_1.x + closest_1.y);
                    if ((pSeg_1 <= 0.00200000009499490261077880859375f) || (pSeg_1 >= 0.99800002574920654296875f))
                    {
                        _9433 = (camDelta_1 < (-0.20000000298023223876953125f)) ? 0.449999988079071044921875f : 0.14000000059604644775390625f;
                    }
                    else
                    {
                        _9433 = 0.0f;
                    }
                    float endPen_1 = _9433;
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
                    bool2 _9571 = useR_2.xx;
                    float2 closest_2 = float2(_9571.x ? clR_2.x : clS_2.x, _9571.y ? clR_2.y : clS_2.y);
                    float pSeg_2 = useR_2 ? pR_2 : pS_2;
                    float2 segMid_2 = cMin + 0.5f.xx;
                    float camDelta_2 = (segMid_2.x + segMid_2.y) - (closest_2.x + closest_2.y);
                    if ((pSeg_2 <= 0.00200000009499490261077880859375f) || (pSeg_2 >= 0.99800002574920654296875f))
                    {
                        _9599 = (camDelta_2 < (-0.20000000298023223876953125f)) ? 0.449999988079071044921875f : 0.14000000059604644775390625f;
                    }
                    else
                    {
                        _9599 = 0.0f;
                    }
                    float endPen_2 = _9599;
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
    bool _3508 = any(bool2(op0.x < 0.0f.xx.x, op0.y < 0.0f.xx.y));
    bool _3518;
    if (!_3508)
    {
        _3518 = op0.x >= float(oSize.x);
    }
    else
    {
        _3518 = _3508;
    }
    bool _3527;
    if (!_3518)
    {
        _3527 = op0.y >= float(halfH);
    }
    else
    {
        _3527 = _3518;
    }
    if (_3527)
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
    bool _3591 = any(bool2(op1.x < 0.0f.xx.x, op1.y < 0.0f.xx.y));
    bool _3601;
    if (!_3591)
    {
        _3601 = op1.x >= float(oSize.x);
    }
    else
    {
        _3601 = _3591;
    }
    bool _3610;
    if (!_3601)
    {
        _3610 = op1.y >= float(halfH);
    }
    else
    {
        _3610 = _3601;
    }
    if (_3610)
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
    uint _918_dummy_parameter;
    int2 mSize = int2(spvTextureSize(indoorMap, uint(0), _918_dummy_parameter));
    int2 param = mSize;
    int bandH = indoorBandH(param);
    int stories = max(1, (mSize.y / max(1, (5 * bandH))));
    float2 cell = (lot.xy + ambient_frame.w.xx) - 0.5f.xx;
    int2 base = int2(floor(cell));
    float2 f = clamp(((frac(cell) - 0.5f.xx) / 0.20000000298023223876953125f.xx) + 0.5f.xx, 0.0f.xx, 1.0f.xx);
    float sum = 0.0f;
    float _971;
    float _984;
    float2 _1096;
    float2 _1104;
    for (int i = 0; i < 4; i++)
    {
        if ((i & 1) == 1)
        {
            _971 = f.x;
        }
        else
        {
            _971 = 1.0f - f.x;
        }
        if ((i >> 1) == 1)
        {
            _984 = f.y;
        }
        else
        {
            _984 = 1.0f - f.y;
        }
        float weight = _971 * _984;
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
            _1096 = float2(1.0f, -1.0f);
        }
        else
        {
            if (part == 2)
            {
                _1104 = float2(-1.0f, 1.0f);
            }
            else
            {
                bool2 _1114 = (part == 3).xx;
                _1104 = float2(_1114.x ? (-1.0f).xx.x : 1.0f.xx.x, _1114.y ? (-1.0f).xx.y : 1.0f.xx.y);
            }
            _1096 = _1104;
        }
        float2 toward = _1096;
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
    float2 _2275;
    if (part == 1)
    {
        _2275 = float2(1.0f, -1.0f);
    }
    else
    {
        float2 _2281;
        if (part == 2)
        {
            _2281 = float2(-1.0f, 1.0f);
        }
        else
        {
            bool2 _2287 = (part == 3).xx;
            _2281 = float2(_2287.x ? (-1.0f).xx.x : 1.0f.xx.x, _2287.y ? (-1.0f).xx.y : 1.0f.xx.y);
        }
        _2275 = _2281;
    }
    float2 toward = _2275;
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
    uint _8122_dummy_parameter;
    float2 gridSize = float2(int2(spvTextureSize(heightMap, uint(0), _8122_dummy_parameter)));
    float occ = 0.0f;
    float _8136;
    float _8144;
    float _8153;
    int2 _8251;
    int2 _8257;
    float2 _8270;
    float2 _8279;
    float2 _8288;
    float2 _8329;
    float2 _8338;
    float2 _8347;
    for (int d = 0; d < 4; d++)
    {
        if (d == 0)
        {
            _8136 = u.x;
        }
        else
        {
            if (d == 1)
            {
                _8144 = 1.0f - u.x;
            }
            else
            {
                if (d == 2)
                {
                    _8153 = u.y;
                }
                else
                {
                    _8153 = 1.0f - u.y;
                }
                _8144 = _8153;
            }
            _8136 = _8144;
        }
        float dist = _8136;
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
                _8251 = int2(-1, 0);
            }
            else
            {
                if (d == 1)
                {
                    _8257 = int2(1, 0);
                }
                else
                {
                    bool2 _8263 = (d == 2).xx;
                    _8257 = int2(_8263.x ? int2(0, -1).x : int2(0, 1).x, _8263.y ? int2(0, -1).y : int2(0, 1).y);
                }
                _8251 = _8257;
            }
            int2 _step = _8251;
            if (d == 0)
            {
                _8270 = float2(0.9900000095367431640625f, u.y);
            }
            else
            {
                if (d == 1)
                {
                    _8279 = float2(0.00999999977648258209228515625f, u.y);
                }
                else
                {
                    if (d == 2)
                    {
                        _8288 = float2(u.x, 0.9900000095367431640625f);
                    }
                    else
                    {
                        _8288 = float2(u.x, 0.00999999977648258209228515625f);
                    }
                    _8279 = _8288;
                }
                _8270 = _8279;
            }
            float2 nbrU = _8270;
            int2 param_13 = cell + _step;
            int param_14 = row;
            float2 param_15 = nbrU;
            int rNbr = effectiveRoomAt(param_13, param_14, param_15);
            bool _8313 = rHere == rNbr;
            bool _8322;
            if (!_8313)
            {
                _8322 = (rHere == 0) && (rNbr == 0);
            }
            else
            {
                _8322 = _8313;
            }
            if (_8322)
            {
                continue;
            }
            if (d == 0)
            {
                _8329 = float2(0.0f, u.y);
            }
            else
            {
                if (d == 1)
                {
                    _8338 = float2(1.0f, u.y);
                }
                else
                {
                    if (d == 2)
                    {
                        _8347 = float2(u.x, 0.0f);
                    }
                    else
                    {
                        _8347 = float2(u.x, 1.0f);
                    }
                    _8338 = _8347;
                }
                _8329 = _8338;
            }
            float2 edgeLocal = _8329;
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
                float _8625;
                if (part <= 2)
                {
                    _8625 = abs(u.x - u.y) * 0.707106769084930419921875f;
                }
                else
                {
                    _8625 = abs((u.x + u.y) - 1.0f) * 0.707106769084930419921875f;
                }
                float dist_5 = _8625;
                if (dist_5 < 0.560000002384185791015625f)
                {
                    float2 _8652;
                    if (part <= 2)
                    {
                        _8652 = (0.5f * (u.x + u.y)).xx;
                    }
                    else
                    {
                        _8652 = float2(0.5f * ((u.x - u.y) + 1.0f), 0.5f * ((u.y - u.x) + 1.0f));
                    }
                    float2 edgeLocal_1 = _8652;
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
    bool _10325 = p.x < (-0.5f);
    bool _10332;
    if (!_10325)
    {
        _10332 = p.y < (-0.5f);
    }
    else
    {
        _10332 = _10325;
    }
    bool _10341;
    if (!_10332)
    {
        _10341 = p.x >= float(aoSize);
    }
    else
    {
        _10341 = _10332;
    }
    bool _10350;
    if (!_10341)
    {
        _10350 = p.y >= float(aoSize);
    }
    else
    {
        _10350 = _10341;
    }
    if (_10350)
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
    uint _3259_dummy_parameter;
    float2 wSize = float2(int2(spvTextureSize(worldDepthMap, uint(0), _3259_dummy_parameter)));
    float2 wp = ambient_shadowView.xy + (scene * ambient_shadowView.z);
    bool _3273 = any(bool2(wp.x < 0.5f.xx.x, wp.y < 0.5f.xx.y));
    bool _3283;
    if (!_3273)
    {
        float2 _3280 = wSize - 0.5f.xx;
        _3283 = any(bool2(wp.x >= _3280.x, wp.y >= _3280.y));
    }
    else
    {
        _3283 = _3273;
    }
    if (_3283)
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
    bool _10519 = wpC.x < (ambient_dynShadowBounds.x - 8.0f);
    bool _10529;
    if (!_10519)
    {
        _10529 = wpC.y < (ambient_dynShadowBounds.y - 8.0f);
    }
    else
    {
        _10529 = _10519;
    }
    bool _10539;
    if (!_10529)
    {
        _10539 = wpC.x > (ambient_dynShadowBounds.z + 8.0f);
    }
    else
    {
        _10539 = _10529;
    }
    bool _10549;
    if (!_10539)
    {
        _10549 = wpC.y > (ambient_dynShadowBounds.w + 8.0f);
    }
    else
    {
        _10549 = _10539;
    }
    if (_10549)
    {
        return 0.0f;
    }
    uint _10556_dummy_parameter;
    float2 wSize = float2(int2(spvTextureSize(worldDepthMap, uint(0), _10556_dummy_parameter)));
    bool _10561 = any(bool2(wpC.x < 8.0f.xx.x, wpC.y < 8.0f.xx.y));
    bool _10571;
    if (!_10561)
    {
        float2 _10568 = wSize - 8.0f.xx;
        _10571 = any(bool2(wpC.x >= _10568.x, wpC.y >= _10568.y));
    }
    else
    {
        _10571 = _10561;
    }
    if (_10571)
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
        float wy = _10643[iy + 2];
        for (int ix = -2; ix <= 2; ix++)
        {
            float3 q = float3(here.xy + (float2(float(ix), float(iy)) * 0.034000001847743988037109375f), here.z + 0.054999999701976776123046875f);
            float3 param = q;
            float param_1 = 0.100000001490116119384765625f;
            acc += (dynamicSimOccAt(param, param_1) * (_10643[ix + 2] * wy));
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
        float sy = ambient_view.y + ((snapScene.y + _10737[r]) * scale);
        bool _10748 = sy < 0.0f;
        bool _10757;
        if (!_10748)
        {
            _10757 = sy > float(limit.y);
        }
        else
        {
            _10757 = _10748;
        }
        if (_10757)
        {
            continue;
        }
        int iy = int(floor(sy));
        for (int c = -6; c <= 6; c++)
        {
            float sx = ambient_view.x + ((snapScene.x + (float(c) * 2.5f)) * scale);
            bool _10787 = sx < 0.0f;
            bool _10796;
            if (!_10787)
            {
                _10796 = sx > float(limit.x);
            }
            else
            {
                _10796 = _10787;
            }
            if (_10796)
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
    int2 _9892;
    int2 _9898;
    float2 _9925;
    float2 _9932;
    float2 _9943;
    float2 _9959;
    float2 _9970;
    float2 _9977;
    float2 _10011;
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
                    _9892 = int2(-1, 0);
                }
                else
                {
                    if (d == 1)
                    {
                        _9898 = int2(1, 0);
                    }
                    else
                    {
                        bool2 _9904 = (d == 2).xx;
                        _9898 = int2(_9904.x ? int2(0, -1).x : int2(0, 1).x, _9904.y ? int2(0, -1).y : int2(0, 1).y);
                    }
                    _9892 = _9898;
                }
                int2 _step = _9892;
                float perpWeight = 1.0f - smoothstep(0.7599999904632568359375f, 0.949999988079071044921875f, -dot(float2(_step), horizN));
                if (perpWeight <= 0.001000000047497451305389404296875f)
                {
                    continue;
                }
                if (d == 0)
                {
                    _9925 = cMin;
                }
                else
                {
                    if (d == 1)
                    {
                        _9932 = float2(cMax.x, cMin.y);
                    }
                    else
                    {
                        if (d == 2)
                        {
                            _9943 = cMin;
                        }
                        else
                        {
                            _9943 = float2(cMin.x, cMax.y);
                        }
                        _9932 = _9943;
                    }
                    _9925 = _9932;
                }
                float2 segA = _9925;
                if (d == 0)
                {
                    _9959 = float2(cMin.x, cMax.y);
                }
                else
                {
                    if (d == 1)
                    {
                        _9970 = cMax;
                    }
                    else
                    {
                        if (d == 2)
                        {
                            _9977 = float2(cMax.x, cMin.y);
                        }
                        else
                        {
                            _9977 = cMax;
                        }
                        _9970 = _9977;
                    }
                    _9959 = _9970;
                }
                float2 segB = _9959;
                float frontHemi = smoothstep(0.14000000059604644775390625f, 0.449999988079071044921875f, max(dot(segA - planePos, horizN), dot(segB - planePos, horizN)));
                if (frontHemi <= 0.001000000047497451305389404296875f)
                {
                    continue;
                }
                if (d <= 1)
                {
                    _10011 = float2(segA.x, clamp(at.y, cMin.y, cMax.y));
                }
                else
                {
                    _10011 = float2(clamp(at.x, cMin.x, cMax.x), segA.y);
                }
                float2 closest = _10011;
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
    float _2902;
    if (f00 == 0)
    {
        _2902 = 0.0f;
    }
    else
    {
        _2902 = smoothstep(-pad, 0.039999999105930328369140625f, ((float(f00) / 256.0f) - 16.0f) - key) * smoothstep(-pad, 0.039999999105930328369140625f, key - ((float((r00.z * 256) + r00.w) / 256.0f) - 16.0f));
    }
    float v00 = _2902;
    float _2935;
    if (f10 == 0)
    {
        _2935 = 0.0f;
    }
    else
    {
        _2935 = smoothstep(-pad, 0.039999999105930328369140625f, ((float(f10) / 256.0f) - 16.0f) - key) * smoothstep(-pad, 0.039999999105930328369140625f, key - ((float((r10.z * 256) + r10.w) / 256.0f) - 16.0f));
    }
    float v10 = _2935;
    float _2967;
    if (f01 == 0)
    {
        _2967 = 0.0f;
    }
    else
    {
        _2967 = smoothstep(-pad, 0.039999999105930328369140625f, ((float(f01) / 256.0f) - 16.0f) - key) * smoothstep(-pad, 0.039999999105930328369140625f, key - ((float((r01.z * 256) + r01.w) / 256.0f) - 16.0f));
    }
    float v01 = _2967;
    float _2999;
    if (f11 == 0)
    {
        _2999 = 0.0f;
    }
    else
    {
        _2999 = smoothstep(-pad, 0.039999999105930328369140625f, ((float(f11) / 256.0f) - 16.0f) - key) * smoothstep(-pad, 0.039999999105930328369140625f, key - ((float((r11.z * 256) + r11.w) / 256.0f) - 16.0f));
    }
    float v11 = _2999;
    return lerp(lerp(v00, v10, f.x), lerp(v01, v11, f.x), f.y);
}

float dualViewHullAtPrecomp(float3 q, int2 oSize, int halfH, float topMarginHalf, int2 sliceMax, float2 lotSz, float spreadPx)
{
    float pad = 0.180000007152557373046875f + (0.0199999995529651641845703125f * spreadPx);
    float2 op0 = float2(((q.x - q.y) + lotSz.x) * 16.0f, (((q.x + q.y) * 8.0f) - (q.z * 20.0f)) + topMarginHalf);
    bool _3092 = any(bool2(op0.x < 0.0f.xx.x, op0.y < 0.0f.xx.y));
    bool _3102;
    if (!_3092)
    {
        _3102 = op0.x >= float(oSize.x);
    }
    else
    {
        _3102 = _3092;
    }
    bool _3111;
    if (!_3102)
    {
        _3111 = op0.y >= float(halfH);
    }
    else
    {
        _3111 = _3102;
    }
    if (_3111)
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
    bool _3178 = any(bool2(op1.x < 0.0f.xx.x, op1.y < 0.0f.xx.y));
    bool _3188;
    if (!_3178)
    {
        _3188 = op1.x >= float(oSize.x);
    }
    else
    {
        _3188 = _3178;
    }
    bool _3197;
    if (!_3188)
    {
        _3197 = op1.y >= float(halfH);
    }
    else
    {
        _3197 = _3188;
    }
    if (_3197)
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
    float _11163;
    for (int i = 0; i < 8; i++)
    {
        float3 o = _11087[i];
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
            _11163 = dualViewHullAtPrecomp(param_10, param_11, param_12, param_13, param_14, param_15, param_16);
        }
        else
        {
            _11163 = 0.0f;
        }
        float occ = _11163;
        sum += (occ * _11184[i]);
        wSum += _11184[i];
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
    bool _11248 = wp.x < (ambient_dynShadowBounds.x - 8.0f);
    bool _11258;
    if (!_11248)
    {
        _11258 = wp.y < (ambient_dynShadowBounds.y - 8.0f);
    }
    else
    {
        _11258 = _11248;
    }
    bool _11268;
    if (!_11258)
    {
        _11268 = wp.x > (ambient_dynShadowBounds.z + 8.0f);
    }
    else
    {
        _11268 = _11258;
    }
    bool _11278;
    if (!_11268)
    {
        _11278 = wp.y > (ambient_dynShadowBounds.w + 8.0f);
    }
    else
    {
        _11278 = _11268;
    }
    if (_11278)
    {
        return 0.0f;
    }
    uint _11285_dummy_parameter;
    float2 wSize = float2(int2(spvTextureSize(worldDepthMap, uint(0), _11285_dummy_parameter)));
    bool _11290 = any(bool2(wp.x < 6.0f.xx.x, wp.y < 6.0f.xx.y));
    bool _11300;
    if (!_11290)
    {
        float2 _11297 = wSize - 6.0f.xx;
        _11300 = any(bool2(wp.x >= _11297.x, wp.y >= _11297.y));
    }
    else
    {
        _11300 = _11290;
    }
    if (_11300)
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
    float _9696;
    float _9704;
    float _9713;
    for (int d = 0; d < 4; d++)
    {
        if ((wEdges & (1 << d)) == 0)
        {
            continue;
        }
        if (d == 0)
        {
            _9696 = u.x;
        }
        else
        {
            if (d == 1)
            {
                _9704 = 1.0f - u.x;
            }
            else
            {
                if (d == 2)
                {
                    _9713 = u.y;
                }
                else
                {
                    _9713 = 1.0f - u.y;
                }
                _9704 = _9713;
            }
            _9696 = _9704;
        }
        float dist = _9696;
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
    float2 _5262;
    if (part == 1)
    {
        _5262 = float2(1.0f, -1.0f);
    }
    else
    {
        float2 _5268;
        if (part == 2)
        {
            _5268 = float2(-1.0f, 1.0f);
        }
        else
        {
            bool2 _5274 = (part == 3).xx;
            _5268 = float2(_5274.x ? (-1.0f).xx.x : 1.0f.xx.x, _5274.y ? (-1.0f).xx.y : 1.0f.xx.y);
        }
        _5262 = _5268;
    }
    float2 toward = _5262;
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
    float _5426;
    for (int s = sMin; s <= sMax; s++)
    {
        float nomZ = base0 + (float(s) * 2.9500000476837158203125f);
        bool _5385 = nomZ > (zMin + 0.0500000007450580596923828125f);
        bool _5392;
        if (_5385)
        {
            _5392 = nomZ < (zMax - 0.0500000007450580596923828125f);
        }
        else
        {
            _5392 = _5385;
        }
        bool between = _5392;
        bool _5395 = onFlatFloor > 0.5f;
        bool _5404;
        if (_5395)
        {
            _5404 = lampLot.z < (here.z - 0.20000000298023223876953125f);
        }
        else
        {
            _5404 = _5395;
        }
        bool _5413;
        if (_5404)
        {
            _5413 = abs(here.z - nomZ) < 0.23999999463558197021484375f;
        }
        else
        {
            _5413 = _5404;
        }
        bool underReceiverFloor = _5413;
        if ((!between) && (!underReceiverFloor))
        {
            continue;
        }
        if (abs(dz) > 9.9999997473787516355514526367188e-05f)
        {
            _5426 = clamp((nomZ - lampLot.z) / dz, 0.0f, 1.0f);
        }
        else
        {
            _5426 = 1.0f;
        }
        float t = _5426;
        float2 p = lerp(lampLot.xy, here.xy, t.xx) + ambient_frame.w.xx;
        int2 c = int2(floor(p));
        int2 param_6 = c;
        int param_7 = s;
        float param_8 = nomZ;
        float slabZ = floorAt(param_6, param_7, param_8);
        bool _5466 = slabZ > (zMin + 0.0500000007450580596923828125f);
        bool _5473;
        if (_5466)
        {
            _5473 = slabZ < (zMax - 0.0500000007450580596923828125f);
        }
        else
        {
            _5473 = _5466;
        }
        bool slabBetween = _5473;
        bool _5476 = onFlatFloor > 0.5f;
        bool _5484;
        if (_5476)
        {
            _5484 = lampLot.z < (slabZ - 0.20000000298023223876953125f);
        }
        else
        {
            _5484 = _5476;
        }
        bool _5493;
        if (_5484)
        {
            _5493 = abs(here.z - slabZ) < 0.23999999463558197021484375f;
        }
        else
        {
            _5493 = _5484;
        }
        bool slabUnderFloor = _5493;
        bool _5496 = slabBetween || slabUnderFloor;
        bool _5509;
        if (_5496)
        {
            int2 param_9 = c;
            int param_10 = s;
            float2 param_11 = p - float2(c);
            _5509 = hasFloorSlabAt(param_9, param_10, param_11);
        }
        else
        {
            _5509 = _5496;
        }
        if (_5509)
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
    uint _5553_dummy_parameter;
    int2 maskTexSize = int2(spvTextureSize(indoorMap, uint(0), _5553_dummy_parameter));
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
    float _5692;
    float _5763;
    float _5786;
    float _5863;
    int2 _5939;
    float _5973;
    float2 _6011;
    int _6027;
    int _6048;
    float _6082;
    int2 _6148;
    for (int i = 0; i < 28; i++)
    {
        bool _5632 = cell.x < 0;
        bool _5638;
        if (_5632)
        {
            _5638 = stepDir.x <= 0;
        }
        else
        {
            _5638 = _5632;
        }
        bool _5653;
        if (!_5638)
        {
            bool _5646 = cell.x >= maskTexSize.x;
            bool _5652;
            if (_5646)
            {
                _5652 = stepDir.x >= 0;
            }
            else
            {
                _5652 = _5646;
            }
            _5653 = _5652;
        }
        else
        {
            _5653 = _5638;
        }
        bool _5666;
        if (!_5653)
        {
            bool _5659 = cell.y < 0;
            bool _5665;
            if (_5659)
            {
                _5665 = stepDir.y <= 0;
            }
            else
            {
                _5665 = _5659;
            }
            _5666 = _5665;
        }
        else
        {
            _5666 = _5653;
        }
        bool _5680;
        if (!_5666)
        {
            bool _5673 = cell.y >= maskBandH;
            bool _5679;
            if (_5673)
            {
                _5679 = stepDir.y >= 0;
            }
            else
            {
                _5679 = _5673;
            }
            _5680 = _5679;
        }
        else
        {
            _5680 = _5666;
        }
        if (_5680)
        {
            break;
        }
        bool alongX = next.x < next.y;
        if (alongX)
        {
            _5692 = next.x;
        }
        else
        {
            _5692 = next.y;
        }
        float t = _5692;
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
                    _5763 = direction.x - direction.y;
                }
                else
                {
                    _5763 = direction.x + direction.y;
                }
                float denom = _5763;
                if (abs(denom) > 9.9999997473787516355514526367188e-05f)
                {
                    if (part <= 2)
                    {
                        _5786 = ((start.y - float(cell.y)) - (start.x - float(cell.x))) / denom;
                    }
                    else
                    {
                        _5786 = ((1.0f - (start.x - float(cell.x))) - (start.y - float(cell.y))) / denom;
                    }
                    float tDiag = _5786;
                    bool _5826 = tDiag > max(tPrev, 0.02999999932944774627685546875f);
                    bool _5833;
                    if (_5826)
                    {
                        _5833 = tDiag <= (segEnd + 9.9999997473787516355514526367188e-05f);
                    }
                    else
                    {
                        _5833 = _5826;
                    }
                    if (_5833)
                    {
                        float2 uDiag = (start + (direction * tDiag)) - float2(cell);
                        bool _5849 = all(bool2(uDiag.x >= (-0.00999999977648258209228515625f).xx.x, uDiag.y >= (-0.00999999977648258209228515625f).xx.y));
                        bool _5857;
                        if (_5849)
                        {
                            _5857 = all(bool2(uDiag.x <= 1.0099999904632568359375f.xx.x, uDiag.y <= 1.0099999904632568359375f.xx.y));
                        }
                        else
                        {
                            _5857 = _5849;
                        }
                        if (_5857)
                        {
                            if (rowCell == 0)
                            {
                                _5863 = cellBase0;
                            }
                            else
                            {
                                int2 param_7 = cell;
                                int param_8 = rowCell;
                                float param_9 = cellBase0 + (float(rowCell) * 2.9500000476837158203125f);
                                _5863 = floorAt(param_7, param_8, param_9);
                            }
                            float floorH = _5863;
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
                _5939 = int2(stepDir.x, 0);
            }
            else
            {
                _5939 = int2(0, stepDir.y);
            }
            int2 to = cell + _5939;
            int2 param_10 = to;
            int param_11 = 1;
            int param_12 = 0;
            int toCode0 = maskCatAt(param_10, param_11, param_12);
            if ((cellCode0 | toCode0) != 0)
            {
                float zCross = here.z + (t * rise);
                if (cellCode0 != 0)
                {
                    _5973 = ambient_contact.w + (float(cellCode0 - 1) / 8.0f);
                }
                else
                {
                    _5973 = ambient_contact.w + (float(toCode0 - 1) / 8.0f);
                }
                float base0 = _5973;
                int row = clamp(int(floor(((zCross - base0) + 0.0500000007450580596923828125f) / 2.9500000476837158203125f)), 0, stories - 1);
                float2 crossing = start + (direction * t);
                if (alongX)
                {
                    _6011 = float2(float(stepDir.x), 0.0f);
                }
                else
                {
                    _6011 = float2(0.0f, float(stepDir.y));
                }
                float2 edgeStep = _6011;
                if (cellCode0 != 0)
                {
                    int2 param_13 = cell;
                    int param_14 = row;
                    float2 param_15 = (crossing - float2(cell)) - (edgeStep * 0.00999999977648258209228515625f);
                    _6027 = effectiveRoomAt(param_13, param_14, param_15);
                }
                else
                {
                    _6027 = 0;
                }
                int roomA = _6027;
                if (toCode0 != 0)
                {
                    int2 param_16 = to;
                    int param_17 = row;
                    float2 param_18 = (crossing - float2(to)) + (edgeStep * 0.00999999977648258209228515625f);
                    _6048 = effectiveRoomAt(param_16, param_17, param_18);
                }
                else
                {
                    _6048 = 0;
                }
                int roomB = _6048;
                bool _6068 = roomA != roomB;
                bool _6076;
                if (_6068)
                {
                    _6076 = (roomA > 0) || (roomB > 0);
                }
                else
                {
                    _6076 = _6068;
                }
                if (_6076)
                {
                    if (row == 0)
                    {
                        _6082 = base0;
                    }
                    else
                    {
                        int2 param_19 = to;
                        int param_20 = row;
                        float param_21 = base0 + (float(row) * 2.9500000476837158203125f);
                        int2 param_22 = cell;
                        int param_23 = row;
                        float param_24 = floorAt(param_19, param_20, param_21);
                        _6082 = floorAt(param_22, param_23, param_24);
                    }
                    float floorH_1 = _6082;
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
                _6148 = int2(stepDir.x, 0);
            }
            else
            {
                _6148 = int2(0, stepDir.y);
            }
            cell += _6148;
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
    bool _4718 = xy.x < (-0.449999988079071044921875f);
    bool _4725;
    if (!_4718)
    {
        _4725 = xy.y < (-0.449999988079071044921875f);
    }
    else
    {
        _4725 = _4718;
    }
    bool _4735;
    if (!_4725)
    {
        _4735 = xy.x > (lotSz.x + 0.449999988079071044921875f);
    }
    else
    {
        _4735 = _4725;
    }
    bool _4745;
    if (!_4735)
    {
        _4745 = xy.y > (lotSz.y + 0.449999988079071044921875f);
    }
    else
    {
        _4745 = _4735;
    }
    if (_4745)
    {
        return false;
    }
    int2 cg = clamp(int2(floor(xy * 8.0f)), int2(0, 0), (vAoSize - 1).xx);
    int y = vAoYBase + cg.y;
    int allMaxB = int((voxelMap.Load(int3(int2(cg.x, y), 0)).w * 255.0f) + 0.5f);
    bool _4777 = allMaxB == 0;
    bool _4790;
    if (!_4777)
    {
        _4790 = qMinZ > ((float(allMaxB - 1) * 0.125f) - 3.61999988555908203125f);
    }
    else
    {
        _4790 = _4777;
    }
    if (_4790)
    {
        return false;
    }
    int allMinB = int((voxelMap.Load(int3(int2(vAoSize + cg.x, y), 0)).w * 255.0f) + 0.5f);
    bool _4809 = allMinB > 0;
    bool _4820;
    if (_4809)
    {
        _4820 = qMaxZ < ((float(allMinB - 1) * 0.125f) - 4.38000011444091796875f);
    }
    else
    {
        _4820 = _4809;
    }
    if (_4820)
    {
        return false;
    }
    int s1MaxB = int((voxelMap.Load(int3(int2((2 * vAoSize) + cg.x, y), 0)).w * 255.0f) + 0.5f);
    bool _4840 = s1MaxB == 0;
    bool _4851;
    if (!_4840)
    {
        _4851 = qMinZ > ((float(s1MaxB - 1) * 0.125f) - 3.61999988555908203125f);
    }
    else
    {
        _4851 = _4840;
    }
    if (_4851)
    {
        int upMinB = int((voxelMap.Load(int3(int2((3 * vAoSize) + cg.x, y), 0)).w * 255.0f) + 0.5f);
        bool _4870 = upMinB == 0;
        bool _4881;
        if (!_4870)
        {
            _4881 = qMaxZ < ((float(upMinB - 1) * 0.125f) - 4.38000011444091796875f);
        }
        else
        {
            _4881 = _4870;
        }
        if (_4881)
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
    bool _4016 = maxR < 0.5f;
    bool _4027;
    if (!_4016)
    {
        _4027 = (maxR - 14.8999996185302734375f) < (kMin - pad);
    }
    else
    {
        _4027 = _4016;
    }
    if (_4027)
    {
        return 0.0f;
    }
    float4 gB = voxelMap.GatherBlue(_voxelMap_sampler, gUv) * 255.0f;
    bool _4041 = gR.x > 0.5f;
    bool _4051;
    if (_4041)
    {
        _4051 = (gR.x - 14.8999996185302734375f) >= (kMin - pad);
    }
    else
    {
        _4051 = _4041;
    }
    bool _4062;
    if (_4051)
    {
        _4062 = (gB.x - 16.1000003814697265625f) <= (kMax + pad);
    }
    else
    {
        _4062 = _4051;
    }
    bool _4065 = gR.y > 0.5f;
    bool _4075;
    if (_4065)
    {
        _4075 = (gR.y - 14.8999996185302734375f) >= (kMin - pad);
    }
    else
    {
        _4075 = _4065;
    }
    bool _4085;
    if (_4075)
    {
        _4085 = (gB.y - 16.1000003814697265625f) <= (kMax + pad);
    }
    else
    {
        _4085 = _4075;
    }
    bool _4088 = gR.z > 0.5f;
    bool _4098;
    if (_4088)
    {
        _4098 = (gR.z - 14.8999996185302734375f) >= (kMin - pad);
    }
    else
    {
        _4098 = _4088;
    }
    bool _4108;
    if (_4098)
    {
        _4108 = (gB.z - 16.1000003814697265625f) <= (kMax + pad);
    }
    else
    {
        _4108 = _4098;
    }
    bool _4111 = gR.w > 0.5f;
    bool _4121;
    if (_4111)
    {
        _4121 = (gR.w - 14.8999996185302734375f) >= (kMin - pad);
    }
    else
    {
        _4121 = _4111;
    }
    bool _4131;
    if (_4121)
    {
        _4131 = (gB.w - 16.1000003814697265625f) <= (kMax + pad);
    }
    else
    {
        _4131 = _4121;
    }
    bool4 cand = bool4(_4062, _4085, _4108, _4131);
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
    float _4363;
    if (f00 == 0)
    {
        _4363 = 0.0f;
    }
    else
    {
        _4363 = smoothstep(-pad, kTop, ((float(f00) / 256.0f) - 16.0f) - kMin) * smoothstep(-pad, kTop, kMax - ((float((r00.z * 256) + r00.w) / 256.0f) - 16.0f));
    }
    float v00 = _4363;
    float _4397;
    if (f10 == 0)
    {
        _4397 = 0.0f;
    }
    else
    {
        _4397 = smoothstep(-pad, kTop, ((float(f10) / 256.0f) - 16.0f) - kMin) * smoothstep(-pad, kTop, kMax - ((float((r10.z * 256) + r10.w) / 256.0f) - 16.0f));
    }
    float v10 = _4397;
    float _4431;
    if (f01 == 0)
    {
        _4431 = 0.0f;
    }
    else
    {
        _4431 = smoothstep(-pad, kTop, ((float(f01) / 256.0f) - 16.0f) - kMin) * smoothstep(-pad, kTop, kMax - ((float((r01.z * 256) + r01.w) / 256.0f) - 16.0f));
    }
    float v01 = _4431;
    float _4465;
    if (f11 == 0)
    {
        _4465 = 0.0f;
    }
    else
    {
        _4465 = smoothstep(-pad, kTop, ((float(f11) / 256.0f) - 16.0f) - kMin) * smoothstep(-pad, kTop, kMax - ((float((r11.z * 256) + r11.w) / 256.0f) - 16.0f));
    }
    float v11 = _4465;
    return lerp(lerp(v00, v10, f.x), lerp(v01, v11, f.x), f.y);
}

float evalHullInterval3D(float3 qSub, float3 halfStepQ, float pad, float kTop, int2 oSize, int halfH, float topMarginHalf, int2 sliceMax, float2 lotSz, float2 invVSize)
{
    float2 op0 = float2(((qSub.x - qSub.y) + lotSz.x) * 16.0f, (((qSub.x + qSub.y) * 8.0f) - (qSub.z * 20.0f)) + topMarginHalf);
    bool _4536 = any(bool2(op0.x < 0.0f.xx.x, op0.y < 0.0f.xx.y));
    bool _4546;
    if (!_4536)
    {
        _4546 = op0.x >= float(oSize.x);
    }
    else
    {
        _4546 = _4536;
    }
    bool _4555;
    if (!_4546)
    {
        _4555 = op0.y >= float(halfH);
    }
    else
    {
        _4555 = _4546;
    }
    if (_4555)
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
    bool _4643 = any(bool2(op1.x < 0.0f.xx.x, op1.y < 0.0f.xx.y));
    bool _4653;
    if (!_4643)
    {
        _4653 = op1.x >= float(oSize.x);
    }
    else
    {
        _4653 = _4643;
    }
    bool _4662;
    if (!_4653)
    {
        _4662 = op1.y >= float(halfH);
    }
    else
    {
        _4662 = _4653;
    }
    if (_4662)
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
    float2 _4918 = (-marginPx).xx;
    bool _4920 = any(bool2(op0Mid.x < _4918.x, op0Mid.y < _4918.y));
    bool _4932;
    if (!_4920)
    {
        _4932 = op0Mid.x >= (float(oSize.x) + marginPx);
    }
    else
    {
        _4932 = _4920;
    }
    bool _4943;
    if (!_4932)
    {
        _4943 = op0Mid.y >= (float(halfH) + marginPx);
    }
    else
    {
        _4943 = _4932;
    }
    if (_4943)
    {
        return;
    }
    float3 qBMid = float3(lotSz.y - qMid.y, qMid.x, qMid.z);
    float2 op1Mid = float2(((qBMid.x - qBMid.y) + lotSz.x) * 16.0f, (((qBMid.x + qBMid.y) * 8.0f) - (qBMid.z * 20.0f)) + topMarginHalf);
    float2 _4984 = (-marginPx).xx;
    bool _4986 = any(bool2(op1Mid.x < _4984.x, op1Mid.y < _4984.y));
    bool _4998;
    if (!_4986)
    {
        _4998 = op1Mid.x >= (float(oSize.x) + marginPx);
    }
    else
    {
        _4998 = _4986;
    }
    bool _5009;
    if (!_4998)
    {
        _5009 = op1Mid.y >= (float(halfH) + marginPx);
    }
    else
    {
        _5009 = _4998;
    }
    if (_5009)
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
    bool _3641 = any(bool2(wp.x < 0.5f.xx.x, wp.y < 0.5f.xx.y));
    bool _3651;
    if (!_3641)
    {
        float2 _3648 = wSize - 0.5f.xx;
        _3651 = any(bool2(wp.x >= _3648.x, wp.y >= _3648.y));
    }
    else
    {
        _3651 = _3641;
    }
    if (_3651)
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
    bool _3794 = wpMid.x < (ambient_dynShadowBounds.x - rBound);
    bool _3805;
    if (!_3794)
    {
        _3805 = wpMid.y < (ambient_dynShadowBounds.y - rBound);
    }
    else
    {
        _3805 = _3794;
    }
    bool _3816;
    if (!_3805)
    {
        _3816 = wpMid.x > (ambient_dynShadowBounds.z + rBound);
    }
    else
    {
        _3816 = _3805;
    }
    bool _3827;
    if (!_3816)
    {
        _3827 = wpMid.y > (ambient_dynShadowBounds.w + rBound);
    }
    else
    {
        _3827 = _3816;
    }
    if (_3827)
    {
        return;
    }
    bool _3835 = any(bool2(wpMid.x < (-3.0f).xx.x, wpMid.y < (-3.0f).xx.y));
    bool _3845;
    if (!_3835)
    {
        float2 _3842 = wSize + 3.0f.xx;
        _3845 = any(bool2(wpMid.x >= _3842.x, wpMid.y >= _3842.y));
    }
    else
    {
        _3845 = _3835;
    }
    if (_3845)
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
    bool _1801 = any(bool2(wp.x < 1.0f.xx.x, wp.y < 1.0f.xx.y));
    bool _1811;
    if (!_1801)
    {
        float2 _1808 = wSize - 1.0f.xx;
        _1811 = any(bool2(wp.x >= _1808.x, wp.y >= _1808.y));
    }
    else
    {
        _1811 = _1801;
    }
    if (_1811)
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
        uint _2057_dummy_parameter;
        float2 wSize = float2(int2(spvTextureSize(worldDepthMap, uint(0), _2057_dummy_parameter)));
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
    bool _2130 = any(bool2(pixel.x < 0.0f.xx.x, pixel.y < 0.0f.xx.y));
    bool _2139;
    if (!_2130)
    {
        _2139 = pixel.x >= ambient_extent.x;
    }
    else
    {
        _2139 = _2130;
    }
    bool _2148;
    if (!_2139)
    {
        _2148 = pixel.y >= ambient_extent.y;
    }
    else
    {
        _2148 = _2139;
    }
    if (_2148)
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
    uint _6248_dummy_parameter;
    float2 gridSize = float2(int2(spvTextureSize(heightMap, uint(0), _6248_dummy_parameter)));
    int2 hMax = int2(gridSize) - int2(1, 1);
    uint _6258_dummy_parameter;
    int2 vSize = int2(spvTextureSize(voxelMap, uint(0), _6258_dummy_parameter));
    bool hasVoxels = vSize.x > 1;
    float2 invVSize = 1.0f.xx / float2(max(vSize, int2(1, 1)));
    uint _6272_dummy_parameter;
    float2 wSize = float2(int2(spvTextureSize(worldDepthMap, uint(0), _6272_dummy_parameter)));
    int _6276;
    if (hasVoxels)
    {
        int2 param = vSize;
        _6276 = voxelAoRows(param);
    }
    else
    {
        _6276 = 1;
    }
    int vAoRows = _6276;
    int vHalfH = ((vSize.x / 2) + 128) + (256 * vAoRows);
    int vAoSize = vSize.x / 4;
    int vAoYBase = vHalfH * 2;
    bool _6304 = hasVoxels && (vAoSize > 0);
    bool _6313;
    if (_6304)
    {
        _6313 = vSize.y >= (vAoYBase + vAoSize);
    }
    else
    {
        _6313 = _6304;
    }
    bool hasColBounds = _6313;
    float vTopMarginHalf = float(64 + (256 * vAoRows));
    int2 vSliceMax = int2(vSize.x - 1, vHalfH - 1);
    float2 lotSz = max(ambient_drift.zw, 1.0f.xx);
    float2 rayProj = float2(32.0f * (outDir.x - outDir.y), (16.0f * (outDir.x + outDir.y)) - (40.0f * outDir.z));
    float projLen = length(rayProj);
    float2 _6356;
    if (projLen > 0.001000000047497451305389404296875f)
    {
        _6356 = rayProj / projLen.xx;
    }
    else
    {
        _6356 = float2(1.0f, 0.0f);
    }
    float2 rayDirPx = _6356;
    float2 rayPerp = float2(-rayDirPx.y, rayDirPx.x);
    float wScale = max(ambient_shadowView.z, 0.5f);
    float drBase = clamp(1.5f / max(projLen, 20.0f), 0.05200000107288360595703125f, 0.0719999969005584716796875f);
    float spanR = rEnd - rStart;
    float farAccel = max(0.0f, (spanR - (32.0f * drBase)) / 496.0f);
    float signedKeyRate = (outDir.x + outDir.y) + (0.800000011920928955078125f * outDir.z);
    float keyRate = abs(signedKeyRate);
    float keyPerPx = signedKeyRate / max(projLen * wScale, 1.0f);
    float horizLen = length(outDir.xy);
    float2 _6422;
    if (horizLen > 9.9999997473787516355514526367188e-05f)
    {
        _6422 = (float2(-outDir.y, outDir.x) / horizLen.xx) * 1.4500000476837158203125f;
    }
    else
    {
        _6422 = float2(1.4500000476837158203125f, 0.0f);
    }
    float2 perpTexel = _6422;
    float lightRadiusScenePx = isFire ? 11.0f : 7.0f;
    float2 diskJitter = 0.0f.xx;
    bool3 _6453 = (abs(outDir.z) < 0.920000016689300537109375f).xxx;
    float3 refAxis = float3(_6453.x ? float3(0.0f, 0.0f, 1.0f).x : float3(1.0f, 0.0f, 0.0f).x, _6453.y ? float3(0.0f, 0.0f, 1.0f).y : float3(1.0f, 0.0f, 0.0f).y, _6453.z ? float3(0.0f, 0.0f, 1.0f).z : float3(1.0f, 0.0f, 0.0f).z);
    float3 coneU = normalize(cross(outDir, refAxis));
    float3 coneV = cross(outDir, coneU);
    float4 laneLit = 1.0f.xxxx;
    float2 simLaneLit = 1.0f.xx;
    bool hasSimInLampRay = false;
    bool _6470 = ambient_shadowView.w > 0.5f;
    bool _6478;
    if (_6470)
    {
        _6478 = ambient_dynShadowBounds.x <= ambient_dynShadowBounds.z;
    }
    else
    {
        _6478 = _6470;
    }
    if (_6478)
    {
        float3 param_1 = lampLot;
        float2 wpA = ambient_shadowView.xy + (sceneOf(param_1) * ambient_shadowView.z);
        float3 param_2 = origin;
        float2 wpB = ambient_shadowView.xy + (sceneOf(param_2) * ambient_shadowView.z);
        float padS = (2.599999904632568359375f * wScale) + 4.0f;
        float2 segMin = min(wpA, wpB) - padS.xx;
        float2 segMax = max(wpA, wpB) + padS.xx;
        bool _6525 = segMax.x >= ambient_dynShadowBounds.x;
        bool _6533;
        if (_6525)
        {
            _6533 = segMin.x <= ambient_dynShadowBounds.z;
        }
        else
        {
            _6533 = _6525;
        }
        bool _6541;
        if (_6533)
        {
            _6541 = segMax.y >= ambient_dynShadowBounds.y;
        }
        else
        {
            _6541 = _6533;
        }
        bool _6549;
        if (_6541)
        {
            _6549 = segMin.y <= ambient_dynShadowBounds.w;
        }
        else
        {
            _6549 = _6541;
        }
        hasSimInLampRay = _6549;
    }
    float lampChebRate = max(max(abs(outDir.x), abs(outDir.y)), 9.9999997473787516355514526367188e-05f);
    float r = rStart;
    float solidRun = 0.0f;
    float lit = 1.0f;
    float _6701;
    float _6905;
    float _7088;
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
            bool _6623 = length(qStart.xy - lampLot.xy) >= (isFire ? 0.449999988079071044921875f : 0.4199999868869781494140625f);
            bool _6629;
            if (_6623)
            {
                _6629 = qStart.x >= 0.0f;
            }
            else
            {
                _6629 = _6623;
            }
            bool _6635;
            if (_6629)
            {
                _6635 = qStart.y >= 0.0f;
            }
            else
            {
                _6635 = _6629;
            }
            bool _6643;
            if (_6635)
            {
                _6643 = qStart.x < lotSz.x;
            }
            else
            {
                _6643 = _6635;
            }
            bool _6651;
            if (_6643)
            {
                _6651 = qStart.y < lotSz.y;
            }
            else
            {
                _6651 = _6643;
            }
            if (_6651)
            {
                int2 cg0 = clamp(int2(floor(qStart.xy * 8.0f)), int2(0, 0), (vAoSize - 1).xx);
                int y0 = vAoYBase + cg0.y;
                int m0 = int((voxelMap.Load(int3(int2(cg0.x, y0), 0)).w * 255.0f) + 0.5f);
                if (m0 == 0)
                {
                    int dCheb = int((voxelMap.Load(int3(int2(vAoSize + cg0.x, y0), 0)).w * 255.0f) + 0.5f);
                    if (dCheb >= 2)
                    {
                        _6701 = min(r + max(dr, (float(dCheb - 1) * 0.125f) / lampChebRate), rEnd);
                    }
                    else
                    {
                        _6701 = rNext;
                    }
                    r = _6701;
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
            bool _6756 = all(bool2(texel.x >= 1.0f.xx.x, texel.y >= 1.0f.xx.y));
            bool _6765;
            if (_6756)
            {
                float2 _6762 = gridSize - 1.0f.xx;
                _6765 = all(bool2(texel.x <= _6762.x, texel.y <= _6762.y));
            }
            else
            {
                _6765 = _6756;
            }
            if (_6765)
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
                    bool _6819 = !hasColBounds;
                    bool _6843;
                    if (!_6819)
                    {
                        float2 param_3 = q.xy;
                        float param_4 = q.z - halfDz;
                        float param_5 = q.z + halfDz;
                        int param_6 = vAoSize;
                        int param_7 = vAoYBase;
                        float2 param_8 = lotSz;
                        _6843 = voxelColumnOverlap(param_3, param_4, param_5, param_6, param_7, param_8);
                    }
                    else
                    {
                        _6843 = _6819;
                    }
                    bool checkLampHull = _6843;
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
                            _6905 = smoothstep(0.4000000059604644775390625f, 0.64999997615814208984375f, dToReceiver);
                        }
                        else
                        {
                            _6905 = 1.0f;
                        }
                        float simLampGuard = _6905;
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
                                _7088 = solidRun + stepLen;
                            }
                            else
                            {
                                _7088 = max(0.0f, solidRun - (2.0f * stepLen));
                            }
                            solidRun = _7088;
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
    float3 _11502;
    if (tap.w > 0.0199999995529651641845703125f)
    {
        _11502 = tap.xyz / max(tap.w, 0.0500000007450580596923828125f).xxx;
    }
    else
    {
        _11502 = 0.0f.xxx;
    }
    return _11502;
}

float3 gatherRoomBounceGI(float3 here, float2 horizN, float2 nLotXY, float isVertical, float onFlatFloor, float onDynamicSim, int storiesCount)
{
    uint _11519_dummy_parameter;
    int2 bSize = int2(spvTextureSize(bounceMap, uint(0), _11519_dummy_parameter));
    bool _11522 = bSize.x <= 1;
    bool _11530;
    if (!_11522)
    {
        _11530 = ambient_skyExtra.w <= 0.001000000047497451305389404296875f;
    }
    else
    {
        _11530 = _11522;
    }
    if (_11530)
    {
        return 0.0f.xxx;
    }
    int orient = int(ambient_clouds.z + 0.5f);
    float2 _11543;
    if ((orient & 1) == 0)
    {
        _11543 = ambient_drift.zw;
    }
    else
    {
        _11543 = ambient_drift.wz;
    }
    float2 camLotSz = max(_11543, 1.0f.xx);
    bool2 _11560 = (length(horizN) > 0.1500000059604644775390625f).xx;
    float2 surfFwd = normalize(lerp(0.707106769084930419921875f.xx, float2(_11560.x ? horizN.x : 0.707106769084930419921875f.xx.x, _11560.y ? horizN.y : 0.707106769084930419921875f.xx.y), isVertical.xx));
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
    float2 _11710;
    float2 _11717;
    float2 _11724;
    float _11741;
    float _11748;
    float _11756;
    float _11764;
    for (int k = 0; k < 5; k++)
    {
        if (k == 0)
        {
            _11710 = off0;
        }
        else
        {
            if (k == 1)
            {
                _11717 = off1;
            }
            else
            {
                if (k == 2)
                {
                    _11724 = off2;
                }
                else
                {
                    bool2 _11733 = (k == 3).xx;
                    _11724 = float2(_11733.x ? off3.x : off4.x, _11733.y ? off3.y : off4.y);
                }
                _11717 = _11724;
            }
            _11710 = _11717;
        }
        float2 offK = _11710;
        if (k == 0)
        {
            _11741 = w0;
        }
        else
        {
            if (k == 1)
            {
                _11748 = w14.x;
            }
            else
            {
                if (k == 2)
                {
                    _11756 = w14.y;
                }
                else
                {
                    if (k == 3)
                    {
                        _11764 = w14.z;
                    }
                    else
                    {
                        _11764 = w14.w;
                    }
                    _11756 = _11764;
                }
                _11748 = _11756;
            }
            _11741 = _11748;
        }
        float wK = _11741;
        float2 qXY = probeXY + offK;
        bool _11782 = any(bool2(qXY.x < 0.0f.xx.x, qXY.y < 0.0f.xx.y));
        bool _11790;
        if (!_11782)
        {
            _11790 = any(bool2(qXY.x >= camLotSz.x, qXY.y >= camLotSz.y));
        }
        else
        {
            _11790 = _11782;
        }
        if (_11790)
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
    float3 _11845;
    if (wSum > 0.00999999977648258209228515625f)
    {
        _11845 = acc / wSum.xxx;
    }
    else
    {
        _11845 = 0.0f.xxx;
    }
    return _11845;
}

int maskAt(int2 at, int band)
{
    uint _706_dummy_parameter;
    int2 size = int2(spvTextureSize(indoorMap, uint(0), _706_dummy_parameter));
    int2 param = size;
    int bandH = indoorBandH(param);
    bool _713 = at.x < 0;
    bool _720;
    if (!_713)
    {
        _720 = at.y < 0;
    }
    else
    {
        _720 = _713;
    }
    bool _729;
    if (!_720)
    {
        _729 = at.x >= size.x;
    }
    else
    {
        _729 = _720;
    }
    bool _737;
    if (!_729)
    {
        _737 = at.y >= bandH;
    }
    else
    {
        _737 = _729;
    }
    bool _740 = _737 || (band < 0);
    bool _751;
    if (!_740)
    {
        _751 = ((band + 1) * bandH) > size.y;
    }
    else
    {
        _751 = _740;
    }
    if (_751)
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
    float _2396;
    if (best > 9.9999997473787516355514526367188e-05f)
    {
        _2396 = clamp(bestFire / best, 0.0f, 1.0f);
    }
    else
    {
        _2396 = 0.0f;
    }
    return float2(clamp(best * 2.0f, 0.0f, 1.0f), _2396);
}

float2 windowSpillInfo(float3 here, float onGround)
{
    float2 at = here.xy + ambient_frame.w.xx;
    int2 cell = int2(floor(at));
    int2 param = cell;
    int param_1 = 0;
    float param_2 = here.z;
    float ground = floorAt(param, param_1, param_2);
    bool _2428 = onGround <= 0.5f;
    bool _2438;
    if (!_2428)
    {
        _2438 = here.z > ((ground + 2.9500000476837158203125f) - 0.100000001490116119384765625f);
    }
    else
    {
        _2438 = _2428;
    }
    bool _2447;
    if (!_2438)
    {
        int2 param_3 = cell;
        int param_4 = 0;
        _2447 = maskAt(param_3, param_4) >= 2;
    }
    else
    {
        _2447 = _2438;
    }
    if (_2447)
    {
        return 0.0f.xx;
    }
    float best = 0.0f;
    float3 source = 0.0f.xxx;
    float3 glass = 0.0f.xxx;
    int2 _2506;
    int2 _2513;
    for (int y = -3; y <= 3; y++)
    {
        for (int x = -3; x <= 3; x++)
        {
            int2 room = cell + int2(x, y);
            int2 param_5 = room;
            int param_6 = 0;
            int code = maskAt(param_5, param_6);
            bool _2484 = code < 2;
            bool _2491;
            if (!_2484)
            {
                _2491 = (code & 1) == 0;
            }
            else
            {
                _2491 = _2484;
            }
            if (_2491)
            {
                continue;
            }
            for (int d = 0; d < 4; d++)
            {
                if (d == 0)
                {
                    _2506 = int2(1, 0);
                }
                else
                {
                    if (d == 1)
                    {
                        _2513 = int2(-1, 0);
                    }
                    else
                    {
                        bool2 _2523 = (d == 2).xx;
                        _2513 = int2(_2523.x ? int2(0, 1).x : int2(0, -1).x, _2523.y ? int2(0, 1).y : int2(0, -1).y);
                    }
                    _2506 = _2513;
                }
                int2 _step = _2506;
                int2 param_7 = room + _step;
                int param_8 = 0;
                int outside = maskAt(param_7, param_8);
                bool _2535 = outside >= 2;
                bool _2542;
                if (!_2535)
                {
                    _2542 = (outside & 1) == 0;
                }
                else
                {
                    _2542 = _2535;
                }
                if (_2542)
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
    uint _2659_dummy_parameter;
    float2 gridSize = float2(int2(spvTextureSize(heightMap, uint(0), _2659_dummy_parameter)));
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
    float2 _1207;
    if (orientation == 1)
    {
        _1207 = float2(_point.y, size.y - _point.x);
    }
    else
    {
        float2 _1221;
        if (orientation == 2)
        {
            _1221 = size - _point.xy;
        }
        else
        {
            float2 _1231;
            if (orientation == 3)
            {
                _1231 = float2(size.x - _point.y, _point.x);
            }
            else
            {
                _1231 = _point.xy;
            }
            _1221 = _1231;
        }
        _1207 = _1221;
    }
    float2 source = _1207;
    bool _1251 = any(bool2(source.x < 0.0f.xx.x, source.y < 0.0f.xx.y));
    bool _1259;
    if (!_1251)
    {
        _1259 = any(bool2(source.x >= size.x, source.y >= size.y));
    }
    else
    {
        _1259 = _1251;
    }
    if (_1259)
    {
        return 1.0f;
    }
    uint _1267_dummy_parameter;
    int2 mapSize = int2(spvTextureSize(overheadMap, uint(0), _1267_dummy_parameter));
    bool _1274 = mapSize.y >= (mapSize.x * 2);
    bool _1280;
    if (_1274)
    {
        _1280 = mapSize.x > 1;
    }
    else
    {
        _1280 = _1274;
    }
    bool hasBand1 = _1280;
    int2 _1283;
    if (hasBand1)
    {
        _1283 = int2(mapSize.x, mapSize.x);
    }
    else
    {
        _1283 = mapSize;
    }
    int2 baseSize = _1283;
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
        bool _7382 = length(pT - pixel) < (0.699999988079071044921875f * rP);
        bool _7393;
        if (!_7382)
        {
            _7393 = length(pL - pR) < (0.75f * wP);
        }
        else
        {
            _7393 = _7382;
        }
        if (_7393)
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
        bool _7419 = qML.w < 0.25f;
        bool _7430;
        if (_7419)
        {
            _7430 = abs(qML.z - p0.z) < 14.0f;
        }
        else
        {
            _7430 = _7419;
        }
        bool _7436;
        if (_7430)
        {
            _7436 = qMR.w < 0.25f;
        }
        else
        {
            _7436 = _7430;
        }
        bool _7446;
        if (_7436)
        {
            _7446 = abs(qMR.z - p0.z) < 14.0f;
        }
        else
        {
            _7446 = _7436;
        }
        bool _7452;
        if (_7446)
        {
            _7452 = qT.w < 0.25f;
        }
        else
        {
            _7452 = _7446;
        }
        bool _7463;
        if (_7452)
        {
            _7463 = abs(qT.z - p0.z) < 22.0f;
        }
        else
        {
            _7463 = _7452;
        }
        bool _7469;
        if (_7463)
        {
            _7469 = qL.w < 0.25f;
        }
        else
        {
            _7469 = _7463;
        }
        bool _7479;
        if (_7469)
        {
            _7479 = abs(qL.z - p0.z) < 22.0f;
        }
        else
        {
            _7479 = _7469;
        }
        bool _7485;
        if (_7479)
        {
            _7485 = qR.w < 0.25f;
        }
        else
        {
            _7485 = _7479;
        }
        bool _7495;
        if (_7485)
        {
            _7495 = abs(qR.z - p0.z) < 22.0f;
        }
        else
        {
            _7495 = _7485;
        }
        bool _7506;
        if (_7495)
        {
            _7506 = abs(qL.z - qR.z) < 7.5f;
        }
        else
        {
            _7506 = _7495;
        }
        if (_7506)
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
                bool _7545 = (wFacing > 0.319999992847442626953125f) && (wFacing < 0.89999997615814208984375f);
                bool _7551;
                if (_7545)
                {
                    _7551 = nW.z > 0.3499999940395355224609375f;
                }
                else
                {
                    _7551 = _7545;
                }
                bool _7559;
                if (_7551)
                {
                    _7559 = abs(nW.x) > 0.1500000059604644775390625f;
                }
                else
                {
                    _7559 = _7551;
                }
                if (_7559)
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
            bool _7700 = any(bool2(pML_1.x < 0.5f.xx.x, pML_1.y < 0.5f.xx.y));
            bool _7708;
            if (!_7700)
            {
                _7708 = any(bool2(pML_1.x > maxPx.x, pML_1.y > maxPx.y));
            }
            else
            {
                _7708 = _7700;
            }
            bool _7715;
            if (!_7708)
            {
                _7715 = any(bool2(pMR_1.x < 0.5f.xx.x, pMR_1.y < 0.5f.xx.y));
            }
            else
            {
                _7715 = _7708;
            }
            bool _7723;
            if (!_7715)
            {
                _7723 = any(bool2(pMR_1.x > maxPx.x, pMR_1.y > maxPx.y));
            }
            else
            {
                _7723 = _7715;
            }
            bool _7730;
            if (!_7723)
            {
                _7730 = any(bool2(pT_1.x < 0.5f.xx.x, pT_1.y < 0.5f.xx.y));
            }
            else
            {
                _7730 = _7723;
            }
            bool _7738;
            if (!_7730)
            {
                _7738 = any(bool2(pT_1.x > maxPx.x, pT_1.y > maxPx.y));
            }
            else
            {
                _7738 = _7730;
            }
            bool _7745;
            if (!_7738)
            {
                _7745 = any(bool2(pL_1.x < 0.5f.xx.x, pL_1.y < 0.5f.xx.y));
            }
            else
            {
                _7745 = _7738;
            }
            bool _7753;
            if (!_7745)
            {
                _7753 = any(bool2(pL_1.x > maxPx.x, pL_1.y > maxPx.y));
            }
            else
            {
                _7753 = _7745;
            }
            bool _7760;
            if (!_7753)
            {
                _7760 = any(bool2(pR_1.x < 0.5f.xx.x, pR_1.y < 0.5f.xx.y));
            }
            else
            {
                _7760 = _7753;
            }
            bool _7768;
            if (!_7760)
            {
                _7768 = any(bool2(pR_1.x > maxPx.x, pR_1.y > maxPx.y));
            }
            else
            {
                _7768 = _7760;
            }
            if (_7768)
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
            bool _7794 = qML_1.w < 0.25f;
            bool _7805;
            if (_7794)
            {
                _7805 = abs(qML_1.z - p0.z) < 28.0f;
            }
            else
            {
                _7805 = _7794;
            }
            bool _7811;
            if (_7805)
            {
                _7811 = qMR_1.w < 0.25f;
            }
            else
            {
                _7811 = _7805;
            }
            bool _7821;
            if (_7811)
            {
                _7821 = abs(qMR_1.z - p0.z) < 28.0f;
            }
            else
            {
                _7821 = _7811;
            }
            bool _7827;
            if (_7821)
            {
                _7827 = qT_1.w < 0.25f;
            }
            else
            {
                _7827 = _7821;
            }
            bool _7838;
            if (_7827)
            {
                _7838 = abs(qT_1.z - p0.z) < 48.0f;
            }
            else
            {
                _7838 = _7827;
            }
            bool _7844;
            if (_7838)
            {
                _7844 = qL_1.w < 0.25f;
            }
            else
            {
                _7844 = _7838;
            }
            bool _7854;
            if (_7844)
            {
                _7854 = abs(qL_1.z - p0.z) < 48.0f;
            }
            else
            {
                _7854 = _7844;
            }
            bool _7860;
            if (_7854)
            {
                _7860 = qR_1.w < 0.25f;
            }
            else
            {
                _7860 = _7854;
            }
            bool _7870;
            if (_7860)
            {
                _7870 = abs(qR_1.z - p0.z) < 48.0f;
            }
            else
            {
                _7870 = _7860;
            }
            bool _7880;
            if (_7870)
            {
                _7880 = abs(qL_1.z - qR_1.z) < 20.0f;
            }
            else
            {
                _7880 = _7870;
            }
            if (_7880)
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
                    bool _7916 = wFacing_1 >= 0.920000016689300537109375f;
                    bool _7922;
                    if (_7916)
                    {
                        _7922 = nW_1.z > 0.3499999940395355224609375f;
                    }
                    else
                    {
                        _7922 = _7916;
                    }
                    if (_7922)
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
    float2 _1154;
    if (orientation == 1)
    {
        _1154 = float2(camera.y, size.y - camera.x);
    }
    else
    {
        float2 _1168;
        if (orientation == 2)
        {
            _1168 = size - camera;
        }
        else
        {
            float2 _1177;
            if (orientation == 3)
            {
                _1177 = float2(size.x - camera.y, camera.x);
            }
            else
            {
                _1177 = camera;
            }
            _1168 = _1177;
        }
        _1154 = _1168;
    }
    return _1154;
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
    float _12089;
    if (ambient_extent.w > 0.5f)
    {
        _12089 = ambient_extent.w;
    }
    else
    {
        _12089 = 1.0f;
    }
    float ambScale = _12089;
    float2 rawPx = (floor(gl_FragCoord.xy) + 0.5f.xx) * ambScale;
    bool _12110 = rawPx.x >= ambient_extent.x;
    bool _12119;
    if (!_12110)
    {
        _12119 = rawPx.y >= ambient_extent.y;
    }
    else
    {
        _12119 = _12110;
    }
    if (_12119)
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
    float _12194;
    if (isSprite)
    {
        _12194 = clamp(2.599999904632568359375f * scale, max(2.599999904632568359375f, ambScale * 1.35000002384185791015625f), max(5.5f, 2.599999904632568359375f * scale));
    }
    else
    {
        _12194 = clamp(1.75f * scale, max(1.75f, ambScale), max(4.0f, 1.75f * scale));
    }
    float _step = _12194;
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
    bool _12269 = leftP.w < 0.75f;
    bool _12277;
    if (_12269)
    {
        _12277 = (leftP.w < 0.25f) == isSprite;
    }
    else
    {
        _12277 = _12269;
    }
    bool _12288;
    if (_12277)
    {
        _12288 = abs(p.z - left.z) < maxCont;
    }
    else
    {
        _12288 = _12277;
    }
    bool lOk = _12288;
    bool _12292 = rightP.w < 0.75f;
    bool _12300;
    if (_12292)
    {
        _12300 = (rightP.w < 0.25f) == isSprite;
    }
    else
    {
        _12300 = _12292;
    }
    bool _12311;
    if (_12300)
    {
        _12311 = abs(right.z - p.z) < maxCont;
    }
    else
    {
        _12311 = _12300;
    }
    bool rOk = _12311;
    bool _12315 = upP.w < 0.75f;
    bool _12323;
    if (_12315)
    {
        _12323 = (upP.w < 0.25f) == isSprite;
    }
    else
    {
        _12323 = _12315;
    }
    bool _12334;
    if (_12323)
    {
        _12334 = abs(p.z - up.z) < maxCont;
    }
    else
    {
        _12334 = _12323;
    }
    bool uOk = _12334;
    bool _12338 = downP.w < 0.75f;
    bool _12346;
    if (_12338)
    {
        _12346 = (downP.w < 0.25f) == isSprite;
    }
    else
    {
        _12346 = _12338;
    }
    bool _12357;
    if (_12346)
    {
        _12357 = abs(down.z - p.z) < maxCont;
    }
    else
    {
        _12357 = _12346;
    }
    bool dOk = _12357;
    float creaseTol = max(2.2000000476837158203125f, (0.550000011920928955078125f * _step) / max(scale, 0.25f));
    float dLx = p.z - left.z;
    float dRx = right.z - p.z;
    float dUy = p.z - up.z;
    float dDy = down.z - p.z;
    bool _12393 = lOk && rOk;
    bool _12402;
    if (_12393)
    {
        _12402 = abs(dRx - dLx) < creaseTol;
    }
    else
    {
        _12402 = _12393;
    }
    bool _12410;
    if (_12402)
    {
        _12410 = (dRx * dLx) >= (-0.0500000007450580596923828125f);
    }
    else
    {
        _12410 = _12402;
    }
    bool xSmooth = _12410;
    bool _12414 = uOk && dOk;
    bool _12423;
    if (_12414)
    {
        _12423 = abs(dDy - dUy) < creaseTol;
    }
    else
    {
        _12423 = _12414;
    }
    bool _12430;
    if (_12423)
    {
        _12430 = (dDy * dUy) >= (-0.0500000007450580596923828125f);
    }
    else
    {
        _12430 = _12423;
    }
    bool ySmooth = _12430;
    float dxSpan = _step;
    float dySpan = _step;
    float3 _12437;
    if (xSmooth)
    {
        _12437 = (right - left) * 0.5f;
    }
    else
    {
        float3 _12446;
        if (lOk)
        {
            _12446 = p - left;
        }
        else
        {
            float3 _12454;
            if (rOk)
            {
                _12454 = right - p;
            }
            else
            {
                _12454 = float3(_step / max(scale, 0.25f), 0.0f, 0.0f);
            }
            _12446 = _12454;
        }
        _12437 = _12446;
    }
    float3 dx = _12437;
    float3 _12471;
    if (ySmooth)
    {
        _12471 = (down - up) * 0.5f;
    }
    else
    {
        float3 _12480;
        if (uOk)
        {
            _12480 = p - up;
        }
        else
        {
            float3 _12488;
            if (dOk)
            {
                _12488 = down - p;
            }
            else
            {
                _12488 = float3(0.0f, _step / max(scale, 0.25f), 0.0f);
            }
            _12480 = _12488;
        }
        _12471 = _12480;
    }
    float3 dy = _12471;
    float fineStep = max(1.0f, ambScale);
    bool _12510 = (!lOk) && (!rOk);
    bool _12517;
    if (_12510)
    {
        _12517 = _step > (fineStep + 0.5f);
    }
    else
    {
        _12517 = _12510;
    }
    if (_12517)
    {
        float fineMaxCont = max(1.7999999523162841796875f, (1.35000002384185791015625f * fineStep) / max(scale, 0.25f));
        float2 param_9 = pixel - float2(fineStep, 0.0f);
        float4 lfP = positionAt(param_9);
        float2 param_10 = pixel + float2(fineStep, 0.0f);
        float4 rfP = positionAt(param_10);
        bool _12545 = lfP.w < 0.75f;
        bool _12553;
        if (_12545)
        {
            _12553 = (lfP.w < 0.25f) == isSprite;
        }
        else
        {
            _12553 = _12545;
        }
        bool _12564;
        if (_12553)
        {
            _12564 = abs(p.z - lfP.z) < fineMaxCont;
        }
        else
        {
            _12564 = _12553;
        }
        bool lfOk = _12564;
        bool _12568 = rfP.w < 0.75f;
        bool _12576;
        if (_12568)
        {
            _12576 = (rfP.w < 0.25f) == isSprite;
        }
        else
        {
            _12576 = _12568;
        }
        bool _12587;
        if (_12576)
        {
            _12587 = abs(rfP.z - p.z) < fineMaxCont;
        }
        else
        {
            _12587 = _12576;
        }
        bool rfOk = _12587;
        if (lfOk || rfOk)
        {
            dxSpan = fineStep;
            float3 _12597;
            if (lfOk && rfOk)
            {
                _12597 = (rfP.xyz - lfP.xyz) * 0.5f;
            }
            else
            {
                float3 _12608;
                if (lfOk)
                {
                    _12608 = p - lfP.xyz;
                }
                else
                {
                    _12608 = rfP.xyz - p;
                }
                _12597 = _12608;
            }
            dx = _12597;
        }
    }
    hasVertGrad = uOk || dOk;
    bool _12629 = (!uOk) && (!dOk);
    bool _12636;
    if (_12629)
    {
        _12636 = _step > (fineStep + 0.5f);
    }
    else
    {
        _12636 = _12629;
    }
    if (_12636)
    {
        float fineMaxCont_1 = max(1.7999999523162841796875f, (1.35000002384185791015625f * fineStep) / max(scale, 0.25f));
        float2 param_11 = pixel - float2(0.0f, fineStep);
        float4 ufP = positionAt(param_11);
        float2 param_12 = pixel + float2(0.0f, fineStep);
        float4 dfP = positionAt(param_12);
        bool _12663 = ufP.w < 0.75f;
        bool _12671;
        if (_12663)
        {
            _12671 = (ufP.w < 0.25f) == isSprite;
        }
        else
        {
            _12671 = _12663;
        }
        bool _12682;
        if (_12671)
        {
            _12682 = abs(p.z - ufP.z) < fineMaxCont_1;
        }
        else
        {
            _12682 = _12671;
        }
        bool ufOk = _12682;
        bool _12686 = dfP.w < 0.75f;
        bool _12694;
        if (_12686)
        {
            _12694 = (dfP.w < 0.25f) == isSprite;
        }
        else
        {
            _12694 = _12686;
        }
        bool _12705;
        if (_12694)
        {
            _12705 = abs(dfP.z - p.z) < fineMaxCont_1;
        }
        else
        {
            _12705 = _12694;
        }
        bool dfOk = _12705;
        hasVertGrad = ufOk || dfOk;
        if (hasVertGrad)
        {
            dySpan = fineStep;
            float3 _12716;
            if (ufOk && dfOk)
            {
                _12716 = (dfP.xyz - ufP.xyz) * 0.5f;
            }
            else
            {
                float3 _12727;
                if (ufOk)
                {
                    _12727 = p - ufP.xyz;
                }
                else
                {
                    _12727 = dfP.xyz - p;
                }
                _12716 = _12727;
            }
            dy = _12716;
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
        bool _12802;
        if (lOk)
        {
            _12802 = l2P.w < 0.25f;
        }
        else
        {
            _12802 = lOk;
        }
        bool _12813;
        if (_12802)
        {
            _12813 = abs(left.z - l2.z) < maxCont;
        }
        else
        {
            _12813 = _12802;
        }
        bool _12824;
        if (_12813)
        {
            _12824 = abs(p.z - l2.z) < maxCont2;
        }
        else
        {
            _12824 = _12813;
        }
        bool _12841;
        if (_12824)
        {
            _12841 = abs((p.z - left.z) - (left.z - l2.z)) < creaseTol;
        }
        else
        {
            _12841 = _12824;
        }
        bool l2Ok = _12841;
        bool _12849;
        if (rOk)
        {
            _12849 = r2P.w < 0.25f;
        }
        else
        {
            _12849 = rOk;
        }
        bool _12860;
        if (_12849)
        {
            _12860 = abs(r2.z - right.z) < maxCont;
        }
        else
        {
            _12860 = _12849;
        }
        bool _12871;
        if (_12860)
        {
            _12871 = abs(r2.z - p.z) < maxCont2;
        }
        else
        {
            _12871 = _12860;
        }
        bool _12888;
        if (_12871)
        {
            _12888 = abs((r2.z - right.z) - (right.z - p.z)) < creaseTol;
        }
        else
        {
            _12888 = _12871;
        }
        bool r2Ok = _12888;
        bool _12896;
        if (uOk)
        {
            _12896 = u2P.w < 0.25f;
        }
        else
        {
            _12896 = uOk;
        }
        bool _12907;
        if (_12896)
        {
            _12907 = abs(up.z - u2.z) < maxCont;
        }
        else
        {
            _12907 = _12896;
        }
        bool _12918;
        if (_12907)
        {
            _12918 = abs(p.z - u2.z) < maxCont2;
        }
        else
        {
            _12918 = _12907;
        }
        bool _12935;
        if (_12918)
        {
            _12935 = abs((p.z - up.z) - (up.z - u2.z)) < creaseTol;
        }
        else
        {
            _12935 = _12918;
        }
        bool u2Ok = _12935;
        bool _12943;
        if (dOk)
        {
            _12943 = d2P.w < 0.25f;
        }
        else
        {
            _12943 = dOk;
        }
        bool _12954;
        if (_12943)
        {
            _12954 = abs(d2.z - down.z) < maxCont;
        }
        else
        {
            _12954 = _12943;
        }
        bool _12965;
        if (_12954)
        {
            _12965 = abs(d2.z - p.z) < maxCont2;
        }
        else
        {
            _12965 = _12954;
        }
        bool _12982;
        if (_12965)
        {
            _12982 = abs((d2.z - down.z) - (down.z - p.z)) < creaseTol;
        }
        else
        {
            _12982 = _12965;
        }
        bool d2Ok = _12982;
        if ((xSmooth && l2Ok) && r2Ok)
        {
            dx = (r2 - l2) * 0.25f;
        }
        else
        {
            if (((!xSmooth) && lOk) && rOk)
            {
                float _13005;
                if (l2Ok)
                {
                    _13005 = abs((p.z - left.z) - (left.z - l2.z));
                }
                else
                {
                    _13005 = 10000.0f;
                }
                float errL = _13005;
                float _13025;
                if (r2Ok)
                {
                    _13025 = abs((r2.z - right.z) - (right.z - p.z));
                }
                else
                {
                    _13025 = 10000.0f;
                }
                float errR = _13025;
                float3 _13045;
                if (errR < errL)
                {
                    float3 _13049;
                    if (r2Ok)
                    {
                        _13049 = (r2 - p) * 0.5f;
                    }
                    else
                    {
                        _13049 = right - p;
                    }
                    _13045 = _13049;
                }
                else
                {
                    float3 _13063;
                    if (l2Ok)
                    {
                        _13063 = (p - l2) * 0.5f;
                    }
                    else
                    {
                        _13063 = p - left;
                    }
                    _13045 = _13063;
                }
                dx = _13045;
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
                float _13098;
                if (u2Ok)
                {
                    _13098 = abs((p.z - up.z) - (up.z - u2.z));
                }
                else
                {
                    _13098 = 10000.0f;
                }
                float errU = _13098;
                float _13117;
                if (d2Ok)
                {
                    _13117 = abs((d2.z - down.z) - (down.z - p.z));
                }
                else
                {
                    _13117 = 10000.0f;
                }
                float errD = _13117;
                float3 _13137;
                if (errD < errU)
                {
                    float3 _13141;
                    if (d2Ok)
                    {
                        _13141 = (d2 - p) * 0.5f;
                    }
                    else
                    {
                        _13141 = down - p;
                    }
                    _13137 = _13141;
                }
                else
                {
                    float3 _13155;
                    if (u2Ok)
                    {
                        _13155 = (p - u2) * 0.5f;
                    }
                    else
                    {
                        _13155 = p - up;
                    }
                    _13137 = _13155;
                }
                dy = _13137;
            }
        }
        float zSum = p.z * 2.0f;
        float zW = 2.0f;
        bool _13180;
        if (lOk)
        {
            _13180 = xSmooth || (!rOk);
        }
        else
        {
            _13180 = lOk;
        }
        bool _13190;
        if (_13180)
        {
            _13190 = abs(left.z - p.z) < 2.2000000476837158203125f;
        }
        else
        {
            _13190 = _13180;
        }
        if (_13190)
        {
            zSum += left.z;
            zW += 1.0f;
        }
        bool _13206;
        if (rOk)
        {
            _13206 = xSmooth || (!lOk);
        }
        else
        {
            _13206 = rOk;
        }
        bool _13216;
        if (_13206)
        {
            _13216 = abs(right.z - p.z) < 2.2000000476837158203125f;
        }
        else
        {
            _13216 = _13206;
        }
        if (_13216)
        {
            zSum += right.z;
            zW += 1.0f;
        }
        bool _13232;
        if (uOk)
        {
            _13232 = ySmooth || (!dOk);
        }
        else
        {
            _13232 = uOk;
        }
        bool _13242;
        if (_13232)
        {
            _13242 = abs(up.z - p.z) < 2.2000000476837158203125f;
        }
        else
        {
            _13242 = _13232;
        }
        if (_13242)
        {
            zSum += up.z;
            zW += 1.0f;
        }
        bool _13258;
        if (dOk)
        {
            _13258 = ySmooth || (!uOk);
        }
        else
        {
            _13258 = dOk;
        }
        bool _13268;
        if (_13258)
        {
            _13268 = abs(down.z - p.z) < 2.2000000476837158203125f;
        }
        else
        {
            _13268 = _13258;
        }
        if (_13268)
        {
            zSum += down.z;
            zW += 1.0f;
        }
        bool _13279 = xSmooth && l2Ok;
        bool _13290;
        if (_13279)
        {
            _13290 = abs(l2.z - p.z) < 3.0799999237060546875f;
        }
        else
        {
            _13290 = _13279;
        }
        if (_13290)
        {
            zSum += (l2.z * 0.5f);
            zW += 0.5f;
        }
        bool _13302 = xSmooth && r2Ok;
        bool _13312;
        if (_13302)
        {
            _13312 = abs(r2.z - p.z) < 3.0799999237060546875f;
        }
        else
        {
            _13312 = _13302;
        }
        if (_13312)
        {
            zSum += (r2.z * 0.5f);
            zW += 0.5f;
        }
        bool _13324 = ySmooth && u2Ok;
        bool _13334;
        if (_13324)
        {
            _13334 = abs(u2.z - p.z) < 3.0799999237060546875f;
        }
        else
        {
            _13334 = _13324;
        }
        if (_13334)
        {
            zSum += (u2.z * 0.5f);
            zW += 0.5f;
        }
        bool _13346 = ySmooth && d2Ok;
        bool _13356;
        if (_13346)
        {
            _13356 = abs(d2.z - p.z) < 3.0799999237060546875f;
        }
        else
        {
            _13356 = _13346;
        }
        if (_13356)
        {
            zSum += (d2.z * 0.5f);
            zW += 0.5f;
        }
        pSmooth.z = zSum / zW;
    }
    float3 rawCross = cross(dy, dx);
    float rawLen = length(rawCross);
    float3 _13380;
    if (rawLen > 9.9999997473787516355514526367188e-06f)
    {
        _13380 = rawCross / rawLen.xxx;
    }
    else
    {
        _13380 = float3(0.0f, 0.0f, 1.0f);
    }
    float3 n = _13380;
    if (n.z < 0.0f)
    {
        n = -n;
    }
    float3 nSurf = n;
    float gradJump = max(abs(dx.z) / max(dxSpan / scale, 0.5f), abs(dy.z) / max(dySpan / scale, 0.5f));
    float3 _13420;
    if (centre.w > 0.25f)
    {
        _13420 = n;
    }
    else
    {
        _13420 = normalize(lerp(n, float3(0.0f, 0.0f, 1.0f), 0.25f.xxx));
    }
    float3 normal = _13420;
    uint _13433_dummy_parameter;
    int2 vSize = int2(spvTextureSize(voxelMap, uint(0), _13433_dummy_parameter));
    bool hasVoxels = vSize.x > 1;
    int _13440;
    if (hasVoxels)
    {
        int2 param_17 = vSize;
        _13440 = voxelAoRows(param_17);
    }
    else
    {
        _13440 = 1;
    }
    int vAoRows = _13440;
    int vHalfH = ((vSize.x / 2) + 128) + (256 * vAoRows);
    int vAoSize = vSize.x / 4;
    int vAoYBase = vHalfH * 2;
    bool _13467 = hasVoxels && (vAoSize > 0);
    bool _13476;
    if (_13467)
    {
        _13476 = vSize.y >= (vAoYBase + vAoSize);
    }
    else
    {
        _13476 = _13467;
    }
    bool hasColBounds = _13476;
    float vTopMarginHalf = float(64 + (256 * vAoRows));
    int2 vSliceMax = int2(vSize.x - 1, vHalfH - 1);
    float2 lotSz = max(ambient_drift.zw, 1.0f.xx);
    bool _13497 = centre.w < 0.25f;
    bool _13506;
    if (_13497)
    {
        uint _13503_dummy_parameter;
        _13506 = int2(spvTextureSize(simMaskMap, uint(0), _13503_dummy_parameter)).x > 1;
    }
    else
    {
        _13506 = _13497;
    }
    float _13507;
    if (_13506)
    {
        _13507 = simMaskMap.Sample(_simMaskMap_sampler, pixel / ambient_extent.xy).x;
    }
    else
    {
        _13507 = 0.0f;
    }
    float simMaskVal = _13507;
    float onAvatarMask = smoothstep(0.100000001490116119384765625f, 0.449999988079071044921875f, simMaskVal);
    float occlusion = 1.0f;
    float3 bentNormal = normal;
    bool hasObjectGTAO = false;
    bool worldSpaceAO = true;
    float _13532;
    if (centre.w < 0.25f)
    {
        _13532 = (0.62000000476837158203125f - closedCentreDepth) / 0.0030000000260770320892333984375f;
    }
    else
    {
        _13532 = ((0.62000000476837158203125f - groundMap.Load(int3(fullPx, 0)).x) / 0.0030000000260770320892333984375f) + ambient_view.w;
    }
    float key = _13532;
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
        bool _13574 = ambient_sunLot.w > 0.0f;
        bool _13582;
        if (_13574)
        {
            uint _13579_dummy_parameter;
            _13582 = int2(spvTextureSize(overheadMap, uint(0), _13579_dummy_parameter)).x > 1;
        }
        else
        {
            _13582 = _13574;
        }
        if (_13582)
        {
            float2 param_22 = pixel;
            float gAtHere = groundAt(param_22);
            float _13592;
            if (gAtHere > (-10000.0f))
            {
                float2 param_23 = p.xy;
                float param_24 = gAtHere / 27.7128124237060546875f;
                bool param_25 = true;
                float2 param_26 = ambient_frame.xy;
                _13592 = lotPoint(param_23, param_24, param_25, param_26).z;
            }
            else
            {
                float2 param_27 = here.xy;
                float param_28 = ambient_contact.w;
                _13592 = terrainBaseClamped(param_27, param_28);
            }
            float fallbackBaseZ = _13592;
            float2 param_29 = here.xy;
            float param_30 = fallbackBaseZ;
            float groundBaseZ = terrainBaseAt(param_29, param_30);
            riseHere = max(0.0f, here.z - groundBaseZ) * 40.0f;
        }
        else
        {
            float2 param_31 = pixel;
            bool _13634 = groundAt(param_31) < (-10000.0f);
            bool _13643;
            if (!_13634)
            {
                float2 param_32 = pixel + float2(0.0f, 4.0f);
                _13643 = groundAt(param_32) < (-10000.0f);
            }
            else
            {
                _13643 = _13634;
            }
            float _13644;
            if (_13643)
            {
                _13644 = max(20.0f, (here.z - ambient_contact.w) * 40.0f);
            }
            else
            {
                float2 param_33 = pixel;
                float param_34 = p.z;
                _13644 = riseAt(param_33, param_34);
            }
            riseHere = _13644;
        }
    }
    float onGround = 1.0f - smoothstep(2.0f, 6.0f, riseHere);
    uint _13670_dummy_parameter;
    float4 _13673;
    if (int2(spvTextureSize(liftMap, uint(0), _13670_dummy_parameter)).x > 1)
    {
        _13673 = liftMap.Load(int3(fullPx, 0));
    }
    else
    {
        _13673 = 0.0f.xxxx;
    }
    float4 lift = _13673;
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
    float _13737;
    if (candUpperRow < storiesCount)
    {
        int2 param_38 = hereCell;
        int param_39 = candUpperRow;
        float param_40 = -100.0f;
        _13737 = floorAt(param_38, param_39, param_40);
    }
    else
    {
        _13737 = -100.0f;
    }
    float floor2Z = _13737;
    float _13753;
    if (floor2Z > (-50.0f))
    {
        _13753 = (1.0f - smoothstep(0.07999999821186065673828125f, 0.2199999988079071044921875f, abs(here.z - floor2Z))) * smoothstep(0.550000011920928955078125f, 0.819999992847442626953125f, dot(nSurf, float3(0.0f, -0.866025388240814208984375f, 0.5f)));
    }
    else
    {
        _13753 = 0.0f;
    }
    float onLevel2Floor = _13753;
    float onFlatFloor = max(onGround, onLevel2Floor);
    float onDynamicSim = onAvatarMask;
    bool _13778 = (onDynamicSim < 0.9900000095367431640625f) && hasVoxels;
    bool _13784;
    if (_13778)
    {
        _13784 = ambient_shadowView.w > 0.5f;
    }
    else
    {
        _13784 = _13778;
    }
    bool _13790;
    if (_13784)
    {
        _13790 = centre.w < 0.25f;
    }
    else
    {
        _13790 = _13784;
    }
    if (_13790)
    {
        float2 wpSelf = ambient_shadowView.xy + (p.xy * ambient_shadowView.z);
        bool _13807 = wpSelf.x >= ambient_dynShadowBounds.x;
        bool _13815;
        if (_13807)
        {
            _13815 = wpSelf.y >= ambient_dynShadowBounds.y;
        }
        else
        {
            _13815 = _13807;
        }
        bool _13823;
        if (_13815)
        {
            _13823 = wpSelf.x <= ambient_dynShadowBounds.z;
        }
        else
        {
            _13823 = _13815;
        }
        bool _13831;
        if (_13823)
        {
            _13831 = wpSelf.y <= ambient_dynShadowBounds.w;
        }
        else
        {
            _13831 = _13823;
        }
        if (_13831)
        {
            uint _13837_dummy_parameter;
            float2 wSize = float2(int2(spvTextureSize(worldDepthMap, uint(0), _13837_dummy_parameter)));
            bool _13841 = all(bool2(wpSelf.x >= 0.0f.xx.x, wpSelf.y >= 0.0f.xx.y));
            bool _13848;
            if (_13841)
            {
                _13848 = all(bool2(wpSelf.x < wSize.x, wpSelf.y < wSize.y));
            }
            else
            {
                _13848 = _13841;
            }
            if (_13848)
            {
                float wSelf = worldDepthMap.Load(int3(clamp(int2(floor(wpSelf)), int2(0, 0), int2(wSize) - int2(1, 1)), 0)).x;
                bool _13865 = wSelf < 0.99989998340606689453125f;
                bool _13875;
                if (_13865)
                {
                    _13875 = abs(((0.62000000476837158203125f - wSelf) / 0.0030000000260770320892333984375f) - key) < 0.550000011920928955078125f;
                }
                else
                {
                    _13875 = _13865;
                }
                if (_13875)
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
    bool _13888 = worldSpaceAO && (!onSnow);
    bool _13894;
    if (_13888)
    {
        _13894 = centre.w < 0.25f;
    }
    else
    {
        _13894 = _13888;
    }
    if (((_13894 && (onFlatFloor < 0.5f)) && (onDynamicSim < 0.5f)) && (roofSnow < 0.5f))
    {
        float _13908;
        if (hasVertGrad)
        {
            _13908 = dot(nSurf, float3(0.0f, -0.866025388240814208984375f, 0.5f));
        }
        else
        {
            _13908 = 0.0f;
        }
        float upCheck = _13908;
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
            float _13963 = matchArchWall(param_41, param_42, param_43, param_44, param_45, param_46);
            matchedWallPos = param_45;
            matchedWallN = param_46;
            archWallMatch = _13963;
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
    bool _14086 = ((!onSnow) && hasVertGrad) && (archWallMatch < 0.5f);
    bool _14092;
    if (_14086)
    {
        _14092 = centre.w < 0.25f;
    }
    else
    {
        _14092 = _14086;
    }
    bool _14095 = _14092 && (onLevel2Floor < 0.25f);
    bool _14101;
    if (_14095)
    {
        _14101 = ambient_sunLot.w > 0.0f;
    }
    else
    {
        _14101 = _14095;
    }
    bool _14105 = _14101 && (riseHere > 115.0f);
    bool _14112;
    if (_14105)
    {
        float3 param_68 = here;
        _14112 = indoors(param_68) < 0.20000000298023223876953125f;
    }
    else
    {
        _14112 = _14105;
    }
    float _14113;
    if (_14112)
    {
        _14113 = (smoothstep(115.0f, 124.0f, riseHere) * smoothstep(0.319999992847442626953125f, 0.60000002384185791015625f, dot(normal, float3(0.0f, -0.866025388240814208984375f, 0.5f)))) * (1.0f - archWallMatch);
    }
    else
    {
        _14113 = 0.0f;
    }
    float highRoof = _14113;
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
    bool _14157 = (onFlatFloor > 0.5f) && worldSpaceAO;
    bool _14174;
    if (_14157)
    {
        bool _14162 = ambient_params.y > 0.001000000047497451305389404296875f;
        bool _14173;
        if (!_14162)
        {
            bool _14172;
            if (onSnow)
            {
                _14172 = ambient_contact.y > 0.0f;
            }
            else
            {
                _14172 = onSnow;
            }
            _14173 = _14172;
        }
        else
        {
            _14173 = _14162;
        }
        _14174 = _14173;
    }
    else
    {
        _14174 = _14157;
    }
    if (_14174)
    {
        float3 param_69 = here;
        wallFloor = floorWallAO(param_69);
        bool _14181 = !onSnow;
        bool _14187;
        if (_14181)
        {
            _14187 = ambient_params.y > 0.001000000047497451305389404296875f;
        }
        else
        {
            _14187 = _14181;
        }
        if (_14187)
        {
            occlusion *= (1.0f - ((0.4199999868869781494140625f * clamp(ambient_params.y, 0.0f, 1.0f)) * clamp(wallFloor, 0.0f, 1.35000002384185791015625f)));
        }
    }
    float contact = 1.0f;
    if (worldSpaceAO)
    {
        bool _14211 = ((centre.w > 0.25f) || onSnow) || (onLevel2Floor > 0.5f);
        bool _14231;
        if (_14211)
        {
            bool _14216 = ambient_contact.y > 0.0f;
            bool _14230;
            if (!_14216)
            {
                bool _14223 = (!onSnow) && hasVoxels;
                bool _14229;
                if (_14223)
                {
                    _14229 = ambient_params.y > 0.001000000047497451305389404296875f;
                }
                else
                {
                    _14229 = _14223;
                }
                _14230 = _14229;
            }
            else
            {
                _14230 = _14216;
            }
            _14231 = _14230;
        }
        else
        {
            _14231 = _14211;
        }
        if (_14231)
        {
            if (hasVoxels)
            {
                int levelRow = (onLevel2Floor > 0.5f) ? candUpperRow : 0;
                float voxelContact = 0.0f;
                float3 param_70 = here;
                int param_71 = levelRow;
                int2 param_72 = vSize;
                float param_73;
                float _14251 = voxelGroundAO(param_70, param_71, param_72, param_73);
                voxelContact = param_73;
                float voxelHemi = _14251;
                float borderDist = min(min(here.x, lotSz.x - here.x), min(here.y, lotSz.y - here.y));
                if ((onLevel2Floor <= 0.5f) && (borderDist < 0.3499999940395355224609375f))
                {
                    float wOff = 1.0f - smoothstep(-0.0500000007450580596923828125f, 0.3499999940395355224609375f, borderDist);
                    float offContact = 0.0f;
                    float3 param_74 = here;
                    float param_75 = scale;
                    float param_76;
                    float _14289 = offLotGroundAO(param_74, param_75, param_76);
                    offContact = param_76;
                    float offHemi = _14289;
                    voxelContact = max(voxelContact, offContact * wOff);
                    voxelHemi = max(voxelHemi, offHemi * wOff);
                }
                bool _14302 = !onSnow;
                bool _14308;
                if (_14302)
                {
                    _14308 = ambient_params.y > 0.001000000047497451305389404296875f;
                }
                else
                {
                    _14308 = _14302;
                }
                if (_14308)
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
                    uint _14357_dummy_parameter;
                    int2 footSize = int2(spvTextureSize(footMap, uint(0), _14357_dummy_parameter));
                    float2 invFootSize = 1.0f.xx / float2(footSize);
                    float2 at = (here.xy + ambient_frame.w.xx) * detail;
                    float best = 0.0f;
                    float sum = 0.0f;
                    int2 base = int2(floor(at - 1.5f.xx));
                    float _14470;
                    float _14478;
                    float _14486;
                    int2 _14505;
                    int2 _14511;
                    for (int qy = 0; qy < 4; qy += 2)
                    {
                        for (int qx = 0; qx < 4; qx += 2)
                        {
                            int2 qb = base + int2(qx, qy);
                            bool _14405 = (qb.x + 1) < 0;
                            bool _14413;
                            if (!_14405)
                            {
                                _14413 = (qb.y + 1) < 0;
                            }
                            else
                            {
                                _14413 = _14405;
                            }
                            bool _14422;
                            if (!_14413)
                            {
                                _14422 = qb.x >= footSize.x;
                            }
                            else
                            {
                                _14422 = _14413;
                            }
                            bool _14431;
                            if (!_14422)
                            {
                                _14431 = qb.y >= footSize.y;
                            }
                            else
                            {
                                _14431 = _14422;
                            }
                            if (_14431)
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
                                    _14470 = g.x;
                                }
                                else
                                {
                                    if (k == 1)
                                    {
                                        _14478 = g.y;
                                    }
                                    else
                                    {
                                        if (k == 2)
                                        {
                                            _14486 = g.z;
                                        }
                                        else
                                        {
                                            _14486 = g.w;
                                        }
                                        _14478 = _14486;
                                    }
                                    _14470 = _14478;
                                }
                                float stored = _14470;
                                if (stored >= 1.0f)
                                {
                                    continue;
                                }
                                if (k == 0)
                                {
                                    _14505 = int2(0, 1);
                                }
                                else
                                {
                                    if (k == 1)
                                    {
                                        _14511 = int2(1, 1);
                                    }
                                    else
                                    {
                                        bool2 _14517 = (k == 2).xx;
                                        _14511 = int2(_14517.x ? int2(1, 0).x : int2(0, 0).x, _14517.y ? int2(1, 0).y : int2(0, 0).y);
                                    }
                                    _14505 = _14511;
                                }
                                int2 qo = _14505;
                                int2 texel = qb + qo;
                                bool _14527 = any(bool2(texel.x < int2(0, 0).x, texel.y < int2(0, 0).y));
                                bool _14535;
                                if (!_14527)
                                {
                                    _14535 = any(bool2(texel.x >= footSize.x, texel.y >= footSize.y));
                                }
                                else
                                {
                                    _14535 = _14527;
                                }
                                if (_14535)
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
                    uint _14595_dummy_parameter;
                    float2 gridSize = float2(int2(spvTextureSize(heightMap, uint(0), _14595_dummy_parameter)));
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
        bool _14637 = onGround > 0.0f;
        bool _14643;
        if (_14637)
        {
            _14643 = ambient_contact.y > 0.0f;
        }
        else
        {
            _14643 = _14637;
        }
        if (_14643)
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
                    bool _14711 = any(bool2(samplePixel.x < 0.0f.xx.x, samplePixel.y < 0.0f.xx.y));
                    bool _14720;
                    if (!_14711)
                    {
                        _14720 = samplePixel.x >= ambient_extent.x;
                    }
                    else
                    {
                        _14720 = _14711;
                    }
                    bool _14729;
                    if (!_14720)
                    {
                        _14729 = samplePixel.y >= ambient_extent.y;
                    }
                    else
                    {
                        _14729 = _14720;
                    }
                    if (_14729)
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
    float2 _14835;
    if (length(nLot.xy) > 0.1500000059604644775390625f)
    {
        _14835 = normalize(nLot.xy);
    }
    else
    {
        _14835 = 0.0f.xx;
    }
    float2 horizN = _14835;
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
        float3 param_81 = hereSurf + float3(insideOffset, 0.0f);
        inside = indoors(param_81);
    }
    float2 param_82 = hereSurf.xy;
    float param_83 = hereSurf.z;
    float hereRelZ = hereSurf.z - terrainBaseAt(param_82, param_83);
    float vertSkyLift = 1.0f;
    bool _14976 = ((isVertical > 0.00999999977648258209228515625f) && (!onSnow)) && (onDynamicSim < 0.5f);
    bool _14982;
    if (_14976)
    {
        _14982 = ambient_params.y > 0.001000000047497451305389404296875f;
    }
    else
    {
        _14982 = _14976;
    }
    if (_14982)
    {
        float3 _14992;
        if ((centre.w < 0.25f) && (!worldSpaceAO))
        {
            float2 param_84 = p.xy;
            float param_85 = pSmooth.z / 27.7128124237060546875f;
            bool param_86 = false;
            float2 param_87 = ambient_frame.xy;
            _14992 = lotPoint(param_84, param_85, param_86, param_87);
        }
        else
        {
            _14992 = hereSurf;
        }
        float3 hereWall = _14992;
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
        float _15092;
        if (worldSpaceAO)
        {
            float3 param_90 = hereWall;
            float2 param_91 = horizN;
            _15092 = wallCornerAO(param_90, param_91);
        }
        else
        {
            _15092 = 0.0f;
        }
        float cornerOcc = _15092;
        float cornerAO = 1.0f - ((0.3400000035762786865234375f * aoStr) * cornerOcc);
        float wallFloorZ = (hereWall.z - wallRelZ) + (storyIdx * 2.9500000476837158203125f);
        float _15120;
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
            _15120 = voxelWallAO(param_92, param_93, param_94, param_95, param_96, param_97, param_98, param_99) * (1.0f - (0.7200000286102294921875f * cornerOcc));
        }
        else
        {
            _15120 = 0.0f;
        }
        float staticWallOcc = _15120;
        float _15148;
        if (worldSpaceAO)
        {
            float3 param_100 = hereWall;
            float2 param_101 = horizN;
            _15148 = simWallProximityAO(param_100, param_101) * (1.0f - (0.64999997615814208984375f * cornerOcc));
        }
        else
        {
            _15148 = 0.0f;
        }
        float simWallOcc = _15148;
        float combinedWallOcc = max(staticWallOcc, simWallOcc);
        float vWallOcc = staticWallOcc + ((combinedWallOcc - staticWallOcc) * 0.5f);
        float vWallAO = 1.0f - ((0.439999997615814208984375f * aoStr) * vWallOcc);
        occlusion = lerp(occlusion, 1.0f, (0.7200000286102294921875f * isVertical) * cornerOcc);
        occlusion = max(((occlusion * baseAO) * cornerAO) * vWallAO, 0.2199999988079071044921875f);
    }
    float isObjectSprite = (((float(centre.w < 0.25f) * (1.0f - onFlatFloor)) * (1.0f - isVertical)) * (1.0f - roofCalm)) * (1.0f - onDynamicSim);
    bool _15216 = ((!onSnow) && (isObjectSprite > 0.00999999977648258209228515625f)) && worldSpaceAO;
    bool _15222;
    if (_15216)
    {
        _15222 = ambient_params.y > 0.001000000047497451305389404296875f;
    }
    else
    {
        _15222 = _15216;
    }
    if (_15222)
    {
        float aoParam = clamp(ambient_params.y, 0.0f, 1.0f);
        uint _15233_dummy_parameter;
        float _15236;
        if (int2(spvTextureSize(objectAoMap, uint(0), _15233_dummy_parameter)).x > 1)
        {
            _15236 = (1.0f - objectAoMap.Load(int3(int2(gl_FragCoord.xy), 0)).x) * isObjectSprite;
        }
        else
        {
            _15236 = 0.0f;
        }
        float creviceOcc = _15236;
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
            bool _15336;
            if (hasVoxels)
            {
                _15336 = all(bool2(hereObj.xy.x >= 0.0f.xx.x, hereObj.xy.y >= 0.0f.xx.y));
            }
            else
            {
                _15336 = hasVoxels;
            }
            bool _15344;
            if (_15336)
            {
                _15344 = all(bool2(hereObj.xy.x < lotSz.x, hereObj.xy.y < lotSz.y));
            }
            else
            {
                _15344 = _15336;
            }
            if (_15344)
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
        float wallCrevice = spriteWallProximityAO(param_111, param_112) * (1.0f - smoothstep(2.599999904632568359375f, 2.9500000476837158203125f, storySpriteZ));
        worldSpriteOcc += (0.25f * wallCrevice);
        worldSpriteOcc = clamp(worldSpriteOcc, 0.0f, 0.439999997615814208984375f) * isObjectSprite;
        float combinedObjOcc = 1.0f - ((1.0f - creviceOcc) * (1.0f - (worldSpriteOcc * (1.0f - (0.449999988079071044921875f * creviceOcc)))));
        occlusion = max(occlusion * (1.0f - (aoParam * combinedObjOcc)), 0.2199999988079071044921875f);
    }
    float lit = 1.0f;
    float litColumn = 1.0f;
    float litShell = 1.0f;
    float window = 0.0f;
    bool _15417 = ambient_sunLot.w > 0.0f;
    bool _15423;
    if (_15417)
    {
        _15423 = ambient_params.z > 0.001000000047497451305389404296875f;
    }
    else
    {
        _15423 = _15417;
    }
    bool _15432;
    if (_15423)
    {
        uint _15429_dummy_parameter;
        _15432 = int2(spvTextureSize(sunShadowMap, uint(0), _15429_dummy_parameter)).x > 1;
    }
    else
    {
        _15432 = _15423;
    }
    if (_15432)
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
    float3 _15519;
    if (centre.w > 0.25f)
    {
        _15519 = nSurf;
    }
    else
    {
        _15519 = normalize(lerp(spriteLampNormal, nSurf, onLevel2Floor.xxx));
    }
    float3 lampNormal = _15519;
    float fireGainEst = ambient_lamp.z * lerp(2.349999904632568359375f, 1.14999997615814208984375f, smoothstep(0.3499999940395355224609375f, 1.35000002384185791015625f, ambient_lamp.z));
    bool _15541 = lampCount > 0;
    bool _15554;
    if (_15541)
    {
        bool _15546 = ambient_lamp.z > 0.001000000047497451305389404296875f;
        bool _15553;
        if (!_15546)
        {
            _15553 = ambient_extent.z > 5.5f;
        }
        else
        {
            _15553 = _15546;
        }
        _15554 = _15553;
    }
    else
    {
        _15554 = _15541;
    }
    if (_15554)
    {
        float _15648;
        float _15704;
        float _15745;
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
                _15648 = reach * (1.41999995708465576171875f + (0.07999999821186065673828125f * flicker01));
            }
            else
            {
                _15648 = reach * 1.35000002384185791015625f;
            }
            float lampReach = _15648;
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
                _15704 = clamp((dot(lampNormal, direction_1) * 0.64999997615814208984375f) + 0.3499999940395355224609375f, 0.0f, 1.0f);
            }
            else
            {
                _15704 = clamp((dot(lampNormal, direction_1) * 0.7200000286102294921875f) + 0.2800000011920928955078125f, 0.0f, 1.0f);
            }
            float facing = _15704;
            facing = lerp(facing, 1.0f, nearBulb);
            float rawContrib = ((strength * flicker) * falloff) * facing;
            if (rawContrib < 0.00120000005699694156646728515625f)
            {
                continue;
            }
            bool _15740 = ambient_extent.z < 0.5f;
            bool _15756;
            if (_15740)
            {
                if (isFire)
                {
                    _15745 = fireGainEst;
                }
                else
                {
                    _15745 = ambient_lamp.z;
                }
                _15756 = (rawContrib * _15745) < 0.0005000000237487256526947021484375f;
            }
            else
            {
                _15756 = _15740;
            }
            if (_15756)
            {
                continue;
            }
            float3 lampLot = 0.0f.xxx;
            float sameSide = 1.0f;
            if (sides)
            {
                float2 param_113 = lamp.xy;
                float param_114 = lamp.z;
                bool param_115 = false;
                float2 param_116 = ambient_frame.xy;
                lampLot = lotPoint(param_113, param_114, param_115, param_116);
                float3 param_117 = lampLot;
                bool _15780 = indoors(param_117) > 0.25f;
                bool _15800;
                if (_15780)
                {
                    bool _15784 = roofCalm > 0.20000000298023223876953125f;
                    bool _15799;
                    if (!_15784)
                    {
                        bool _15789 = inside < 0.25f;
                        bool _15798;
                        if (_15789)
                        {
                            _15798 = hereSurf.z > (lampLot.z + 1.0f);
                        }
                        else
                        {
                            _15798 = _15789;
                        }
                        _15799 = _15798;
                    }
                    else
                    {
                        _15799 = _15784;
                    }
                    _15800 = _15799;
                }
                else
                {
                    _15800 = _15780;
                }
                if (_15800)
                {
                    continue;
                }
                float3 param_118 = hereSurf;
                float3 param_119 = lampLot;
                float param_120 = onFlatFloor;
                sameSide = lampFloorVis(param_118, param_119, param_120);
                if (sameSide <= 0.00999999977648258209228515625f)
                {
                    continue;
                }
                float3 param_121 = hereSurf;
                float3 param_122 = lampLot;
                float param_123 = onFlatFloor;
                float2 param_124 = horizN;
                sameSide *= lampWallVis(param_121, param_122, param_123, param_124);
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
            float3 param_125 = hereSurf;
            float3 param_126 = lampLot;
            float param_127 = onFlatFloor;
            float param_128 = isVertical;
            float param_129 = nUp;
            float2 param_130 = lerp(horizN, 0.0f.xx, onDynamicSim.xx);
            bool param_131 = isFire;
            float param_132 = onDynamicSim;
            float open = lampMarch(param_125, param_126, param_127, param_128, param_129, param_130, param_131, param_132);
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
    float _15940;
    if (ambient_tone.w >= 0.0f)
    {
        _15940 = clamp(ambient_tone.w, 0.0f, 1.0f);
    }
    else
    {
        _15940 = 0.5f + (0.449999988079071044921875f * lowSun);
    }
    float dayProgress = _15940;
    float param_133 = dayProgress;
    float3 param_134;
    float3 param_135;
    float3 param_136;
    dayPalette(param_133, param_134, param_135, param_136);
    float3 warmSun = param_134;
    float3 coolShade = param_135;
    float3 dayWindowColor = param_136;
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
    float _16039;
    if (hasObjectGTAO)
    {
        _16039 = lerp(1.0f, smoothstep(-0.4199999868869781494140625f, 0.519999980926513671875f, dot(bentNormal, sunViewDir)), 0.4199999868869781494140625f * isObjectSprite);
    }
    else
    {
        _16039 = 1.0f;
    }
    float bentSunOcc = _16039;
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
    bool _16180 = !onSnow;
    bool _16189;
    if (_16180)
    {
        uint _16186_dummy_parameter;
        _16189 = int2(spvTextureSize(sceneColorMap, uint(0), _16186_dummy_parameter)).x > 1;
    }
    else
    {
        _16189 = _16180;
    }
    if (_16189)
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
    float3 _16230;
    if (((!onSnow) && hasSceneAlbedo) && (occlusion < 0.999000012874603271484375f))
    {
        float param_137 = occlusion;
        float3 param_138 = bounceAlbedo;
        _16230 = lerp(occlusion.xxx, multiBounceAO(param_137, param_138), lerp(0.63999998569488525390625f, 0.2599999904632568359375f, isObjectSprite).xxx);
    }
    else
    {
        _16230 = occlusion.xxx;
    }
    float3 mbOcc = _16230;
    bool _16253 = (!onSnow) && worldSpaceAO;
    bool _16259;
    if (_16253)
    {
        _16259 = ambient_params.y > 0.001000000047497451305389404296875f;
    }
    else
    {
        _16259 = _16253;
    }
    float3 _16260;
    if (_16259)
    {
        float3 param_139 = hereSurf;
        float2 param_140 = horizN;
        float2 param_141 = nLot.xy;
        float param_142 = isVertical;
        float param_143 = onFlatFloor;
        float param_144 = onDynamicSim;
        int param_145 = storiesCount;
        _16260 = gatherRoomBounceGI(param_139, param_140, param_141, param_142, param_143, param_144, param_145);
    }
    else
    {
        _16260 = 0.0f.xxx;
    }
    float3 roomBounceGI = _16260;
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
    float _16441;
    if (dayProgress < 0.5f)
    {
        _16441 = smoothstep(0.550000011920928955078125f, 0.800000011920928955078125f, nightFactor) * (1.0f - smoothstep(0.85000002384185791015625f, 0.980000019073486328125f, nightFactor));
    }
    else
    {
        _16441 = smoothstep(0.2800000011920928955078125f, 0.579999983310699462890625f, nightFactor) * (1.0f - smoothstep(0.7200000286102294921875f, 0.959999978542327880859375f, nightFactor));
    }
    float twilight = _16441;
    float3 blueHour = float3(0.863165557384490966796875f, 0.99945485591888427734375f, 1.40832269191741943359375f);
    float lampShare = dot(totalLamps, float3(0.2125999927520751953125f, 0.715200006961822509765625f, 0.072200000286102294921875f)) / ((ambient_lamp.w + dot(totalLamps, float3(0.2125999927520751953125f, 0.715200006961822509765625f, 0.072200000286102294921875f))) + 9.9999997473787516355514526367188e-05f);
    tint = lerp(tint, blueHour, ((((twilight * lerp(1.0f, 0.3499999940395355224609375f, inside)) * ambient_tone.x) * 0.699999988079071044921875f) * (1.0f - lampShare)).xxx);
    float3 moonLit = float3(0.63999998569488525390625f, 0.819999992847442626953125f, 1.37999999523162841796875f);
    float3 moonShade = float3(0.540000021457672119140625f, 0.7200000286102294921875f, 1.440000057220458984375f);
    float3 moon = lerp(moonShade, moonLit, lit.xxx);
    tint = lerp(tint, moon, (((nightFactor * lerp(1.0f, 0.4199999868869781494140625f, inside)) * 0.87999999523162841796875f) * (1.0f - lampShare)).xxx);
    light *= tint;
    bool _16516 = nightFactor > 0.0500000007450580596923828125f;
    bool _16522;
    if (_16516)
    {
        _16522 = ambient_sunLot.w > 0.0f;
    }
    else
    {
        _16522 = _16516;
    }
    bool _16528;
    if (_16522)
    {
        _16528 = centre.w > 0.25f;
    }
    else
    {
        _16528 = _16522;
    }
    if (_16528)
    {
        float3 param_146 = here;
        float param_147 = onGround;
        float2 spill = windowSpillInfo(param_146, param_147);
        float3 spillColor = lerp(float3(1.0f, 0.819999992847442626953125f, 0.579999983310699462890625f), float3(1.0f, 0.3400000035762786865234375f, 0.0500000007450580596923828125f), spill.y.xxx);
        light += (spillColor * (((occlusion * 0.699999988079071044921875f) * nightFactor) * spill.x));
    }
    bool _16556 = ambient_weather.x > 0.60000002384185791015625f;
    bool _16563;
    if (!_16556)
    {
        _16563 = ambient_skyExtra.z > 0.5f;
    }
    else
    {
        _16563 = _16556;
    }
    bool _16569;
    if (_16563)
    {
        _16569 = ambient_skyExtra.y < 0.5f;
    }
    else
    {
        _16569 = _16563;
    }
    if (_16569)
    {
        float lSlot = floor(ambient_weather.z / 7.0f);
        float _16581;
        if (ambient_skyExtra.z > 0.5f)
        {
            _16581 = 0.550000011920928955078125f;
        }
        else
        {
            _16581 = (ambient_weather.x - 0.60000002384185791015625f) * 1.60000002384185791015625f;
        }
        float lChance = _16581;
        float2 param_148 = float2(lSlot, 3.0f);
        float lStrikes = step(hash12(param_148), lChance);
        float2 param_149 = float2(lSlot, 7.0f);
        float lDt = ((ambient_weather.z - (lSlot * 7.0f)) - 1.0f) - (4.0f * hash12(param_149));
        float _16613;
        if (lDt < 0.0f)
        {
            _16613 = 0.0f;
        }
        else
        {
            float _16623;
            if (lDt < 0.180000007152557373046875f)
            {
                _16623 = 0.0f;
            }
            else
            {
                _16623 = 0.699999988079071044921875f * exp((-(lDt - 0.180000007152557373046875f)) * 9.0f);
            }
            _16613 = exp((-lDt) * 10.0f) + _16623;
        }
        float lFlash = _16613;
        lFlash = clamp(lFlash * lStrikes, 0.0f, 1.0f);
        light += ((float3(0.85000002384185791015625f, 0.949999988079071044921875f, 1.25f) * occlusion) * ((lFlash * 0.75f) * outdoor));
    }
    float _16655;
    if (ambient_skyExtra.x > 0.5f)
    {
        _16655 = 0.0f;
    }
    else
    {
        _16655 = ambient_weather.y * outdoor;
    }
    float rawWet = _16655;
    float3 param_150 = here;
    float wet = rawWet * architecturalExposure(param_150);
    float standing = 0.0f;
    if (rawWet > 0.0f)
    {
        bool _16678 = centre.w < 0.25f;
        bool _16684;
        if (_16678)
        {
            _16684 = ambient_sunLot.w > 0.0f;
        }
        else
        {
            _16684 = _16678;
        }
        bool _16696;
        if (_16684)
        {
            float2 param_151 = pixel;
            float3 param_152 = p;
            float3 param_153 = here;
            float3 param_154 = nSurf;
            _16696 = isRainRoofPixel(param_151, param_152, param_153, param_154);
        }
        else
        {
            _16696 = _16684;
        }
        bool onRoof = _16696;
        if (onRoof)
        {
            float3 param_155 = here + float3(0.0f, 0.0f, 0.449999988079071044921875f);
            float roofWet = rawWet * architecturalExposure(param_155);
            float2 param_156 = here.xy;
            float2 source = lotSource(param_156);
            float2 a = mul(source, float2x2(float2(0.800000011920928955078125f, 0.60000002384185791015625f), float2(-0.60000002384185791015625f, 0.800000011920928955078125f)));
            float2 b = mul(source, float2x2(float2(0.2800000011920928955078125f, -0.959999978542327880859375f), float2(0.959999978542327880859375f, 0.2800000011920928955078125f)));
            float2 param_157 = (a / 1.89999997615814208984375f.xx) + 5.30000019073486328125f.xx;
            float2 param_158 = (b / 0.85000002384185791015625f.xx) + 19.700000762939453125f.xx;
            float2 param_159 = float2((source.x * 2.599999904632568359375f) + (here.z * 0.4000000059604644775390625f), (source.y * 2.599999904632568359375f) - (here.z * 0.4000000059604644775390625f));
            float roofField = ((0.550000011920928955078125f * smoothNoise(param_157)) + (0.300000011920928955078125f * smoothNoise(param_158))) + (0.1500000059604644775390625f * smoothNoise(param_159));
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
                float2 param_160 = rid + 11.30000019073486328125f.xx;
                float2 param_161 = rid + 23.700000762939453125f.xx;
                float2 rdrop = (rid + 0.25f.xx) + (float2(hash12(param_160), hash12(param_161)) * 0.5f);
                float2 param_162 = rid + 5.099999904632568359375f.xx;
                float rage = frac((ambient_weather.z * (1.10000002384185791015625f + (0.64999997615814208984375f * ambient_weather.x))) + hash12(param_162));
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
                    float2 param_163 = here.xy;
                    float2 source_1 = lotSource(param_163);
                    float2 a_1 = mul(source_1, float2x2(float2(0.800000011920928955078125f, 0.60000002384185791015625f), float2(-0.60000002384185791015625f, 0.800000011920928955078125f)));
                    float2 b_1 = mul(source_1, float2x2(float2(0.2800000011920928955078125f, -0.959999978542327880859375f), float2(0.959999978542327880859375f, 0.2800000011920928955078125f)));
                    float2 c = mul(source_1, float2x2(float2(-0.60000002384185791015625f, 0.800000011920928955078125f), float2(-0.800000011920928955078125f, -0.60000002384185791015625f)));
                    float2 param_164 = a_1 / 2.400000095367431640625f.xx;
                    float2 param_165 = (b_1 / 1.14999997615814208984375f.xx) + 13.0f.xx;
                    float2 param_166 = (c / 0.550000011920928955078125f.xx) + 29.0f.xx;
                    float field = ((0.519999980926513671875f * smoothNoise(param_164)) + (0.3300000131130218505859375f * smoothNoise(param_165))) + (0.1500000059604644775390625f * smoothNoise(param_166));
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
                    bool _17049 = ambient_weather.x > 0.0f;
                    bool _17057;
                    if (_17049)
                    {
                        _17057 = (pool > 0.0199999995529651641845703125f) || (soaked > 0.3499999940395355224609375f);
                    }
                    else
                    {
                        _17057 = _17049;
                    }
                    if (_17057)
                    {
                        float2 g_1 = source_1 * 3.2000000476837158203125f;
                        float2 id = floor(g_1);
                        float2 param_167 = id;
                        float2 param_168 = id + 7.099999904632568359375f.xx;
                        float2 drop = (id + 0.25f.xx) + (float2(hash12(param_167), hash12(param_168)) * 0.5f);
                        float2 param_169 = id + 3.7000000476837158203125f.xx;
                        float age = frac((ambient_weather.z * (0.85000002384185791015625f + (0.550000011920928955078125f * ambient_weather.x))) + hash12(param_169));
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
