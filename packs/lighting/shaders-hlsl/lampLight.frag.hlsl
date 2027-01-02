struct LampShade
{
    float4 lamp;
    bool isFire;
    float strength;
    float flicker01;
    float _distance;
    float normD;
    float win;
    float falloff;
    float nearBulb;
    float raw;
};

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
    float4 ambient_lamps[64] : packoffset(c12);
    float4 ambient_skyExtra : packoffset(c76);
    float4 ambient_shadowView : packoffset(c77);
    float4 ambient_dynShadowBounds : packoffset(c78);
    float4 ambient_voxShadowBounds : packoffset(c79);
    float4 ambient_roofShadowBounds : packoffset(c80);
    float4 ambient_casterZBounds : packoffset(c81);
    float4 ambient_sceneryShadowView : packoffset(c82);
    float4 ambient_previousView : packoffset(c83);
    uint4 ambient_casterRows[64] : packoffset(c84);
    uint4 ambient_lampAxes[32] : packoffset(c148);
};

Texture2D<float4> depthMap : register(t0, space2);
SamplerState _depthMap_sampler : register(s0, space2);
Texture2D<float4> groundMap : register(t1, space2);
SamplerState _groundMap_sampler : register(s1, space2);
Texture2D<float4> indoorMap : register(t3, space2);
SamplerState _indoorMap_sampler : register(s3, space2);
Texture2D<float4> overheadMap : register(t6, space2);
SamplerState _overheadMap_sampler : register(s6, space2);
Texture2D<float4> voxelMap : register(t9, space2);
SamplerState _voxelMap_sampler : register(s9, space2);
Texture2D<float4> worldDepthMap : register(t7, space2);
SamplerState _worldDepthMap_sampler : register(s7, space2);
Texture2D<float4> worldBackDepthMap : register(t8, space2);
SamplerState _worldBackDepthMap_sampler : register(s8, space2);
Texture2D<float4> heightMap : register(t2, space2);
SamplerState _heightMap_sampler : register(s2, space2);
Texture2D<float4> sceneColorMap : register(t13, space2);
SamplerState _sceneColorMap_sampler : register(s13, space2);
Texture2D<float4> objectAoMap : register(t14, space2);
SamplerState _objectAoMap_sampler : register(s14, space2);
Texture2D<float4> slotMap : register(t11, space2);
SamplerState _slotMap_sampler : register(s11, space2);
Texture2D<float4> seasonalSurface : register(t5, space2);
SamplerState _seasonalSurface_sampler : register(s5, space2);
Texture2D<float4> builtSurfaceMap : register(t15, space2);
SamplerState _builtSurfaceMap_sampler : register(s15, space2);
Texture2D<float4> simMaskMap : register(t10, space2);
SamplerState _simMaskMap_sampler : register(s10, space2);
Texture2D<float4> shadeMap : register(t12, space2);
SamplerState _shadeMap_sampler : register(s12, space2);
Texture2D<float4> restMap : register(t4, space2);
SamplerState _restMap_sampler : register(s4, space2);

static float4 gl_FragCoord;
static float4 light;
static float4 layers;

struct SPIRV_Cross_Input
{
    float4 gl_FragCoord : SV_Position;
};

struct SPIRV_Cross_Output
{
    float4 light : SV_Target0;
    float4 layers : SV_Target1;
};

static float3 lampLight;
static float3 fireLight;
static float3 roomGlow;
static float maxNearBulb;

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

uint spvPackHalf2x16(float2 value)
{
    uint2 Packed = f32tof16(value);
    return Packed.x | (Packed.y << 16);
}

float2 spvUnpackHalf2x16(uint value)
{
    return f16tof32(uint2(value & 0xffff, value >> 16));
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

void noSurface()
{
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
    if ((rawDepth >= 1.0f) && (dL2 >= 1.0f))
    {
        return rawDepth;
    }
    float dR2 = min(depthMap.Load(int3(clamp(fullPx + int2(s1, 0), int2(0, 0), limitPx), 0)).x, depthMap.Load(int3(clamp(fullPx + int2(s2, 0), int2(0, 0), limitPx), 0)).x);
    bool _647 = rawDepth >= 1.0f;
    bool _662;
    if (_647)
    {
        bool _651 = dR2 >= 1.0f;
        bool _661;
        if (!_651)
        {
            _661 = abs(dL2 - dR2) >= 0.00179999996908009052276611328125f;
        }
        else
        {
            _661 = _651;
        }
        _662 = _661;
    }
    else
    {
        _662 = _647;
    }
    if (_662)
    {
        return rawDepth;
    }
    float dU2 = min(depthMap.Load(int3(clamp(fullPx - int2(0, s1), int2(0, 0), limitPx), 0)).x, depthMap.Load(int3(clamp(fullPx - int2(0, s2), int2(0, 0), limitPx), 0)).x);
    float dD2 = min(depthMap.Load(int3(clamp(fullPx + int2(0, s1), int2(0, 0), limitPx), 0)).x, depthMap.Load(int3(clamp(fullPx + int2(0, s2), int2(0, 0), limitPx), 0)).x);
    if (rawDepth >= 1.0f)
    {
        bool _718 = max(dU2, dD2) < 1.0f;
        bool _726;
        if (_718)
        {
            _726 = abs(dU2 - dD2) < 0.00179999996908009052276611328125f;
        }
        else
        {
            _726 = _718;
        }
        if (_726)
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
    bool _809 = bridge < 1.0f;
    bool _817;
    if (_809)
    {
        _817 = (rawDepth - bridge) > 0.000349999987520277500152587890625f;
    }
    else
    {
        _817 = _809;
    }
    return _817 ? bridge : rawDepth;
}

float receiverDepth(int2 pixel, int2 limit, int kind, bool onSnow, inout float4 centre)
{
    float depth = depthMap.Load(int3(pixel, 0)).x;
    if ((centre.w > 0.25f) && (kind == 2))
    {
        depth = groundMap.Load(int3(pixel, 0)).x - (0.0030000000260770320892333984375f * ambient_view.w);
    }
    else
    {
        if ((!onSnow) && (kind != 1))
        {
            int2 param = pixel;
            float param_1 = depth;
            float param_2 = ambient_view.z;
            int2 param_3 = limit;
            depth = closeSpritePinholesDepth(param, param_1, param_2, param_3);
        }
    }
    if (depth < 1.0f)
    {
        centre.z = ((0.62000000476837158203125f - depth) / 0.0030000000260770320892333984375f) * 27.7128124237060546875f;
        centre.w = 0.0f;
    }
    return depth;
}

float3 wrappedNormal(float3 n)
{
    return normalize(lerp(n, float3(0.0f, 0.0f, 1.0f), 0.25f.xxx));
}

int voxelAoRows(int2 oSize)
{
    int aoSize = max(1, (oSize.x / 4));
    return max(1, (((oSize.y - oSize.x) - 256) / (512 + aoSize)));
}

float3 lotPoint(float2 scene, float key, bool terrain, float2 frame)
{
    float2 local = scene - frame;
    float _343;
    if (terrain)
    {
        _343 = ((16.0f * key) - local.y) / 40.0f;
    }
    else
    {
        _343 = ((16.0f * key) - local.y) / 52.799999237060546875f;
    }
    float h = _343;
    float _366;
    if (terrain)
    {
        _366 = key;
    }
    else
    {
        _366 = key - (0.800000011920928955078125f * h);
    }
    float s = _366;
    float u = local.x / 32.0f;
    return float3(0.5f * (s + u), 0.5f * (s - u), h);
}

int indoorBandH(int2 size)
{
    if (size.x <= 1)
    {
        return 1;
    }
    int orient = int(ambient_clouds.z + 0.5f);
    int _1205;
    if ((orient & 1) == 0)
    {
        _1205 = int(ambient_drift.w + 0.5f);
    }
    else
    {
        _1205 = int(ambient_drift.z + 0.5f);
    }
    int hTiles = _1205;
    int margin = int(ambient_frame.w + 0.5f);
    int _1226;
    if (hTiles > 0)
    {
        _1226 = hTiles + (2 * margin);
    }
    else
    {
        _1226 = size.x;
    }
    return _1226;
}

int indoorStories(int2 size, int bandH)
{
    int _1242;
    if (size.x <= 1)
    {
        _1242 = 2;
    }
    else
    {
        _1242 = max(1, (size.y / (2 * bandH)));
    }
    return _1242;
}

int4 indoorData(int2 at, int row, int width, int bandH)
{
    bool _1276 = width <= 1;
    bool _1283;
    if (!_1276)
    {
        _1283 = at.x < 0;
    }
    else
    {
        _1283 = _1276;
    }
    bool _1290;
    if (!_1283)
    {
        _1290 = at.y < 0;
    }
    else
    {
        _1290 = _1283;
    }
    bool _1298;
    if (!_1290)
    {
        _1298 = at.x >= width;
    }
    else
    {
        _1298 = _1290;
    }
    bool _1306;
    if (!_1298)
    {
        _1306 = at.y >= bandH;
    }
    else
    {
        _1306 = _1298;
    }
    if (_1306)
    {
        return int4(0, 0, 0, 0);
    }
    return int4((indoorMap.Load(int3(int2(at.x, at.y + (row * bandH)), 0)) * 255.0f) + 0.5f.xxxx);
}

int maskCatFast(int2 at, int cat, int row, int2 size, int bandH, int stories)
{
    if ((row < 0) || (row >= stories))
    {
        return 0;
    }
    if (cat >= 3)
    {
        int2 param = at;
        int param_1 = stories + row;
        int param_2 = size.x;
        int param_3 = bandH;
        return indoorData(param, param_1, param_2, param_3)[cat - 3];
    }
    int2 param_4 = at;
    int param_5 = row;
    int param_6 = size.x;
    int param_7 = bandH;
    return indoorData(param_4, param_5, param_6, param_7)[cat];
}

int maskCatAt(int2 at, int cat, int row)
{
    uint _1376_dummy_parameter;
    int2 size = int2(spvTextureSize(indoorMap, uint(0), _1376_dummy_parameter));
    int2 param = size;
    int bandH = indoorBandH(param);
    int2 param_1 = size;
    int param_2 = bandH;
    int stories = indoorStories(param_1, param_2);
    int2 param_3 = at;
    int param_4 = cat;
    int param_5 = row;
    int2 param_6 = size;
    int param_7 = bandH;
    int param_8 = stories;
    return maskCatFast(param_3, param_4, param_5, param_6, param_7, param_8);
}

float floorHeight(int code, int row, float fallback)
{
    float _1404;
    if (code == 0)
    {
        _1404 = fallback;
    }
    else
    {
        _1404 = (ambient_contact.w + (float(row) * 2.9500000476837158203125f)) + (float(code - 1) / 8.0f);
    }
    return _1404;
}

float floorAt(int2 at, int row, float fallback)
{
    int2 param = at;
    int param_1 = 1;
    int param_2 = row;
    int param_3 = maskCatAt(param, param_1, param_2);
    int param_4 = row;
    float param_5 = fallback;
    return floorHeight(param_3, param_4, param_5);
}

float3 roomPoint(float3 lot, float4 built)
{
    bool _1868 = built.w > 0.100000001490116119384765625f;
    bool _1875;
    if (!_1868)
    {
        _1875 = built.x < 0.5f;
    }
    else
    {
        _1875 = _1868;
    }
    if (_1875)
    {
        return lot;
    }
    int row = int((built.y * 255.0f) + 0.5f);
    int2 param = int2(floor(lot.xy + ambient_frame.w.xx));
    int param_1 = 0;
    float param_2 = ambient_contact.w;
    float base = floorAt(param, param_1, param_2);
    return float3(lot.xy, min(lot.z, (base + (float(row + 1) * 2.9500000476837158203125f)) - 0.1500000059604644775390625f));
}

float groundAt(float2 pixel)
{
    int2 ip = clamp(int2(floor(pixel)), int2(0, 0), max((int2(ambient_extent.xy) - int2(1, 1)), int2(0, 0)));
    float ground = groundMap.Load(int3(ip, 0)).x;
    float _1053;
    if (ground < 1.0f)
    {
        _1053 = (((0.62000000476837158203125f - ground) / 0.0030000000260770320892333984375f) + ambient_view.w) * 27.7128124237060546875f;
    }
    else
    {
        _1053 = -100000.0f;
    }
    return _1053;
}

float terrainBaseClamped(float2 _point, float fallback)
{
    float2 size = ambient_drift.zw;
    bool _2071 = size.x <= 0.0f;
    bool _2078;
    if (!_2071)
    {
        _2078 = size.y <= 0.0f;
    }
    else
    {
        _2078 = _2071;
    }
    if (_2078)
    {
        return fallback;
    }
    int orientation = int(ambient_clouds.z + 0.5f);
    float2 _2091;
    if (orientation == 1)
    {
        _2091 = float2(_point.y, size.y - _point.x);
    }
    else
    {
        float2 _2105;
        if (orientation == 2)
        {
            _2105 = size - _point;
        }
        else
        {
            float2 _2114;
            if (orientation == 3)
            {
                _2114 = float2(size.x - _point.y, _point.x);
            }
            else
            {
                _2114 = _point;
            }
            _2105 = _2114;
        }
        _2091 = _2105;
    }
    float2 source = _2091;
    uint _2133_dummy_parameter;
    int2 mapSize = int2(spvTextureSize(overheadMap, uint(0), _2133_dummy_parameter));
    bool _2140 = mapSize.y >= (mapSize.x * 2);
    bool _2146;
    if (_2140)
    {
        _2146 = mapSize.x > 1;
    }
    else
    {
        _2146 = _2140;
    }
    int2 _2147;
    if (_2146)
    {
        _2147 = int2(mapSize.x, mapSize.x);
    }
    else
    {
        _2147 = mapSize;
    }
    int2 baseSize = _2147;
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
    float2 _1931;
    if (orientation == 1)
    {
        _1931 = float2(_point.y, size.y - _point.x);
    }
    else
    {
        float2 _1945;
        if (orientation == 2)
        {
            _1945 = size - _point;
        }
        else
        {
            float2 _1954;
            if (orientation == 3)
            {
                _1954 = float2(size.x - _point.y, _point.x);
            }
            else
            {
                _1954 = _point;
            }
            _1945 = _1954;
        }
        _1931 = _1945;
    }
    float2 source = _1931;
    bool _1973 = any(bool2(source.x < 0.0f.xx.x, source.y < 0.0f.xx.y));
    bool _1981;
    if (!_1973)
    {
        _1981 = any(bool2(source.x >= size.x, source.y >= size.y));
    }
    else
    {
        _1981 = _1973;
    }
    if (_1981)
    {
        return fallback;
    }
    uint _1990_dummy_parameter;
    int2 mapSize = int2(spvTextureSize(overheadMap, uint(0), _1990_dummy_parameter));
    bool _1997 = mapSize.y >= (mapSize.x * 2);
    bool _2003;
    if (_1997)
    {
        _2003 = mapSize.x > 1;
    }
    else
    {
        _2003 = _1997;
    }
    int2 _2004;
    if (_2003)
    {
        _2004 = int2(mapSize.x, mapSize.x);
    }
    else
    {
        _2004 = mapSize;
    }
    int2 baseSize = _2004;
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
    float _3347;
    if (slope > 0.100000001490116119384765625f)
    {
        _3347 = max(0.0f, (z - ground) / ((slope * 4.0f) / 3.0f));
    }
    else
    {
        _3347 = 0.0f;
    }
    return _3347;
}

float spriteFlatness(float2 pixel, float hereZ, float scale)
{
    float sxz = 0.0f;
    float sxx = 0.0f;
    float hxz = 0.0f;
    float hxx = 0.0f;
    for (int i = -3; i <= 3; i++)
    {
        if (i == 0)
        {
            continue;
        }
        float off = 2.0f * float(i);
        float2 param = pixel + float2(0.0f, off * scale);
        float4 v = positionAt(param);
        if (v.w < 0.25f)
        {
            float2 param_1 = v.xy;
            float param_2 = v.z / 27.7128124237060546875f;
            bool param_3 = false;
            float2 param_4 = ambient_frame.xy;
            float dz = lotPoint(param_1, param_2, param_3, param_4).z - hereZ;
            float w = 1.0f - smoothstep(0.100000001490116119384765625f, 0.180000007152557373046875f, abs(dz));
            sxz += ((w * off) * dz);
            sxx += ((w * off) * off);
        }
        float2 param_5 = pixel + float2(off * scale, 0.0f);
        float4 h = positionAt(param_5);
        if (h.w < 0.25f)
        {
            float2 param_6 = h.xy;
            float param_7 = h.z / 27.7128124237060546875f;
            bool param_8 = false;
            float2 param_9 = ambient_frame.xy;
            float dz_1 = lotPoint(param_6, param_7, param_8, param_9).z - hereZ;
            float w_1 = 1.0f - smoothstep(0.100000001490116119384765625f, 0.180000007152557373046875f, abs(dz_1));
            hxz += ((w_1 * off) * dz_1);
            hxx += ((w_1 * off) * off);
        }
    }
    float slope = 40.0f * max(abs(sxz) / max(sxx, 8.0f), abs(hxz) / max(hxx, 8.0f));
    return 1.0f - smoothstep(0.3499999940395355224609375f, 0.699999988079071044921875f, slope);
}

float3 snowSurfaceOffset(float4 lift)
{
    float3 _1070;
    if (lift.z > 0.5f)
    {
        _1070 = float3(1.25f, 1.25f, 1.0f) * lift.y;
    }
    else
    {
        _1070 = 0.0f.xxx;
    }
    return _1070;
}

int indoorStories()
{
    uint _1259_dummy_parameter;
    int2 size = int2(spvTextureSize(indoorMap, uint(0), _1259_dummy_parameter));
    int2 param = size;
    int2 param_1 = size;
    int param_2 = indoorBandH(param);
    return indoorStories(param_1, param_2);
}

float matchArchWall(float3 rawHere, float2 sceneXY, float rawKey, float nSurfX, out float3 outWallPos, out float2 outWallN)
{
    outWallPos = rawHere;
    outWallN = 0.0f.xx;
    uint _2219_dummy_parameter;
    int2 mSize = int2(spvTextureSize(indoorMap, uint(0), _2219_dummy_parameter));
    if (mSize.x <= 1)
    {
        return 0.0f;
    }
    int2 param = mSize;
    int bandH = indoorBandH(param);
    int2 param_1 = mSize;
    int param_2 = bandH;
    int stories = indoorStories(param_1, param_2);
    float2 param_3 = sceneXY;
    float param_4 = rawKey + 0.14000000059604644775390625f;
    bool param_5 = false;
    float2 param_6 = ambient_frame.xy;
    float3 shifted = lotPoint(param_3, param_4, param_5, param_6);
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
    float _2363;
    int _2411;
    int _2418;
    int _2440;
    float _2461;
    float _2583;
    float _2604;
    float2 _2624;
    float2 _2631;
    float2 _2642;
    float2 _2658;
    float2 _2669;
    float2 _2676;
    bool _2833;
    float _2995;
    for (int cy = 0; cy <= 1; cy++)
    {
        for (int cx = 0; cx <= 1; cx++)
        {
            int2 cell = baseCell + int2(cx, cy);
            bool _2312 = cell.x < 0;
            bool _2319;
            if (!_2312)
            {
                _2319 = cell.y < 0;
            }
            else
            {
                _2319 = _2312;
            }
            bool _2328;
            if (!_2319)
            {
                _2328 = cell.x >= mSize.x;
            }
            else
            {
                _2328 = _2319;
            }
            bool _2336;
            if (!_2328)
            {
                _2336 = cell.y >= bandH;
            }
            else
            {
                _2336 = _2328;
            }
            if (_2336)
            {
                continue;
            }
            int2 param_7 = cell;
            int param_8 = 0;
            int param_9 = mSize.x;
            int param_10 = bandH;
            int4 baseCellData = indoorData(param_7, param_8, param_9, param_10);
            if ((baseCellData.w & 8) == 0)
            {
                continue;
            }
            int baseCode = baseCellData.y;
            if (baseCode == 0)
            {
                float2 param_11 = (float2(cell) + 0.5f.xx) - ambient_frame.w.xx;
                float param_12 = ambient_contact.w;
                _2363 = terrainBaseAt(param_11, param_12);
            }
            else
            {
                _2363 = ambient_contact.w + (float(baseCode - 1) / 8.0f);
            }
            float base0 = _2363;
            int rBase = clamp(int(floor((shifted.z - base0) / 2.9500000476837158203125f)), 0, stories - 1);
            int wBits = 0;
            for (int rOff = 0; rOff <= 2; rOff++)
            {
                if (rOff == 0)
                {
                    _2411 = rBase;
                }
                else
                {
                    if (rOff == 1)
                    {
                        _2418 = rBase - 1;
                    }
                    else
                    {
                        _2418 = rBase + 1;
                    }
                    _2411 = _2418;
                }
                int r = _2411;
                if ((r < 0) || (r >= stories))
                {
                    continue;
                }
                if (r == 0)
                {
                    _2440 = baseCode;
                }
                else
                {
                    int2 param_13 = cell;
                    int param_14 = 1;
                    int param_15 = r;
                    int2 param_16 = mSize;
                    int param_17 = bandH;
                    int param_18 = stories;
                    _2440 = maskCatFast(param_13, param_14, param_15, param_16, param_17, param_18);
                }
                int rowCode = _2440;
                if (rowCode == 0)
                {
                    _2461 = base0 + (float(r) * 2.9500000476837158203125f);
                }
                else
                {
                    _2461 = (ambient_contact.w + (float(r) * 2.9500000476837158203125f)) + (float(rowCode - 1) / 8.0f);
                }
                float floorZ = _2461;
                bool _2487 = shifted.z < (floorZ - 0.1599999964237213134765625f);
                bool _2498;
                if (!_2487)
                {
                    _2498 = shifted.z > ((floorZ + 2.9500000476837158203125f) + 0.07999999821186065673828125f);
                }
                else
                {
                    _2498 = _2487;
                }
                if (_2498)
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
                bool2 _2578 = (d <= 1).xx;
                float2 wn = float2(_2578.x ? float2(1.0f, 0.0f).x : float2(0.0f, 1.0f).x, _2578.y ? float2(1.0f, 0.0f).y : float2(0.0f, 1.0f).y);
                if (d <= 1)
                {
                    _2583 = clamp(atS.y - cMin.y, -0.20000000298023223876953125f, 1.0f);
                }
                else
                {
                    _2583 = clamp(atS.x - cMin.x, -0.20000000298023223876953125f, 1.0f);
                }
                float pS = _2583;
                if (d <= 1)
                {
                    _2604 = clamp(atR.y - cMin.y, -0.20000000298023223876953125f, 1.0f);
                }
                else
                {
                    _2604 = clamp(atR.x - cMin.x, -0.20000000298023223876953125f, 1.0f);
                }
                float pR = _2604;
                if (d == 0)
                {
                    _2624 = cMin;
                }
                else
                {
                    if (d == 1)
                    {
                        _2631 = float2(cMax.x, cMin.y);
                    }
                    else
                    {
                        if (d == 2)
                        {
                            _2642 = cMin;
                        }
                        else
                        {
                            _2642 = float2(cMin.x, cMax.y);
                        }
                        _2631 = _2642;
                    }
                    _2624 = _2631;
                }
                float2 segA = _2624;
                if (d == 0)
                {
                    _2658 = float2(cMin.x, cMax.y);
                }
                else
                {
                    if (d == 1)
                    {
                        _2669 = cMax;
                    }
                    else
                    {
                        if (d == 2)
                        {
                            _2676 = float2(cMax.x, cMin.y);
                        }
                        else
                        {
                            _2676 = cMax;
                        }
                        _2669 = _2676;
                    }
                    _2658 = _2669;
                }
                float2 segB = _2658;
                float2 clS = lerp(segA, segB, pS.xx);
                float2 clR = lerp(segA, segB, pR.xx);
                float dS = length(atS - clS);
                float dR = length(atR - clR);
                bool useR = (dot(atR - clR, wn) >= (-0.0199999995529651641845703125f)) && (dR < dS);
                float dist = useR ? dR : dS;
                float w = 1.0f - smoothstep(0.07999999821186065673828125f, 0.1599999964237213134765625f, dist);
                if (w > 0.0f)
                {
                    bool2 _2740 = useR.xx;
                    float2 closest = float2(_2740.x ? clR.x : clS.x, _2740.y ? clR.y : clS.y);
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
                            _2833 = (column > 0.0f) || (column < (-1.0f));
                        }
                        else
                        {
                            _2833 = (column < 0.0f) || (column > 1.0f);
                        }
                        bestOverhangs = _2833;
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
                    bool2 _2951 = useR_1.xx;
                    float2 closest_1 = float2(_2951.x ? clR_1.x : clS_1.x, _2951.y ? clR_1.y : clS_1.y);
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
                        _2995 = (camDelta_1 < (-0.20000000298023223876953125f)) ? 0.449999988079071044921875f : 0.14000000059604644775390625f;
                    }
                    else
                    {
                        _2995 = 0.0f;
                    }
                    float endPen_1 = _2995;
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
                    bool2 _3134 = useR_2.xx;
                    float2 closest_2 = float2(_3134.x ? clR_2.x : clS_2.x, _3134.y ? clR_2.y : clS_2.y);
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

float wallBase(int a, int b)
{
    int param = max(a, b);
    int param_1 = 0;
    float param_2 = ambient_contact.w;
    return floorHeight(param, param_1, param_2);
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
    float2 joint = floor(snapped + 0.5f.xx);
    float2 delta = snapped - joint;
    bool _1535 = max(n.x, n.y) > 0.89999997615814208984375f;
    bool _1546;
    if (_1535)
    {
        _1546 = max(abs(delta.x), abs(delta.y)) < 0.100000001490116119384765625f;
    }
    else
    {
        _1546 = _1535;
    }
    if (_1546)
    {
        int2 cell = int2(joint);
        int2 face = int2(round(n));
        int2 param_4 = cell;
        int param_5 = 1;
        int param_6 = 0;
        int2 param_7 = cell - face;
        int param_8 = 1;
        int param_9 = 0;
        int param_10 = maskCatAt(param_4, param_5, param_6);
        int param_11 = maskCatAt(param_7, param_8, param_9);
        float base0 = wallBase(param_10, param_11);
        int row = clamp(int(floor((shifted.z - base0) / 2.9500000476837158203125f)), 0, indoorStories() - 1);
        int2 param_12 = cell;
        int param_13 = 3;
        int param_14 = row;
        if ((maskCatAt(param_12, param_13, param_14) & 5) == 5)
        {
            snapped += ((0.100000001490116119384765625f.xx - delta) * float2(face.yx));
        }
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
    bool _3504 = any(bool2(op0.x < 0.0f.xx.x, op0.y < 0.0f.xx.y));
    bool _3514;
    if (!_3504)
    {
        _3514 = op0.x >= float(oSize.x);
    }
    else
    {
        _3514 = _3504;
    }
    bool _3523;
    if (!_3514)
    {
        _3523 = op0.y >= float(halfH);
    }
    else
    {
        _3523 = _3514;
    }
    if (_3523)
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
    bool _3588 = any(bool2(op1.x < 0.0f.xx.x, op1.y < 0.0f.xx.y));
    bool _3598;
    if (!_3588)
    {
        _3598 = op1.x >= float(oSize.x);
    }
    else
    {
        _3598 = _3588;
    }
    bool _3607;
    if (!_3598)
    {
        _3607 = op1.y >= float(halfH);
    }
    else
    {
        _3607 = _3598;
    }
    if (_3607)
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

int structureDistance(int4 ground)
{
    return ground.w >> 4;
}

float indoors(float3 lot)
{
    uint _1621_dummy_parameter;
    int2 mSize = int2(spvTextureSize(indoorMap, uint(0), _1621_dummy_parameter));
    int2 param = mSize;
    int bandH = indoorBandH(param);
    int2 param_1 = mSize;
    int param_2 = bandH;
    int stories = indoorStories(param_1, param_2);
    float2 cell = (lot.xy + ambient_frame.w.xx) - 0.5f.xx;
    int2 base = int2(floor(cell));
    float2 f = clamp(((frac(cell) - 0.5f.xx) / 0.20000000298023223876953125f.xx) + 0.5f.xx, 0.0f.xx, 1.0f.xx);
    float sum = 0.0f;
    float _1671;
    float _1684;
    float2 _1819;
    float2 _1827;
    for (int i = 0; i < 4; i++)
    {
        if ((i & 1) == 1)
        {
            _1671 = f.x;
        }
        else
        {
            _1671 = 1.0f - f.x;
        }
        if ((i >> 1) == 1)
        {
            _1684 = f.y;
        }
        else
        {
            _1684 = 1.0f - f.y;
        }
        float weight = _1671 * _1684;
        int2 at = base + int2(i & 1, i >> 1);
        int2 param_3 = at;
        int param_4 = 0;
        int param_5 = mSize.x;
        int param_6 = bandH;
        int4 data = indoorData(param_3, param_4, param_5, param_6);
        bool _1714 = i == 0;
        bool _1721;
        if (_1714)
        {
            int4 param_7 = data;
            _1721 = structureDistance(param_7) >= 2;
        }
        else
        {
            _1721 = _1714;
        }
        if (_1721)
        {
            return 0.0f;
        }
        int baseCode = data.y;
        bool _1729 = baseCode == 0;
        bool _1737;
        if (!_1729)
        {
            _1737 = (data.w & 2) == 0;
        }
        else
        {
            _1737 = _1729;
        }
        if (_1737)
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
        if (row > 0)
        {
            int2 param_8 = at;
            int param_9 = row;
            int param_10 = mSize.x;
            int param_11 = bandH;
            data = indoorData(param_8, param_9, param_10, param_11);
        }
        if (data.x < 2)
        {
            continue;
        }
        int part = data.z & 7;
        if (part == 0)
        {
            sum += weight;
            continue;
        }
        if (part == 1)
        {
            _1819 = float2(1.0f, -1.0f);
        }
        else
        {
            if (part == 2)
            {
                _1827 = float2(-1.0f, 1.0f);
            }
            else
            {
                bool2 _1837 = (part == 3).xx;
                _1827 = float2(_1837.x ? (-1.0f).xx.x : 1.0f.xx.x, _1837.y ? (-1.0f).xx.y : 1.0f.xx.y);
            }
            _1819 = _1827;
        }
        float2 toward = _1819;
        sum += (weight * smoothstep(-0.0599999986588954925537109375f, 0.0599999986588954925537109375f, dot(((lot.xy + ambient_frame.w.xx) - float2(at)) - 0.5f.xx, toward)));
    }
    return sum;
}

float3 groundLampNormal(float2 pixel, float3 fallback)
{
    float scale = max(ambient_view.z, 0.25f);
    float radius = max(2.0f, round(12.0f * scale));
    float2 h = float2(radius, 0.0f);
    float2 param = pixel - h;
    float l = groundAt(param);
    float2 param_1 = pixel + h;
    float r = groundAt(param_1);
    float2 param_2 = pixel - h.yx;
    float u = groundAt(param_2);
    float2 param_3 = pixel + h.yx;
    float d = groundAt(param_3);
    if (min(min(l, r), min(u, d)) < (-10000.0f))
    {
        return fallback;
    }
    return normalize(float3(l - r, u - d, (2.0f * radius) / scale));
}

float4 bytesFromTarget(float4 v)
{
    return float4(lerp(v.xyz * 12.9200000762939453125f, (pow(max(v.xyz, 9.9999999747524270787835121154785e-07f.xxx), 0.4166666567325592041015625f.xxx) * 1.05499994754791259765625f) - 0.054999999701976776123046875f.xxx, step(0.003130800090730190277099609375f.xxx, v.xyz)), v.w);
}

LampShade shadeLamp(int index, float3 pLamp, float3 lampNormal, bool steady)
{
    LampShade s;
    s.lamp = ambient_lamps[index];
    s.isFire = s.lamp.w < 0.0f;
    s.strength = abs(s.lamp.w);
    s.raw = 0.0f;
    float3 toLamp = float3(s.lamp.xy, s.lamp.z * 27.7128124237060546875f) - pLamp;
    s._distance = length(toLamp);
    s.flicker01 = 0.5f;
    if (s.isFire)
    {
        if (!steady)
        {
            float tFire = ambient_weather.z;
            float phase = dot(s.lamp.xy, float2(0.037000000476837158203125f, 0.0529999993741512298583984375f));
            float wave = ((0.5f * sin((tFire * 5.69999980926513671875f) + phase)) + (0.319999992847442626953125f * sin(((tFire * 11.30000019073486328125f) + (phase * 1.7000000476837158203125f)) + 1.10000002384185791015625f))) + (0.180000007152557373046875f * sin(((tFire * 19.1000003814697265625f) + (phase * 2.2999999523162841796875f)) + 2.400000095367431640625f));
            s.flicker01 = clamp(0.5f + (0.5f * wave), 0.0f, 1.0f);
        }
        s.strength *= (0.839999973773956298828125f + (0.300000011920928955078125f * s.flicker01));
    }
    float _4574;
    if (s.isFire)
    {
        _4574 = 1.41999995708465576171875f + (0.07999999821186065673828125f * s.flicker01);
    }
    else
    {
        _4574 = 1.35000002384185791015625f;
    }
    float lampReach = ambient_lamp.y * _4574;
    if (s._distance >= lampReach)
    {
        return s;
    }
    float3 direction = toLamp / max(s._distance, 9.9999997473787516355514526367188e-05f).xxx;
    s.normD = clamp(s._distance / max(lampReach, 9.9999997473787516355514526367188e-05f), 0.0f, 1.0f);
    s.win = clamp(1.0f - (s.normD * s.normD), 0.0f, 1.0f);
    s.falloff = (1.12000000476837158203125f * (s.win * s.win)) / (1.0f + ((11.0f * s.normD) * s.normD));
    s.nearBulb = 1.0f - smoothstep(14.0f, 34.0f, s._distance);
    float _4643;
    if (s.isFire)
    {
        _4643 = clamp((dot(lampNormal, direction) * 0.64999997615814208984375f) + 0.3499999940395355224609375f, 0.0f, 1.0f);
    }
    else
    {
        _4643 = clamp((dot(lampNormal, direction) * 0.7200000286102294921875f) + 0.2800000011920928955078125f, 0.0f, 1.0f);
    }
    float facing = _4643;
    s.raw = (s.strength * s.falloff) * lerp(facing, 1.0f, s.nearBulb);
    return s;
}

float2 sceneOf(float3 q)
{
    return float2(32.0f * (q.x - q.y), (16.0f * (q.x + q.y)) - (40.0f * q.z)) + ambient_frame.xy;
}

int lampSampleMode(float3 q, float3 lampLot, bool isFire)
{
    float xy = length(q.xy - lampLot.xy);
    if (isFire)
    {
        return int(xy >= 0.449999988079071044921875f);
    }
    if (xy >= 0.4199999868869781494140625f)
    {
        return 1;
    }
    return (q.z > (lampLot.z - 0.5f)) ? 0 : 2;
}

int2 casterCell(float2 pixel, float2 size)
{
    return clamp(int2(pixel * (float2(128.0f, 64.0f) / size)), int2(0, 0), int2(127, 63));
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
    bool _3700 = any(bool2(wp.x < 0.5f.xx.x, wp.y < 0.5f.xx.y));
    bool _3710;
    if (!_3700)
    {
        float2 _3707 = wSize - 0.5f.xx;
        _3710 = any(bool2(wp.x >= _3707.x, wp.y >= _3707.y));
    }
    else
    {
        _3710 = _3700;
    }
    if (_3710)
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

void stepSimCone2(float3 qMid, float3 dQ, float pad, float rPx, float2 sunPerp, float distFade, float2 wSize, inout float2 simLaneLit)
{
    if (ambient_shadowView.w <= 0.5f)
    {
        return;
    }
    float2 sceneMid = float2(32.0f * (qMid.x - qMid.y), (16.0f * (qMid.x + qMid.y)) - (40.0f * qMid.z)) + ambient_frame.xy;
    float2 wpMid = ambient_shadowView.xy + (sceneMid * ambient_shadowView.z);
    float rBound = (0.5f * rPx) + 2.0f;
    bool _3830 = wpMid.x < (ambient_dynShadowBounds.x - rBound);
    bool _3841;
    if (!_3830)
    {
        _3841 = wpMid.y < (ambient_dynShadowBounds.y - rBound);
    }
    else
    {
        _3841 = _3830;
    }
    bool _3852;
    if (!_3841)
    {
        _3852 = wpMid.x > (ambient_dynShadowBounds.z + rBound);
    }
    else
    {
        _3852 = _3841;
    }
    bool _3863;
    if (!_3852)
    {
        _3863 = wpMid.y > (ambient_dynShadowBounds.w + rBound);
    }
    else
    {
        _3863 = _3852;
    }
    if (_3863)
    {
        return;
    }
    bool _3871 = any(bool2(wpMid.x < (-3.0f).xx.x, wpMid.y < (-3.0f).xx.y));
    bool _3881;
    if (!_3871)
    {
        float2 _3878 = wSize + 3.0f.xx;
        _3881 = any(bool2(wpMid.x >= _3878.x, wpMid.y >= _3878.y));
    }
    else
    {
        _3881 = _3871;
    }
    if (_3881)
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
    if (rPx <= 1.25f)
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
    float2 off = sunPerp * (0.449999988079071044921875f * rPx);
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

float lampSimVis(int index, float power, float3 here, float3 snowOffset, float3 lampLot, float onFlatFloor, float isVertical, float nUp, float2 horizN, bool isFire, float onSim)
{
    float3 origin = here + float3(horizN * (0.1599999964237213134765625f * isVertical), 0.0f);
    float wScale = max(ambient_shadowView.z, 0.5f);
    float2 wpA = ambient_shadowView.xy + (ambient_lamps[index].xy * ambient_shadowView.z);
    float3 param = origin - snowOffset;
    float2 wpB = ambient_shadowView.xy + (sceneOf(param) * ambient_shadowView.z);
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
    float3 simRay = (toReceiver - snowOffset) / dist3D.xxx;
    uint _4146_dummy_parameter;
    float2 wSize = float2(int2(spvTextureSize(worldDepthMap, uint(0), _4146_dummy_parameter)));
    float lit = 1.0f;
    float padS = (2.599999904632568359375f * wScale) + 4.0f;
    float2 _4159 = max(wpA, wpB) + padS.xx;
    bool _4164 = any(bool2(_4159.x < ambient_dynShadowBounds.xy.x, _4159.y < ambient_dynShadowBounds.xy.y));
    bool _4179;
    if (!_4164)
    {
        float2 _4173 = min(wpA, wpB) - padS.xx;
        _4179 = any(bool2(_4173.x > ambient_dynShadowBounds.zw.x, _4173.y > ambient_dynShadowBounds.zw.y));
    }
    else
    {
        _4179 = _4164;
    }
    if (_4179)
    {
        return lit;
    }
    bool _4186 = ambient_shadowView.w <= 0.5f;
    bool _4195;
    if (!_4186)
    {
        _4195 = ambient_dynShadowBounds.x > ambient_dynShadowBounds.z;
    }
    else
    {
        _4195 = _4186;
    }
    if (_4195)
    {
        return lit;
    }
    float2 rayProj = float2(32.0f * (outDir.x - outDir.y), (16.0f * (outDir.x + outDir.y)) - (40.0f * outDir.z));
    float projLen = length(rayProj);
    float2 _4224;
    if (projLen > 0.001000000047497451305389404296875f)
    {
        _4224 = rayProj / projLen.xx;
    }
    else
    {
        _4224 = float2(1.0f, 0.0f);
    }
    float2 rayDirPx = _4224;
    float2 rayPerp = float2(-rayDirPx.y, rayDirPx.x);
    float steps = 32.0f;
    float drBase = clamp(1.5f / max(projLen, 20.0f), 0.05200000107288360595703125f, 0.0719999969005584716796875f);
    float farAccel = max(0.0f, ((rEnd - rStart) - (steps * drBase)) / ((0.5f * steps) * (steps - 1.0f)));
    uint _4268_dummy_parameter;
    float2 gridSize = float2(int2(spvTextureSize(heightMap, uint(0), _4268_dummy_parameter)));
    float2 lanes = 1.0f.xx;
    float r = rStart;
    float _4363;
    for (int i = 0; (i < 32) && (r < rEnd); i++)
    {
        float rNext = min((r + drBase) + (farAccel * float(i)), rEnd);
        float stepLen = rNext - r;
        if (stepLen <= 9.9999997473787516355514526367188e-05f)
        {
            break;
        }
        float rMid = r + (0.5f * stepLen);
        r = rNext;
        float3 q = lampLot + (outDir * rMid);
        float2 texel = (q.xy + ambient_frame.w.xx) * ambient_frame.z;
        float3 param_1 = q;
        float3 param_2 = lampLot;
        bool param_3 = isFire;
        bool _4334 = lampSampleMode(param_1, param_2, param_3) != 1;
        bool _4341;
        if (!_4334)
        {
            _4341 = any(bool2(texel.x < 1.0f.xx.x, texel.y < 1.0f.xx.y));
        }
        else
        {
            _4341 = _4334;
        }
        bool _4351;
        if (!_4341)
        {
            float2 _4348 = gridSize - 1.0f.xx;
            _4351 = any(bool2(texel.x > _4348.x, texel.y > _4348.y));
        }
        else
        {
            _4351 = _4341;
        }
        if (_4351)
        {
            continue;
        }
        float dToReceiver = max(rEnd - rMid, 0.0f);
        if (onSim > 0.5f)
        {
            _4363 = smoothstep(0.4000000059604644775390625f, 0.64999997615814208984375f, dToReceiver);
        }
        else
        {
            _4363 = 1.0f;
        }
        float guard = _4363;
        if (guard <= 0.00999999977648258209228515625f)
        {
            continue;
        }
        float fade = smoothstep(0.0f, 0.180000007152557373046875f, rMid - rStart);
        if (!isFire)
        {
            fade *= smoothstep(0.4199999868869781494140625f, 0.7200000286102294921875f, length(q.xy - lampLot.xy));
        }
        if ((onFlatFloor <= 0.5f) || (onSim >= 0.5f))
        {
            fade *= smoothstep(0.0f, max(0.1599999964237213134765625f, stepLen * 1.5f), dToReceiver);
        }
        float coneFrac = clamp(dToReceiver / max(dist3D, 0.3499999940395355224609375f), 0.0f, 1.0f);
        float radius = clamp(0.3499999940395355224609375f + ((isFire ? 2.400000095367431640625f : 1.75f) * coneFrac), 0.3499999940395355224609375f, 2.400000095367431640625f) * wScale;
        float3 param_4 = lampLot + (simRay * rMid);
        float3 param_5 = simRay * stepLen;
        float param_6 = 0.180000007152557373046875f;
        float param_7 = radius;
        float2 param_8 = rayPerp;
        float param_9 = fade * guard;
        float2 param_10 = wSize;
        float2 param_11 = lanes;
        stepSimCone2(param_4, param_5, param_6, param_7, param_8, param_9, param_10, param_11);
        lanes = param_11;
        if (max(lanes.x, lanes.y) <= 0.008000000379979610443115234375f)
        {
            return 0.0f;
        }
    }
    return min(lit, 0.5f * (lanes.x + lanes.y));
}

float3 lampTint(LampShade s)
{
    float3 _4677;
    if (s.isFire)
    {
        _4677 = lerp(float3(1.0f, 0.23999999463558197021484375f, 0.02999999932944774627685546875f), float3(1.0f, 0.4199999868869781494140625f, 0.07999999821186065673828125f), s.flicker01.xxx);
    }
    else
    {
        _4677 = lerp(float3(1.10000002384185791015625f, 0.959999978542327880859375f, 0.7799999713897705078125f), float3(1.0f, 0.819999992847442626953125f, 0.579999983310699462890625f), smoothstep(0.0500000007450580596923828125f, 0.4799999892711639404296875f, s.normD).xxx);
    }
    return _4677;
}

void addLamp(int index, float side, float kept, float2 pixel, float3 hereSurf, float3 snowOffset, float3 pLamp, float3 lampNormal, float2 horizN, float onFlatFloor, float isVertical, float nUp, float onDynamicSim, float roofCalm, float inside)
{
    int param = index;
    float3 param_1 = pLamp;
    float3 param_2 = lampNormal;
    bool param_3 = false;
    LampShade s = shadeLamp(param, param_1, param_2, param_3);
    if (s.raw < 0.00120000005699694156646728515625f)
    {
        return;
    }
    if (ambient_extent.z < 0.5f)
    {
        float fireGainEst = ambient_lamp.z * lerp(2.349999904632568359375f, 1.14999997615814208984375f, smoothstep(0.3499999940395355224609375f, 1.35000002384185791015625f, ambient_lamp.z));
        float _4780;
        if (s.isFire)
        {
            _4780 = fireGainEst;
        }
        else
        {
            _4780 = ambient_lamp.z;
        }
        if ((s.raw * _4780) < 0.0005000000237487256526947021484375f)
        {
            return;
        }
    }
    float3 lampLot = 0.0f.xxx;
    if (ambient_sunLot.w > 0.0f)
    {
        float2 param_4 = s.lamp.xy;
        float param_5 = s.lamp.z;
        bool param_6 = false;
        float2 param_7 = ambient_frame.xy;
        lampLot = lotPoint(param_4, param_5, param_6, param_7);
    }
    float contrib = s.raw * side;
    bool3 _4823 = s.isFire.xxx;
    roomGlow += (float3(_4823.x ? float3(1.0f, 0.3400000035762786865234375f, 0.0500000007450580596923828125f).x : float3(1.0f, 0.819999992847442626953125f, 0.579999983310699462890625f).x, _4823.y ? float3(1.0f, 0.3400000035762786865234375f, 0.0500000007450580596923828125f).y : float3(1.0f, 0.819999992847442626953125f, 0.579999983310699462890625f).y, _4823.z ? float3(1.0f, 0.3400000035762786865234375f, 0.0500000007450580596923828125f).z : float3(1.0f, 0.819999992847442626953125f, 0.579999983310699462890625f).z) * ((((abs(s.lamp.w) * s.win) * s.win) * side) * smoothstep(0.00120000005699694156646728515625f, 0.008000000379979610443115234375f, contrib)));
    if (contrib < 0.00120000005699694156646728515625f)
    {
        return;
    }
    float fade = smoothstep(0.00120000005699694156646728515625f, 0.0035000001080334186553955078125f, contrib);
    maxNearBulb = max(maxNearBulb, s.nearBulb * clamp(((abs(s.lamp.w) * s.falloff) * fade) * side, 0.0f, 1.0f));
    float2 clearN = lerp(horizN, 0.0f.xx, onDynamicSim.xx);
    float open = kept;
    if (kept > 0.0040000001899898052215576171875f)
    {
        int param_8 = index;
        float param_9 = 1.0f;
        float3 param_10 = hereSurf;
        float3 param_11 = snowOffset;
        float3 param_12 = lampLot;
        float param_13 = onFlatFloor;
        float param_14 = isVertical;
        float param_15 = nUp;
        float2 param_16 = clearN;
        bool param_17 = s.isFire;
        float param_18 = onDynamicSim;
        float sims = lampSimVis(param_8, param_9, param_10, param_11, param_12, param_13, param_14, param_15, param_16, param_17, param_18);
        if (sims < 1.0f)
        {
            open = min(kept, sims * side);
        }
    }
    LampShade param_19 = s;
    float3 colour = lampTint(param_19) * ((s.raw * fade) * open);
    if (s.isFire)
    {
        fireLight += colour;
    }
    else
    {
        lampLight += colour;
    }
}

uint lampBitsFromHalf(float v)
{
    return ((spvPackHalf2x16(float2(abs(v), 0.0f)) & 65535u) - 8192u) | ((v < 0.0f) ? 16384u : 0u);
}

uint2 lampsAt(float2 pixel)
{
    int2 tile = clamp(int2(pixel * (32.0f.xx / ambient_extent.xy)), int2(0, 0), int2(31, 31));
    return ambient_lampAxes[tile.x].xy & ambient_lampAxes[tile.y].zw;
}

int nextLamp(inout uint2 lamps)
{
    int word = (lamps.x != 0u) ? 0 : 1;
    int index = int(firstbitlow(lamps[word])) + (word * 32);
    if (word == 0)
    {
        lamps.x &= (lamps.x - 1u);
    }
    else
    {
        lamps.y &= (lamps.y - 1u);
    }
    return index;
}

void addRest(float4 rest, int first, float2 pixel, float3 hereSurf, float3 snowOffset, float3 pLamp, float3 lampNormal, float2 horizN, float onFlatFloor, float isVertical, float nUp, float onDynamicSim, float roofCalm, float inside)
{
    float param = rest.z;
    float param_1 = rest.w;
    uint2 seen = uint2(lampBitsFromHalf(param), lampBitsFromHalf(param_1));
    float2 clearN = lerp(horizN, 0.0f.xx, onDynamicSim.xx);
    float4 lampSum = 0.0f.xxxx;
    float4 fireSum = 0.0f.xxxx;
    float2 param_2 = pixel;
    uint2 candidates = lampsAt(param_2);
    float3 _5061;
    while ((candidates.x | candidates.y) != 0u)
    {
        uint2 param_3 = candidates;
        int _4970 = nextLamp(param_3);
        candidates = param_3;
        int index = _4970;
        int bit = index - first;
        if (bit < 0)
        {
            continue;
        }
        bool _4983 = bit < 30;
        bool _4995;
        if (_4983)
        {
            _4995 = (seen[bit / 15] & (1u << uint(bit % 15))) == 0u;
        }
        else
        {
            _4995 = _4983;
        }
        if (_4995)
        {
            continue;
        }
        int param_4 = index;
        float3 param_5 = pLamp;
        float3 param_6 = lampNormal;
        bool param_7 = false;
        LampShade s = shadeLamp(param_4, param_5, param_6, param_7);
        if (s.raw < 0.00120000005699694156646728515625f)
        {
            continue;
        }
        bool3 _5016 = s.isFire.xxx;
        roomGlow += (float3(_5016.x ? float3(1.0f, 0.3400000035762786865234375f, 0.0500000007450580596923828125f).x : float3(1.0f, 0.819999992847442626953125f, 0.579999983310699462890625f).x, _5016.y ? float3(1.0f, 0.3400000035762786865234375f, 0.0500000007450580596923828125f).y : float3(1.0f, 0.819999992847442626953125f, 0.579999983310699462890625f).y, _5016.z ? float3(1.0f, 0.3400000035762786865234375f, 0.0500000007450580596923828125f).z : float3(1.0f, 0.819999992847442626953125f, 0.579999983310699462890625f).z) * (((abs(s.lamp.w) * s.win) * s.win) * smoothstep(0.00120000005699694156646728515625f, 0.008000000379979610443115234375f, s.raw)));
        float fade = smoothstep(0.00120000005699694156646728515625f, 0.0035000001080334186553955078125f, s.raw);
        maxNearBulb = max(maxNearBulb, s.nearBulb * clamp((abs(s.lamp.w) * s.falloff) * fade, 0.0f, 1.0f));
        float weight = s.raw * fade;
        if (ambient_sunLot.w > 0.0f)
        {
            float2 param_8 = s.lamp.xy;
            float param_9 = s.lamp.z;
            bool param_10 = false;
            float2 param_11 = ambient_frame.xy;
            _5061 = lotPoint(param_8, param_9, param_10, param_11);
        }
        else
        {
            _5061 = 0.0f.xxx;
        }
        float3 lampLot = _5061;
        int param_12 = index;
        float param_13 = 1.0f;
        float3 param_14 = hereSurf;
        float3 param_15 = snowOffset;
        float3 param_16 = lampLot;
        float param_17 = onFlatFloor;
        float param_18 = isVertical;
        float param_19 = nUp;
        float2 param_20 = clearN;
        bool param_21 = s.isFire;
        float param_22 = onDynamicSim;
        float sims = lampSimVis(param_12, param_13, param_14, param_15, param_16, param_17, param_18, param_19, param_20, param_21, param_22);
        LampShade param_23 = s;
        float4 part = float4(lampTint(param_23) * (weight * sims), weight);
        if (s.isFire)
        {
            fireSum += part;
        }
        else
        {
            lampSum += part;
        }
    }
    float3 _5132;
    if (lampSum.w > 0.0f)
    {
        _5132 = lampSum.xyz / lampSum.w.xxx;
    }
    else
    {
        _5132 = float3(1.0f, 0.819999992847442626953125f, 0.579999983310699462890625f);
    }
    lampLight += (_5132 * rest.x);
    float3 _5151;
    if (fireSum.w > 0.0f)
    {
        _5151 = fireSum.xyz / fireSum.w.xxx;
    }
    else
    {
        _5151 = float3(1.0f, 0.3400000035762786865234375f, 0.0500000007450580596923828125f);
    }
    fireLight += (_5151 * rest.y);
}

float3 snowLampLight(float3 light_1, float coverage)
{
    float peak = max(light_1.x, max(light_1.y, light_1.z));
    if ((peak <= 0.2199999988079071044921875f) || (coverage <= 0.001000000047497451305389404296875f))
    {
        return light_1;
    }
    float excess = peak - 0.2199999988079071044921875f;
    float compressed = 0.2199999988079071044921875f + (excess / (1.0f + (2.7999999523162841796875f * excess)));
    return light_1 * lerp(1.0f, compressed / peak, smoothstep(0.001000000047497451305389404296875f, 0.3499999940395355224609375f, coverage));
}

void frag_main()
{
    lampLight = 0.0f.xxx;
    fireLight = 0.0f.xxx;
    roomGlow = 0.0f.xxx;
    maxNearBulb = 0.0f;
    int2 texel = int2(gl_FragCoord.xy);
    light = 0.0f.xxxx;
    layers = float4(-1.0f, 0.0f, 0.0f, 0.0f);
    float _5181;
    if (ambient_extent.w > 0.5f)
    {
        _5181 = ambient_extent.w;
    }
    else
    {
        _5181 = 1.0f;
    }
    float2 param = float2(texel);
    float param_1 = _5181;
    float2 at = termPixel(param, param_1);
    float4 scene = sceneColorMap.Load(int3(clamp(int2(floor(at)), int2(0, 0), max((int2(ambient_extent.xy) - int2(1, 1)), int2(0, 0))), 0));
    if (scene.w > 0.0199999995529651641845703125f)
    {
        layers.x = scene.xyz.x;
        layers.y = scene.xyz.y;
        layers.z = scene.xyz.z;
    }
    uint _5225_dummy_parameter;
    float _5228;
    if (int2(spvTextureSize(objectAoMap, uint(0), _5225_dummy_parameter)).x > 1)
    {
        _5228 = 0.5f * objectAoMap.Load(int3(texel, 0)).x;
    }
    else
    {
        _5228 = 0.5f;
    }
    layers.w = _5228;
    bool _5242 = ambient_lamp.x < 0.5f;
    bool _5249;
    if (!_5242)
    {
        _5249 = ambient_lamp.z <= 0.001000000047497451305389404296875f;
    }
    else
    {
        _5249 = _5242;
    }
    if (_5249)
    {
        return;
    }
    float4 slots = slotMap.Load(int3(texel, 0));
    if (slots.x < 0.0f)
    {
        return;
    }
    float _5269;
    if (ambient_extent.w > 0.5f)
    {
        _5269 = ambient_extent.w;
    }
    else
    {
        _5269 = 1.0f;
    }
    float ambScale = _5269;
    float2 param_2 = floor(gl_FragCoord.xy);
    float param_3 = ambScale;
    float2 rawPx = termPixel(param_2, param_3);
    bool _5290 = rawPx.x >= (ambient_extent.x + ambScale);
    bool _5301;
    if (!_5290)
    {
        _5301 = rawPx.y >= (ambient_extent.y + ambScale);
    }
    else
    {
        _5301 = _5290;
    }
    if (_5301)
    {
        noSurface();
        return;
    }
    int2 limitPx = max((int2(ambient_extent.xy) - int2(1, 1)), int2(0, 0));
    int2 fullPx = clamp(int2(floor(rawPx)), int2(0, 0), limitPx);
    float2 pixel = float2(fullPx) + 0.5f.xx;
    float2 param_4 = pixel;
    float4 centre = positionAt(param_4);
    if (centre.w > 0.75f)
    {
        noSurface();
        return;
    }
    float scale = ambient_view.z;
    bool _5342 = ambient_drift.y <= 0.0f;
    bool _5351;
    if (_5342)
    {
        uint _5348_dummy_parameter;
        _5351 = int2(spvTextureSize(seasonalSurface, uint(0), _5348_dummy_parameter)).x > 1;
    }
    else
    {
        _5351 = _5342;
    }
    float4 _5352;
    if (_5351)
    {
        _5352 = seasonalSurface.Load(int3(fullPx, 0));
    }
    else
    {
        _5352 = 0.0f.xxxx;
    }
    float4 lift = _5352;
    bool onSnow = lift.z > 0.5f;
    float4 built = builtSurfaceMap.Load(int3(fullPx, 0));
    int kind = int((built.w * 4.0f) + 0.5f);
    int2 param_5 = fullPx;
    int2 param_6 = limitPx;
    int param_7 = kind;
    bool param_8 = onSnow;
    float4 param_9 = centre;
    float _5388 = receiverDepth(param_5, param_6, param_7, param_8, param_9);
    centre = param_9;
    float closedCentreDepth = _5388;
    int builtKind = ((centre.w < 0.25f) && (!onSnow)) ? kind : 0;
    float3 p = centre.xyz;
    float3 pSmooth = p;
    bool hasVertGrad = true;
    bool _5408 = centre.w < 0.25f;
    bool _5417;
    if (_5408)
    {
        uint _5414_dummy_parameter;
        _5417 = int2(spvTextureSize(simMaskMap, uint(0), _5414_dummy_parameter)).x > 1;
    }
    else
    {
        _5417 = _5408;
    }
    float4 _5418;
    if (_5417)
    {
        _5418 = simMaskMap.Load(int3(fullPx, 0));
    }
    else
    {
        _5418 = 0.0f.xxxx;
    }
    float4 sim = _5418;
    float onAvatarMask = sim.x;
    float3 nSurf;
    float3 normal;
    float gradJump;
    if (onAvatarMask > 0.5f)
    {
        float3 n = (sim.yzw * 2.0f) - 1.0f.xxx;
        nSurf = normalize(((float3(0.0f, -0.866025388240814208984375f, 0.5f) * n.z) + (float3(0.0f, 0.5f, 0.866025388240814208984375f) * ((n.x + n.y) * 0.707106769084930419921875f))) + float3((n.x - n.y) * 0.707106769084930419921875f, 0.0f, 0.0f));
        normal = nSurf;
        gradJump = 0.0f;
    }
    else
    {
        if (builtKind == 1)
        {
            nSurf = float3(0.0f, -0.866025388240814208984375f, 0.5f);
            float3 param_10 = nSurf;
            normal = wrappedNormal(param_10);
            gradJump = 0.0f;
        }
        else
        {
            bool isSprite = centre.w < 0.25f;
            float _5483;
            if (isSprite)
            {
                _5483 = clamp(2.599999904632568359375f * scale, max(2.599999904632568359375f, ambScale * 1.35000002384185791015625f), max(5.5f, 2.599999904632568359375f * scale));
            }
            else
            {
                _5483 = clamp(1.75f * scale, max(1.75f, ambScale), max(4.0f, 1.75f * scale));
            }
            float _step = _5483;
            float maxCont = max(3.5f, (1.35000002384185791015625f * _step) / max(scale, 0.25f));
            float2 param_11 = pixel - float2(_step, 0.0f);
            float4 leftP = positionAt(param_11);
            float2 param_12 = pixel + float2(_step, 0.0f);
            float4 rightP = positionAt(param_12);
            float2 param_13 = pixel - float2(0.0f, _step);
            float4 upP = positionAt(param_13);
            float2 param_14 = pixel + float2(0.0f, _step);
            float4 downP = positionAt(param_14);
            float3 left = leftP.xyz;
            float3 right = rightP.xyz;
            float3 up = upP.xyz;
            float3 down = downP.xyz;
            bool _5557 = leftP.w < 0.75f;
            bool _5565;
            if (_5557)
            {
                _5565 = (leftP.w < 0.25f) == isSprite;
            }
            else
            {
                _5565 = _5557;
            }
            bool _5576;
            if (_5565)
            {
                _5576 = abs(p.z - left.z) < maxCont;
            }
            else
            {
                _5576 = _5565;
            }
            bool lOk = _5576;
            bool _5580 = rightP.w < 0.75f;
            bool _5588;
            if (_5580)
            {
                _5588 = (rightP.w < 0.25f) == isSprite;
            }
            else
            {
                _5588 = _5580;
            }
            bool _5599;
            if (_5588)
            {
                _5599 = abs(right.z - p.z) < maxCont;
            }
            else
            {
                _5599 = _5588;
            }
            bool rOk = _5599;
            bool _5603 = upP.w < 0.75f;
            bool _5611;
            if (_5603)
            {
                _5611 = (upP.w < 0.25f) == isSprite;
            }
            else
            {
                _5611 = _5603;
            }
            bool _5622;
            if (_5611)
            {
                _5622 = abs(p.z - up.z) < maxCont;
            }
            else
            {
                _5622 = _5611;
            }
            bool uOk = _5622;
            bool _5626 = downP.w < 0.75f;
            bool _5634;
            if (_5626)
            {
                _5634 = (downP.w < 0.25f) == isSprite;
            }
            else
            {
                _5634 = _5626;
            }
            bool _5645;
            if (_5634)
            {
                _5645 = abs(down.z - p.z) < maxCont;
            }
            else
            {
                _5645 = _5634;
            }
            bool dOk = _5645;
            float creaseTol = max(2.2000000476837158203125f, (0.550000011920928955078125f * _step) / max(scale, 0.25f));
            float dLx = p.z - left.z;
            float dRx = right.z - p.z;
            float dUy = p.z - up.z;
            float dDy = down.z - p.z;
            bool _5681 = lOk && rOk;
            bool _5690;
            if (_5681)
            {
                _5690 = abs(dRx - dLx) < creaseTol;
            }
            else
            {
                _5690 = _5681;
            }
            bool _5698;
            if (_5690)
            {
                _5698 = (dRx * dLx) >= (-0.0500000007450580596923828125f);
            }
            else
            {
                _5698 = _5690;
            }
            bool xSmooth = _5698;
            bool _5702 = uOk && dOk;
            bool _5711;
            if (_5702)
            {
                _5711 = abs(dDy - dUy) < creaseTol;
            }
            else
            {
                _5711 = _5702;
            }
            bool _5718;
            if (_5711)
            {
                _5718 = (dDy * dUy) >= (-0.0500000007450580596923828125f);
            }
            else
            {
                _5718 = _5711;
            }
            bool ySmooth = _5718;
            float dxSpan = _step;
            float dySpan = _step;
            float3 _5725;
            if (xSmooth)
            {
                _5725 = (right - left) * 0.5f;
            }
            else
            {
                float3 _5734;
                if (lOk)
                {
                    _5734 = p - left;
                }
                else
                {
                    float3 _5742;
                    if (rOk)
                    {
                        _5742 = right - p;
                    }
                    else
                    {
                        _5742 = float3(_step / max(scale, 0.25f), 0.0f, 0.0f);
                    }
                    _5734 = _5742;
                }
                _5725 = _5734;
            }
            float3 dx = _5725;
            float3 _5759;
            if (ySmooth)
            {
                _5759 = (down - up) * 0.5f;
            }
            else
            {
                float3 _5768;
                if (uOk)
                {
                    _5768 = p - up;
                }
                else
                {
                    float3 _5776;
                    if (dOk)
                    {
                        _5776 = down - p;
                    }
                    else
                    {
                        _5776 = float3(0.0f, _step / max(scale, 0.25f), 0.0f);
                    }
                    _5768 = _5776;
                }
                _5759 = _5768;
            }
            float3 dy = _5759;
            float fineStep = max(1.0f, ambScale);
            bool _5798 = (!lOk) && (!rOk);
            bool _5805;
            if (_5798)
            {
                _5805 = _step > (fineStep + 0.5f);
            }
            else
            {
                _5805 = _5798;
            }
            if (_5805)
            {
                float fineMaxCont = max(1.7999999523162841796875f, (1.35000002384185791015625f * fineStep) / max(scale, 0.25f));
                float2 param_15 = pixel - float2(fineStep, 0.0f);
                float4 lfP = positionAt(param_15);
                float2 param_16 = pixel + float2(fineStep, 0.0f);
                float4 rfP = positionAt(param_16);
                bool _5833 = lfP.w < 0.75f;
                bool _5841;
                if (_5833)
                {
                    _5841 = (lfP.w < 0.25f) == isSprite;
                }
                else
                {
                    _5841 = _5833;
                }
                bool _5852;
                if (_5841)
                {
                    _5852 = abs(p.z - lfP.z) < fineMaxCont;
                }
                else
                {
                    _5852 = _5841;
                }
                bool lfOk = _5852;
                bool _5856 = rfP.w < 0.75f;
                bool _5864;
                if (_5856)
                {
                    _5864 = (rfP.w < 0.25f) == isSprite;
                }
                else
                {
                    _5864 = _5856;
                }
                bool _5875;
                if (_5864)
                {
                    _5875 = abs(rfP.z - p.z) < fineMaxCont;
                }
                else
                {
                    _5875 = _5864;
                }
                bool rfOk = _5875;
                if (lfOk || rfOk)
                {
                    dxSpan = fineStep;
                    float3 _5885;
                    if (lfOk && rfOk)
                    {
                        _5885 = (rfP.xyz - lfP.xyz) * 0.5f;
                    }
                    else
                    {
                        float3 _5896;
                        if (lfOk)
                        {
                            _5896 = p - lfP.xyz;
                        }
                        else
                        {
                            _5896 = rfP.xyz - p;
                        }
                        _5885 = _5896;
                    }
                    dx = _5885;
                }
            }
            hasVertGrad = uOk || dOk;
            bool _5917 = (!uOk) && (!dOk);
            bool _5924;
            if (_5917)
            {
                _5924 = _step > (fineStep + 0.5f);
            }
            else
            {
                _5924 = _5917;
            }
            if (_5924)
            {
                float fineMaxCont_1 = max(1.7999999523162841796875f, (1.35000002384185791015625f * fineStep) / max(scale, 0.25f));
                float2 param_17 = pixel - float2(0.0f, fineStep);
                float4 ufP = positionAt(param_17);
                float2 param_18 = pixel + float2(0.0f, fineStep);
                float4 dfP = positionAt(param_18);
                bool _5951 = ufP.w < 0.75f;
                bool _5959;
                if (_5951)
                {
                    _5959 = (ufP.w < 0.25f) == isSprite;
                }
                else
                {
                    _5959 = _5951;
                }
                bool _5970;
                if (_5959)
                {
                    _5970 = abs(p.z - ufP.z) < fineMaxCont_1;
                }
                else
                {
                    _5970 = _5959;
                }
                bool ufOk = _5970;
                bool _5974 = dfP.w < 0.75f;
                bool _5982;
                if (_5974)
                {
                    _5982 = (dfP.w < 0.25f) == isSprite;
                }
                else
                {
                    _5982 = _5974;
                }
                bool _5993;
                if (_5982)
                {
                    _5993 = abs(dfP.z - p.z) < fineMaxCont_1;
                }
                else
                {
                    _5993 = _5982;
                }
                bool dfOk = _5993;
                hasVertGrad = ufOk || dfOk;
                if (hasVertGrad)
                {
                    dySpan = fineStep;
                    float3 _6004;
                    if (ufOk && dfOk)
                    {
                        _6004 = (dfP.xyz - ufP.xyz) * 0.5f;
                    }
                    else
                    {
                        float3 _6015;
                        if (ufOk)
                        {
                            _6015 = p - ufP.xyz;
                        }
                        else
                        {
                            _6015 = dfP.xyz - p;
                        }
                        _6004 = _6015;
                    }
                    dy = _6004;
                }
            }
            if (isSprite)
            {
                float step2 = _step * 2.0f;
                float maxCont2 = max(6.0f, (1.5499999523162841796875f * step2) / max(scale, 0.25f));
                float2 param_19 = pixel - float2(step2, 0.0f);
                float4 l2P = positionAt(param_19);
                float2 param_20 = pixel + float2(step2, 0.0f);
                float4 r2P = positionAt(param_20);
                float2 param_21 = pixel - float2(0.0f, step2);
                float4 u2P = positionAt(param_21);
                float2 param_22 = pixel + float2(0.0f, step2);
                float4 d2P = positionAt(param_22);
                float3 l2 = l2P.xyz;
                float3 r2 = r2P.xyz;
                float3 u2 = u2P.xyz;
                float3 d2 = d2P.xyz;
                bool _6091;
                if (lOk)
                {
                    _6091 = l2P.w < 0.25f;
                }
                else
                {
                    _6091 = lOk;
                }
                bool _6102;
                if (_6091)
                {
                    _6102 = abs(left.z - l2.z) < maxCont;
                }
                else
                {
                    _6102 = _6091;
                }
                bool _6113;
                if (_6102)
                {
                    _6113 = abs(p.z - l2.z) < maxCont2;
                }
                else
                {
                    _6113 = _6102;
                }
                bool _6130;
                if (_6113)
                {
                    _6130 = abs((p.z - left.z) - (left.z - l2.z)) < creaseTol;
                }
                else
                {
                    _6130 = _6113;
                }
                bool l2Ok = _6130;
                bool _6138;
                if (rOk)
                {
                    _6138 = r2P.w < 0.25f;
                }
                else
                {
                    _6138 = rOk;
                }
                bool _6149;
                if (_6138)
                {
                    _6149 = abs(r2.z - right.z) < maxCont;
                }
                else
                {
                    _6149 = _6138;
                }
                bool _6160;
                if (_6149)
                {
                    _6160 = abs(r2.z - p.z) < maxCont2;
                }
                else
                {
                    _6160 = _6149;
                }
                bool _6177;
                if (_6160)
                {
                    _6177 = abs((r2.z - right.z) - (right.z - p.z)) < creaseTol;
                }
                else
                {
                    _6177 = _6160;
                }
                bool r2Ok = _6177;
                bool _6185;
                if (uOk)
                {
                    _6185 = u2P.w < 0.25f;
                }
                else
                {
                    _6185 = uOk;
                }
                bool _6196;
                if (_6185)
                {
                    _6196 = abs(up.z - u2.z) < maxCont;
                }
                else
                {
                    _6196 = _6185;
                }
                bool _6207;
                if (_6196)
                {
                    _6207 = abs(p.z - u2.z) < maxCont2;
                }
                else
                {
                    _6207 = _6196;
                }
                bool _6224;
                if (_6207)
                {
                    _6224 = abs((p.z - up.z) - (up.z - u2.z)) < creaseTol;
                }
                else
                {
                    _6224 = _6207;
                }
                bool u2Ok = _6224;
                bool _6232;
                if (dOk)
                {
                    _6232 = d2P.w < 0.25f;
                }
                else
                {
                    _6232 = dOk;
                }
                bool _6243;
                if (_6232)
                {
                    _6243 = abs(d2.z - down.z) < maxCont;
                }
                else
                {
                    _6243 = _6232;
                }
                bool _6254;
                if (_6243)
                {
                    _6254 = abs(d2.z - p.z) < maxCont2;
                }
                else
                {
                    _6254 = _6243;
                }
                bool _6271;
                if (_6254)
                {
                    _6271 = abs((d2.z - down.z) - (down.z - p.z)) < creaseTol;
                }
                else
                {
                    _6271 = _6254;
                }
                bool d2Ok = _6271;
                if ((xSmooth && l2Ok) && r2Ok)
                {
                    dx = (r2 - l2) * 0.25f;
                }
                else
                {
                    if (((!xSmooth) && lOk) && rOk)
                    {
                        float _6294;
                        if (l2Ok)
                        {
                            _6294 = abs((p.z - left.z) - (left.z - l2.z));
                        }
                        else
                        {
                            _6294 = 10000.0f;
                        }
                        float errL = _6294;
                        float _6314;
                        if (r2Ok)
                        {
                            _6314 = abs((r2.z - right.z) - (right.z - p.z));
                        }
                        else
                        {
                            _6314 = 10000.0f;
                        }
                        float errR = _6314;
                        float3 _6334;
                        if (errR < errL)
                        {
                            float3 _6338;
                            if (r2Ok)
                            {
                                _6338 = (r2 - p) * 0.5f;
                            }
                            else
                            {
                                _6338 = right - p;
                            }
                            _6334 = _6338;
                        }
                        else
                        {
                            float3 _6352;
                            if (l2Ok)
                            {
                                _6352 = (p - l2) * 0.5f;
                            }
                            else
                            {
                                _6352 = p - left;
                            }
                            _6334 = _6352;
                        }
                        dx = _6334;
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
                        float _6387;
                        if (u2Ok)
                        {
                            _6387 = abs((p.z - up.z) - (up.z - u2.z));
                        }
                        else
                        {
                            _6387 = 10000.0f;
                        }
                        float errU = _6387;
                        float _6406;
                        if (d2Ok)
                        {
                            _6406 = abs((d2.z - down.z) - (down.z - p.z));
                        }
                        else
                        {
                            _6406 = 10000.0f;
                        }
                        float errD = _6406;
                        float3 _6426;
                        if (errD < errU)
                        {
                            float3 _6430;
                            if (d2Ok)
                            {
                                _6430 = (d2 - p) * 0.5f;
                            }
                            else
                            {
                                _6430 = down - p;
                            }
                            _6426 = _6430;
                        }
                        else
                        {
                            float3 _6444;
                            if (u2Ok)
                            {
                                _6444 = (p - u2) * 0.5f;
                            }
                            else
                            {
                                _6444 = p - up;
                            }
                            _6426 = _6444;
                        }
                        dy = _6426;
                    }
                }
                float zSum = p.z * 2.0f;
                float zW = 2.0f;
                bool _6469;
                if (lOk)
                {
                    _6469 = xSmooth || (!rOk);
                }
                else
                {
                    _6469 = lOk;
                }
                bool _6479;
                if (_6469)
                {
                    _6479 = abs(left.z - p.z) < 2.2000000476837158203125f;
                }
                else
                {
                    _6479 = _6469;
                }
                if (_6479)
                {
                    zSum += left.z;
                    zW += 1.0f;
                }
                bool _6495;
                if (rOk)
                {
                    _6495 = xSmooth || (!lOk);
                }
                else
                {
                    _6495 = rOk;
                }
                bool _6505;
                if (_6495)
                {
                    _6505 = abs(right.z - p.z) < 2.2000000476837158203125f;
                }
                else
                {
                    _6505 = _6495;
                }
                if (_6505)
                {
                    zSum += right.z;
                    zW += 1.0f;
                }
                bool _6521;
                if (uOk)
                {
                    _6521 = ySmooth || (!dOk);
                }
                else
                {
                    _6521 = uOk;
                }
                bool _6531;
                if (_6521)
                {
                    _6531 = abs(up.z - p.z) < 2.2000000476837158203125f;
                }
                else
                {
                    _6531 = _6521;
                }
                if (_6531)
                {
                    zSum += up.z;
                    zW += 1.0f;
                }
                bool _6547;
                if (dOk)
                {
                    _6547 = ySmooth || (!uOk);
                }
                else
                {
                    _6547 = dOk;
                }
                bool _6557;
                if (_6547)
                {
                    _6557 = abs(down.z - p.z) < 2.2000000476837158203125f;
                }
                else
                {
                    _6557 = _6547;
                }
                if (_6557)
                {
                    zSum += down.z;
                    zW += 1.0f;
                }
                bool _6568 = xSmooth && l2Ok;
                bool _6579;
                if (_6568)
                {
                    _6579 = abs(l2.z - p.z) < 3.0799999237060546875f;
                }
                else
                {
                    _6579 = _6568;
                }
                if (_6579)
                {
                    zSum += (l2.z * 0.5f);
                    zW += 0.5f;
                }
                bool _6591 = xSmooth && r2Ok;
                bool _6601;
                if (_6591)
                {
                    _6601 = abs(r2.z - p.z) < 3.0799999237060546875f;
                }
                else
                {
                    _6601 = _6591;
                }
                if (_6601)
                {
                    zSum += (r2.z * 0.5f);
                    zW += 0.5f;
                }
                bool _6613 = ySmooth && u2Ok;
                bool _6623;
                if (_6613)
                {
                    _6623 = abs(u2.z - p.z) < 3.0799999237060546875f;
                }
                else
                {
                    _6623 = _6613;
                }
                if (_6623)
                {
                    zSum += (u2.z * 0.5f);
                    zW += 0.5f;
                }
                bool _6635 = ySmooth && d2Ok;
                bool _6645;
                if (_6635)
                {
                    _6645 = abs(d2.z - p.z) < 3.0799999237060546875f;
                }
                else
                {
                    _6645 = _6635;
                }
                if (_6645)
                {
                    zSum += (d2.z * 0.5f);
                    zW += 0.5f;
                }
                pSmooth.z = zSum / zW;
            }
            float3 rawCross = cross(dy, dx);
            float rawLen = length(rawCross);
            float3 _6670;
            if (rawLen > 9.9999997473787516355514526367188e-06f)
            {
                _6670 = rawCross / rawLen.xxx;
            }
            else
            {
                _6670 = float3(0.0f, 0.0f, 1.0f);
            }
            float3 n_1 = _6670;
            if (n_1.z < 0.0f)
            {
                n_1 = -n_1;
            }
            nSurf = n_1;
            gradJump = max(abs(dx.z) / max(dxSpan / scale, 0.5f), abs(dy.z) / max(dySpan / scale, 0.5f));
            float3 _6707;
            if (centre.w > 0.25f)
            {
                _6707 = n_1;
            }
            else
            {
                float3 param_23 = n_1;
                _6707 = wrappedNormal(param_23);
            }
            normal = _6707;
        }
    }
    uint _6719_dummy_parameter;
    int2 vSize = int2(spvTextureSize(voxelMap, uint(0), _6719_dummy_parameter));
    bool hasVoxels = vSize.x > 1;
    int _6726;
    if (hasVoxels)
    {
        int2 param_24 = vSize;
        _6726 = voxelAoRows(param_24);
    }
    else
    {
        _6726 = 1;
    }
    int vAoRows = _6726;
    int vHalfH = ((vSize.x / 2) + 128) + (256 * vAoRows);
    float vTopMarginHalf = float(64 + (256 * vAoRows));
    int2 vSliceMax = int2(vSize.x - 1, vHalfH - 1);
    float2 lotSz = max(ambient_drift.zw, 1.0f.xx);
    float occlusion = 1.0f;
    float3 bentNormal = normal;
    bool hasObjectGTAO = false;
    bool worldSpaceAO = true;
    float _6768;
    if (centre.w < 0.25f)
    {
        _6768 = (0.62000000476837158203125f - closedCentreDepth) / 0.0030000000260770320892333984375f;
    }
    else
    {
        _6768 = ((0.62000000476837158203125f - groundMap.Load(int3(fullPx, 0)).x) / 0.0030000000260770320892333984375f) + ambient_view.w;
    }
    float key = _6768;
    float2 param_25 = p.xy;
    float param_26 = key;
    bool param_27 = centre.w > 0.25f;
    float2 param_28 = ambient_frame.xy;
    float3 here = lotPoint(param_25, param_26, param_27, param_28);
    if (centre.w < 0.25f)
    {
        float3 param_29 = here;
        float4 param_30 = built;
        here = roomPoint(param_29, param_30);
    }
    float riseHere;
    if (centre.w > 0.25f)
    {
        riseHere = 0.0f;
    }
    else
    {
        bool _6820 = ambient_sunLot.w > 0.0f;
        bool _6828;
        if (_6820)
        {
            uint _6825_dummy_parameter;
            _6828 = int2(spvTextureSize(overheadMap, uint(0), _6825_dummy_parameter)).x > 1;
        }
        else
        {
            _6828 = _6820;
        }
        if (_6828)
        {
            float2 param_31 = pixel;
            float gAtHere = groundAt(param_31);
            float _6838;
            if (gAtHere > (-10000.0f))
            {
                float2 param_32 = p.xy;
                float param_33 = gAtHere / 27.7128124237060546875f;
                bool param_34 = true;
                float2 param_35 = ambient_frame.xy;
                _6838 = lotPoint(param_32, param_33, param_34, param_35).z;
            }
            else
            {
                float2 param_36 = here.xy;
                float param_37 = ambient_contact.w;
                _6838 = terrainBaseClamped(param_36, param_37);
            }
            float fallbackBaseZ = _6838;
            float2 param_38 = here.xy;
            float param_39 = fallbackBaseZ;
            float groundBaseZ = terrainBaseAt(param_38, param_39);
            riseHere = max(0.0f, here.z - groundBaseZ) * 40.0f;
        }
        else
        {
            float2 param_40 = pixel;
            bool _6880 = groundAt(param_40) < (-10000.0f);
            bool _6889;
            if (!_6880)
            {
                float2 param_41 = pixel + float2(0.0f, 4.0f);
                _6889 = groundAt(param_41) < (-10000.0f);
            }
            else
            {
                _6889 = _6880;
            }
            float _6890;
            if (_6889)
            {
                _6890 = max(20.0f, (here.z - ambient_contact.w) * 40.0f);
            }
            else
            {
                float2 param_42 = pixel;
                float param_43 = p.z;
                _6890 = riseAt(param_42, param_43);
            }
            riseHere = _6890;
        }
    }
    float _6918;
    if ((centre.w > 0.25f) || (riseHere >= 6.0f))
    {
        _6918 = 1.0f;
    }
    else
    {
        float2 param_44 = pixel;
        float param_45 = here.z;
        float param_46 = scale;
        _6918 = spriteFlatness(param_44, param_45, param_46);
    }
    float onGround = (1.0f - smoothstep(2.0f, 6.0f, riseHere)) * _6918;
    float4 param_47 = lift;
    float3 snowOffset = snowSurfaceOffset(param_47);
    if (onSnow)
    {
        here += snowOffset;
        onGround = 1.0f;
        occlusion = 1.0f;
        if (centre.w < 0.25f)
        {
            bentNormal = float3(0.0f, -0.866025388240814208984375f, 0.5f);
            normal = float3(0.0f, -0.866025388240814208984375f, 0.5f);
            nSurf = float3(0.0f, -0.866025388240814208984375f, 0.5f);
        }
    }
    int2 hereCell = int2(floor(here.xy + ambient_frame.w.xx));
    int storiesCount = indoorStories();
    int2 param_48 = hereCell;
    int param_49 = 0;
    float param_50 = here.z;
    float hereBase0 = floorAt(param_48, param_49, param_50);
    int candUpperRow = clamp(int(floor(((here.z - hereBase0) / 2.9500000476837158203125f) + 0.5f)), 1, max(1, (storiesCount - 1)));
    float _6983;
    if (candUpperRow < storiesCount)
    {
        int2 param_51 = hereCell;
        int param_52 = candUpperRow;
        float param_53 = -100.0f;
        _6983 = floorAt(param_51, param_52, param_53);
    }
    else
    {
        _6983 = -100.0f;
    }
    float floor2Z = _6983;
    float _6999;
    if (floor2Z > (-50.0f))
    {
        _6999 = (1.0f - smoothstep(0.07999999821186065673828125f, 0.2199999988079071044921875f, abs(here.z - floor2Z))) * smoothstep(0.550000011920928955078125f, 0.819999992847442626953125f, dot(nSurf, float3(0.0f, -0.866025388240814208984375f, 0.5f)));
    }
    else
    {
        _6999 = 0.0f;
    }
    float onLevel2Floor = _6999;
    float _7018;
    if (floor2Z > (-50.0f))
    {
        _7018 = floor2Z;
    }
    else
    {
        float _7026;
        if (candUpperRow < storiesCount)
        {
            _7026 = hereBase0 + (float(candUpperRow) * 2.9500000476837158203125f);
        }
        else
        {
            _7026 = -100.0f;
        }
        _7018 = _7026;
    }
    float seamZ = _7018;
    float rimKeyShift = smoothstep(0.449999988079071044921875f, 0.75f, dot(nSurf, float3(0.0f, -0.866025388240814208984375f, 0.5f))) * 0.100000001490116119384765625f;
    bool _7044 = builtKind == 1;
    bool _7053;
    if (_7044)
    {
        int2 param_54 = hereCell;
        int param_55 = 1;
        int param_56 = 0;
        _7053 = maskCatAt(param_54, param_55, param_56) != 0;
    }
    else
    {
        _7053 = _7044;
    }
    bool _7062;
    if (_7053)
    {
        _7062 = abs(here.z - hereBase0) < 0.1500000059604644775390625f;
    }
    else
    {
        _7062 = _7053;
    }
    float _7063;
    if (_7062)
    {
        _7063 = smoothstep(0.550000011920928955078125f, 0.819999992847442626953125f, dot(nSurf, float3(0.0f, -0.866025388240814208984375f, 0.5f)));
    }
    else
    {
        _7063 = 0.0f;
    }
    float onRaisedFloor = _7063;
    onGround = max(onGround, onRaisedFloor);
    float slabRim = 0.0f;
    float slabDz = 0.0f;
    bool _7083 = ((builtKind == 0) || (builtKind == 1)) && (!onSnow);
    bool _7089;
    if (_7083)
    {
        _7089 = centre.w < 0.25f;
    }
    else
    {
        _7089 = _7083;
    }
    bool _7092 = _7089 && (seamZ > (-50.0f));
    bool _7100;
    if (_7092)
    {
        _7100 = here.z >= (seamZ - 0.0599999986588954925537109375f);
    }
    else
    {
        _7100 = _7092;
    }
    bool _7108;
    if (_7100)
    {
        _7108 = here.z <= (seamZ + 0.23999999463558197021484375f);
    }
    else
    {
        _7108 = _7100;
    }
    if (_7108)
    {
        float rimStep = max(max(4.0f, ambScale * 1.75f), ((max(0.0f, here.z - seamZ) * 40.0f) + 6.5f) * scale);
        float2 param_57 = pixel + float2(0.0f, rimStep);
        float4 belowP = positionAt(param_57);
        bool dropsBelow = belowP.w >= 0.25f;
        if (!dropsBelow)
        {
            float2 param_58 = belowP.xy;
            float param_59 = belowP.z / 27.7128124237060546875f;
            bool param_60 = false;
            float2 param_61 = ambient_frame.xy;
            float3 belowLot = lotPoint(param_58, param_59, param_60, param_61);
            dropsBelow = belowLot.z < (seamZ - 0.070000000298023223876953125f);
        }
        if (dropsBelow)
        {
            float testDz = max(0.0f, (seamZ + 0.180000007152557373046875f) - here.z);
            float3 param_62 = here + float3(0.0f, 0.0f, testDz);
            float2 param_63 = p.xy - float2(0.0f, 40.0f * testDz);
            float param_64 = (key - rimKeyShift) + (0.800000011920928955078125f * testDz);
            float param_65 = 0.0f;
            float3 param_66;
            float2 param_67;
            float _7196 = matchArchWall(param_62, param_63, param_64, param_65, param_66, param_67);
            float3 tmpPos = param_66;
            float2 tmpN = param_67;
            float rimWall = _7196;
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
    uint _7216_dummy_parameter;
    bool _7224 = ((int2(spvTextureSize(simMaskMap, uint(0), _7216_dummy_parameter)).x <= 1) && (onDynamicSim < 0.9900000095367431640625f)) && hasVoxels;
    bool _7230;
    if (_7224)
    {
        _7230 = ambient_shadowView.w > 0.5f;
    }
    else
    {
        _7230 = _7224;
    }
    bool _7236;
    if (_7230)
    {
        _7236 = centre.w < 0.25f;
    }
    else
    {
        _7236 = _7230;
    }
    if (_7236)
    {
        float2 wpSelf = ambient_shadowView.xy + (p.xy * ambient_shadowView.z);
        bool _7253 = wpSelf.x >= ambient_dynShadowBounds.x;
        bool _7261;
        if (_7253)
        {
            _7261 = wpSelf.y >= ambient_dynShadowBounds.y;
        }
        else
        {
            _7261 = _7253;
        }
        bool _7269;
        if (_7261)
        {
            _7269 = wpSelf.x <= ambient_dynShadowBounds.z;
        }
        else
        {
            _7269 = _7261;
        }
        bool _7277;
        if (_7269)
        {
            _7277 = wpSelf.y <= ambient_dynShadowBounds.w;
        }
        else
        {
            _7277 = _7269;
        }
        if (_7277)
        {
            uint _7283_dummy_parameter;
            float2 wSize = float2(int2(spvTextureSize(worldDepthMap, uint(0), _7283_dummy_parameter)));
            bool _7287 = all(bool2(wpSelf.x >= 0.0f.xx.x, wpSelf.y >= 0.0f.xx.y));
            bool _7294;
            if (_7287)
            {
                _7294 = all(bool2(wpSelf.x < wSize.x, wpSelf.y < wSize.y));
            }
            else
            {
                _7294 = _7287;
            }
            if (_7294)
            {
                float wSelf = worldDepthMap.Load(int3(clamp(int2(floor(wpSelf)), int2(0, 0), int2(wSize) - int2(1, 1)), 0)).x;
                bool _7311 = wSelf < 0.99989998340606689453125f;
                bool _7321;
                if (_7311)
                {
                    _7321 = abs(((0.62000000476837158203125f - wSelf) / 0.0030000000260770320892333984375f) - key) < 0.07999999821186065673828125f;
                }
                else
                {
                    _7321 = _7311;
                }
                if (_7321)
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
        float2 param_68 = p.xy;
        float param_69 = key;
        float2 param_70 = matchedWallN;
        matchedWallPos = builtWallPoint(param_68, param_69, param_70);
        archWallMatch = 1.0f;
    }
    else
    {
        bool _7356 = builtKind == 0;
        bool _7365;
        if (!_7356)
        {
            _7365 = (builtKind == 1) && (slabRim > 0.5f);
        }
        else
        {
            _7365 = _7356;
        }
        bool _7370 = (_7365 && worldSpaceAO) && (!onSnow);
        bool _7376;
        if (_7370)
        {
            _7376 = centre.w < 0.25f;
        }
        else
        {
            _7376 = _7370;
        }
        if (((_7376 && (onFlatFloor < 0.5f)) && (onDynamicSim < 0.5f)) && (roofSnow < 0.5f))
        {
            float _7393;
            if (hasVertGrad && (slabRim < 0.5f))
            {
                _7393 = dot(nSurf, float3(0.0f, -0.866025388240814208984375f, 0.5f));
            }
            else
            {
                _7393 = 0.0f;
            }
            float upCheck = _7393;
            float wallStoryRel = max(0.0f, (here.z - hereBase0) - (floor(max(0.0f, (here.z - hereBase0) + 0.0500000007450580596923828125f) / 2.9500000476837158203125f) * 2.9500000476837158203125f));
            float midWallBand = smoothstep(0.4600000083446502685546875f, 0.60000002384185791015625f, wallStoryRel) * (1.0f - smoothstep(2.6700000762939453125f, 2.809999942779541015625f, wallStoryRel));
            float upLo = lerp(0.2800000011920928955078125f, 0.560000002384185791015625f, midWallBand);
            float upHi = lerp(0.439999997615814208984375f, 0.7200000286102294921875f, midWallBand);
            if (upCheck < upHi)
            {
                float wallKey = key - (slabRim * rimKeyShift);
                float _7461;
                if (slabRim > 0.5f)
                {
                    _7461 = 0.0f;
                }
                else
                {
                    _7461 = nSurf.x;
                }
                float3 param_71 = here + float3(0.0f, 0.0f, slabDz);
                float2 param_72 = p.xy - float2(0.0f, 40.0f * slabDz);
                float param_73 = wallKey + (0.800000011920928955078125f * slabDz);
                float param_74 = _7461;
                float3 param_75;
                float2 param_76;
                float _7474 = matchArchWall(param_71, param_72, param_73, param_74, param_75, param_76);
                matchedWallPos = param_75;
                matchedWallN = param_76;
                archWallMatch = _7474;
                if (archWallMatch > 0.001000000047497451305389404296875f)
                {
                    if (slabRim > 0.5f)
                    {
                        matchedWallPos.z = here.z;
                    }
                    archWallMatch *= (1.0f - smoothstep(upLo, upHi, upCheck));
                    float _7498;
                    if (slabRim > 0.5f)
                    {
                        _7498 = 0.0f;
                    }
                    else
                    {
                        _7498 = smoothstep(0.02999999932944774627685546875f, 0.100000001490116119384765625f, dot(here.xy - matchedWallPos.xy, matchedWallN));
                    }
                    float frontOfWall = _7498;
                    if (hasVoxels && (frontOfWall > 0.001000000047497451305389404296875f))
                    {
                        float3 param_77 = here;
                        int2 param_78 = vSize;
                        int param_79 = vHalfH;
                        float param_80 = vTopMarginHalf;
                        int2 param_81 = vSliceMax;
                        float2 param_82 = lotSz;
                        float param_83 = 0.07999999821186065673828125f;
                        float selfHull = frontOfWall * dualViewHullSolid(param_77, param_78, param_79, param_80, param_81, param_82, param_83);
                        archWallMatch *= (1.0f - smoothstep(0.180000007152557373046875f, 0.579999983310699462890625f, selfHull));
                    }
                }
            }
        }
    }
    bool _7546 = ((!onSnow) && hasVertGrad) && (archWallMatch < 0.5f);
    bool _7552;
    if (_7546)
    {
        _7552 = centre.w < 0.25f;
    }
    else
    {
        _7552 = _7546;
    }
    bool _7555 = _7552 && (onLevel2Floor < 0.25f);
    bool _7561;
    if (_7555)
    {
        _7561 = ambient_sunLot.w > 0.0f;
    }
    else
    {
        _7561 = _7555;
    }
    bool _7565 = _7561 && (riseHere > 108.0f);
    bool _7572;
    if (_7565)
    {
        float3 param_84 = here;
        _7572 = indoors(param_84) < 0.20000000298023223876953125f;
    }
    else
    {
        _7572 = _7565;
    }
    float _7573;
    if (_7572)
    {
        _7573 = (smoothstep(108.0f, 116.0f, riseHere) * smoothstep(0.319999992847442626953125f, 0.60000002384185791015625f, dot(normal, float3(0.0f, -0.866025388240814208984375f, 0.5f)))) * (1.0f - archWallMatch);
    }
    else
    {
        _7573 = 0.0f;
    }
    float highRoof = _7573;
    float roofCalm = clamp(max(roofSnow, highRoof), 0.0f, 1.0f);
    if (roofCalm > 0.00999999977648258209228515625f)
    {
        occlusion = lerp(occlusion, 1.0f - ((1.0f - occlusion) * 0.14000000059604644775390625f), roofCalm);
    }
    if (worldSpaceAO && (onLevel2Floor > 0.00999999977648258209228515625f))
    {
        occlusion = lerp(occlusion, 1.0f, onLevel2Floor);
    }
    float nUp = dot(nSurf, float3(0.0f, -0.866025388240814208984375f, 0.5f));
    float nToward = dot(nSurf, float3(0.0f, 0.5f, 0.866025388240814208984375f));
    float nRight = nSurf.x;
    float3 nLot = float3((nToward + nRight) * 0.707106769084930419921875f, (nToward - nRight) * 0.707106769084930419921875f, nUp);
    float2 _7638;
    if (length(nLot.xy) > 0.1500000059604644775390625f)
    {
        _7638 = normalize(nLot.xy);
    }
    else
    {
        _7638 = 0.0f.xx;
    }
    float2 horizN = _7638;
    float gableWall = 0.0f;
    bool _7655 = ((worldSpaceAO && (!onSnow)) && hasVertGrad) && (archWallMatch < 0.9900000095367431640625f);
    bool _7661;
    if (_7655)
    {
        _7661 = centre.w < 0.25f;
    }
    else
    {
        _7661 = _7655;
    }
    bool _7670 = ((_7661 && (onFlatFloor < 0.5f)) && (onDynamicSim < 0.5f)) && (roofSnow < 0.5f);
    bool _7676;
    if (_7670)
    {
        _7676 = ambient_sunLot.w > 0.0f;
    }
    else
    {
        _7676 = _7670;
    }
    bool _7680 = _7676 && (riseHere > 102.0f);
    bool _7687;
    if (_7680)
    {
        float3 param_85 = here;
        _7687 = indoors(param_85) < 0.20000000298023223876953125f;
    }
    else
    {
        _7687 = _7680;
    }
    if (_7687)
    {
        float upAbs = abs(nUp);
        bool _7694 = upAbs < 0.319999992847442626953125f;
        bool _7701;
        if (_7694)
        {
            _7701 = length(nLot.xy) > 0.5f;
        }
        else
        {
            _7701 = _7694;
        }
        if (_7701)
        {
            gableWall = (smoothstep(102.0f, 112.0f, riseHere) * (1.0f - smoothstep(0.180000007152557373046875f, 0.319999992847442626953125f, upAbs))) * (1.0f - archWallMatch);
            if (hasVoxels && (gableWall > 0.001000000047497451305389404296875f))
            {
                float3 param_86 = here;
                int2 param_87 = vSize;
                int param_88 = vHalfH;
                float param_89 = vTopMarginHalf;
                int2 param_90 = vSliceMax;
                float2 param_91 = lotSz;
                float param_92 = 0.1599999964237213134765625f;
                float gHull = dualViewHullSolid(param_86, param_87, param_88, param_89, param_90, param_91, param_92);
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
            float3 param_93 = wallViewN;
            normal = normalize(lerp(normal, wrappedNormal(param_93), archWallMatch.xxx));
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
    float inside = 0.0f;
    if (ambient_sunLot.w > 0.0f)
    {
        float2 insideOffset = horizN * (0.25f * isVertical);
        float3 param_94 = hereSurf + float3(insideOffset, 0.0f);
        inside = indoors(param_94);
    }
    float isObjectSprite = (((float(centre.w < 0.25f) * (1.0f - onFlatFloor)) * (1.0f - isVertical)) * (1.0f - roofCalm)) * (1.0f - onDynamicSim);
    float3 pLamp = float3(p.xy, ((here.x + here.y) + (0.800000011920928955078125f * here.z)) * 27.7128124237060546875f);
    float lampWrap = lerp(max(0.36000001430511474609375f, 0.7799999713897705078125f * isObjectSprite), 0.37999999523162841796875f, onAvatarMask);
    float3 spriteLampNormal = normalize(lerp(nSurf, float3(0.0f, 0.0f, 1.0f), lampWrap.xxx));
    float3 _7912;
    if (centre.w > 0.25f)
    {
        _7912 = nSurf;
    }
    else
    {
        _7912 = normalize(lerp(spriteLampNormal, nSurf, onLevel2Floor.xxx));
    }
    float3 lampNormal = _7912;
    if (((centre.w > 0.25f) && (kind != 2)) && (onGround > 0.5f))
    {
        float2 param_95 = pixel;
        float3 param_96 = lampNormal;
        lampNormal = groundLampNormal(param_95, param_96);
    }
    float4 param_97 = shadeMap.Load(int3(texel, 0));
    float4 shades = bytesFromTarget(param_97);
    int last = -1;
    int i = 0;
    for (;;)
    {
        bool _7956 = i < 4;
        bool _7963;
        if (_7956)
        {
            _7963 = slots[i] >= 0.0f;
        }
        else
        {
            _7963 = _7956;
        }
        if (_7963)
        {
            last = int(slots[i] * 0.0625f);
            int param_98 = last;
            float param_99 = (slots[i] - (16.0f * float(last))) * 0.064516127109527587890625f;
            float param_100 = shades[i];
            float2 param_101 = pixel;
            float3 param_102 = hereSurf;
            float3 param_103 = snowOffset;
            float3 param_104 = pLamp;
            float3 param_105 = lampNormal;
            float2 param_106 = horizN;
            float param_107 = onFlatFloor;
            float param_108 = isVertical;
            float param_109 = nUp;
            float param_110 = onDynamicSim;
            float param_111 = roofCalm;
            float param_112 = inside;
            addLamp(param_98, param_99, param_100, param_101, param_102, param_103, param_104, param_105, param_106, param_107, param_108, param_109, param_110, param_111, param_112);
            i++;
            continue;
        }
        else
        {
            break;
        }
    }
    bool _8015 = slots.w >= 0.0f;
    bool _8024;
    if (_8015)
    {
        uint _8021_dummy_parameter;
        _8024 = int2(spvTextureSize(restMap, uint(0), _8021_dummy_parameter)).x > 1;
    }
    else
    {
        _8024 = _8015;
    }
    if (_8024)
    {
        float4 param_113 = restMap.Load(int3(texel, 0));
        int param_114 = last + 1;
        float2 param_115 = pixel;
        float3 param_116 = hereSurf;
        float3 param_117 = snowOffset;
        float3 param_118 = pLamp;
        float3 param_119 = lampNormal;
        float2 param_120 = horizN;
        float param_121 = onFlatFloor;
        float param_122 = isVertical;
        float param_123 = nUp;
        float param_124 = onDynamicSim;
        float param_125 = roofCalm;
        float param_126 = inside;
        addRest(param_113, param_114, param_115, param_116, param_117, param_118, param_119, param_120, param_121, param_122, param_123, param_124, param_125, param_126);
    }
    float nightFactor = clamp(ambient_weather.w, 0.0f, 1.0f);
    float fireBoost = lerp(2.349999904632568359375f, 1.14999997615814208984375f, smoothstep(0.3499999940395355224609375f, 1.35000002384185791015625f, ambient_lamp.z));
    float3 param_127 = lampLight * ambient_lamp.z;
    float param_128 = -lift.z;
    float3 lamps = snowLampLight(param_127, param_128);
    float3 fires = fireLight * (ambient_lamp.z * fireBoost);
    float firePeak = max(fires.x, max(fires.y, fires.z));
    if (firePeak > 1.35000002384185791015625f)
    {
        float compressed = 1.35000002384185791015625f + ((firePeak - 1.35000002384185791015625f) / (1.0f + ((firePeak - 1.35000002384185791015625f) * 1.60000002384185791015625f)));
        fires *= (compressed / firePeak);
    }
    roomGlow *= (((ambient_lamp.z * 0.20000000298023223876953125f) * inside) / (1.0f + (0.60000002384185791015625f * max(0.0f, roomGlow.x - 1.0f))));
    float3 lamplight = lamps + roomGlow;
    lamplight *= lerp(1.0f.xxx, float3(1.190000057220458984375f, 1.03999996185302734375f, 0.86000001430511474609375f), (inside * nightFactor).xxx);
    light = float4(lamplight + fires, maxNearBulb);
    layers.w += floor((dot(fires, float3(0.2125999927520751953125f, 0.715200006961822509765625f, 0.072200000286102294921875f)) * 16.0f) + 0.5f);
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    gl_FragCoord = stage_input.gl_FragCoord;
    gl_FragCoord.w = 1.0 / gl_FragCoord.w;
    frag_main();
    SPIRV_Cross_Output stage_output;
    stage_output.light = light;
    stage_output.layers = layers;
    return stage_output;
}
