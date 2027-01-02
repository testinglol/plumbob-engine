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
Texture2D<float4> worldDepthMap : register(t7, space2);
SamplerState _worldDepthMap_sampler : register(s7, space2);
Texture2D<float4> worldBackDepthMap : register(t8, space2);
SamplerState _worldBackDepthMap_sampler : register(s8, space2);
Texture2D<float4> contactMap : register(t4, space2);
SamplerState _contactMap_sampler : register(s4, space2);
Texture2D<float4> voxelMap : register(t9, space2);
SamplerState _voxelMap_sampler : register(s9, space2);
Texture2D<float4> heightMap : register(t2, space2);
SamplerState _heightMap_sampler : register(s2, space2);
Texture2D<float4> sceneColorMap : register(t11, space2);
SamplerState _sceneColorMap_sampler : register(s11, space2);
Texture2D<float4> objectAoMap : register(t12, space2);
SamplerState _objectAoMap_sampler : register(s12, space2);
Texture2D<float4> seasonalSurface : register(t5, space2);
SamplerState _seasonalSurface_sampler : register(s5, space2);
Texture2D<float4> builtSurfaceMap : register(t13, space2);
SamplerState _builtSurfaceMap_sampler : register(s13, space2);
Texture2D<float4> simMaskMap : register(t10, space2);
SamplerState _simMaskMap_sampler : register(s10, space2);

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
    bool _758 = rawDepth >= 1.0f;
    bool _773;
    if (_758)
    {
        bool _762 = dR2 >= 1.0f;
        bool _772;
        if (!_762)
        {
            _772 = abs(dL2 - dR2) >= 0.00179999996908009052276611328125f;
        }
        else
        {
            _772 = _762;
        }
        _773 = _772;
    }
    else
    {
        _773 = _758;
    }
    if (_773)
    {
        return rawDepth;
    }
    float dU2 = min(depthMap.Load(int3(clamp(fullPx - int2(0, s1), int2(0, 0), limitPx), 0)).x, depthMap.Load(int3(clamp(fullPx - int2(0, s2), int2(0, 0), limitPx), 0)).x);
    float dD2 = min(depthMap.Load(int3(clamp(fullPx + int2(0, s1), int2(0, 0), limitPx), 0)).x, depthMap.Load(int3(clamp(fullPx + int2(0, s2), int2(0, 0), limitPx), 0)).x);
    if (rawDepth >= 1.0f)
    {
        bool _829 = max(dU2, dD2) < 1.0f;
        bool _837;
        if (_829)
        {
            _837 = abs(dU2 - dD2) < 0.00179999996908009052276611328125f;
        }
        else
        {
            _837 = _829;
        }
        if (_837)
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
    bool _920 = bridge < 1.0f;
    bool _928;
    if (_920)
    {
        _928 = (rawDepth - bridge) > 0.000349999987520277500152587890625f;
    }
    else
    {
        _928 = _920;
    }
    return _928 ? bridge : rawDepth;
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
    float _454;
    if (terrain)
    {
        _454 = ((16.0f * key) - local.y) / 40.0f;
    }
    else
    {
        _454 = ((16.0f * key) - local.y) / 52.799999237060546875f;
    }
    float h = _454;
    float _477;
    if (terrain)
    {
        _477 = key;
    }
    else
    {
        _477 = key - (0.800000011920928955078125f * h);
    }
    float s = _477;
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
    int _1316;
    if ((orient & 1) == 0)
    {
        _1316 = int(ambient_drift.w + 0.5f);
    }
    else
    {
        _1316 = int(ambient_drift.z + 0.5f);
    }
    int hTiles = _1316;
    int margin = int(ambient_frame.w + 0.5f);
    int _1337;
    if (hTiles > 0)
    {
        _1337 = hTiles + (2 * margin);
    }
    else
    {
        _1337 = size.x;
    }
    return _1337;
}

int indoorStories(int2 size, int bandH)
{
    int _1353;
    if (size.x <= 1)
    {
        _1353 = 2;
    }
    else
    {
        _1353 = max(1, (size.y / (2 * bandH)));
    }
    return _1353;
}

int4 indoorData(int2 at, int row, int width, int bandH)
{
    bool _1403 = width <= 1;
    bool _1410;
    if (!_1403)
    {
        _1410 = at.x < 0;
    }
    else
    {
        _1410 = _1403;
    }
    bool _1417;
    if (!_1410)
    {
        _1417 = at.y < 0;
    }
    else
    {
        _1417 = _1410;
    }
    bool _1425;
    if (!_1417)
    {
        _1425 = at.x >= width;
    }
    else
    {
        _1425 = _1417;
    }
    bool _1433;
    if (!_1425)
    {
        _1433 = at.y >= bandH;
    }
    else
    {
        _1433 = _1425;
    }
    if (_1433)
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
    uint _1625_dummy_parameter;
    int2 size = int2(spvTextureSize(indoorMap, uint(0), _1625_dummy_parameter));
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
    float _1653;
    if (code == 0)
    {
        _1653 = fallback;
    }
    else
    {
        _1653 = (ambient_contact.w + (float(row) * 2.9500000476837158203125f)) + (float(code - 1) / 8.0f);
    }
    return _1653;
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
    bool _2143 = built.w > 0.100000001490116119384765625f;
    bool _2150;
    if (!_2143)
    {
        _2150 = built.x < 0.5f;
    }
    else
    {
        _2150 = _2143;
    }
    if (_2150)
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
    float _1164;
    if (ground < 1.0f)
    {
        _1164 = (((0.62000000476837158203125f - ground) / 0.0030000000260770320892333984375f) + ambient_view.w) * 27.7128124237060546875f;
    }
    else
    {
        _1164 = -100000.0f;
    }
    return _1164;
}

float terrainBaseClamped(float2 _point, float fallback)
{
    float2 size = ambient_drift.zw;
    bool _2379 = size.x <= 0.0f;
    bool _2386;
    if (!_2379)
    {
        _2386 = size.y <= 0.0f;
    }
    else
    {
        _2386 = _2379;
    }
    if (_2386)
    {
        return fallback;
    }
    int orientation = int(ambient_clouds.z + 0.5f);
    float2 _2399;
    if (orientation == 1)
    {
        _2399 = float2(_point.y, size.y - _point.x);
    }
    else
    {
        float2 _2413;
        if (orientation == 2)
        {
            _2413 = size - _point;
        }
        else
        {
            float2 _2422;
            if (orientation == 3)
            {
                _2422 = float2(size.x - _point.y, _point.x);
            }
            else
            {
                _2422 = _point;
            }
            _2413 = _2422;
        }
        _2399 = _2413;
    }
    float2 source = _2399;
    uint _2441_dummy_parameter;
    int2 mapSize = int2(spvTextureSize(overheadMap, uint(0), _2441_dummy_parameter));
    bool _2448 = mapSize.y >= (mapSize.x * 2);
    bool _2454;
    if (_2448)
    {
        _2454 = mapSize.x > 1;
    }
    else
    {
        _2454 = _2448;
    }
    int2 _2455;
    if (_2454)
    {
        _2455 = int2(mapSize.x, mapSize.x);
    }
    else
    {
        _2455 = mapSize;
    }
    int2 baseSize = _2455;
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
    float2 _2239;
    if (orientation == 1)
    {
        _2239 = float2(_point.y, size.y - _point.x);
    }
    else
    {
        float2 _2253;
        if (orientation == 2)
        {
            _2253 = size - _point;
        }
        else
        {
            float2 _2262;
            if (orientation == 3)
            {
                _2262 = float2(size.x - _point.y, _point.x);
            }
            else
            {
                _2262 = _point;
            }
            _2253 = _2262;
        }
        _2239 = _2253;
    }
    float2 source = _2239;
    bool _2281 = any(bool2(source.x < 0.0f.xx.x, source.y < 0.0f.xx.y));
    bool _2289;
    if (!_2281)
    {
        _2289 = any(bool2(source.x >= size.x, source.y >= size.y));
    }
    else
    {
        _2289 = _2281;
    }
    if (_2289)
    {
        return fallback;
    }
    uint _2298_dummy_parameter;
    int2 mapSize = int2(spvTextureSize(overheadMap, uint(0), _2298_dummy_parameter));
    bool _2305 = mapSize.y >= (mapSize.x * 2);
    bool _2311;
    if (_2305)
    {
        _2311 = mapSize.x > 1;
    }
    else
    {
        _2311 = _2305;
    }
    int2 _2312;
    if (_2311)
    {
        _2312 = int2(mapSize.x, mapSize.x);
    }
    else
    {
        _2312 = mapSize;
    }
    int2 baseSize = _2312;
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
    float _3654;
    if (slope > 0.100000001490116119384765625f)
    {
        _3654 = max(0.0f, (z - ground) / ((slope * 4.0f) / 3.0f));
    }
    else
    {
        _3654 = 0.0f;
    }
    return _3654;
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
    float3 _1181;
    if (lift.z > 0.5f)
    {
        _1181 = float3(1.25f, 1.25f, 1.0f) * lift.y;
    }
    else
    {
        _1181 = 0.0f.xxx;
    }
    return _1181;
}

int indoorStories()
{
    uint _1370_dummy_parameter;
    int2 size = int2(spvTextureSize(indoorMap, uint(0), _1370_dummy_parameter));
    int2 param = size;
    int2 param_1 = size;
    int param_2 = indoorBandH(param);
    return indoorStories(param_1, param_2);
}

float matchArchWall(float3 rawHere, float2 sceneXY, float rawKey, float nSurfX, out float3 outWallPos, out float2 outWallN)
{
    outWallPos = rawHere;
    outWallN = 0.0f.xx;
    uint _2527_dummy_parameter;
    int2 mSize = int2(spvTextureSize(indoorMap, uint(0), _2527_dummy_parameter));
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
    float _2671;
    int _2719;
    int _2726;
    int _2748;
    float _2769;
    float _2891;
    float _2912;
    float2 _2932;
    float2 _2939;
    float2 _2950;
    float2 _2966;
    float2 _2977;
    float2 _2984;
    bool _3141;
    float _3302;
    for (int cy = 0; cy <= 1; cy++)
    {
        for (int cx = 0; cx <= 1; cx++)
        {
            int2 cell = baseCell + int2(cx, cy);
            bool _2620 = cell.x < 0;
            bool _2627;
            if (!_2620)
            {
                _2627 = cell.y < 0;
            }
            else
            {
                _2627 = _2620;
            }
            bool _2636;
            if (!_2627)
            {
                _2636 = cell.x >= mSize.x;
            }
            else
            {
                _2636 = _2627;
            }
            bool _2644;
            if (!_2636)
            {
                _2644 = cell.y >= bandH;
            }
            else
            {
                _2644 = _2636;
            }
            if (_2644)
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
                _2671 = terrainBaseAt(param_11, param_12);
            }
            else
            {
                _2671 = ambient_contact.w + (float(baseCode - 1) / 8.0f);
            }
            float base0 = _2671;
            int rBase = clamp(int(floor((shifted.z - base0) / 2.9500000476837158203125f)), 0, stories - 1);
            int wBits = 0;
            for (int rOff = 0; rOff <= 2; rOff++)
            {
                if (rOff == 0)
                {
                    _2719 = rBase;
                }
                else
                {
                    if (rOff == 1)
                    {
                        _2726 = rBase - 1;
                    }
                    else
                    {
                        _2726 = rBase + 1;
                    }
                    _2719 = _2726;
                }
                int r = _2719;
                if ((r < 0) || (r >= stories))
                {
                    continue;
                }
                if (r == 0)
                {
                    _2748 = baseCode;
                }
                else
                {
                    int2 param_13 = cell;
                    int param_14 = 1;
                    int param_15 = r;
                    int2 param_16 = mSize;
                    int param_17 = bandH;
                    int param_18 = stories;
                    _2748 = maskCatFast(param_13, param_14, param_15, param_16, param_17, param_18);
                }
                int rowCode = _2748;
                if (rowCode == 0)
                {
                    _2769 = base0 + (float(r) * 2.9500000476837158203125f);
                }
                else
                {
                    _2769 = (ambient_contact.w + (float(r) * 2.9500000476837158203125f)) + (float(rowCode - 1) / 8.0f);
                }
                float floorZ = _2769;
                bool _2795 = shifted.z < (floorZ - 0.1599999964237213134765625f);
                bool _2806;
                if (!_2795)
                {
                    _2806 = shifted.z > ((floorZ + 2.9500000476837158203125f) + 0.07999999821186065673828125f);
                }
                else
                {
                    _2806 = _2795;
                }
                if (_2806)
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
                bool2 _2886 = (d <= 1).xx;
                float2 wn = float2(_2886.x ? float2(1.0f, 0.0f).x : float2(0.0f, 1.0f).x, _2886.y ? float2(1.0f, 0.0f).y : float2(0.0f, 1.0f).y);
                if (d <= 1)
                {
                    _2891 = clamp(atS.y - cMin.y, -0.20000000298023223876953125f, 1.0f);
                }
                else
                {
                    _2891 = clamp(atS.x - cMin.x, -0.20000000298023223876953125f, 1.0f);
                }
                float pS = _2891;
                if (d <= 1)
                {
                    _2912 = clamp(atR.y - cMin.y, -0.20000000298023223876953125f, 1.0f);
                }
                else
                {
                    _2912 = clamp(atR.x - cMin.x, -0.20000000298023223876953125f, 1.0f);
                }
                float pR = _2912;
                if (d == 0)
                {
                    _2932 = cMin;
                }
                else
                {
                    if (d == 1)
                    {
                        _2939 = float2(cMax.x, cMin.y);
                    }
                    else
                    {
                        if (d == 2)
                        {
                            _2950 = cMin;
                        }
                        else
                        {
                            _2950 = float2(cMin.x, cMax.y);
                        }
                        _2939 = _2950;
                    }
                    _2932 = _2939;
                }
                float2 segA = _2932;
                if (d == 0)
                {
                    _2966 = float2(cMin.x, cMax.y);
                }
                else
                {
                    if (d == 1)
                    {
                        _2977 = cMax;
                    }
                    else
                    {
                        if (d == 2)
                        {
                            _2984 = float2(cMax.x, cMin.y);
                        }
                        else
                        {
                            _2984 = cMax;
                        }
                        _2977 = _2984;
                    }
                    _2966 = _2977;
                }
                float2 segB = _2966;
                float2 clS = lerp(segA, segB, pS.xx);
                float2 clR = lerp(segA, segB, pR.xx);
                float dS = length(atS - clS);
                float dR = length(atR - clR);
                bool useR = (dot(atR - clR, wn) >= (-0.0199999995529651641845703125f)) && (dR < dS);
                float dist = useR ? dR : dS;
                float w = 1.0f - smoothstep(0.07999999821186065673828125f, 0.1599999964237213134765625f, dist);
                if (w > 0.0f)
                {
                    bool2 _3048 = useR.xx;
                    float2 closest = float2(_3048.x ? clR.x : clS.x, _3048.y ? clR.y : clS.y);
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
                            _3141 = (column > 0.0f) || (column < (-1.0f));
                        }
                        else
                        {
                            _3141 = (column < 0.0f) || (column > 1.0f);
                        }
                        bestOverhangs = _3141;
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
                    bool2 _3259 = useR_1.xx;
                    float2 closest_1 = float2(_3259.x ? clR_1.x : clS_1.x, _3259.y ? clR_1.y : clS_1.y);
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
                        _3302 = (camDelta_1 < (-0.20000000298023223876953125f)) ? 0.449999988079071044921875f : 0.14000000059604644775390625f;
                    }
                    else
                    {
                        _3302 = 0.0f;
                    }
                    float endPen_1 = _3302;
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
                    bool2 _3441 = useR_2.xx;
                    float2 closest_2 = float2(_3441.x ? clR_2.x : clS_2.x, _3441.y ? clR_2.y : clS_2.y);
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
    bool _1817 = max(n.x, n.y) > 0.89999997615814208984375f;
    bool _1828;
    if (_1817)
    {
        _1828 = max(abs(delta.x), abs(delta.y)) < 0.100000001490116119384765625f;
    }
    else
    {
        _1828 = _1817;
    }
    if (_1828)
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
    bool _4911 = any(bool2(op0.x < 0.0f.xx.x, op0.y < 0.0f.xx.y));
    bool _4921;
    if (!_4911)
    {
        _4921 = op0.x >= float(oSize.x);
    }
    else
    {
        _4921 = _4911;
    }
    bool _4930;
    if (!_4921)
    {
        _4930 = op0.y >= float(halfH);
    }
    else
    {
        _4930 = _4921;
    }
    if (_4930)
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
    bool _4995 = any(bool2(op1.x < 0.0f.xx.x, op1.y < 0.0f.xx.y));
    bool _5005;
    if (!_4995)
    {
        _5005 = op1.x >= float(oSize.x);
    }
    else
    {
        _5005 = _4995;
    }
    bool _5014;
    if (!_5005)
    {
        _5014 = op1.y >= float(halfH);
    }
    else
    {
        _5014 = _5005;
    }
    if (_5014)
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
    uint _1903_dummy_parameter;
    int2 mSize = int2(spvTextureSize(indoorMap, uint(0), _1903_dummy_parameter));
    int2 param = mSize;
    int bandH = indoorBandH(param);
    int2 param_1 = mSize;
    int param_2 = bandH;
    int stories = indoorStories(param_1, param_2);
    float2 cell = (lot.xy + ambient_frame.w.xx) - 0.5f.xx;
    int2 base = int2(floor(cell));
    float2 f = clamp(((frac(cell) - 0.5f.xx) / 0.20000000298023223876953125f.xx) + 0.5f.xx, 0.0f.xx, 1.0f.xx);
    float sum = 0.0f;
    float _1953;
    float _1966;
    float2 _2100;
    float2 _2106;
    for (int i = 0; i < 4; i++)
    {
        if ((i & 1) == 1)
        {
            _1953 = f.x;
        }
        else
        {
            _1953 = 1.0f - f.x;
        }
        if ((i >> 1) == 1)
        {
            _1966 = f.y;
        }
        else
        {
            _1966 = 1.0f - f.y;
        }
        float weight = _1953 * _1966;
        int2 at = base + int2(i & 1, i >> 1);
        int2 param_3 = at;
        int param_4 = 0;
        int param_5 = mSize.x;
        int param_6 = bandH;
        int4 data = indoorData(param_3, param_4, param_5, param_6);
        bool _1996 = i == 0;
        bool _2003;
        if (_1996)
        {
            int4 param_7 = data;
            _2003 = structureDistance(param_7) >= 2;
        }
        else
        {
            _2003 = _1996;
        }
        if (_2003)
        {
            return 0.0f;
        }
        int baseCode = data.y;
        bool _2011 = baseCode == 0;
        bool _2019;
        if (!_2011)
        {
            _2019 = (data.w & 2) == 0;
        }
        else
        {
            _2019 = _2011;
        }
        if (_2019)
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
            _2100 = float2(1.0f, -1.0f);
        }
        else
        {
            if (part == 2)
            {
                _2106 = float2(-1.0f, 1.0f);
            }
            else
            {
                bool2 _2112 = (part == 3).xx;
                _2106 = float2(_2112.x ? (-1.0f).xx.x : 1.0f.xx.x, _2112.y ? (-1.0f).xx.y : 1.0f.xx.y);
            }
            _2100 = _2106;
        }
        float2 toward = _2100;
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
    float _8101;
    if (s.isFire)
    {
        _8101 = 1.41999995708465576171875f + (0.07999999821186065673828125f * s.flicker01);
    }
    else
    {
        _8101 = 1.35000002384185791015625f;
    }
    float lampReach = ambient_lamp.y * _8101;
    if (s._distance >= lampReach)
    {
        return s;
    }
    float3 direction = toLamp / max(s._distance, 9.9999997473787516355514526367188e-05f).xxx;
    s.normD = clamp(s._distance / max(lampReach, 9.9999997473787516355514526367188e-05f), 0.0f, 1.0f);
    s.win = clamp(1.0f - (s.normD * s.normD), 0.0f, 1.0f);
    s.falloff = (1.12000000476837158203125f * (s.win * s.win)) / (1.0f + ((11.0f * s.normD) * s.normD));
    s.nearBulb = 1.0f - smoothstep(14.0f, 34.0f, s._distance);
    float _8169;
    if (s.isFire)
    {
        _8169 = clamp((dot(lampNormal, direction) * 0.64999997615814208984375f) + 0.3499999940395355224609375f, 0.0f, 1.0f);
    }
    else
    {
        _8169 = clamp((dot(lampNormal, direction) * 0.7200000286102294921875f) + 0.2800000011920928955078125f, 0.0f, 1.0f);
    }
    float facing = _8169;
    s.raw = (s.strength * s.falloff) * lerp(facing, 1.0f, s.nearBulb);
    return s;
}

int4 indoorCell(int2 at, int row)
{
    uint _1460_dummy_parameter;
    int2 size = int2(spvTextureSize(indoorMap, uint(0), _1460_dummy_parameter));
    int2 param = size;
    int bandH = indoorBandH(param);
    bool _1466 = row < 0;
    bool _1477;
    if (!_1466)
    {
        int2 param_1 = size;
        int param_2 = bandH;
        _1477 = row >= indoorStories(param_1, param_2);
    }
    else
    {
        _1477 = _1466;
    }
    if (_1477)
    {
        return int4(0, 0, 0, 0);
    }
    int2 param_3 = at;
    int param_4 = row;
    int param_5 = size.x;
    int param_6 = bandH;
    return indoorData(param_3, param_4, param_5, param_6);
}

bool inCellPart(int part, float2 localU)
{
    if (part == 0)
    {
        return true;
    }
    float2 _2203;
    if (part == 1)
    {
        _2203 = float2(1.0f, -1.0f);
    }
    else
    {
        float2 _2209;
        if (part == 2)
        {
            _2209 = float2(-1.0f, 1.0f);
        }
        else
        {
            bool2 _2215 = (part == 3).xx;
            _2209 = float2(_2215.x ? (-1.0f).xx.x : 1.0f.xx.x, _2215.y ? (-1.0f).xx.y : 1.0f.xx.y);
        }
        _2203 = _2209;
    }
    float2 toward = _2203;
    return dot(localU - 0.5f.xx, toward) >= 0.0f;
}

float lampFoundationVis(float3 here, float3 lampLot, float topZ)
{
    bool3 _5697 = (here.z < lampLot.z).xxx;
    float3 lo = float3(_5697.x ? here.x : lampLot.x, _5697.y ? here.y : lampLot.y, _5697.z ? here.z : lampLot.z);
    bool3 _5707 = (here.z < lampLot.z).xxx;
    float3 hi = float3(_5707.x ? lampLot.x : here.x, _5707.y ? lampLot.y : here.y, _5707.z ? lampLot.z : here.z);
    if (topZ < (-1000.0f))
    {
        return 1.0f;
    }
    float depth = topZ - lo.z;
    bool _5721 = depth < 0.0599999986588954925537109375f;
    bool _5730;
    if (!_5721)
    {
        _5730 = hi.z < (topZ + 0.0500000007450580596923828125f);
    }
    else
    {
        _5730 = _5721;
    }
    if (_5730)
    {
        return 1.0f;
    }
    float t = depth / (hi.z - lo.z);
    float2 dirXY = hi.xy - lo.xy;
    float lenXY = length(dirXY);
    float2 _5760;
    if (lenXY > 9.9999997473787516355514526367188e-05f)
    {
        _5760 = (dirXY / lenXY.xx) * 0.039999999105930328369140625f;
    }
    else
    {
        _5760 = 0.0f.xx;
    }
    float2 p = ((lo.xy + (dirXY * t)) + _5760) + ambient_frame.w.xx;
    int2 c = int2(floor(p));
    int2 param = c;
    int param_1 = 0;
    int4 slab = indoorCell(param, param_1);
    bool _5788 = (slab.z & 8) == 0;
    bool _5804;
    if (!_5788)
    {
        int param_2 = slab.y;
        int param_3 = 0;
        float param_4 = topZ - 1.0f;
        _5804 = abs(floorHeight(param_2, param_3, param_4) - topZ) > 0.20000000298023223876953125f;
    }
    else
    {
        _5804 = _5788;
    }
    bool _5819;
    if (!_5804)
    {
        int param_5 = slab.z & 7;
        float2 param_6 = p - float2(c);
        _5819 = !inCellPart(param_5, param_6);
    }
    else
    {
        _5819 = _5804;
    }
    if (_5819)
    {
        return 1.0f;
    }
    return 1.0f - smoothstep(0.0599999986588954925537109375f, 0.14000000059604644775390625f, depth);
}

float lampFloorVis(float3 here, float3 lampLot, float onFlatFloor)
{
    int2 param = int2(floor(here.xy + ambient_frame.w.xx));
    int param_1 = 0;
    float param_2 = -10000.0f;
    float hereFloor = floorAt(param, param_1, param_2);
    int2 param_3 = int2(floor(lampLot.xy + ambient_frame.w.xx));
    int param_4 = 0;
    float param_5 = -10000.0f;
    float lampFloor = floorAt(param_3, param_4, param_5);
    float3 param_6 = here;
    float3 param_7 = lampLot;
    float param_8 = (here.z < lampLot.z) ? lampFloor : hereFloor;
    float foundationVis = lampFoundationVis(param_6, param_7, param_8);
    if (foundationVis <= 0.00999999977648258209228515625f)
    {
        return 0.0f;
    }
    int stories = indoorStories();
    if (stories <= 1)
    {
        return foundationVis;
    }
    float zMin = min(here.z, lampLot.z);
    float base0 = max(hereFloor, lampFloor);
    if (base0 < (-1000.0f))
    {
        base0 = zMin;
    }
    float zMax = max(here.z, lampLot.z);
    float dz = here.z - lampLot.z;
    int sMin = max(1, int(floor(((zMin - base0) - 0.300000011920928955078125f) / 2.9500000476837158203125f)));
    int sMax = min((stories - 1), int(ceil(((zMax - base0) + 0.300000011920928955078125f) / 2.9500000476837158203125f)));
    float _5990;
    for (int s = sMin; s <= sMax; s++)
    {
        float nomZ = base0 + (float(s) * 2.9500000476837158203125f);
        bool _5949 = nomZ > (zMin + 0.0500000007450580596923828125f);
        bool _5956;
        if (_5949)
        {
            _5956 = nomZ < (zMax - 0.0500000007450580596923828125f);
        }
        else
        {
            _5956 = _5949;
        }
        bool between = _5956;
        bool _5959 = onFlatFloor > 0.5f;
        bool _5968;
        if (_5959)
        {
            _5968 = lampLot.z < (here.z - 0.20000000298023223876953125f);
        }
        else
        {
            _5968 = _5959;
        }
        bool _5977;
        if (_5968)
        {
            _5977 = abs(here.z - nomZ) < 0.23999999463558197021484375f;
        }
        else
        {
            _5977 = _5968;
        }
        bool underReceiverFloor = _5977;
        if ((!between) && (!underReceiverFloor))
        {
            continue;
        }
        if (abs(dz) > 9.9999997473787516355514526367188e-05f)
        {
            _5990 = clamp((nomZ - lampLot.z) / dz, 0.0f, 1.0f);
        }
        else
        {
            _5990 = 1.0f;
        }
        float t = _5990;
        float2 p = lerp(lampLot.xy, here.xy, t.xx) + ambient_frame.w.xx;
        int2 c = int2(floor(p));
        int2 param_9 = c;
        int param_10 = s;
        int4 slab = indoorCell(param_9, param_10);
        int param_11 = slab.y;
        int param_12 = s;
        float param_13 = nomZ;
        float slabZ = floorHeight(param_11, param_12, param_13);
        bool _6037 = slabZ > (zMin + 0.0500000007450580596923828125f);
        bool _6044;
        if (_6037)
        {
            _6044 = slabZ < (zMax - 0.0500000007450580596923828125f);
        }
        else
        {
            _6044 = _6037;
        }
        bool slabBetween = _6044;
        bool _6047 = onFlatFloor > 0.5f;
        bool _6055;
        if (_6047)
        {
            _6055 = lampLot.z < (slabZ - 0.20000000298023223876953125f);
        }
        else
        {
            _6055 = _6047;
        }
        bool _6064;
        if (_6055)
        {
            _6064 = abs(here.z - slabZ) < 0.23999999463558197021484375f;
        }
        else
        {
            _6064 = _6055;
        }
        bool slabUnderFloor = _6064;
        bool _6067 = slabBetween || slabUnderFloor;
        bool _6073;
        if (_6067)
        {
            _6073 = slab.y != 0;
        }
        else
        {
            _6073 = _6067;
        }
        bool _6086;
        if (_6073)
        {
            int param_14 = slab.z & 7;
            float2 param_15 = p - float2(c);
            _6086 = inCellPart(param_14, param_15);
        }
        else
        {
            _6086 = _6073;
        }
        if (_6086)
        {
            return 0.0f;
        }
    }
    return foundationVis;
}

bool clearSegment(int4 ground, float2 delta)
{
    int4 param = ground;
    return (max(abs(delta.x), abs(delta.y)) + 1.0099999904632568359375f) < float(structureDistance(param));
}

int cellRoom(int4 data, float2 localU)
{
    int room = data.x >> 1;
    int part = data.z & 7;
    if ((room == 0) || (part == 0))
    {
        return room;
    }
    float2 _1557;
    if (part == 1)
    {
        _1557 = float2(1.0f, -1.0f);
    }
    else
    {
        float2 _1565;
        if (part == 2)
        {
            _1565 = float2(-1.0f, 1.0f);
        }
        else
        {
            bool2 _1575 = (part == 3).xx;
            _1565 = float2(_1575.x ? (-1.0f).xx.x : 1.0f.xx.x, _1575.y ? (-1.0f).xx.y : 1.0f.xx.y);
        }
        _1557 = _1565;
    }
    float2 toward = _1557;
    return (dot(localU - 0.5f.xx, toward) >= 0.0f) ? room : 0;
}

int rayRoom(int2 cell, int4 ground, int row, float2 localU)
{
    bool _1591 = ground.y == 0;
    bool _1599;
    if (!_1591)
    {
        _1599 = (ground.w & 2) == 0;
    }
    else
    {
        _1599 = _1591;
    }
    if (_1599)
    {
        return 0;
    }
    int4 _1605;
    if (row == 0)
    {
        _1605 = ground;
    }
    else
    {
        int2 param = cell;
        int param_1 = row;
        _1605 = indoorCell(param, param_1);
    }
    int4 param_2 = _1605;
    float2 param_3 = localU;
    return cellRoom(param_2, param_3);
}

float wallFloorAt(int2 cell, int2 to, int row, float base0)
{
    if (row == 0)
    {
        return base0;
    }
    int2 param = cell;
    int param_1 = 1;
    int param_2 = row;
    int2 param_3 = to;
    int param_4 = 1;
    int param_5 = row;
    int code = max(maskCatAt(param, param_1, param_2), maskCatAt(param_3, param_4, param_5));
    int param_6 = code;
    int param_7 = row;
    float param_8 = base0 + (float(row) * 2.9500000476837158203125f);
    return floorHeight(param_6, param_7, param_8);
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
    uint _6130_dummy_parameter;
    int2 maskTexSize = int2(spvTextureSize(indoorMap, uint(0), _6130_dummy_parameter));
    int2 param = maskTexSize;
    int maskBandH = indoorBandH(param);
    int2 param_1 = maskTexSize;
    int param_2 = maskBandH;
    int stories = indoorStories(param_1, param_2);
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
    int2 param_3 = cell;
    int param_4 = 0;
    int param_5 = maskTexSize.x;
    int param_6 = maskBandH;
    int4 cellData = indoorData(param_3, param_4, param_5, param_6);
    int4 param_7 = cellData;
    float2 param_8 = deltaXY;
    if (clearSegment(param_7, param_8))
    {
        return 1.0f;
    }
    float _6284;
    int _6340;
    float _6361;
    float _6384;
    float _6460;
    int2 _6532;
    float2 _6610;
    for (int i = 0; i < 28; i++)
    {
        bool _6224 = cell.x < 0;
        bool _6230;
        if (_6224)
        {
            _6230 = stepDir.x <= 0;
        }
        else
        {
            _6230 = _6224;
        }
        bool _6245;
        if (!_6230)
        {
            bool _6238 = cell.x >= maskTexSize.x;
            bool _6244;
            if (_6238)
            {
                _6244 = stepDir.x >= 0;
            }
            else
            {
                _6244 = _6238;
            }
            _6245 = _6244;
        }
        else
        {
            _6245 = _6230;
        }
        bool _6258;
        if (!_6245)
        {
            bool _6251 = cell.y < 0;
            bool _6257;
            if (_6251)
            {
                _6257 = stepDir.y <= 0;
            }
            else
            {
                _6257 = _6251;
            }
            _6258 = _6257;
        }
        else
        {
            _6258 = _6245;
        }
        bool _6272;
        if (!_6258)
        {
            bool _6265 = cell.y >= maskBandH;
            bool _6271;
            if (_6265)
            {
                _6271 = stepDir.y >= 0;
            }
            else
            {
                _6271 = _6265;
            }
            _6272 = _6271;
        }
        else
        {
            _6272 = _6258;
        }
        if (_6272)
        {
            break;
        }
        bool alongX = next.x < next.y;
        if (alongX)
        {
            _6284 = next.x;
        }
        else
        {
            _6284 = next.y;
        }
        float t = _6284;
        float segEnd = min(t, maxT);
        int cellCode0 = cellData.y;
        if ((segEnd > tPrev) && (cellCode0 != 0))
        {
            float zMid = here.z + ((0.5f * (tPrev + segEnd)) * rise);
            float cellBase0 = ambient_contact.w + (float(cellCode0 - 1) / 8.0f);
            int rowCell = clamp(int(floor(((zMid - cellBase0) + 0.0500000007450580596923828125f) / 2.9500000476837158203125f)), 0, stories - 1);
            if (rowCell == 0)
            {
                _6340 = cellData.z;
            }
            else
            {
                int2 param_9 = cell;
                int param_10 = 2;
                int param_11 = rowCell;
                _6340 = maskCatAt(param_9, param_10, param_11);
            }
            int part = _6340 & 7;
            if (part != 0)
            {
                if (part <= 2)
                {
                    _6361 = direction.x - direction.y;
                }
                else
                {
                    _6361 = direction.x + direction.y;
                }
                float denom = _6361;
                if (abs(denom) > 9.9999997473787516355514526367188e-05f)
                {
                    if (part <= 2)
                    {
                        _6384 = ((start.y - float(cell.y)) - (start.x - float(cell.x))) / denom;
                    }
                    else
                    {
                        _6384 = ((1.0f - (start.x - float(cell.x))) - (start.y - float(cell.y))) / denom;
                    }
                    float tDiag = _6384;
                    bool _6424 = tDiag > max(tPrev, 0.02999999932944774627685546875f);
                    bool _6431;
                    if (_6424)
                    {
                        _6431 = tDiag <= (segEnd + 9.9999997473787516355514526367188e-05f);
                    }
                    else
                    {
                        _6431 = _6424;
                    }
                    if (_6431)
                    {
                        float2 uDiag = (start + (direction * tDiag)) - float2(cell);
                        bool _6447 = all(bool2(uDiag.x >= (-0.00999999977648258209228515625f).xx.x, uDiag.y >= (-0.00999999977648258209228515625f).xx.y));
                        bool _6454;
                        if (_6447)
                        {
                            _6454 = all(bool2(uDiag.x <= 1.0099999904632568359375f.xx.x, uDiag.y <= 1.0099999904632568359375f.xx.y));
                        }
                        else
                        {
                            _6454 = _6447;
                        }
                        if (_6454)
                        {
                            if (rowCell == 0)
                            {
                                _6460 = cellBase0;
                            }
                            else
                            {
                                int2 param_12 = cell;
                                int param_13 = rowCell;
                                float param_14 = cellBase0 + (float(rowCell) * 2.9500000476837158203125f);
                                _6460 = floorAt(param_12, param_13, param_14);
                            }
                            float floorH = _6460;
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
        if (alongX)
        {
            _6532 = int2(stepDir.x, 0);
        }
        else
        {
            _6532 = int2(0, stepDir.y);
        }
        int2 to = cell + _6532;
        int2 param_15 = to;
        int param_16 = 0;
        int param_17 = maskTexSize.x;
        int param_18 = maskBandH;
        int4 toData = indoorData(param_15, param_16, param_17, param_18);
        int toCode0 = toData.y;
        bool _6558 = t > 0.02999999932944774627685546875f;
        bool _6568;
        if (_6558)
        {
            _6568 = ((cellData.w | toData.w) & 2) != 0;
        }
        else
        {
            _6568 = _6558;
        }
        bool _6575;
        if (_6568)
        {
            _6575 = (cellCode0 | toCode0) != 0;
        }
        else
        {
            _6575 = _6568;
        }
        if (_6575)
        {
            float zCross = here.z + (t * rise);
            int param_19 = cellCode0;
            int param_20 = toCode0;
            float base0 = wallBase(param_19, param_20);
            int row = clamp(int(floor(((zCross - base0) + 0.0500000007450580596923828125f) / 2.9500000476837158203125f)), 0, stories - 1);
            float2 crossing = start + (direction * t);
            if (alongX)
            {
                _6610 = float2(float(stepDir.x), 0.0f);
            }
            else
            {
                _6610 = float2(0.0f, float(stepDir.y));
            }
            float2 edgeStep = _6610;
            int2 param_21 = cell;
            int4 param_22 = cellData;
            int param_23 = row;
            float2 param_24 = (crossing - float2(cell)) - (edgeStep * 0.00999999977648258209228515625f);
            int roomA = rayRoom(param_21, param_22, param_23, param_24);
            int2 param_25 = to;
            int4 param_26 = toData;
            int param_27 = row;
            float2 param_28 = (crossing - float2(to)) + (edgeStep * 0.00999999977648258209228515625f);
            int roomB = rayRoom(param_25, param_26, param_27, param_28);
            bool _6657 = roomA != roomB;
            bool _6665;
            if (_6657)
            {
                _6665 = (roomA > 0) || (roomB > 0);
            }
            else
            {
                _6665 = _6657;
            }
            if (_6665)
            {
                int2 param_29 = cell;
                int2 param_30 = to;
                int param_31 = row;
                float param_32 = base0;
                float floorH_1 = wallFloorAt(param_29, param_30, param_31, param_32);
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
        cellData = toData;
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

int2 voxelCell(float2 xy, int size)
{
    return clamp(int2(floor(xy * 8.0f)), int2(0, 0), (size - 1).xx);
}

int4 voxelColumn(int2 cell, inout int2 cachedCell, inout int4 cachedBounds)
{
    if (any(bool2(cell.x != cachedCell.x, cell.y != cachedCell.y)))
    {
        cachedBounds = int4((contactMap.Load(int3(cell, 0)) * 255.0f) + 0.5f.xxxx);
        cachedCell = cell;
    }
    return cachedBounds;
}

bool voxelColumnOverlap(float2 xy, float qMinZ, float qMaxZ, int size, float2 lotSz, inout int2 cachedCell, inout int4 cachedBounds)
{
    bool _4154 = xy.x < (-0.449999988079071044921875f);
    bool _4161;
    if (!_4154)
    {
        _4161 = xy.y < (-0.449999988079071044921875f);
    }
    else
    {
        _4161 = _4154;
    }
    bool _4171;
    if (!_4161)
    {
        _4171 = xy.x > (lotSz.x + 0.449999988079071044921875f);
    }
    else
    {
        _4171 = _4161;
    }
    bool _4181;
    if (!_4171)
    {
        _4181 = xy.y > (lotSz.y + 0.449999988079071044921875f);
    }
    else
    {
        _4181 = _4171;
    }
    if (_4181)
    {
        return false;
    }
    float2 param = xy;
    int param_1 = size;
    int2 cell = voxelCell(param, param_1);
    int2 delta = abs(cell - cachedCell);
    bool _4198 = cachedBounds.x == 0;
    bool _4209;
    if (_4198)
    {
        _4209 = max(delta.x, delta.y) < cachedBounds.y;
    }
    else
    {
        _4209 = _4198;
    }
    if (_4209)
    {
        return false;
    }
    int2 param_2 = cell;
    int2 param_3 = cachedCell;
    int4 param_4 = cachedBounds;
    int4 _4220 = voxelColumn(param_2, param_3, param_4);
    cachedCell = param_3;
    cachedBounds = param_4;
    int4 bounds = _4220;
    bool _4225 = bounds.x == 0;
    bool _4239;
    if (!_4225)
    {
        _4239 = qMinZ > ((float(bounds.x - 1) * 0.125f) - 3.61999988555908203125f);
    }
    else
    {
        _4239 = _4225;
    }
    if (_4239)
    {
        return false;
    }
    bool _4245 = bounds.y > 0;
    bool _4257;
    if (_4245)
    {
        _4257 = qMaxZ < ((float(bounds.y - 1) * 0.125f) - 4.38000011444091796875f);
    }
    else
    {
        _4257 = _4245;
    }
    if (_4257)
    {
        return false;
    }
    bool _4263 = bounds.z == 0;
    bool _4275;
    if (!_4263)
    {
        _4275 = qMinZ > ((float(bounds.z - 1) * 0.125f) - 3.61999988555908203125f);
    }
    else
    {
        _4275 = _4263;
    }
    if (_4275)
    {
        bool _4280 = bounds.w == 0;
        bool _4292;
        if (!_4280)
        {
            _4292 = qMaxZ < ((float(bounds.w - 1) * 0.125f) - 4.38000011444091796875f);
        }
        else
        {
            _4292 = _4280;
        }
        if (_4292)
        {
            return false;
        }
    }
    return true;
}

bool hullNeedsFraction(float4 whole, float lower, float upper)
{
    float4 gap = max(lower.xxxx - (whole + 1.0f.xxxx), whole - upper.xxxx);
    return any(bool4(gap.x <= 0.00390625f.xxxx.x, gap.y <= 0.00390625f.xxxx.y, gap.z <= 0.00390625f.xxxx.z, gap.w <= 0.00390625f.xxxx.w));
}

float sampleHullIntervalSlice(float2 op, float kMin, float kMax, float pad, float kTop, int yOffset, int2 sliceMax, float2 invVSize)
{
    float2 p = op - 0.5f.xx;
    int2 i0 = int2(floor(p));
    int2 gi = clamp(i0, int2(0, 0), max((sliceMax - int2(1, 1)), int2(0, 0)));
    float2 gUv = (float2(gi) + float2(1.0f, float(yOffset) + 1.0f)) * invVSize;
    float4 gR = voxelMap.GatherRed(_voxelMap_sampler, gUv) * 255.0f;
    float maxR = max(max(gR.x, gR.y), max(gR.z, gR.w));
    bool _4362 = maxR < 0.5f;
    bool _4373;
    if (!_4362)
    {
        _4373 = (maxR - 14.8999996185302734375f) < (kMin - pad);
    }
    else
    {
        _4373 = _4362;
    }
    if (_4373)
    {
        return 0.0f;
    }
    float4 gG = 0.0f.xxxx;
    bool _4383 = (kMin - pad) < (-15.0f);
    bool _4403;
    if (!_4383)
    {
        float4 param = floor(gR + 0.5f.xxxx) - 16.0f.xxxx;
        float param_1 = kMin - pad;
        float param_2 = kMin + kTop;
        _4403 = hullNeedsFraction(param, param_1, param_2);
    }
    else
    {
        _4403 = _4383;
    }
    if (_4403)
    {
        gG = voxelMap.GatherGreen(_voxelMap_sampler, gUv) * 255.0f;
    }
    float4 fCode = (floor(gR + 0.5f.xxxx) * 256.0f) + floor(gG + 0.5f.xxxx);
    float maxFrontCode = max(max(fCode.x, fCode.y), max(fCode.z, fCode.w));
    if (maxFrontCode < ((((kMin - pad) + 16.0f) * 256.0f) - 1.0f))
    {
        return 0.0f;
    }
    float4 gB = voxelMap.GatherBlue(_voxelMap_sampler, gUv) * 255.0f;
    float4 gap = max(max(0.5f.xxxx - gR, (kMin - pad).xxxx - (gR - 14.8999996185302734375f.xxxx)), (gB - 16.1000003814697265625f.xxxx) - (kMax + pad).xxxx);
    if (min(min(gap.x, gap.y), min(gap.z, gap.w)) > 0.0f)
    {
        return 0.0f;
    }
    float2 f = clamp(p - float2(gi), 0.0f.xx, 1.0f.xx);
    float4 gA = 0.0f.xxxx;
    float4 param_3 = floor(gB + 0.5f.xxxx) - 16.0f.xxxx;
    float param_4 = kMax - kTop;
    float param_5 = kMax + pad;
    if (hullNeedsFraction(param_3, param_4, param_5))
    {
        gA = voxelMap.GatherAlpha(_voxelMap_sampler, gUv) * 255.0f;
    }
    float4 bCode = (floor(gB + 0.5f.xxxx) * 256.0f) + floor(gA + 0.5f.xxxx);
    float4 fk = (fCode * 0.00390625f) - 16.0f.xxxx;
    float4 bk = (bCode * 0.00390625f) - 16.0f.xxxx;
    float4 nz = step(0.5f.xxxx, fCode);
    float4 vv = (nz * smoothstep((-pad).xxxx, kTop.xxxx, fk - kMin.xxxx)) * smoothstep((-pad).xxxx, kTop.xxxx, kMax.xxxx - bk);
    return lerp(lerp(vv.w, vv.z, f.x), lerp(vv.x, vv.y, f.x), f.y);
}

float evalHullInterval3D(float3 qSub, float3 halfStepQ, float pad, float kTop, int2 oSize, int halfH, float topMarginHalf, int2 sliceMax, float2 lotSz, float2 invVSize)
{
    float2 op0 = float2(((qSub.x - qSub.y) + lotSz.x) * 16.0f, (((qSub.x + qSub.y) * 8.0f) - (qSub.z * 20.0f)) + topMarginHalf);
    bool _4611 = any(bool2(op0.x < 0.0f.xx.x, op0.y < 0.0f.xx.y));
    bool _4621;
    if (!_4611)
    {
        _4621 = op0.x >= float(oSize.x);
    }
    else
    {
        _4621 = _4611;
    }
    bool _4630;
    if (!_4621)
    {
        _4630 = op0.y >= float(halfH);
    }
    else
    {
        _4630 = _4621;
    }
    if (_4630)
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
    bool _4718 = any(bool2(op1.x < 0.0f.xx.x, op1.y < 0.0f.xx.y));
    bool _4728;
    if (!_4718)
    {
        _4728 = op1.x >= float(oSize.x);
    }
    else
    {
        _4728 = _4718;
    }
    bool _4737;
    if (!_4728)
    {
        _4737 = op1.y >= float(halfH);
    }
    else
    {
        _4737 = _4728;
    }
    if (_4737)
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
    float2 _5451 = (-marginPx).xx;
    bool _5453 = any(bool2(op0Mid.x < _5451.x, op0Mid.y < _5451.y));
    bool _5465;
    if (!_5453)
    {
        _5465 = op0Mid.x >= (float(oSize.x) + marginPx);
    }
    else
    {
        _5465 = _5453;
    }
    bool _5476;
    if (!_5465)
    {
        _5476 = op0Mid.y >= (float(halfH) + marginPx);
    }
    else
    {
        _5476 = _5465;
    }
    if (_5476)
    {
        return;
    }
    float3 qBMid = float3(lotSz.y - qMid.y, qMid.x, qMid.z);
    float2 op1Mid = float2(((qBMid.x - qBMid.y) + lotSz.x) * 16.0f, (((qBMid.x + qBMid.y) * 8.0f) - (qBMid.z * 20.0f)) + topMarginHalf);
    float2 _5517 = (-marginPx).xx;
    bool _5519 = any(bool2(op1Mid.x < _5517.x, op1Mid.y < _5517.y));
    bool _5531;
    if (!_5519)
    {
        _5531 = op1Mid.x >= (float(oSize.x) + marginPx);
    }
    else
    {
        _5531 = _5519;
    }
    bool _5542;
    if (!_5531)
    {
        _5542 = op1Mid.y >= (float(halfH) + marginPx);
    }
    else
    {
        _5542 = _5531;
    }
    if (_5542)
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
    float3 _5631[4] = { -offA, -offB, offB, offA };
    float3 offsets[4] = _5631;
    for (int i = 0; i < 4; i++)
    {
        if (laneLit[i] <= 0.006000000052154064178466796875f)
        {
            continue;
        }
        float3 param_10 = qMid + offsets[i];
        float3 param_11 = halfStepQ;
        float param_12 = pad;
        float param_13 = kTop;
        int2 param_14 = oSize;
        int param_15 = halfH;
        float param_16 = topMarginHalf;
        int2 param_17 = sliceMax;
        float2 param_18 = lotSz;
        float2 param_19 = invVSize;
        float occ = evalHullInterval3D(param_10, param_11, param_12, param_13, param_14, param_15, param_16, param_17, param_18, param_19) * distFade;
        float4 _5680 = min(laneLit, (1.0f - occ).xxxx);
        int4 _5683 = i.xxxx;
        bool4 _5684 = bool4(int4(0, 1, 2, 3).x == _5683.x, int4(0, 1, 2, 3).y == _5683.y, int4(0, 1, 2, 3).z == _5683.z, int4(0, 1, 2, 3).w == _5683.w);
        laneLit = float4(_5684.x ? _5680.x : laneLit.x, _5684.y ? _5680.y : laneLit.y, _5684.z ? _5680.z : laneLit.z, _5684.w ? _5680.w : laneLit.w);
    }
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
    bool _5107 = any(bool2(wp.x < 0.5f.xx.x, wp.y < 0.5f.xx.y));
    bool _5117;
    if (!_5107)
    {
        float2 _5114 = wSize - 0.5f.xx;
        _5117 = any(bool2(wp.x >= _5114.x, wp.y >= _5114.y));
    }
    else
    {
        _5117 = _5107;
    }
    if (_5117)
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
    bool _5234 = wpMid.x < (ambient_dynShadowBounds.x - rBound);
    bool _5245;
    if (!_5234)
    {
        _5245 = wpMid.y < (ambient_dynShadowBounds.y - rBound);
    }
    else
    {
        _5245 = _5234;
    }
    bool _5256;
    if (!_5245)
    {
        _5256 = wpMid.x > (ambient_dynShadowBounds.z + rBound);
    }
    else
    {
        _5256 = _5245;
    }
    bool _5267;
    if (!_5256)
    {
        _5267 = wpMid.y > (ambient_dynShadowBounds.w + rBound);
    }
    else
    {
        _5267 = _5256;
    }
    if (_5267)
    {
        return;
    }
    bool _5275 = any(bool2(wpMid.x < (-3.0f).xx.x, wpMid.y < (-3.0f).xx.y));
    bool _5285;
    if (!_5275)
    {
        float2 _5282 = wSize + 3.0f.xx;
        _5285 = any(bool2(wpMid.x >= _5282.x, wpMid.y >= _5282.y));
    }
    else
    {
        _5285 = _5275;
    }
    if (_5285)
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

float2 hiddenAtWorld(float2 wp, float key, float2 wSize, float shellDepth, float frontSoft)
{
    bool _3672 = any(bool2(wp.x < 1.0f.xx.x, wp.y < 1.0f.xx.y));
    bool _3682;
    if (!_3672)
    {
        float2 _3679 = wSize - 1.0f.xx;
        _3682 = any(bool2(wp.x >= _3679.x, wp.y >= _3679.y));
    }
    else
    {
        _3682 = _3672;
    }
    if (_3682)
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
        uint _3922_dummy_parameter;
        float2 wSize = float2(int2(spvTextureSize(worldDepthMap, uint(0), _3922_dummy_parameter)));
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
    bool _3994 = any(bool2(pixel.x < 0.0f.xx.x, pixel.y < 0.0f.xx.y));
    bool _4003;
    if (!_3994)
    {
        _4003 = pixel.x >= ambient_extent.x;
    }
    else
    {
        _4003 = _3994;
    }
    bool _4012;
    if (!_4003)
    {
        _4012 = pixel.y >= ambient_extent.y;
    }
    else
    {
        _4012 = _4003;
    }
    if (_4012)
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

float lampMarch(float3 here, float3 snowOffset, float3 lampLot, float onFlatFloor, float isVertical, float nUp, float2 horizN, bool isFire, float onSim)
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
    float3 simRay = (toReceiver - snowOffset) / dist3D.xxx;
    uint _6842_dummy_parameter;
    float2 gridSize = float2(int2(spvTextureSize(heightMap, uint(0), _6842_dummy_parameter)));
    int2 hMax = int2(gridSize) - int2(1, 1);
    uint _6852_dummy_parameter;
    int2 vSize = int2(spvTextureSize(voxelMap, uint(0), _6852_dummy_parameter));
    bool hasVoxels = vSize.x > 1;
    float2 invVSize = 1.0f.xx / float2(max(vSize, int2(1, 1)));
    uint _6867_dummy_parameter;
    float2 wSize = float2(int2(spvTextureSize(worldDepthMap, uint(0), _6867_dummy_parameter)));
    int _6871;
    if (hasVoxels)
    {
        int2 param = vSize;
        _6871 = voxelAoRows(param);
    }
    else
    {
        _6871 = 1;
    }
    int vAoRows = _6871;
    int vHalfH = ((vSize.x / 2) + 128) + (256 * vAoRows);
    uint _6890_dummy_parameter;
    int columnSize = int2(spvTextureSize(contactMap, uint(0), _6890_dummy_parameter)).x;
    bool hasColBounds = hasVoxels && (columnSize > 1);
    int2 cachedColumn = int2(-1, -1);
    int4 cachedBounds = int4(0, 0, 0, 0);
    float vTopMarginHalf = float(64 + (256 * vAoRows));
    int2 vSliceMax = int2(vSize.x - 1, vHalfH - 1);
    float2 lotSz = max(ambient_drift.zw, 1.0f.xx);
    float2 rayProj = float2(32.0f * (outDir.x - outDir.y), (16.0f * (outDir.x + outDir.y)) - (40.0f * outDir.z));
    float projLen = length(rayProj);
    float2 _6941;
    if (projLen > 0.001000000047497451305389404296875f)
    {
        _6941 = rayProj / projLen.xx;
    }
    else
    {
        _6941 = float2(1.0f, 0.0f);
    }
    float2 rayDirPx = _6941;
    float2 rayPerp = float2(-rayDirPx.y, rayDirPx.x);
    float wScale = max(ambient_shadowView.z, 0.5f);
    float drBase = clamp(1.5f / max(projLen, 20.0f), 0.05200000107288360595703125f, 0.0719999969005584716796875f);
    float spanR = rEnd - rStart;
    float farAccel = max(0.0f, (spanR - (32.0f * drBase)) / 496.0f);
    float signedKeyRate = (outDir.x + outDir.y) + (0.800000011920928955078125f * outDir.z);
    float keyRate = abs(signedKeyRate);
    float keyPerPx = signedKeyRate / max(projLen * wScale, 1.0f);
    float horizLen = length(outDir.xy);
    float2 _7008;
    if (horizLen > 9.9999997473787516355514526367188e-05f)
    {
        _7008 = outDir.xy / horizLen.xx;
    }
    else
    {
        _7008 = float2(1.0f, 0.0f);
    }
    float2 lampAzimuth = _7008;
    float2 _7021;
    if (horizLen > 9.9999997473787516355514526367188e-05f)
    {
        _7021 = (float2(-outDir.y, outDir.x) / horizLen.xx) * 1.4500000476837158203125f;
    }
    else
    {
        _7021 = float2(1.4500000476837158203125f, 0.0f);
    }
    float2 perpTexel = _7021;
    float lightRadiusScenePx = isFire ? 11.0f : 7.0f;
    float2 diskJitter = 0.0f.xx;
    bool3 _7050 = (abs(outDir.z) < 0.920000016689300537109375f).xxx;
    float3 refAxis = float3(_7050.x ? float3(0.0f, 0.0f, 1.0f).x : float3(1.0f, 0.0f, 0.0f).x, _7050.y ? float3(0.0f, 0.0f, 1.0f).y : float3(1.0f, 0.0f, 0.0f).y, _7050.z ? float3(0.0f, 0.0f, 1.0f).z : float3(1.0f, 0.0f, 0.0f).z);
    float3 coneU = normalize(cross(outDir, refAxis));
    float3 coneV = cross(outDir, coneU);
    float4 laneLit = 1.0f.xxxx;
    float2 simLaneLit = 1.0f.xx;
    bool hasSimInLampRay = false;
    bool _7067 = ambient_shadowView.w > 0.5f;
    bool _7075;
    if (_7067)
    {
        _7075 = ambient_dynShadowBounds.x <= ambient_dynShadowBounds.z;
    }
    else
    {
        _7075 = _7067;
    }
    if (_7075)
    {
        float3 param_1 = lampLot;
        float2 wpA = ambient_shadowView.xy + (sceneOf(param_1) * ambient_shadowView.z);
        float3 param_2 = origin;
        float2 wpB = ambient_shadowView.xy + (sceneOf(param_2) * ambient_shadowView.z);
        float padS = (2.599999904632568359375f * wScale) + 4.0f;
        float2 segMin = min(wpA, wpB) - padS.xx;
        float2 segMax = max(wpA, wpB) + padS.xx;
        bool _7123 = segMax.x >= ambient_dynShadowBounds.x;
        bool _7131;
        if (_7123)
        {
            _7131 = segMin.x <= ambient_dynShadowBounds.z;
        }
        else
        {
            _7131 = _7123;
        }
        bool _7139;
        if (_7131)
        {
            _7139 = segMax.y >= ambient_dynShadowBounds.y;
        }
        else
        {
            _7139 = _7131;
        }
        bool _7147;
        if (_7139)
        {
            _7147 = segMin.y <= ambient_dynShadowBounds.w;
        }
        else
        {
            _7147 = _7139;
        }
        hasSimInLampRay = _7147;
    }
    float lampChebRate = max(max(abs(outDir.x), abs(outDir.y)), 9.9999997473787516355514526367188e-05f);
    float r = rStart;
    float solidRun = 0.0f;
    float lit = 1.0f;
    float _7272;
    float _7376;
    float _7677;
    float _7879;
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
        if (hasColBounds && (!hasSimInLampRay))
        {
            float3 qStart = lampLot + (outDir * r);
            float3 param_3 = qStart;
            float3 param_4 = lampLot;
            bool param_5 = isFire;
            bool _7216 = lampSampleMode(param_3, param_4, param_5) == 1;
            bool _7222;
            if (_7216)
            {
                _7222 = qStart.x >= 0.0f;
            }
            else
            {
                _7222 = _7216;
            }
            bool _7228;
            if (_7222)
            {
                _7228 = qStart.y >= 0.0f;
            }
            else
            {
                _7228 = _7222;
            }
            bool _7236;
            if (_7228)
            {
                _7236 = qStart.x < lotSz.x;
            }
            else
            {
                _7236 = _7228;
            }
            bool _7244;
            if (_7236)
            {
                _7244 = qStart.y < lotSz.y;
            }
            else
            {
                _7244 = _7236;
            }
            if (_7244)
            {
                float2 param_6 = qStart.xy;
                int param_7 = columnSize;
                int2 param_8 = voxelCell(param_6, param_7);
                int2 param_9 = cachedColumn;
                int4 param_10 = cachedBounds;
                int4 _7259 = voxelColumn(param_8, param_9, param_10);
                cachedColumn = param_9;
                cachedBounds = param_10;
                int4 column = _7259;
                if (column.x == 0)
                {
                    int dCheb = column.y;
                    if (dCheb >= 2)
                    {
                        _7272 = min(r + max(dr, (float(dCheb - 1) * 0.125f) / lampChebRate), rEnd);
                    }
                    else
                    {
                        _7272 = rNext;
                    }
                    r = _7272;
                    continue;
                }
            }
        }
        float rMid = r + (0.5f * stepLen);
        float3 q = lampLot + (outDir * rMid);
        float3 param_11 = q;
        float3 param_12 = lampLot;
        bool param_13 = isFire;
        int sampleMode = lampSampleMode(param_11, param_12, param_13);
        if (sampleMode != 0)
        {
            float2 texel = (q.xy + ambient_frame.w.xx) * ambient_frame.z;
            bool _7326 = all(bool2(texel.x >= 1.0f.xx.x, texel.y >= 1.0f.xx.y));
            bool _7335;
            if (_7326)
            {
                float2 _7332 = gridSize - 1.0f.xx;
                _7335 = all(bool2(texel.x <= _7332.x, texel.y <= _7332.y));
            }
            else
            {
                _7335 = _7326;
            }
            if (_7335)
            {
                float dToReceiver = max(rEnd - rMid, 0.0f);
                float coneFrac = clamp(dToReceiver / max(dist3D, 0.3499999940395355224609375f), 0.0f, 1.0f);
                float spreadPx = clamp(0.319999992847442626953125f + (lightRadiusScenePx * coneFrac), 0.319999992847442626953125f, 4.400000095367431640625f) * wScale;
                float sourceFade = smoothstep(0.0f, 0.180000007152557373046875f, rMid - rStart);
                if (!isFire)
                {
                    float radial = length(q.xy - lampLot.xy);
                    if (sampleMode == 1)
                    {
                        _7376 = smoothstep(0.4199999868869781494140625f, 0.7200000286102294921875f, radial);
                    }
                    else
                    {
                        _7376 = (1.0f - smoothstep(0.2599999904632568359375f, 0.4199999868869781494140625f, radial)) * smoothstep(0.5f, 0.680000007152557373046875f, lampLot.z - q.z);
                    }
                    sourceFade *= _7376;
                }
                float receiverFade = smoothstep(0.0f, max(0.1599999964237213134765625f, stepLen * 1.5f), rEnd - rMid);
                float fade = sourceFade * receiverFade;
                if (hasVoxels)
                {
                    float3 dQ = outDir * stepLen;
                    float halfDz = 0.5f * abs(dQ.z);
                    float rTiles = clamp(0.0170000009238719940185546875f + ((isFire ? 0.17499999701976776123046875f : 0.125f) * coneFrac), 0.0170000009238719940185546875f, 0.194999992847442626953125f);
                    float pad = 0.2199999988079071044921875f + (1.0499999523162841796875f * rTiles);
                    float kTop = 0.0599999986588954925537109375f + (0.37999999523162841796875f * rTiles);
                    if (sampleMode == 1)
                    {
                        bool _7446 = !hasColBounds;
                        bool _7474;
                        if (!_7446)
                        {
                            float2 param_14 = q.xy;
                            float param_15 = q.z - halfDz;
                            float param_16 = q.z + halfDz;
                            int param_17 = columnSize;
                            float2 param_18 = lotSz;
                            int2 param_19 = cachedColumn;
                            int4 param_20 = cachedBounds;
                            bool _7471 = voxelColumnOverlap(param_14, param_15, param_16, param_17, param_18, param_19, param_20);
                            cachedColumn = param_19;
                            cachedBounds = param_20;
                            _7474 = _7471;
                        }
                        else
                        {
                            _7474 = _7446;
                        }
                        if (_7474)
                        {
                            float3 param_21 = q;
                            float3 param_22 = dQ;
                            float3 param_23 = coneU;
                            float3 param_24 = coneV;
                            float param_25 = rTiles;
                            float param_26 = pad;
                            float param_27 = kTop;
                            float param_28 = fade;
                            int2 param_29 = vSize;
                            int param_30 = vHalfH;
                            float param_31 = vTopMarginHalf;
                            int2 param_32 = vSliceMax;
                            float2 param_33 = lotSz;
                            float2 param_34 = invVSize;
                            float4 param_35 = laneLit;
                            stepHullCone4(param_21, param_22, param_23, param_24, param_25, param_26, param_27, param_28, param_29, param_30, param_31, param_32, param_33, param_34, param_35);
                            laneLit = param_35;
                        }
                    }
                    else
                    {
                        float3 qA = float3(lampLot.xy + (lampAzimuth * 0.4199999868869781494140625f), q.z);
                        float3 qB = float3(lampLot.xy - (lampAzimuth * 0.4199999868869781494140625f), q.z);
                        bool _7533 = !hasColBounds;
                        bool _7588;
                        if (!_7533)
                        {
                            float2 param_36 = qA.xy;
                            float param_37 = q.z - halfDz;
                            float param_38 = q.z + halfDz;
                            int param_39 = columnSize;
                            float2 param_40 = lotSz;
                            int2 param_41 = cachedColumn;
                            int4 param_42 = cachedBounds;
                            bool _7558 = voxelColumnOverlap(param_36, param_37, param_38, param_39, param_40, param_41, param_42);
                            cachedColumn = param_41;
                            cachedBounds = param_42;
                            bool _7587;
                            if (_7558)
                            {
                                float2 param_43 = qB.xy;
                                float param_44 = q.z - halfDz;
                                float param_45 = q.z + halfDz;
                                int param_46 = columnSize;
                                float2 param_47 = lotSz;
                                int2 param_48 = cachedColumn;
                                int4 param_49 = cachedBounds;
                                bool _7584 = voxelColumnOverlap(param_43, param_44, param_45, param_46, param_47, param_48, param_49);
                                cachedColumn = param_48;
                                cachedBounds = param_49;
                                _7587 = _7584;
                            }
                            else
                            {
                                _7587 = _7558;
                            }
                            _7588 = _7587;
                        }
                        else
                        {
                            _7588 = _7533;
                        }
                        if (_7588)
                        {
                            float4 litA = laneLit;
                            float4 litB = laneLit;
                            float3 param_50 = qA;
                            float3 param_51 = dQ;
                            float3 param_52 = coneU;
                            float3 param_53 = coneV;
                            float param_54 = rTiles;
                            float param_55 = pad;
                            float param_56 = kTop;
                            float param_57 = fade;
                            int2 param_58 = vSize;
                            int param_59 = vHalfH;
                            float param_60 = vTopMarginHalf;
                            int2 param_61 = vSliceMax;
                            float2 param_62 = lotSz;
                            float2 param_63 = invVSize;
                            float4 param_64 = litA;
                            stepHullCone4(param_50, param_51, param_52, param_53, param_54, param_55, param_56, param_57, param_58, param_59, param_60, param_61, param_62, param_63, param_64);
                            litA = param_64;
                            if (any(bool4(litA.x < laneLit.x, litA.y < laneLit.y, litA.z < laneLit.z, litA.w < laneLit.w)))
                            {
                                float3 param_65 = qB;
                                float3 param_66 = dQ;
                                float3 param_67 = coneU;
                                float3 param_68 = coneV;
                                float param_69 = rTiles;
                                float param_70 = pad;
                                float param_71 = kTop;
                                float param_72 = fade;
                                int2 param_73 = vSize;
                                int param_74 = vHalfH;
                                float param_75 = vTopMarginHalf;
                                int2 param_76 = vSliceMax;
                                float2 param_77 = lotSz;
                                float2 param_78 = invVSize;
                                float4 param_79 = litB;
                                stepHullCone4(param_65, param_66, param_67, param_68, param_69, param_70, param_71, param_72, param_73, param_74, param_75, param_76, param_77, param_78, param_79);
                                litB = param_79;
                                laneLit = max(litA, litB);
                            }
                        }
                    }
                    if (hasSimInLampRay && (sampleMode == 1))
                    {
                        if (onSim > 0.5f)
                        {
                            _7677 = smoothstep(0.4000000059604644775390625f, 0.64999997615814208984375f, dToReceiver);
                        }
                        else
                        {
                            _7677 = 1.0f;
                        }
                        float simLampGuard = _7677;
                        if (simLampGuard > 0.00999999977648258209228515625f)
                        {
                            float rSimPx = clamp(0.3499999940395355224609375f + ((isFire ? 2.400000095367431640625f : 1.75f) * coneFrac), 0.3499999940395355224609375f, 2.400000095367431640625f) * wScale;
                            float3 param_80 = lampLot + (simRay * rMid);
                            float3 param_81 = simRay * stepLen;
                            float param_82 = 0.180000007152557373046875f;
                            float param_83 = rSimPx;
                            float2 param_84 = rayPerp;
                            float param_85 = (((onFlatFloor > 0.5f) && (onSim < 0.5f)) ? sourceFade : fade) * simLampGuard;
                            float2 param_86 = wSize;
                            float2 param_87 = simLaneLit;
                            stepSimCone2(param_80, param_81, param_82, param_83, param_84, param_85, param_86, param_87);
                            simLaneLit = param_87;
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
                    bool _7760 = sampleMode == 1;
                    bool _7768;
                    if (_7760)
                    {
                        _7768 = (onSim < 0.5f) || (dToReceiver > 0.449999988079071044921875f);
                    }
                    else
                    {
                        _7768 = _7760;
                    }
                    if (_7768)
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
                                _7879 = solidRun + stepLen;
                            }
                            else
                            {
                                _7879 = max(0.0f, solidRun - (2.0f * stepLen));
                            }
                            solidRun = _7879;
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
                        float3 param_88 = q;
                        float param_89 = spreadPx;
                        float2 param_90 = rayPerp;
                        float2 param_91 = rayDirPx;
                        float param_92 = keyPerPx;
                        float param_93 = shellDepth;
                        float param_94 = frontSoft;
                        float2 param_95 = diskJitter;
                        float2 seen = hiddenAtSoft(param_88, param_89, param_90, param_91, param_92, param_93, param_94, param_95);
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

float3 lampTint(LampShade s)
{
    float3 _8202;
    if (s.isFire)
    {
        _8202 = lerp(float3(1.0f, 0.23999999463558197021484375f, 0.02999999932944774627685546875f), float3(1.0f, 0.4199999868869781494140625f, 0.07999999821186065673828125f), s.flicker01.xxx);
    }
    else
    {
        _8202 = lerp(float3(1.10000002384185791015625f, 0.959999978542327880859375f, 0.7799999713897705078125f), float3(1.0f, 0.819999992847442626953125f, 0.579999983310699462890625f), smoothstep(0.0500000007450580596923828125f, 0.4799999892711639404296875f, s.normD).xxx);
    }
    return _8202;
}

void addLamp(int index, float2 pixel, float3 hereSurf, float3 snowOffset, float3 pLamp, float3 lampNormal, float2 horizN, float onFlatFloor, float isVertical, float nUp, float onDynamicSim, float roofCalm, float inside)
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
        float _8256;
        if (s.isFire)
        {
            _8256 = fireGainEst;
        }
        else
        {
            _8256 = ambient_lamp.z;
        }
        if ((s.raw * _8256) < 0.0005000000237487256526947021484375f)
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
    float side = 1.0f;
    if (ambient_sunLot.w > 0.0f)
    {
        bool _8296 = roofCalm > 0.20000000298023223876953125f;
        bool _8311;
        if (!_8296)
        {
            bool _8301 = inside < 0.25f;
            bool _8310;
            if (_8301)
            {
                _8310 = hereSurf.z > (lampLot.z + 1.0f);
            }
            else
            {
                _8310 = _8301;
            }
            _8311 = _8310;
        }
        else
        {
            _8311 = _8296;
        }
        bool _8318;
        if (_8311)
        {
            float3 param_8 = lampLot;
            _8318 = indoors(param_8) > 0.25f;
        }
        else
        {
            _8318 = _8311;
        }
        if (_8318)
        {
            return;
        }
        float3 param_9 = hereSurf;
        float3 param_10 = lampLot;
        float param_11 = onFlatFloor;
        side = lampFloorVis(param_9, param_10, param_11);
        if (side <= 0.00999999977648258209228515625f)
        {
            return;
        }
        float3 param_12 = hereSurf;
        float3 param_13 = lampLot;
        float param_14 = onFlatFloor;
        float2 param_15 = horizN;
        side *= lampWallVis(param_12, param_13, param_14, param_15);
        if (side <= 0.00999999977648258209228515625f)
        {
            return;
        }
    }
    float contrib = s.raw * side;
    bool3 _8359 = s.isFire.xxx;
    roomGlow += (float3(_8359.x ? float3(1.0f, 0.3400000035762786865234375f, 0.0500000007450580596923828125f).x : float3(1.0f, 0.819999992847442626953125f, 0.579999983310699462890625f).x, _8359.y ? float3(1.0f, 0.3400000035762786865234375f, 0.0500000007450580596923828125f).y : float3(1.0f, 0.819999992847442626953125f, 0.579999983310699462890625f).y, _8359.z ? float3(1.0f, 0.3400000035762786865234375f, 0.0500000007450580596923828125f).z : float3(1.0f, 0.819999992847442626953125f, 0.579999983310699462890625f).z) * ((((abs(s.lamp.w) * s.win) * s.win) * side) * smoothstep(0.00120000005699694156646728515625f, 0.008000000379979610443115234375f, contrib)));
    if (contrib < 0.00120000005699694156646728515625f)
    {
        return;
    }
    float fade = smoothstep(0.00120000005699694156646728515625f, 0.0035000001080334186553955078125f, contrib);
    maxNearBulb = max(maxNearBulb, s.nearBulb * clamp(((abs(s.lamp.w) * s.falloff) * fade) * side, 0.0f, 1.0f));
    float2 clearN = lerp(horizN, 0.0f.xx, onDynamicSim.xx);
    float3 param_16 = hereSurf;
    float3 param_17 = snowOffset;
    float3 param_18 = lampLot;
    float param_19 = onFlatFloor;
    float param_20 = isVertical;
    float param_21 = nUp;
    float2 param_22 = clearN;
    bool param_23 = s.isFire;
    float param_24 = onDynamicSim;
    float open = side * lampMarch(param_16, param_17, param_18, param_19, param_20, param_21, param_22, param_23, param_24);
    LampShade param_25 = s;
    float3 colour = lampTint(param_25) * ((s.raw * fade) * open);
    if (s.isFire)
    {
        fireLight += colour;
    }
    else
    {
        lampLight += colour;
    }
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
    float _8469;
    if (ambient_extent.w > 0.5f)
    {
        _8469 = ambient_extent.w;
    }
    else
    {
        _8469 = 1.0f;
    }
    float2 param = float2(texel);
    float param_1 = _8469;
    float2 at = termPixel(param, param_1);
    float4 scene = sceneColorMap.Load(int3(clamp(int2(floor(at)), int2(0, 0), max((int2(ambient_extent.xy) - int2(1, 1)), int2(0, 0))), 0));
    if (scene.w > 0.0199999995529651641845703125f)
    {
        layers.x = scene.xyz.x;
        layers.y = scene.xyz.y;
        layers.z = scene.xyz.z;
    }
    uint _8513_dummy_parameter;
    float _8516;
    if (int2(spvTextureSize(objectAoMap, uint(0), _8513_dummy_parameter)).x > 1)
    {
        _8516 = 0.5f * objectAoMap.Load(int3(texel, 0)).x;
    }
    else
    {
        _8516 = 0.5f;
    }
    layers.w = _8516;
    bool _8530 = ambient_lamp.x < 0.5f;
    bool _8537;
    if (!_8530)
    {
        _8537 = ambient_lamp.z <= 0.001000000047497451305389404296875f;
    }
    else
    {
        _8537 = _8530;
    }
    if (_8537)
    {
        return;
    }
    float _8545;
    if (ambient_extent.w > 0.5f)
    {
        _8545 = ambient_extent.w;
    }
    else
    {
        _8545 = 1.0f;
    }
    float ambScale = _8545;
    float2 param_2 = floor(gl_FragCoord.xy);
    float param_3 = ambScale;
    float2 rawPx = termPixel(param_2, param_3);
    bool _8566 = rawPx.x >= (ambient_extent.x + ambScale);
    bool _8577;
    if (!_8566)
    {
        _8577 = rawPx.y >= (ambient_extent.y + ambScale);
    }
    else
    {
        _8577 = _8566;
    }
    if (_8577)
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
    bool _8618 = ambient_drift.y <= 0.0f;
    bool _8627;
    if (_8618)
    {
        uint _8624_dummy_parameter;
        _8627 = int2(spvTextureSize(seasonalSurface, uint(0), _8624_dummy_parameter)).x > 1;
    }
    else
    {
        _8627 = _8618;
    }
    float4 _8628;
    if (_8627)
    {
        _8628 = seasonalSurface.Load(int3(fullPx, 0));
    }
    else
    {
        _8628 = 0.0f.xxxx;
    }
    float4 lift = _8628;
    bool onSnow = lift.z > 0.5f;
    float4 built = builtSurfaceMap.Load(int3(fullPx, 0));
    int kind = int((built.w * 4.0f) + 0.5f);
    int2 param_5 = fullPx;
    int2 param_6 = limitPx;
    int param_7 = kind;
    bool param_8 = onSnow;
    float4 param_9 = centre;
    float _8664 = receiverDepth(param_5, param_6, param_7, param_8, param_9);
    centre = param_9;
    float closedCentreDepth = _8664;
    int builtKind = ((centre.w < 0.25f) && (!onSnow)) ? kind : 0;
    float3 p = centre.xyz;
    float3 pSmooth = p;
    bool hasVertGrad = true;
    bool _8684 = centre.w < 0.25f;
    bool _8693;
    if (_8684)
    {
        uint _8690_dummy_parameter;
        _8693 = int2(spvTextureSize(simMaskMap, uint(0), _8690_dummy_parameter)).x > 1;
    }
    else
    {
        _8693 = _8684;
    }
    float4 _8694;
    if (_8693)
    {
        _8694 = simMaskMap.Load(int3(fullPx, 0));
    }
    else
    {
        _8694 = 0.0f.xxxx;
    }
    float4 sim = _8694;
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
            float _8759;
            if (isSprite)
            {
                _8759 = clamp(2.599999904632568359375f * scale, max(2.599999904632568359375f, ambScale * 1.35000002384185791015625f), max(5.5f, 2.599999904632568359375f * scale));
            }
            else
            {
                _8759 = clamp(1.75f * scale, max(1.75f, ambScale), max(4.0f, 1.75f * scale));
            }
            float _step = _8759;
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
            bool _8833 = leftP.w < 0.75f;
            bool _8841;
            if (_8833)
            {
                _8841 = (leftP.w < 0.25f) == isSprite;
            }
            else
            {
                _8841 = _8833;
            }
            bool _8852;
            if (_8841)
            {
                _8852 = abs(p.z - left.z) < maxCont;
            }
            else
            {
                _8852 = _8841;
            }
            bool lOk = _8852;
            bool _8856 = rightP.w < 0.75f;
            bool _8864;
            if (_8856)
            {
                _8864 = (rightP.w < 0.25f) == isSprite;
            }
            else
            {
                _8864 = _8856;
            }
            bool _8875;
            if (_8864)
            {
                _8875 = abs(right.z - p.z) < maxCont;
            }
            else
            {
                _8875 = _8864;
            }
            bool rOk = _8875;
            bool _8879 = upP.w < 0.75f;
            bool _8887;
            if (_8879)
            {
                _8887 = (upP.w < 0.25f) == isSprite;
            }
            else
            {
                _8887 = _8879;
            }
            bool _8898;
            if (_8887)
            {
                _8898 = abs(p.z - up.z) < maxCont;
            }
            else
            {
                _8898 = _8887;
            }
            bool uOk = _8898;
            bool _8902 = downP.w < 0.75f;
            bool _8910;
            if (_8902)
            {
                _8910 = (downP.w < 0.25f) == isSprite;
            }
            else
            {
                _8910 = _8902;
            }
            bool _8921;
            if (_8910)
            {
                _8921 = abs(down.z - p.z) < maxCont;
            }
            else
            {
                _8921 = _8910;
            }
            bool dOk = _8921;
            float creaseTol = max(2.2000000476837158203125f, (0.550000011920928955078125f * _step) / max(scale, 0.25f));
            float dLx = p.z - left.z;
            float dRx = right.z - p.z;
            float dUy = p.z - up.z;
            float dDy = down.z - p.z;
            bool _8957 = lOk && rOk;
            bool _8966;
            if (_8957)
            {
                _8966 = abs(dRx - dLx) < creaseTol;
            }
            else
            {
                _8966 = _8957;
            }
            bool _8974;
            if (_8966)
            {
                _8974 = (dRx * dLx) >= (-0.0500000007450580596923828125f);
            }
            else
            {
                _8974 = _8966;
            }
            bool xSmooth = _8974;
            bool _8978 = uOk && dOk;
            bool _8987;
            if (_8978)
            {
                _8987 = abs(dDy - dUy) < creaseTol;
            }
            else
            {
                _8987 = _8978;
            }
            bool _8994;
            if (_8987)
            {
                _8994 = (dDy * dUy) >= (-0.0500000007450580596923828125f);
            }
            else
            {
                _8994 = _8987;
            }
            bool ySmooth = _8994;
            float dxSpan = _step;
            float dySpan = _step;
            float3 _9001;
            if (xSmooth)
            {
                _9001 = (right - left) * 0.5f;
            }
            else
            {
                float3 _9010;
                if (lOk)
                {
                    _9010 = p - left;
                }
                else
                {
                    float3 _9018;
                    if (rOk)
                    {
                        _9018 = right - p;
                    }
                    else
                    {
                        _9018 = float3(_step / max(scale, 0.25f), 0.0f, 0.0f);
                    }
                    _9010 = _9018;
                }
                _9001 = _9010;
            }
            float3 dx = _9001;
            float3 _9035;
            if (ySmooth)
            {
                _9035 = (down - up) * 0.5f;
            }
            else
            {
                float3 _9044;
                if (uOk)
                {
                    _9044 = p - up;
                }
                else
                {
                    float3 _9052;
                    if (dOk)
                    {
                        _9052 = down - p;
                    }
                    else
                    {
                        _9052 = float3(0.0f, _step / max(scale, 0.25f), 0.0f);
                    }
                    _9044 = _9052;
                }
                _9035 = _9044;
            }
            float3 dy = _9035;
            float fineStep = max(1.0f, ambScale);
            bool _9074 = (!lOk) && (!rOk);
            bool _9081;
            if (_9074)
            {
                _9081 = _step > (fineStep + 0.5f);
            }
            else
            {
                _9081 = _9074;
            }
            if (_9081)
            {
                float fineMaxCont = max(1.7999999523162841796875f, (1.35000002384185791015625f * fineStep) / max(scale, 0.25f));
                float2 param_15 = pixel - float2(fineStep, 0.0f);
                float4 lfP = positionAt(param_15);
                float2 param_16 = pixel + float2(fineStep, 0.0f);
                float4 rfP = positionAt(param_16);
                bool _9109 = lfP.w < 0.75f;
                bool _9117;
                if (_9109)
                {
                    _9117 = (lfP.w < 0.25f) == isSprite;
                }
                else
                {
                    _9117 = _9109;
                }
                bool _9128;
                if (_9117)
                {
                    _9128 = abs(p.z - lfP.z) < fineMaxCont;
                }
                else
                {
                    _9128 = _9117;
                }
                bool lfOk = _9128;
                bool _9132 = rfP.w < 0.75f;
                bool _9140;
                if (_9132)
                {
                    _9140 = (rfP.w < 0.25f) == isSprite;
                }
                else
                {
                    _9140 = _9132;
                }
                bool _9151;
                if (_9140)
                {
                    _9151 = abs(rfP.z - p.z) < fineMaxCont;
                }
                else
                {
                    _9151 = _9140;
                }
                bool rfOk = _9151;
                if (lfOk || rfOk)
                {
                    dxSpan = fineStep;
                    float3 _9161;
                    if (lfOk && rfOk)
                    {
                        _9161 = (rfP.xyz - lfP.xyz) * 0.5f;
                    }
                    else
                    {
                        float3 _9172;
                        if (lfOk)
                        {
                            _9172 = p - lfP.xyz;
                        }
                        else
                        {
                            _9172 = rfP.xyz - p;
                        }
                        _9161 = _9172;
                    }
                    dx = _9161;
                }
            }
            hasVertGrad = uOk || dOk;
            bool _9193 = (!uOk) && (!dOk);
            bool _9200;
            if (_9193)
            {
                _9200 = _step > (fineStep + 0.5f);
            }
            else
            {
                _9200 = _9193;
            }
            if (_9200)
            {
                float fineMaxCont_1 = max(1.7999999523162841796875f, (1.35000002384185791015625f * fineStep) / max(scale, 0.25f));
                float2 param_17 = pixel - float2(0.0f, fineStep);
                float4 ufP = positionAt(param_17);
                float2 param_18 = pixel + float2(0.0f, fineStep);
                float4 dfP = positionAt(param_18);
                bool _9227 = ufP.w < 0.75f;
                bool _9235;
                if (_9227)
                {
                    _9235 = (ufP.w < 0.25f) == isSprite;
                }
                else
                {
                    _9235 = _9227;
                }
                bool _9246;
                if (_9235)
                {
                    _9246 = abs(p.z - ufP.z) < fineMaxCont_1;
                }
                else
                {
                    _9246 = _9235;
                }
                bool ufOk = _9246;
                bool _9250 = dfP.w < 0.75f;
                bool _9258;
                if (_9250)
                {
                    _9258 = (dfP.w < 0.25f) == isSprite;
                }
                else
                {
                    _9258 = _9250;
                }
                bool _9269;
                if (_9258)
                {
                    _9269 = abs(dfP.z - p.z) < fineMaxCont_1;
                }
                else
                {
                    _9269 = _9258;
                }
                bool dfOk = _9269;
                hasVertGrad = ufOk || dfOk;
                if (hasVertGrad)
                {
                    dySpan = fineStep;
                    float3 _9280;
                    if (ufOk && dfOk)
                    {
                        _9280 = (dfP.xyz - ufP.xyz) * 0.5f;
                    }
                    else
                    {
                        float3 _9291;
                        if (ufOk)
                        {
                            _9291 = p - ufP.xyz;
                        }
                        else
                        {
                            _9291 = dfP.xyz - p;
                        }
                        _9280 = _9291;
                    }
                    dy = _9280;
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
                bool _9367;
                if (lOk)
                {
                    _9367 = l2P.w < 0.25f;
                }
                else
                {
                    _9367 = lOk;
                }
                bool _9378;
                if (_9367)
                {
                    _9378 = abs(left.z - l2.z) < maxCont;
                }
                else
                {
                    _9378 = _9367;
                }
                bool _9389;
                if (_9378)
                {
                    _9389 = abs(p.z - l2.z) < maxCont2;
                }
                else
                {
                    _9389 = _9378;
                }
                bool _9406;
                if (_9389)
                {
                    _9406 = abs((p.z - left.z) - (left.z - l2.z)) < creaseTol;
                }
                else
                {
                    _9406 = _9389;
                }
                bool l2Ok = _9406;
                bool _9414;
                if (rOk)
                {
                    _9414 = r2P.w < 0.25f;
                }
                else
                {
                    _9414 = rOk;
                }
                bool _9425;
                if (_9414)
                {
                    _9425 = abs(r2.z - right.z) < maxCont;
                }
                else
                {
                    _9425 = _9414;
                }
                bool _9436;
                if (_9425)
                {
                    _9436 = abs(r2.z - p.z) < maxCont2;
                }
                else
                {
                    _9436 = _9425;
                }
                bool _9453;
                if (_9436)
                {
                    _9453 = abs((r2.z - right.z) - (right.z - p.z)) < creaseTol;
                }
                else
                {
                    _9453 = _9436;
                }
                bool r2Ok = _9453;
                bool _9461;
                if (uOk)
                {
                    _9461 = u2P.w < 0.25f;
                }
                else
                {
                    _9461 = uOk;
                }
                bool _9472;
                if (_9461)
                {
                    _9472 = abs(up.z - u2.z) < maxCont;
                }
                else
                {
                    _9472 = _9461;
                }
                bool _9483;
                if (_9472)
                {
                    _9483 = abs(p.z - u2.z) < maxCont2;
                }
                else
                {
                    _9483 = _9472;
                }
                bool _9500;
                if (_9483)
                {
                    _9500 = abs((p.z - up.z) - (up.z - u2.z)) < creaseTol;
                }
                else
                {
                    _9500 = _9483;
                }
                bool u2Ok = _9500;
                bool _9508;
                if (dOk)
                {
                    _9508 = d2P.w < 0.25f;
                }
                else
                {
                    _9508 = dOk;
                }
                bool _9519;
                if (_9508)
                {
                    _9519 = abs(d2.z - down.z) < maxCont;
                }
                else
                {
                    _9519 = _9508;
                }
                bool _9530;
                if (_9519)
                {
                    _9530 = abs(d2.z - p.z) < maxCont2;
                }
                else
                {
                    _9530 = _9519;
                }
                bool _9547;
                if (_9530)
                {
                    _9547 = abs((d2.z - down.z) - (down.z - p.z)) < creaseTol;
                }
                else
                {
                    _9547 = _9530;
                }
                bool d2Ok = _9547;
                if ((xSmooth && l2Ok) && r2Ok)
                {
                    dx = (r2 - l2) * 0.25f;
                }
                else
                {
                    if (((!xSmooth) && lOk) && rOk)
                    {
                        float _9570;
                        if (l2Ok)
                        {
                            _9570 = abs((p.z - left.z) - (left.z - l2.z));
                        }
                        else
                        {
                            _9570 = 10000.0f;
                        }
                        float errL = _9570;
                        float _9590;
                        if (r2Ok)
                        {
                            _9590 = abs((r2.z - right.z) - (right.z - p.z));
                        }
                        else
                        {
                            _9590 = 10000.0f;
                        }
                        float errR = _9590;
                        float3 _9610;
                        if (errR < errL)
                        {
                            float3 _9614;
                            if (r2Ok)
                            {
                                _9614 = (r2 - p) * 0.5f;
                            }
                            else
                            {
                                _9614 = right - p;
                            }
                            _9610 = _9614;
                        }
                        else
                        {
                            float3 _9628;
                            if (l2Ok)
                            {
                                _9628 = (p - l2) * 0.5f;
                            }
                            else
                            {
                                _9628 = p - left;
                            }
                            _9610 = _9628;
                        }
                        dx = _9610;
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
                        float _9663;
                        if (u2Ok)
                        {
                            _9663 = abs((p.z - up.z) - (up.z - u2.z));
                        }
                        else
                        {
                            _9663 = 10000.0f;
                        }
                        float errU = _9663;
                        float _9682;
                        if (d2Ok)
                        {
                            _9682 = abs((d2.z - down.z) - (down.z - p.z));
                        }
                        else
                        {
                            _9682 = 10000.0f;
                        }
                        float errD = _9682;
                        float3 _9702;
                        if (errD < errU)
                        {
                            float3 _9706;
                            if (d2Ok)
                            {
                                _9706 = (d2 - p) * 0.5f;
                            }
                            else
                            {
                                _9706 = down - p;
                            }
                            _9702 = _9706;
                        }
                        else
                        {
                            float3 _9720;
                            if (u2Ok)
                            {
                                _9720 = (p - u2) * 0.5f;
                            }
                            else
                            {
                                _9720 = p - up;
                            }
                            _9702 = _9720;
                        }
                        dy = _9702;
                    }
                }
                float zSum = p.z * 2.0f;
                float zW = 2.0f;
                bool _9745;
                if (lOk)
                {
                    _9745 = xSmooth || (!rOk);
                }
                else
                {
                    _9745 = lOk;
                }
                bool _9755;
                if (_9745)
                {
                    _9755 = abs(left.z - p.z) < 2.2000000476837158203125f;
                }
                else
                {
                    _9755 = _9745;
                }
                if (_9755)
                {
                    zSum += left.z;
                    zW += 1.0f;
                }
                bool _9771;
                if (rOk)
                {
                    _9771 = xSmooth || (!lOk);
                }
                else
                {
                    _9771 = rOk;
                }
                bool _9781;
                if (_9771)
                {
                    _9781 = abs(right.z - p.z) < 2.2000000476837158203125f;
                }
                else
                {
                    _9781 = _9771;
                }
                if (_9781)
                {
                    zSum += right.z;
                    zW += 1.0f;
                }
                bool _9797;
                if (uOk)
                {
                    _9797 = ySmooth || (!dOk);
                }
                else
                {
                    _9797 = uOk;
                }
                bool _9807;
                if (_9797)
                {
                    _9807 = abs(up.z - p.z) < 2.2000000476837158203125f;
                }
                else
                {
                    _9807 = _9797;
                }
                if (_9807)
                {
                    zSum += up.z;
                    zW += 1.0f;
                }
                bool _9823;
                if (dOk)
                {
                    _9823 = ySmooth || (!uOk);
                }
                else
                {
                    _9823 = dOk;
                }
                bool _9833;
                if (_9823)
                {
                    _9833 = abs(down.z - p.z) < 2.2000000476837158203125f;
                }
                else
                {
                    _9833 = _9823;
                }
                if (_9833)
                {
                    zSum += down.z;
                    zW += 1.0f;
                }
                bool _9844 = xSmooth && l2Ok;
                bool _9855;
                if (_9844)
                {
                    _9855 = abs(l2.z - p.z) < 3.0799999237060546875f;
                }
                else
                {
                    _9855 = _9844;
                }
                if (_9855)
                {
                    zSum += (l2.z * 0.5f);
                    zW += 0.5f;
                }
                bool _9867 = xSmooth && r2Ok;
                bool _9877;
                if (_9867)
                {
                    _9877 = abs(r2.z - p.z) < 3.0799999237060546875f;
                }
                else
                {
                    _9877 = _9867;
                }
                if (_9877)
                {
                    zSum += (r2.z * 0.5f);
                    zW += 0.5f;
                }
                bool _9889 = ySmooth && u2Ok;
                bool _9899;
                if (_9889)
                {
                    _9899 = abs(u2.z - p.z) < 3.0799999237060546875f;
                }
                else
                {
                    _9899 = _9889;
                }
                if (_9899)
                {
                    zSum += (u2.z * 0.5f);
                    zW += 0.5f;
                }
                bool _9911 = ySmooth && d2Ok;
                bool _9921;
                if (_9911)
                {
                    _9921 = abs(d2.z - p.z) < 3.0799999237060546875f;
                }
                else
                {
                    _9921 = _9911;
                }
                if (_9921)
                {
                    zSum += (d2.z * 0.5f);
                    zW += 0.5f;
                }
                pSmooth.z = zSum / zW;
            }
            float3 rawCross = cross(dy, dx);
            float rawLen = length(rawCross);
            float3 _9945;
            if (rawLen > 9.9999997473787516355514526367188e-06f)
            {
                _9945 = rawCross / rawLen.xxx;
            }
            else
            {
                _9945 = float3(0.0f, 0.0f, 1.0f);
            }
            float3 n_1 = _9945;
            if (n_1.z < 0.0f)
            {
                n_1 = -n_1;
            }
            nSurf = n_1;
            gradJump = max(abs(dx.z) / max(dxSpan / scale, 0.5f), abs(dy.z) / max(dySpan / scale, 0.5f));
            float3 _9982;
            if (centre.w > 0.25f)
            {
                _9982 = n_1;
            }
            else
            {
                float3 param_23 = n_1;
                _9982 = wrappedNormal(param_23);
            }
            normal = _9982;
        }
    }
    uint _9994_dummy_parameter;
    int2 vSize = int2(spvTextureSize(voxelMap, uint(0), _9994_dummy_parameter));
    bool hasVoxels = vSize.x > 1;
    int _10001;
    if (hasVoxels)
    {
        int2 param_24 = vSize;
        _10001 = voxelAoRows(param_24);
    }
    else
    {
        _10001 = 1;
    }
    int vAoRows = _10001;
    int vHalfH = ((vSize.x / 2) + 128) + (256 * vAoRows);
    float vTopMarginHalf = float(64 + (256 * vAoRows));
    int2 vSliceMax = int2(vSize.x - 1, vHalfH - 1);
    float2 lotSz = max(ambient_drift.zw, 1.0f.xx);
    float occlusion = 1.0f;
    float3 bentNormal = normal;
    bool hasObjectGTAO = false;
    bool worldSpaceAO = true;
    float _10043;
    if (centre.w < 0.25f)
    {
        _10043 = (0.62000000476837158203125f - closedCentreDepth) / 0.0030000000260770320892333984375f;
    }
    else
    {
        _10043 = ((0.62000000476837158203125f - groundMap.Load(int3(fullPx, 0)).x) / 0.0030000000260770320892333984375f) + ambient_view.w;
    }
    float key = _10043;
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
        bool _10095 = ambient_sunLot.w > 0.0f;
        bool _10103;
        if (_10095)
        {
            uint _10100_dummy_parameter;
            _10103 = int2(spvTextureSize(overheadMap, uint(0), _10100_dummy_parameter)).x > 1;
        }
        else
        {
            _10103 = _10095;
        }
        if (_10103)
        {
            float2 param_31 = pixel;
            float gAtHere = groundAt(param_31);
            float _10113;
            if (gAtHere > (-10000.0f))
            {
                float2 param_32 = p.xy;
                float param_33 = gAtHere / 27.7128124237060546875f;
                bool param_34 = true;
                float2 param_35 = ambient_frame.xy;
                _10113 = lotPoint(param_32, param_33, param_34, param_35).z;
            }
            else
            {
                float2 param_36 = here.xy;
                float param_37 = ambient_contact.w;
                _10113 = terrainBaseClamped(param_36, param_37);
            }
            float fallbackBaseZ = _10113;
            float2 param_38 = here.xy;
            float param_39 = fallbackBaseZ;
            float groundBaseZ = terrainBaseAt(param_38, param_39);
            riseHere = max(0.0f, here.z - groundBaseZ) * 40.0f;
        }
        else
        {
            float2 param_40 = pixel;
            bool _10155 = groundAt(param_40) < (-10000.0f);
            bool _10164;
            if (!_10155)
            {
                float2 param_41 = pixel + float2(0.0f, 4.0f);
                _10164 = groundAt(param_41) < (-10000.0f);
            }
            else
            {
                _10164 = _10155;
            }
            float _10165;
            if (_10164)
            {
                _10165 = max(20.0f, (here.z - ambient_contact.w) * 40.0f);
            }
            else
            {
                float2 param_42 = pixel;
                float param_43 = p.z;
                _10165 = riseAt(param_42, param_43);
            }
            riseHere = _10165;
        }
    }
    float _10193;
    if ((centre.w > 0.25f) || (riseHere >= 6.0f))
    {
        _10193 = 1.0f;
    }
    else
    {
        float2 param_44 = pixel;
        float param_45 = here.z;
        float param_46 = scale;
        _10193 = spriteFlatness(param_44, param_45, param_46);
    }
    float onGround = (1.0f - smoothstep(2.0f, 6.0f, riseHere)) * _10193;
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
    float _10258;
    if (candUpperRow < storiesCount)
    {
        int2 param_51 = hereCell;
        int param_52 = candUpperRow;
        float param_53 = -100.0f;
        _10258 = floorAt(param_51, param_52, param_53);
    }
    else
    {
        _10258 = -100.0f;
    }
    float floor2Z = _10258;
    float _10274;
    if (floor2Z > (-50.0f))
    {
        _10274 = (1.0f - smoothstep(0.07999999821186065673828125f, 0.2199999988079071044921875f, abs(here.z - floor2Z))) * smoothstep(0.550000011920928955078125f, 0.819999992847442626953125f, dot(nSurf, float3(0.0f, -0.866025388240814208984375f, 0.5f)));
    }
    else
    {
        _10274 = 0.0f;
    }
    float onLevel2Floor = _10274;
    float _10293;
    if (floor2Z > (-50.0f))
    {
        _10293 = floor2Z;
    }
    else
    {
        float _10301;
        if (candUpperRow < storiesCount)
        {
            _10301 = hereBase0 + (float(candUpperRow) * 2.9500000476837158203125f);
        }
        else
        {
            _10301 = -100.0f;
        }
        _10293 = _10301;
    }
    float seamZ = _10293;
    float rimKeyShift = smoothstep(0.449999988079071044921875f, 0.75f, dot(nSurf, float3(0.0f, -0.866025388240814208984375f, 0.5f))) * 0.100000001490116119384765625f;
    bool _10319 = builtKind == 1;
    bool _10328;
    if (_10319)
    {
        int2 param_54 = hereCell;
        int param_55 = 1;
        int param_56 = 0;
        _10328 = maskCatAt(param_54, param_55, param_56) != 0;
    }
    else
    {
        _10328 = _10319;
    }
    bool _10337;
    if (_10328)
    {
        _10337 = abs(here.z - hereBase0) < 0.1500000059604644775390625f;
    }
    else
    {
        _10337 = _10328;
    }
    float _10338;
    if (_10337)
    {
        _10338 = smoothstep(0.550000011920928955078125f, 0.819999992847442626953125f, dot(nSurf, float3(0.0f, -0.866025388240814208984375f, 0.5f)));
    }
    else
    {
        _10338 = 0.0f;
    }
    float onRaisedFloor = _10338;
    onGround = max(onGround, onRaisedFloor);
    float slabRim = 0.0f;
    float slabDz = 0.0f;
    bool _10358 = ((builtKind == 0) || (builtKind == 1)) && (!onSnow);
    bool _10364;
    if (_10358)
    {
        _10364 = centre.w < 0.25f;
    }
    else
    {
        _10364 = _10358;
    }
    bool _10367 = _10364 && (seamZ > (-50.0f));
    bool _10375;
    if (_10367)
    {
        _10375 = here.z >= (seamZ - 0.0599999986588954925537109375f);
    }
    else
    {
        _10375 = _10367;
    }
    bool _10383;
    if (_10375)
    {
        _10383 = here.z <= (seamZ + 0.23999999463558197021484375f);
    }
    else
    {
        _10383 = _10375;
    }
    if (_10383)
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
            float _10471 = matchArchWall(param_62, param_63, param_64, param_65, param_66, param_67);
            float3 tmpPos = param_66;
            float2 tmpN = param_67;
            float rimWall = _10471;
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
    uint _10491_dummy_parameter;
    bool _10498 = ((int2(spvTextureSize(simMaskMap, uint(0), _10491_dummy_parameter)).x <= 1) && (onDynamicSim < 0.9900000095367431640625f)) && hasVoxels;
    bool _10504;
    if (_10498)
    {
        _10504 = ambient_shadowView.w > 0.5f;
    }
    else
    {
        _10504 = _10498;
    }
    bool _10510;
    if (_10504)
    {
        _10510 = centre.w < 0.25f;
    }
    else
    {
        _10510 = _10504;
    }
    if (_10510)
    {
        float2 wpSelf = ambient_shadowView.xy + (p.xy * ambient_shadowView.z);
        bool _10527 = wpSelf.x >= ambient_dynShadowBounds.x;
        bool _10535;
        if (_10527)
        {
            _10535 = wpSelf.y >= ambient_dynShadowBounds.y;
        }
        else
        {
            _10535 = _10527;
        }
        bool _10543;
        if (_10535)
        {
            _10543 = wpSelf.x <= ambient_dynShadowBounds.z;
        }
        else
        {
            _10543 = _10535;
        }
        bool _10551;
        if (_10543)
        {
            _10551 = wpSelf.y <= ambient_dynShadowBounds.w;
        }
        else
        {
            _10551 = _10543;
        }
        if (_10551)
        {
            uint _10557_dummy_parameter;
            float2 wSize = float2(int2(spvTextureSize(worldDepthMap, uint(0), _10557_dummy_parameter)));
            bool _10561 = all(bool2(wpSelf.x >= 0.0f.xx.x, wpSelf.y >= 0.0f.xx.y));
            bool _10568;
            if (_10561)
            {
                _10568 = all(bool2(wpSelf.x < wSize.x, wpSelf.y < wSize.y));
            }
            else
            {
                _10568 = _10561;
            }
            if (_10568)
            {
                float wSelf = worldDepthMap.Load(int3(clamp(int2(floor(wpSelf)), int2(0, 0), int2(wSize) - int2(1, 1)), 0)).x;
                bool _10585 = wSelf < 0.99989998340606689453125f;
                bool _10595;
                if (_10585)
                {
                    _10595 = abs(((0.62000000476837158203125f - wSelf) / 0.0030000000260770320892333984375f) - key) < 0.07999999821186065673828125f;
                }
                else
                {
                    _10595 = _10585;
                }
                if (_10595)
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
        bool _10630 = builtKind == 0;
        bool _10639;
        if (!_10630)
        {
            _10639 = (builtKind == 1) && (slabRim > 0.5f);
        }
        else
        {
            _10639 = _10630;
        }
        bool _10644 = (_10639 && worldSpaceAO) && (!onSnow);
        bool _10650;
        if (_10644)
        {
            _10650 = centre.w < 0.25f;
        }
        else
        {
            _10650 = _10644;
        }
        if (((_10650 && (onFlatFloor < 0.5f)) && (onDynamicSim < 0.5f)) && (roofSnow < 0.5f))
        {
            float _10667;
            if (hasVertGrad && (slabRim < 0.5f))
            {
                _10667 = dot(nSurf, float3(0.0f, -0.866025388240814208984375f, 0.5f));
            }
            else
            {
                _10667 = 0.0f;
            }
            float upCheck = _10667;
            float wallStoryRel = max(0.0f, (here.z - hereBase0) - (floor(max(0.0f, (here.z - hereBase0) + 0.0500000007450580596923828125f) / 2.9500000476837158203125f) * 2.9500000476837158203125f));
            float midWallBand = smoothstep(0.4600000083446502685546875f, 0.60000002384185791015625f, wallStoryRel) * (1.0f - smoothstep(2.6700000762939453125f, 2.809999942779541015625f, wallStoryRel));
            float upLo = lerp(0.2800000011920928955078125f, 0.560000002384185791015625f, midWallBand);
            float upHi = lerp(0.439999997615814208984375f, 0.7200000286102294921875f, midWallBand);
            if (upCheck < upHi)
            {
                float wallKey = key - (slabRim * rimKeyShift);
                float _10734;
                if (slabRim > 0.5f)
                {
                    _10734 = 0.0f;
                }
                else
                {
                    _10734 = nSurf.x;
                }
                float3 param_71 = here + float3(0.0f, 0.0f, slabDz);
                float2 param_72 = p.xy - float2(0.0f, 40.0f * slabDz);
                float param_73 = wallKey + (0.800000011920928955078125f * slabDz);
                float param_74 = _10734;
                float3 param_75;
                float2 param_76;
                float _10747 = matchArchWall(param_71, param_72, param_73, param_74, param_75, param_76);
                matchedWallPos = param_75;
                matchedWallN = param_76;
                archWallMatch = _10747;
                if (archWallMatch > 0.001000000047497451305389404296875f)
                {
                    if (slabRim > 0.5f)
                    {
                        matchedWallPos.z = here.z;
                    }
                    archWallMatch *= (1.0f - smoothstep(upLo, upHi, upCheck));
                    float _10771;
                    if (slabRim > 0.5f)
                    {
                        _10771 = 0.0f;
                    }
                    else
                    {
                        _10771 = smoothstep(0.02999999932944774627685546875f, 0.100000001490116119384765625f, dot(here.xy - matchedWallPos.xy, matchedWallN));
                    }
                    float frontOfWall = _10771;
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
    bool _10819 = ((!onSnow) && hasVertGrad) && (archWallMatch < 0.5f);
    bool _10825;
    if (_10819)
    {
        _10825 = centre.w < 0.25f;
    }
    else
    {
        _10825 = _10819;
    }
    bool _10828 = _10825 && (onLevel2Floor < 0.25f);
    bool _10834;
    if (_10828)
    {
        _10834 = ambient_sunLot.w > 0.0f;
    }
    else
    {
        _10834 = _10828;
    }
    bool _10838 = _10834 && (riseHere > 108.0f);
    bool _10845;
    if (_10838)
    {
        float3 param_84 = here;
        _10845 = indoors(param_84) < 0.20000000298023223876953125f;
    }
    else
    {
        _10845 = _10838;
    }
    float _10846;
    if (_10845)
    {
        _10846 = (smoothstep(108.0f, 116.0f, riseHere) * smoothstep(0.319999992847442626953125f, 0.60000002384185791015625f, dot(normal, float3(0.0f, -0.866025388240814208984375f, 0.5f)))) * (1.0f - archWallMatch);
    }
    else
    {
        _10846 = 0.0f;
    }
    float highRoof = _10846;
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
    float2 _10911;
    if (length(nLot.xy) > 0.1500000059604644775390625f)
    {
        _10911 = normalize(nLot.xy);
    }
    else
    {
        _10911 = 0.0f.xx;
    }
    float2 horizN = _10911;
    float gableWall = 0.0f;
    bool _10928 = ((worldSpaceAO && (!onSnow)) && hasVertGrad) && (archWallMatch < 0.9900000095367431640625f);
    bool _10934;
    if (_10928)
    {
        _10934 = centre.w < 0.25f;
    }
    else
    {
        _10934 = _10928;
    }
    bool _10943 = ((_10934 && (onFlatFloor < 0.5f)) && (onDynamicSim < 0.5f)) && (roofSnow < 0.5f);
    bool _10949;
    if (_10943)
    {
        _10949 = ambient_sunLot.w > 0.0f;
    }
    else
    {
        _10949 = _10943;
    }
    bool _10953 = _10949 && (riseHere > 102.0f);
    bool _10960;
    if (_10953)
    {
        float3 param_85 = here;
        _10960 = indoors(param_85) < 0.20000000298023223876953125f;
    }
    else
    {
        _10960 = _10953;
    }
    if (_10960)
    {
        float upAbs = abs(nUp);
        bool _10967 = upAbs < 0.319999992847442626953125f;
        bool _10974;
        if (_10967)
        {
            _10974 = length(nLot.xy) > 0.5f;
        }
        else
        {
            _10974 = _10967;
        }
        if (_10974)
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
    float3 _11184;
    if (centre.w > 0.25f)
    {
        _11184 = nSurf;
    }
    else
    {
        _11184 = normalize(lerp(spriteLampNormal, nSurf, onLevel2Floor.xxx));
    }
    float3 lampNormal = _11184;
    if (((centre.w > 0.25f) && (kind != 2)) && (onGround > 0.5f))
    {
        float2 param_95 = pixel;
        float3 param_96 = lampNormal;
        lampNormal = groundLampNormal(param_95, param_96);
    }
    float2 param_97 = pixel;
    uint2 candidates = lampsAt(param_97);
    while ((candidates.x | candidates.y) != 0u)
    {
        uint2 param_98 = candidates;
        int _11229 = nextLamp(param_98);
        candidates = param_98;
        int param_99 = _11229;
        float2 param_100 = pixel;
        float3 param_101 = hereSurf;
        float3 param_102 = snowOffset;
        float3 param_103 = pLamp;
        float3 param_104 = lampNormal;
        float2 param_105 = horizN;
        float param_106 = onFlatFloor;
        float param_107 = isVertical;
        float param_108 = nUp;
        float param_109 = onDynamicSim;
        float param_110 = roofCalm;
        float param_111 = inside;
        addLamp(param_99, param_100, param_101, param_102, param_103, param_104, param_105, param_106, param_107, param_108, param_109, param_110, param_111);
    }
    float nightFactor = clamp(ambient_weather.w, 0.0f, 1.0f);
    float fireBoost = lerp(2.349999904632568359375f, 1.14999997615814208984375f, smoothstep(0.3499999940395355224609375f, 1.35000002384185791015625f, ambient_lamp.z));
    float3 param_112 = lampLight * ambient_lamp.z;
    float param_113 = -lift.z;
    float3 lamps = snowLampLight(param_112, param_113);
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
