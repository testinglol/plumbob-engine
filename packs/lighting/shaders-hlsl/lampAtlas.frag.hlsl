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
    uint4 ambient_lampCasters[4] : packoffset(c180);
    int4 ambient_lampSlots[16] : packoffset(c184);
    float4 ambient_flicker[16] : packoffset(c200);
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
Texture2D<float4> contactMap : register(t4, space2);
SamplerState _contactMap_sampler : register(s4, space2);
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
    bool _696 = rawDepth >= 1.0f;
    bool _711;
    if (_696)
    {
        bool _700 = dR2 >= 1.0f;
        bool _710;
        if (!_700)
        {
            _710 = abs(dL2 - dR2) >= 0.00179999996908009052276611328125f;
        }
        else
        {
            _710 = _700;
        }
        _711 = _710;
    }
    else
    {
        _711 = _696;
    }
    if (_711)
    {
        return rawDepth;
    }
    float dU2 = min(depthMap.Load(int3(clamp(fullPx - int2(0, s1), int2(0, 0), limitPx), 0)).x, depthMap.Load(int3(clamp(fullPx - int2(0, s2), int2(0, 0), limitPx), 0)).x);
    float dD2 = min(depthMap.Load(int3(clamp(fullPx + int2(0, s1), int2(0, 0), limitPx), 0)).x, depthMap.Load(int3(clamp(fullPx + int2(0, s2), int2(0, 0), limitPx), 0)).x);
    if (rawDepth >= 1.0f)
    {
        bool _767 = max(dU2, dD2) < 1.0f;
        bool _775;
        if (_767)
        {
            _775 = abs(dU2 - dD2) < 0.00179999996908009052276611328125f;
        }
        else
        {
            _775 = _767;
        }
        if (_775)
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
    bool _858 = bridge < 1.0f;
    bool _866;
    if (_858)
    {
        _866 = (rawDepth - bridge) > 0.000349999987520277500152587890625f;
    }
    else
    {
        _866 = _858;
    }
    return _866 ? bridge : rawDepth;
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
    float _387;
    if (terrain)
    {
        _387 = ((16.0f * key) - local.y) / 40.0f;
    }
    else
    {
        _387 = ((16.0f * key) - local.y) / 52.799999237060546875f;
    }
    float h = _387;
    float _410;
    if (terrain)
    {
        _410 = key;
    }
    else
    {
        _410 = key - (0.800000011920928955078125f * h);
    }
    float s = _410;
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
    int _1254;
    if ((orient & 1) == 0)
    {
        _1254 = int(ambient_drift.w + 0.5f);
    }
    else
    {
        _1254 = int(ambient_drift.z + 0.5f);
    }
    int hTiles = _1254;
    int margin = int(ambient_frame.w + 0.5f);
    int _1275;
    if (hTiles > 0)
    {
        _1275 = hTiles + (2 * margin);
    }
    else
    {
        _1275 = size.x;
    }
    return _1275;
}

int indoorStories(int2 size, int bandH)
{
    int _1291;
    if (size.x <= 1)
    {
        _1291 = 2;
    }
    else
    {
        _1291 = max(1, (size.y / (2 * bandH)));
    }
    return _1291;
}

int4 indoorData(int2 at, int row, int width, int bandH)
{
    bool _1341 = width <= 1;
    bool _1348;
    if (!_1341)
    {
        _1348 = at.x < 0;
    }
    else
    {
        _1348 = _1341;
    }
    bool _1355;
    if (!_1348)
    {
        _1355 = at.y < 0;
    }
    else
    {
        _1355 = _1348;
    }
    bool _1363;
    if (!_1355)
    {
        _1363 = at.x >= width;
    }
    else
    {
        _1363 = _1355;
    }
    bool _1371;
    if (!_1363)
    {
        _1371 = at.y >= bandH;
    }
    else
    {
        _1371 = _1363;
    }
    if (_1371)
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
    uint _1563_dummy_parameter;
    int2 size = int2(spvTextureSize(indoorMap, uint(0), _1563_dummy_parameter));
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
    float _1591;
    if (code == 0)
    {
        _1591 = fallback;
    }
    else
    {
        _1591 = (ambient_contact.w + (float(row) * 2.9500000476837158203125f)) + (float(code - 1) / 8.0f);
    }
    return _1591;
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
    bool _2081 = built.w > 0.100000001490116119384765625f;
    bool _2088;
    if (!_2081)
    {
        _2088 = built.x < 0.5f;
    }
    else
    {
        _2088 = _2081;
    }
    if (_2088)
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
    float _1102;
    if (ground < 1.0f)
    {
        _1102 = (((0.62000000476837158203125f - ground) / 0.0030000000260770320892333984375f) + ambient_view.w) * 27.7128124237060546875f;
    }
    else
    {
        _1102 = -100000.0f;
    }
    return _1102;
}

float terrainBaseClamped(float2 _point, float fallback)
{
    float2 size = ambient_drift.zw;
    bool _2317 = size.x <= 0.0f;
    bool _2324;
    if (!_2317)
    {
        _2324 = size.y <= 0.0f;
    }
    else
    {
        _2324 = _2317;
    }
    if (_2324)
    {
        return fallback;
    }
    int orientation = int(ambient_clouds.z + 0.5f);
    float2 _2337;
    if (orientation == 1)
    {
        _2337 = float2(_point.y, size.y - _point.x);
    }
    else
    {
        float2 _2351;
        if (orientation == 2)
        {
            _2351 = size - _point;
        }
        else
        {
            float2 _2360;
            if (orientation == 3)
            {
                _2360 = float2(size.x - _point.y, _point.x);
            }
            else
            {
                _2360 = _point;
            }
            _2351 = _2360;
        }
        _2337 = _2351;
    }
    float2 source = _2337;
    uint _2379_dummy_parameter;
    int2 mapSize = int2(spvTextureSize(overheadMap, uint(0), _2379_dummy_parameter));
    bool _2386 = mapSize.y >= (mapSize.x * 2);
    bool _2392;
    if (_2386)
    {
        _2392 = mapSize.x > 1;
    }
    else
    {
        _2392 = _2386;
    }
    int2 _2393;
    if (_2392)
    {
        _2393 = int2(mapSize.x, mapSize.x);
    }
    else
    {
        _2393 = mapSize;
    }
    int2 baseSize = _2393;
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
    float2 _2177;
    if (orientation == 1)
    {
        _2177 = float2(_point.y, size.y - _point.x);
    }
    else
    {
        float2 _2191;
        if (orientation == 2)
        {
            _2191 = size - _point;
        }
        else
        {
            float2 _2200;
            if (orientation == 3)
            {
                _2200 = float2(size.x - _point.y, _point.x);
            }
            else
            {
                _2200 = _point;
            }
            _2191 = _2200;
        }
        _2177 = _2191;
    }
    float2 source = _2177;
    bool _2219 = any(bool2(source.x < 0.0f.xx.x, source.y < 0.0f.xx.y));
    bool _2227;
    if (!_2219)
    {
        _2227 = any(bool2(source.x >= size.x, source.y >= size.y));
    }
    else
    {
        _2227 = _2219;
    }
    if (_2227)
    {
        return fallback;
    }
    uint _2236_dummy_parameter;
    int2 mapSize = int2(spvTextureSize(overheadMap, uint(0), _2236_dummy_parameter));
    bool _2243 = mapSize.y >= (mapSize.x * 2);
    bool _2249;
    if (_2243)
    {
        _2249 = mapSize.x > 1;
    }
    else
    {
        _2249 = _2243;
    }
    int2 _2250;
    if (_2249)
    {
        _2250 = int2(mapSize.x, mapSize.x);
    }
    else
    {
        _2250 = mapSize;
    }
    int2 baseSize = _2250;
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
    float _3592;
    if (slope > 0.100000001490116119384765625f)
    {
        _3592 = max(0.0f, (z - ground) / ((slope * 4.0f) / 3.0f));
    }
    else
    {
        _3592 = 0.0f;
    }
    return _3592;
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
    float3 _1119;
    if (lift.z > 0.5f)
    {
        _1119 = float3(1.25f, 1.25f, 1.0f) * lift.y;
    }
    else
    {
        _1119 = 0.0f.xxx;
    }
    return _1119;
}

int indoorStories()
{
    uint _1308_dummy_parameter;
    int2 size = int2(spvTextureSize(indoorMap, uint(0), _1308_dummy_parameter));
    int2 param = size;
    int2 param_1 = size;
    int param_2 = indoorBandH(param);
    return indoorStories(param_1, param_2);
}

float matchArchWall(float3 rawHere, float2 sceneXY, float rawKey, float nSurfX, out float3 outWallPos, out float2 outWallN)
{
    outWallPos = rawHere;
    outWallN = 0.0f.xx;
    uint _2465_dummy_parameter;
    int2 mSize = int2(spvTextureSize(indoorMap, uint(0), _2465_dummy_parameter));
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
    float _2609;
    int _2657;
    int _2664;
    int _2686;
    float _2707;
    float _2829;
    float _2850;
    float2 _2870;
    float2 _2877;
    float2 _2888;
    float2 _2904;
    float2 _2915;
    float2 _2922;
    bool _3079;
    float _3240;
    for (int cy = 0; cy <= 1; cy++)
    {
        for (int cx = 0; cx <= 1; cx++)
        {
            int2 cell = baseCell + int2(cx, cy);
            bool _2558 = cell.x < 0;
            bool _2565;
            if (!_2558)
            {
                _2565 = cell.y < 0;
            }
            else
            {
                _2565 = _2558;
            }
            bool _2574;
            if (!_2565)
            {
                _2574 = cell.x >= mSize.x;
            }
            else
            {
                _2574 = _2565;
            }
            bool _2582;
            if (!_2574)
            {
                _2582 = cell.y >= bandH;
            }
            else
            {
                _2582 = _2574;
            }
            if (_2582)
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
                _2609 = terrainBaseAt(param_11, param_12);
            }
            else
            {
                _2609 = ambient_contact.w + (float(baseCode - 1) / 8.0f);
            }
            float base0 = _2609;
            int rBase = clamp(int(floor((shifted.z - base0) / 2.9500000476837158203125f)), 0, stories - 1);
            int wBits = 0;
            for (int rOff = 0; rOff <= 2; rOff++)
            {
                if (rOff == 0)
                {
                    _2657 = rBase;
                }
                else
                {
                    if (rOff == 1)
                    {
                        _2664 = rBase - 1;
                    }
                    else
                    {
                        _2664 = rBase + 1;
                    }
                    _2657 = _2664;
                }
                int r = _2657;
                if ((r < 0) || (r >= stories))
                {
                    continue;
                }
                if (r == 0)
                {
                    _2686 = baseCode;
                }
                else
                {
                    int2 param_13 = cell;
                    int param_14 = 1;
                    int param_15 = r;
                    int2 param_16 = mSize;
                    int param_17 = bandH;
                    int param_18 = stories;
                    _2686 = maskCatFast(param_13, param_14, param_15, param_16, param_17, param_18);
                }
                int rowCode = _2686;
                if (rowCode == 0)
                {
                    _2707 = base0 + (float(r) * 2.9500000476837158203125f);
                }
                else
                {
                    _2707 = (ambient_contact.w + (float(r) * 2.9500000476837158203125f)) + (float(rowCode - 1) / 8.0f);
                }
                float floorZ = _2707;
                bool _2733 = shifted.z < (floorZ - 0.1599999964237213134765625f);
                bool _2744;
                if (!_2733)
                {
                    _2744 = shifted.z > ((floorZ + 2.9500000476837158203125f) + 0.07999999821186065673828125f);
                }
                else
                {
                    _2744 = _2733;
                }
                if (_2744)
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
                bool2 _2824 = (d <= 1).xx;
                float2 wn = float2(_2824.x ? float2(1.0f, 0.0f).x : float2(0.0f, 1.0f).x, _2824.y ? float2(1.0f, 0.0f).y : float2(0.0f, 1.0f).y);
                if (d <= 1)
                {
                    _2829 = clamp(atS.y - cMin.y, -0.20000000298023223876953125f, 1.0f);
                }
                else
                {
                    _2829 = clamp(atS.x - cMin.x, -0.20000000298023223876953125f, 1.0f);
                }
                float pS = _2829;
                if (d <= 1)
                {
                    _2850 = clamp(atR.y - cMin.y, -0.20000000298023223876953125f, 1.0f);
                }
                else
                {
                    _2850 = clamp(atR.x - cMin.x, -0.20000000298023223876953125f, 1.0f);
                }
                float pR = _2850;
                if (d == 0)
                {
                    _2870 = cMin;
                }
                else
                {
                    if (d == 1)
                    {
                        _2877 = float2(cMax.x, cMin.y);
                    }
                    else
                    {
                        if (d == 2)
                        {
                            _2888 = cMin;
                        }
                        else
                        {
                            _2888 = float2(cMin.x, cMax.y);
                        }
                        _2877 = _2888;
                    }
                    _2870 = _2877;
                }
                float2 segA = _2870;
                if (d == 0)
                {
                    _2904 = float2(cMin.x, cMax.y);
                }
                else
                {
                    if (d == 1)
                    {
                        _2915 = cMax;
                    }
                    else
                    {
                        if (d == 2)
                        {
                            _2922 = float2(cMax.x, cMin.y);
                        }
                        else
                        {
                            _2922 = cMax;
                        }
                        _2915 = _2922;
                    }
                    _2904 = _2915;
                }
                float2 segB = _2904;
                float2 clS = lerp(segA, segB, pS.xx);
                float2 clR = lerp(segA, segB, pR.xx);
                float dS = length(atS - clS);
                float dR = length(atR - clR);
                bool useR = (dot(atR - clR, wn) >= (-0.0199999995529651641845703125f)) && (dR < dS);
                float dist = useR ? dR : dS;
                float w = 1.0f - smoothstep(0.07999999821186065673828125f, 0.1599999964237213134765625f, dist);
                if (w > 0.0f)
                {
                    bool2 _2986 = useR.xx;
                    float2 closest = float2(_2986.x ? clR.x : clS.x, _2986.y ? clR.y : clS.y);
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
                            _3079 = (column > 0.0f) || (column < (-1.0f));
                        }
                        else
                        {
                            _3079 = (column < 0.0f) || (column > 1.0f);
                        }
                        bestOverhangs = _3079;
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
                    bool2 _3197 = useR_1.xx;
                    float2 closest_1 = float2(_3197.x ? clR_1.x : clS_1.x, _3197.y ? clR_1.y : clS_1.y);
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
                        _3240 = (camDelta_1 < (-0.20000000298023223876953125f)) ? 0.449999988079071044921875f : 0.14000000059604644775390625f;
                    }
                    else
                    {
                        _3240 = 0.0f;
                    }
                    float endPen_1 = _3240;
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
                    bool2 _3379 = useR_2.xx;
                    float2 closest_2 = float2(_3379.x ? clR_2.x : clS_2.x, _3379.y ? clR_2.y : clS_2.y);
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
    bool _1755 = max(n.x, n.y) > 0.89999997615814208984375f;
    bool _1766;
    if (_1755)
    {
        _1766 = max(abs(delta.x), abs(delta.y)) < 0.100000001490116119384765625f;
    }
    else
    {
        _1766 = _1755;
    }
    if (_1766)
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
    bool _3749 = any(bool2(op0.x < 0.0f.xx.x, op0.y < 0.0f.xx.y));
    bool _3759;
    if (!_3749)
    {
        _3759 = op0.x >= float(oSize.x);
    }
    else
    {
        _3759 = _3749;
    }
    bool _3768;
    if (!_3759)
    {
        _3768 = op0.y >= float(halfH);
    }
    else
    {
        _3768 = _3759;
    }
    if (_3768)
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
    bool _3833 = any(bool2(op1.x < 0.0f.xx.x, op1.y < 0.0f.xx.y));
    bool _3843;
    if (!_3833)
    {
        _3843 = op1.x >= float(oSize.x);
    }
    else
    {
        _3843 = _3833;
    }
    bool _3852;
    if (!_3843)
    {
        _3852 = op1.y >= float(halfH);
    }
    else
    {
        _3852 = _3843;
    }
    if (_3852)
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
    uint _1841_dummy_parameter;
    int2 mSize = int2(spvTextureSize(indoorMap, uint(0), _1841_dummy_parameter));
    int2 param = mSize;
    int bandH = indoorBandH(param);
    int2 param_1 = mSize;
    int param_2 = bandH;
    int stories = indoorStories(param_1, param_2);
    float2 cell = (lot.xy + ambient_frame.w.xx) - 0.5f.xx;
    int2 base = int2(floor(cell));
    float2 f = clamp(((frac(cell) - 0.5f.xx) / 0.20000000298023223876953125f.xx) + 0.5f.xx, 0.0f.xx, 1.0f.xx);
    float sum = 0.0f;
    float _1891;
    float _1904;
    float2 _2038;
    float2 _2044;
    for (int i = 0; i < 4; i++)
    {
        if ((i & 1) == 1)
        {
            _1891 = f.x;
        }
        else
        {
            _1891 = 1.0f - f.x;
        }
        if ((i >> 1) == 1)
        {
            _1904 = f.y;
        }
        else
        {
            _1904 = 1.0f - f.y;
        }
        float weight = _1891 * _1904;
        int2 at = base + int2(i & 1, i >> 1);
        int2 param_3 = at;
        int param_4 = 0;
        int param_5 = mSize.x;
        int param_6 = bandH;
        int4 data = indoorData(param_3, param_4, param_5, param_6);
        bool _1934 = i == 0;
        bool _1941;
        if (_1934)
        {
            int4 param_7 = data;
            _1941 = structureDistance(param_7) >= 2;
        }
        else
        {
            _1941 = _1934;
        }
        if (_1941)
        {
            return 0.0f;
        }
        int baseCode = data.y;
        bool _1949 = baseCode == 0;
        bool _1957;
        if (!_1949)
        {
            _1957 = (data.w & 2) == 0;
        }
        else
        {
            _1957 = _1949;
        }
        if (_1957)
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
            _2038 = float2(1.0f, -1.0f);
        }
        else
        {
            if (part == 2)
            {
                _2044 = float2(-1.0f, 1.0f);
            }
            else
            {
                bool2 _2050 = (part == 3).xx;
                _2044 = float2(_2050.x ? (-1.0f).xx.x : 1.0f.xx.x, _2050.y ? (-1.0f).xx.y : 1.0f.xx.y);
            }
            _2038 = _2044;
        }
        float2 toward = _2038;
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
            s.flicker01 = ambient_flicker[index >> 2][index & 3];
        }
        s.strength *= (0.839999973773956298828125f + (0.300000011920928955078125f * s.flicker01));
    }
    float _6262;
    if (s.isFire)
    {
        _6262 = 1.41999995708465576171875f + (0.07999999821186065673828125f * s.flicker01);
    }
    else
    {
        _6262 = 1.35000002384185791015625f;
    }
    float lampReach = ambient_lamp.y * _6262;
    if (s._distance >= lampReach)
    {
        return s;
    }
    float3 direction = toLamp / max(s._distance, 9.9999997473787516355514526367188e-05f).xxx;
    s.normD = clamp(s._distance / max(lampReach, 9.9999997473787516355514526367188e-05f), 0.0f, 1.0f);
    s.win = clamp(1.0f - (s.normD * s.normD), 0.0f, 1.0f);
    s.falloff = (1.12000000476837158203125f * (s.win * s.win)) / (1.0f + ((11.0f * s.normD) * s.normD));
    s.nearBulb = 1.0f - smoothstep(14.0f, 34.0f, s._distance);
    float _6329;
    if (s.isFire)
    {
        _6329 = clamp((dot(lampNormal, direction) * 0.64999997615814208984375f) + 0.3499999940395355224609375f, 0.0f, 1.0f);
    }
    else
    {
        _6329 = clamp((dot(lampNormal, direction) * 0.7200000286102294921875f) + 0.2800000011920928955078125f, 0.0f, 1.0f);
    }
    float facing = _6329;
    s.raw = (s.strength * s.falloff) * lerp(facing, 1.0f, s.nearBulb);
    return s;
}

int4 indoorCell(int2 at, int row)
{
    uint _1398_dummy_parameter;
    int2 size = int2(spvTextureSize(indoorMap, uint(0), _1398_dummy_parameter));
    int2 param = size;
    int bandH = indoorBandH(param);
    bool _1404 = row < 0;
    bool _1415;
    if (!_1404)
    {
        int2 param_1 = size;
        int param_2 = bandH;
        _1415 = row >= indoorStories(param_1, param_2);
    }
    else
    {
        _1415 = _1404;
    }
    if (_1415)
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
    float2 _2141;
    if (part == 1)
    {
        _2141 = float2(1.0f, -1.0f);
    }
    else
    {
        float2 _2147;
        if (part == 2)
        {
            _2147 = float2(-1.0f, 1.0f);
        }
        else
        {
            bool2 _2153 = (part == 3).xx;
            _2147 = float2(_2153.x ? (-1.0f).xx.x : 1.0f.xx.x, _2153.y ? (-1.0f).xx.y : 1.0f.xx.y);
        }
        _2141 = _2147;
    }
    float2 toward = _2141;
    return dot(localU - 0.5f.xx, toward) >= 0.0f;
}

float lampFoundationVis(float3 here, float3 lampLot, float topZ)
{
    bool3 _4270 = (here.z < lampLot.z).xxx;
    float3 lo = float3(_4270.x ? here.x : lampLot.x, _4270.y ? here.y : lampLot.y, _4270.z ? here.z : lampLot.z);
    bool3 _4280 = (here.z < lampLot.z).xxx;
    float3 hi = float3(_4280.x ? lampLot.x : here.x, _4280.y ? lampLot.y : here.y, _4280.z ? lampLot.z : here.z);
    if (topZ < (-1000.0f))
    {
        return 1.0f;
    }
    float depth = topZ - lo.z;
    bool _4294 = depth < 0.0599999986588954925537109375f;
    bool _4303;
    if (!_4294)
    {
        _4303 = hi.z < (topZ + 0.0500000007450580596923828125f);
    }
    else
    {
        _4303 = _4294;
    }
    if (_4303)
    {
        return 1.0f;
    }
    float t = depth / (hi.z - lo.z);
    float2 dirXY = hi.xy - lo.xy;
    float lenXY = length(dirXY);
    float2 _4333;
    if (lenXY > 9.9999997473787516355514526367188e-05f)
    {
        _4333 = (dirXY / lenXY.xx) * 0.039999999105930328369140625f;
    }
    else
    {
        _4333 = 0.0f.xx;
    }
    float2 p = ((lo.xy + (dirXY * t)) + _4333) + ambient_frame.w.xx;
    int2 c = int2(floor(p));
    int2 param = c;
    int param_1 = 0;
    int4 slab = indoorCell(param, param_1);
    bool _4361 = (slab.z & 8) == 0;
    bool _4377;
    if (!_4361)
    {
        int param_2 = slab.y;
        int param_3 = 0;
        float param_4 = topZ - 1.0f;
        _4377 = abs(floorHeight(param_2, param_3, param_4) - topZ) > 0.20000000298023223876953125f;
    }
    else
    {
        _4377 = _4361;
    }
    bool _4392;
    if (!_4377)
    {
        int param_5 = slab.z & 7;
        float2 param_6 = p - float2(c);
        _4392 = !inCellPart(param_5, param_6);
    }
    else
    {
        _4392 = _4377;
    }
    if (_4392)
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
    float _4565;
    for (int s = sMin; s <= sMax; s++)
    {
        float nomZ = base0 + (float(s) * 2.9500000476837158203125f);
        bool _4523 = nomZ > (zMin + 0.0500000007450580596923828125f);
        bool _4530;
        if (_4523)
        {
            _4530 = nomZ < (zMax - 0.0500000007450580596923828125f);
        }
        else
        {
            _4530 = _4523;
        }
        bool between = _4530;
        bool _4533 = onFlatFloor > 0.5f;
        bool _4542;
        if (_4533)
        {
            _4542 = lampLot.z < (here.z - 0.20000000298023223876953125f);
        }
        else
        {
            _4542 = _4533;
        }
        bool _4552;
        if (_4542)
        {
            _4552 = abs(here.z - nomZ) < 0.23999999463558197021484375f;
        }
        else
        {
            _4552 = _4542;
        }
        bool underReceiverFloor = _4552;
        if ((!between) && (!underReceiverFloor))
        {
            continue;
        }
        if (abs(dz) > 9.9999997473787516355514526367188e-05f)
        {
            _4565 = clamp((nomZ - lampLot.z) / dz, 0.0f, 1.0f);
        }
        else
        {
            _4565 = 1.0f;
        }
        float t = _4565;
        float2 p = lerp(lampLot.xy, here.xy, t.xx) + ambient_frame.w.xx;
        int2 c = int2(floor(p));
        int2 param_9 = c;
        int param_10 = s;
        int4 slab = indoorCell(param_9, param_10);
        int param_11 = slab.y;
        int param_12 = s;
        float param_13 = nomZ;
        float slabZ = floorHeight(param_11, param_12, param_13);
        bool _4612 = slabZ > (zMin + 0.0500000007450580596923828125f);
        bool _4619;
        if (_4612)
        {
            _4619 = slabZ < (zMax - 0.0500000007450580596923828125f);
        }
        else
        {
            _4619 = _4612;
        }
        bool slabBetween = _4619;
        bool _4622 = onFlatFloor > 0.5f;
        bool _4630;
        if (_4622)
        {
            _4630 = lampLot.z < (slabZ - 0.20000000298023223876953125f);
        }
        else
        {
            _4630 = _4622;
        }
        bool _4639;
        if (_4630)
        {
            _4639 = abs(here.z - slabZ) < 0.23999999463558197021484375f;
        }
        else
        {
            _4639 = _4630;
        }
        bool slabUnderFloor = _4639;
        bool _4642 = slabBetween || slabUnderFloor;
        bool _4648;
        if (_4642)
        {
            _4648 = slab.y != 0;
        }
        else
        {
            _4648 = _4642;
        }
        bool _4661;
        if (_4648)
        {
            int param_14 = slab.z & 7;
            float2 param_15 = p - float2(c);
            _4661 = inCellPart(param_14, param_15);
        }
        else
        {
            _4661 = _4648;
        }
        if (_4661)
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
    float2 _1495;
    if (part == 1)
    {
        _1495 = float2(1.0f, -1.0f);
    }
    else
    {
        float2 _1503;
        if (part == 2)
        {
            _1503 = float2(-1.0f, 1.0f);
        }
        else
        {
            bool2 _1513 = (part == 3).xx;
            _1503 = float2(_1513.x ? (-1.0f).xx.x : 1.0f.xx.x, _1513.y ? (-1.0f).xx.y : 1.0f.xx.y);
        }
        _1495 = _1503;
    }
    float2 toward = _1495;
    return (dot(localU - 0.5f.xx, toward) >= 0.0f) ? room : 0;
}

int rayRoom(int2 cell, int4 ground, int row, float2 localU)
{
    bool _1529 = ground.y == 0;
    bool _1537;
    if (!_1529)
    {
        _1537 = (ground.w & 2) == 0;
    }
    else
    {
        _1537 = _1529;
    }
    if (_1537)
    {
        return 0;
    }
    int4 _1543;
    if (row == 0)
    {
        _1543 = ground;
    }
    else
    {
        int2 param = cell;
        int param_1 = row;
        _1543 = indoorCell(param, param_1);
    }
    int4 param_2 = _1543;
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
    uint _4705_dummy_parameter;
    int2 maskTexSize = int2(spvTextureSize(indoorMap, uint(0), _4705_dummy_parameter));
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
    float _4859;
    int _4915;
    float _4936;
    float _4959;
    float _5035;
    int2 _5107;
    float2 _5185;
    for (int i = 0; i < 28; i++)
    {
        bool _4799 = cell.x < 0;
        bool _4805;
        if (_4799)
        {
            _4805 = stepDir.x <= 0;
        }
        else
        {
            _4805 = _4799;
        }
        bool _4820;
        if (!_4805)
        {
            bool _4813 = cell.x >= maskTexSize.x;
            bool _4819;
            if (_4813)
            {
                _4819 = stepDir.x >= 0;
            }
            else
            {
                _4819 = _4813;
            }
            _4820 = _4819;
        }
        else
        {
            _4820 = _4805;
        }
        bool _4833;
        if (!_4820)
        {
            bool _4826 = cell.y < 0;
            bool _4832;
            if (_4826)
            {
                _4832 = stepDir.y <= 0;
            }
            else
            {
                _4832 = _4826;
            }
            _4833 = _4832;
        }
        else
        {
            _4833 = _4820;
        }
        bool _4847;
        if (!_4833)
        {
            bool _4840 = cell.y >= maskBandH;
            bool _4846;
            if (_4840)
            {
                _4846 = stepDir.y >= 0;
            }
            else
            {
                _4846 = _4840;
            }
            _4847 = _4846;
        }
        else
        {
            _4847 = _4833;
        }
        if (_4847)
        {
            break;
        }
        bool alongX = next.x < next.y;
        if (alongX)
        {
            _4859 = next.x;
        }
        else
        {
            _4859 = next.y;
        }
        float t = _4859;
        float segEnd = min(t, maxT);
        int cellCode0 = cellData.y;
        if ((segEnd > tPrev) && (cellCode0 != 0))
        {
            float zMid = here.z + ((0.5f * (tPrev + segEnd)) * rise);
            float cellBase0 = ambient_contact.w + (float(cellCode0 - 1) / 8.0f);
            int rowCell = clamp(int(floor(((zMid - cellBase0) + 0.0500000007450580596923828125f) / 2.9500000476837158203125f)), 0, stories - 1);
            if (rowCell == 0)
            {
                _4915 = cellData.z;
            }
            else
            {
                int2 param_9 = cell;
                int param_10 = 2;
                int param_11 = rowCell;
                _4915 = maskCatAt(param_9, param_10, param_11);
            }
            int part = _4915 & 7;
            if (part != 0)
            {
                if (part <= 2)
                {
                    _4936 = direction.x - direction.y;
                }
                else
                {
                    _4936 = direction.x + direction.y;
                }
                float denom = _4936;
                if (abs(denom) > 9.9999997473787516355514526367188e-05f)
                {
                    if (part <= 2)
                    {
                        _4959 = ((start.y - float(cell.y)) - (start.x - float(cell.x))) / denom;
                    }
                    else
                    {
                        _4959 = ((1.0f - (start.x - float(cell.x))) - (start.y - float(cell.y))) / denom;
                    }
                    float tDiag = _4959;
                    bool _4999 = tDiag > max(tPrev, 0.02999999932944774627685546875f);
                    bool _5006;
                    if (_4999)
                    {
                        _5006 = tDiag <= (segEnd + 9.9999997473787516355514526367188e-05f);
                    }
                    else
                    {
                        _5006 = _4999;
                    }
                    if (_5006)
                    {
                        float2 uDiag = (start + (direction * tDiag)) - float2(cell);
                        bool _5022 = all(bool2(uDiag.x >= (-0.00999999977648258209228515625f).xx.x, uDiag.y >= (-0.00999999977648258209228515625f).xx.y));
                        bool _5029;
                        if (_5022)
                        {
                            _5029 = all(bool2(uDiag.x <= 1.0099999904632568359375f.xx.x, uDiag.y <= 1.0099999904632568359375f.xx.y));
                        }
                        else
                        {
                            _5029 = _5022;
                        }
                        if (_5029)
                        {
                            if (rowCell == 0)
                            {
                                _5035 = cellBase0;
                            }
                            else
                            {
                                int2 param_12 = cell;
                                int param_13 = rowCell;
                                float param_14 = cellBase0 + (float(rowCell) * 2.9500000476837158203125f);
                                _5035 = floorAt(param_12, param_13, param_14);
                            }
                            float floorH = _5035;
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
            _5107 = int2(stepDir.x, 0);
        }
        else
        {
            _5107 = int2(0, stepDir.y);
        }
        int2 to = cell + _5107;
        int2 param_15 = to;
        int param_16 = 0;
        int param_17 = maskTexSize.x;
        int param_18 = maskBandH;
        int4 toData = indoorData(param_15, param_16, param_17, param_18);
        int toCode0 = toData.y;
        bool _5133 = t > 0.02999999932944774627685546875f;
        bool _5143;
        if (_5133)
        {
            _5143 = ((cellData.w | toData.w) & 2) != 0;
        }
        else
        {
            _5143 = _5133;
        }
        bool _5150;
        if (_5143)
        {
            _5150 = (cellCode0 | toCode0) != 0;
        }
        else
        {
            _5150 = _5143;
        }
        if (_5150)
        {
            float zCross = here.z + (t * rise);
            int param_19 = cellCode0;
            int param_20 = toCode0;
            float base0 = wallBase(param_19, param_20);
            int row = clamp(int(floor(((zCross - base0) + 0.0500000007450580596923828125f) / 2.9500000476837158203125f)), 0, stories - 1);
            float2 crossing = start + (direction * t);
            if (alongX)
            {
                _5185 = float2(float(stepDir.x), 0.0f);
            }
            else
            {
                _5185 = float2(0.0f, float(stepDir.y));
            }
            float2 edgeStep = _5185;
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
            bool _5232 = roomA != roomB;
            bool _5240;
            if (_5232)
            {
                _5240 = (roomA > 0) || (roomB > 0);
            }
            else
            {
                _5240 = _5232;
            }
            if (_5240)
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

float peakFirePower(float _distance, float strength, float gain)
{
    float d = _distance / max(ambient_lamp.y * 1.5f, 9.9999997473787516355514526367188e-05f);
    float win = max(0.0f, 1.0f - (d * d));
    return (((((strength * gain) * 1.13999998569488525390625f) * 1.12000000476837158203125f) * win) * win) / (1.0f + ((11.0f * d) * d));
}

float2 sceneOf(float3 q)
{
    return float2(32.0f * (q.x - q.y), (16.0f * (q.x + q.y)) - (40.0f * q.z)) + ambient_frame.xy;
}

float lampVisibility(int index, float3 dir, float rEnd, bool fire)
{
    uint _5440_dummy_parameter;
    float size = float(int2(spvTextureSize(contactMap, uint(0), _5440_dummy_parameter)).x >> 3);
    float2 oct = dir.xy / dot(abs(dir), 1.0f.xxx).xx;
    if (dir.z > 0.0f)
    {
        oct = (1.0f.xx - abs(oct.yx)) * ((step(0.0f.xx, oct) * 2.0f) - 1.0f.xx);
    }
    float2 origin = float2(float(index & 7), float(index >> 3)) * size;
    float2 pos = (origin + 1.0f.xx) + (((oct * 0.5f) + 0.5f.xx) * (size - 2.0f));
    int2 q = int2(floor(pos - 0.5f.xx));
    float2 f = frac(pos - 0.5f.xx);
    float4 d0 = contactMap.Load(int3(q, 0));
    float4 d1 = contactMap.Load(int3(q + int2(1, 0), 0));
    float4 d2 = contactMap.Load(int3(q + int2(0, 1), 0));
    float4 d3 = contactMap.Load(int3(q + int2(1, 1), 0));
    float nearDepth = min(min(d0.x, d1.x), min(d2.x, d3.x));
    if (rEnd <= nearDepth)
    {
        return 1.0f;
    }
    float4 lo = lerp(smoothstep(0.0f.xxxx, 0.180000007152557373046875f.xxxx, rEnd.xxxx - d0), smoothstep(0.0f.xxxx, 0.180000007152557373046875f.xxxx, rEnd.xxxx - d1), f.x.xxxx);
    float4 hi = lerp(smoothstep(0.0f.xxxx, 0.180000007152557373046875f.xxxx, rEnd.xxxx - d2), smoothstep(0.0f.xxxx, 0.180000007152557373046875f.xxxx, rEnd.xxxx - d3), f.x.xxxx);
    float shadow = dot(lerp(lo, hi, f.y.xxxx), 0.25f.xxxx);
    float spread = (((fire ? 0.10999999940395355224609375f : 0.07500000298023223876953125f) * max(0.0f, (1.0f / nearDepth) - (1.0f / rEnd))) * size) * 0.2800000011920928955078125f;
    if (spread > 0.64999997615814208984375f)
    {
        float2 u = float2(0.920000016689300537109375f, 0.37999999523162841796875f) * min(3.0f, spread);
        float2 v = float2(-u.y, u.x);
        float2 end = (origin + size.xx) - 1.0f.xx;
        float4 a = contactMap.Load(int3(int2(clamp(pos + u, origin, end)), 0));
        float4 b = contactMap.Load(int3(int2(clamp(pos - u, origin, end)), 0));
        float4 c = contactMap.Load(int3(int2(clamp(pos + v, origin, end)), 0));
        float4 d = contactMap.Load(int3(int2(clamp(pos - v, origin, end)), 0));
        float4 occ = ((smoothstep(0.0f.xxxx, 0.180000007152557373046875f.xxxx, rEnd.xxxx - a) + smoothstep(0.0f.xxxx, 0.180000007152557373046875f.xxxx, rEnd.xxxx - b)) + smoothstep(0.0f.xxxx, 0.180000007152557373046875f.xxxx, rEnd.xxxx - c)) + smoothstep(0.0f.xxxx, 0.180000007152557373046875f.xxxx, rEnd.xxxx - d);
        shadow = lerp(shadow, dot(occ, 0.0625f.xxxx), 0.64999997615814208984375f * smoothstep(0.64999997615814208984375f, 1.60000002384185791015625f, spread));
    }
    return 1.0f - shadow;
}

int2 casterCell(float2 pixel, float2 size)
{
    return clamp(int2(pixel * (float2(128.0f, 64.0f) / size)), int2(0, 0), int2(127, 63));
}

bool crossesCaster(float2 from, float2 to, float2 size)
{
    float2 lo = min(from, to) - 0.00999999977648258209228515625f.xx;
    float2 hi = max(from, to) + 0.00999999977648258209228515625f.xx;
    float2 _5363 = ambient_dynShadowBounds.xy - 4.0f.xx;
    bool _5365 = any(bool2(hi.x < _5363.x, hi.y < _5363.y));
    bool _5377;
    if (!_5365)
    {
        float2 _5374 = ambient_dynShadowBounds.zw + 4.0f.xx;
        _5377 = any(bool2(lo.x > _5374.x, lo.y > _5374.y));
    }
    else
    {
        _5377 = _5365;
    }
    if (_5377)
    {
        return false;
    }
    float2 param = lo;
    float2 param_1 = size;
    int2 first = casterCell(param, param_1) >> int2(2, 2);
    float2 param_2 = hi;
    float2 param_3 = size;
    int2 last = casterCell(param_2, param_3) >> int2(2, 2);
    uint columns = (4294967295u << uint(first.x)) & (4294967295u >> uint(31 - last.x));
    for (int y = first.y; y <= last.y; y++)
    {
        if ((ambient_lampCasters[y >> 2][y & 3] & columns) != 0u)
        {
            return true;
        }
    }
    return false;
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
    bool _3945 = any(bool2(wp.x < 0.5f.xx.x, wp.y < 0.5f.xx.y));
    bool _3955;
    if (!_3945)
    {
        float2 _3952 = wSize - 0.5f.xx;
        _3955 = any(bool2(wp.x >= _3952.x, wp.y >= _3952.y));
    }
    else
    {
        _3955 = _3945;
    }
    if (_3955)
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
    bool _4075 = wpMid.x < (ambient_dynShadowBounds.x - rBound);
    bool _4086;
    if (!_4075)
    {
        _4086 = wpMid.y < (ambient_dynShadowBounds.y - rBound);
    }
    else
    {
        _4086 = _4075;
    }
    bool _4097;
    if (!_4086)
    {
        _4097 = wpMid.x > (ambient_dynShadowBounds.z + rBound);
    }
    else
    {
        _4097 = _4086;
    }
    bool _4108;
    if (!_4097)
    {
        _4108 = wpMid.y > (ambient_dynShadowBounds.w + rBound);
    }
    else
    {
        _4108 = _4097;
    }
    if (_4108)
    {
        return;
    }
    bool _4116 = any(bool2(wpMid.x < (-3.0f).xx.x, wpMid.y < (-3.0f).xx.y));
    bool _4126;
    if (!_4116)
    {
        float2 _4123 = wSize + 3.0f.xx;
        _4126 = any(bool2(wpMid.x >= _4123.x, wpMid.y >= _4123.y));
    }
    else
    {
        _4126 = _4116;
    }
    if (_4126)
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
    uint _5857_dummy_parameter;
    float2 wSize = float2(int2(spvTextureSize(worldDepthMap, uint(0), _5857_dummy_parameter)));
    float lit = 1.0f;
    int param_1 = ambient_lampSlots[index >> 2][index & 3];
    float3 param_2 = outDir;
    float param_3 = rEnd;
    bool param_4 = isFire;
    lit = lampVisibility(param_1, param_2, param_3, param_4);
    bool _5879 = (power * lit) <= 0.001000000047497451305389404296875f;
    bool _5891;
    if (!_5879)
    {
        float2 param_5 = wpA;
        float2 param_6 = wpB;
        float2 param_7 = wSize;
        _5891 = !crossesCaster(param_5, param_6, param_7);
    }
    else
    {
        _5891 = _5879;
    }
    if (_5891)
    {
        return lit;
    }
    bool _5898 = ambient_shadowView.w <= 0.5f;
    bool _5907;
    if (!_5898)
    {
        _5907 = ambient_dynShadowBounds.x > ambient_dynShadowBounds.z;
    }
    else
    {
        _5907 = _5898;
    }
    if (_5907)
    {
        return lit;
    }
    float2 rayProj = float2(32.0f * (outDir.x - outDir.y), (16.0f * (outDir.x + outDir.y)) - (40.0f * outDir.z));
    float projLen = length(rayProj);
    float2 _5936;
    if (projLen > 0.001000000047497451305389404296875f)
    {
        _5936 = rayProj / projLen.xx;
    }
    else
    {
        _5936 = float2(1.0f, 0.0f);
    }
    float2 rayDirPx = _5936;
    float2 rayPerp = float2(-rayDirPx.y, rayDirPx.x);
    float maxSteps = (ambient_extent.w > 2.5f) ? 18.0f : 24.0f;
    float steps = min(maxSteps, lerp(8.0f, 24.0f, smoothstep(0.01200000010430812835693359375f, 0.104999996721744537353515625f, power * lit)));
    float drBase = (64.8000030517578125f / steps) / max(projLen * wScale, 20.0f);
    float farAccel = max(0.0f, ((rEnd - rStart) - (steps * drBase)) / ((0.5f * steps) * (steps - 1.0f)));
    uint _5998_dummy_parameter;
    float2 gridSize = float2(int2(spvTextureSize(heightMap, uint(0), _5998_dummy_parameter)));
    float2 lanes = 1.0f.xx;
    float r = rStart;
    float _6093;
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
        float3 param_8 = q;
        float3 param_9 = lampLot;
        bool param_10 = isFire;
        bool _6064 = lampSampleMode(param_8, param_9, param_10) != 1;
        bool _6071;
        if (!_6064)
        {
            _6071 = any(bool2(texel.x < 1.0f.xx.x, texel.y < 1.0f.xx.y));
        }
        else
        {
            _6071 = _6064;
        }
        bool _6081;
        if (!_6071)
        {
            float2 _6078 = gridSize - 1.0f.xx;
            _6081 = any(bool2(texel.x > _6078.x, texel.y > _6078.y));
        }
        else
        {
            _6081 = _6071;
        }
        if (_6081)
        {
            continue;
        }
        float dToReceiver = max(rEnd - rMid, 0.0f);
        if (onSim > 0.5f)
        {
            _6093 = smoothstep(0.4000000059604644775390625f, 0.64999997615814208984375f, dToReceiver);
        }
        else
        {
            _6093 = 1.0f;
        }
        float guard = _6093;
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
        float3 param_11 = lampLot + (simRay * rMid);
        float3 param_12 = simRay * stepLen;
        float param_13 = 0.180000007152557373046875f;
        float param_14 = radius;
        float2 param_15 = rayPerp;
        float param_16 = fade * guard;
        float2 param_17 = wSize;
        float2 param_18 = lanes;
        stepSimCone2(param_11, param_12, param_13, param_14, param_15, param_16, param_17, param_18);
        lanes = param_18;
        if (max(lanes.x, lanes.y) <= 0.008000000379979610443115234375f)
        {
            return 0.0f;
        }
    }
    return min(lit, 0.5f * (lanes.x + lanes.y));
}

float3 lampTint(LampShade s)
{
    float3 _6362;
    if (s.isFire)
    {
        _6362 = lerp(float3(1.0f, 0.23999999463558197021484375f, 0.02999999932944774627685546875f), float3(1.0f, 0.4199999868869781494140625f, 0.07999999821186065673828125f), s.flicker01.xxx);
    }
    else
    {
        _6362 = lerp(float3(1.10000002384185791015625f, 0.959999978542327880859375f, 0.7799999713897705078125f), float3(1.0f, 0.819999992847442626953125f, 0.579999983310699462890625f), smoothstep(0.0500000007450580596923828125f, 0.4799999892711639404296875f, s.normD).xxx);
    }
    return _6362;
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
        float _6419;
        if (s.isFire)
        {
            _6419 = fireGainEst;
        }
        else
        {
            _6419 = ambient_lamp.z;
        }
        if ((s.raw * _6419) < 0.0005000000237487256526947021484375f)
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
        bool _6459 = roofCalm > 0.20000000298023223876953125f;
        bool _6474;
        if (!_6459)
        {
            bool _6464 = inside < 0.25f;
            bool _6473;
            if (_6464)
            {
                _6473 = hereSurf.z > (lampLot.z + 1.0f);
            }
            else
            {
                _6473 = _6464;
            }
            _6474 = _6473;
        }
        else
        {
            _6474 = _6459;
        }
        bool _6481;
        if (_6474)
        {
            float3 param_8 = lampLot;
            _6481 = indoors(param_8) > 0.25f;
        }
        else
        {
            _6481 = _6474;
        }
        if (_6481)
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
    bool3 _6522 = s.isFire.xxx;
    roomGlow += (float3(_6522.x ? float3(1.0f, 0.3400000035762786865234375f, 0.0500000007450580596923828125f).x : float3(1.0f, 0.819999992847442626953125f, 0.579999983310699462890625f).x, _6522.y ? float3(1.0f, 0.3400000035762786865234375f, 0.0500000007450580596923828125f).y : float3(1.0f, 0.819999992847442626953125f, 0.579999983310699462890625f).y, _6522.z ? float3(1.0f, 0.3400000035762786865234375f, 0.0500000007450580596923828125f).z : float3(1.0f, 0.819999992847442626953125f, 0.579999983310699462890625f).z) * ((((abs(s.lamp.w) * s.win) * s.win) * side) * smoothstep(0.00120000005699694156646728515625f, 0.008000000379979610443115234375f, contrib)));
    if (contrib < 0.00120000005699694156646728515625f)
    {
        return;
    }
    float fade = smoothstep(0.00120000005699694156646728515625f, 0.0035000001080334186553955078125f, contrib);
    maxNearBulb = max(maxNearBulb, s.nearBulb * clamp(((abs(s.lamp.w) * s.falloff) * fade) * side, 0.0f, 1.0f));
    float2 clearN = lerp(horizN, 0.0f.xx, onDynamicSim.xx);
    float power = contrib * ambient_lamp.z;
    if (s.isFire)
    {
        float gain = ambient_lamp.z * lerp(2.349999904632568359375f, 1.14999997615814208984375f, smoothstep(0.3499999940395355224609375f, 1.35000002384185791015625f, ambient_lamp.z));
        float param_16 = s._distance;
        float param_17 = abs(s.lamp.w) * side;
        float param_18 = gain;
        power = peakFirePower(param_16, param_17, param_18);
    }
    int param_19 = index;
    float param_20 = power;
    float3 param_21 = hereSurf;
    float3 param_22 = snowOffset;
    float3 param_23 = lampLot;
    float param_24 = onFlatFloor;
    float param_25 = isVertical;
    float param_26 = nUp;
    float2 param_27 = clearN;
    bool param_28 = s.isFire;
    float param_29 = onDynamicSim;
    float open = side * lampSimVis(param_19, param_20, param_21, param_22, param_23, param_24, param_25, param_26, param_27, param_28, param_29);
    LampShade param_30 = s;
    float3 colour = lampTint(param_30) * ((s.raw * fade) * open);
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
    float _6666;
    if (ambient_extent.w > 0.5f)
    {
        _6666 = ambient_extent.w;
    }
    else
    {
        _6666 = 1.0f;
    }
    float2 param = float2(texel);
    float param_1 = _6666;
    float2 at = termPixel(param, param_1);
    float4 scene = sceneColorMap.Load(int3(clamp(int2(floor(at)), int2(0, 0), max((int2(ambient_extent.xy) - int2(1, 1)), int2(0, 0))), 0));
    if (scene.w > 0.0199999995529651641845703125f)
    {
        layers.x = scene.xyz.x;
        layers.y = scene.xyz.y;
        layers.z = scene.xyz.z;
    }
    uint _6710_dummy_parameter;
    float _6713;
    if (int2(spvTextureSize(objectAoMap, uint(0), _6710_dummy_parameter)).x > 1)
    {
        _6713 = 0.5f * objectAoMap.Load(int3(texel, 0)).x;
    }
    else
    {
        _6713 = 0.5f;
    }
    layers.w = _6713;
    bool _6727 = ambient_lamp.x < 0.5f;
    bool _6734;
    if (!_6727)
    {
        _6734 = ambient_lamp.z <= 0.001000000047497451305389404296875f;
    }
    else
    {
        _6734 = _6727;
    }
    if (_6734)
    {
        return;
    }
    float _6742;
    if (ambient_extent.w > 0.5f)
    {
        _6742 = ambient_extent.w;
    }
    else
    {
        _6742 = 1.0f;
    }
    float ambScale = _6742;
    float2 param_2 = floor(gl_FragCoord.xy);
    float param_3 = ambScale;
    float2 rawPx = termPixel(param_2, param_3);
    bool _6763 = rawPx.x >= (ambient_extent.x + ambScale);
    bool _6774;
    if (!_6763)
    {
        _6774 = rawPx.y >= (ambient_extent.y + ambScale);
    }
    else
    {
        _6774 = _6763;
    }
    if (_6774)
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
    bool _6815 = ambient_drift.y <= 0.0f;
    bool _6824;
    if (_6815)
    {
        uint _6821_dummy_parameter;
        _6824 = int2(spvTextureSize(seasonalSurface, uint(0), _6821_dummy_parameter)).x > 1;
    }
    else
    {
        _6824 = _6815;
    }
    float4 _6825;
    if (_6824)
    {
        _6825 = seasonalSurface.Load(int3(fullPx, 0));
    }
    else
    {
        _6825 = 0.0f.xxxx;
    }
    float4 lift = _6825;
    bool onSnow = lift.z > 0.5f;
    float4 built = builtSurfaceMap.Load(int3(fullPx, 0));
    int kind = int((built.w * 4.0f) + 0.5f);
    int2 param_5 = fullPx;
    int2 param_6 = limitPx;
    int param_7 = kind;
    bool param_8 = onSnow;
    float4 param_9 = centre;
    float _6861 = receiverDepth(param_5, param_6, param_7, param_8, param_9);
    centre = param_9;
    float closedCentreDepth = _6861;
    int builtKind = ((centre.w < 0.25f) && (!onSnow)) ? kind : 0;
    float3 p = centre.xyz;
    float3 pSmooth = p;
    bool hasVertGrad = true;
    bool _6881 = centre.w < 0.25f;
    bool _6890;
    if (_6881)
    {
        uint _6887_dummy_parameter;
        _6890 = int2(spvTextureSize(simMaskMap, uint(0), _6887_dummy_parameter)).x > 1;
    }
    else
    {
        _6890 = _6881;
    }
    float4 _6891;
    if (_6890)
    {
        _6891 = simMaskMap.Load(int3(fullPx, 0));
    }
    else
    {
        _6891 = 0.0f.xxxx;
    }
    float4 sim = _6891;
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
            float _6956;
            if (isSprite)
            {
                _6956 = clamp(2.599999904632568359375f * scale, max(2.599999904632568359375f, ambScale * 1.35000002384185791015625f), max(5.5f, 2.599999904632568359375f * scale));
            }
            else
            {
                _6956 = clamp(1.75f * scale, max(1.75f, ambScale), max(4.0f, 1.75f * scale));
            }
            float _step = _6956;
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
            bool _7031 = leftP.w < 0.75f;
            bool _7039;
            if (_7031)
            {
                _7039 = (leftP.w < 0.25f) == isSprite;
            }
            else
            {
                _7039 = _7031;
            }
            bool _7050;
            if (_7039)
            {
                _7050 = abs(p.z - left.z) < maxCont;
            }
            else
            {
                _7050 = _7039;
            }
            bool lOk = _7050;
            bool _7054 = rightP.w < 0.75f;
            bool _7062;
            if (_7054)
            {
                _7062 = (rightP.w < 0.25f) == isSprite;
            }
            else
            {
                _7062 = _7054;
            }
            bool _7073;
            if (_7062)
            {
                _7073 = abs(right.z - p.z) < maxCont;
            }
            else
            {
                _7073 = _7062;
            }
            bool rOk = _7073;
            bool _7077 = upP.w < 0.75f;
            bool _7085;
            if (_7077)
            {
                _7085 = (upP.w < 0.25f) == isSprite;
            }
            else
            {
                _7085 = _7077;
            }
            bool _7096;
            if (_7085)
            {
                _7096 = abs(p.z - up.z) < maxCont;
            }
            else
            {
                _7096 = _7085;
            }
            bool uOk = _7096;
            bool _7100 = downP.w < 0.75f;
            bool _7108;
            if (_7100)
            {
                _7108 = (downP.w < 0.25f) == isSprite;
            }
            else
            {
                _7108 = _7100;
            }
            bool _7119;
            if (_7108)
            {
                _7119 = abs(down.z - p.z) < maxCont;
            }
            else
            {
                _7119 = _7108;
            }
            bool dOk = _7119;
            float creaseTol = max(2.2000000476837158203125f, (0.550000011920928955078125f * _step) / max(scale, 0.25f));
            float dLx = p.z - left.z;
            float dRx = right.z - p.z;
            float dUy = p.z - up.z;
            float dDy = down.z - p.z;
            bool _7155 = lOk && rOk;
            bool _7164;
            if (_7155)
            {
                _7164 = abs(dRx - dLx) < creaseTol;
            }
            else
            {
                _7164 = _7155;
            }
            bool _7172;
            if (_7164)
            {
                _7172 = (dRx * dLx) >= (-0.0500000007450580596923828125f);
            }
            else
            {
                _7172 = _7164;
            }
            bool xSmooth = _7172;
            bool _7176 = uOk && dOk;
            bool _7185;
            if (_7176)
            {
                _7185 = abs(dDy - dUy) < creaseTol;
            }
            else
            {
                _7185 = _7176;
            }
            bool _7192;
            if (_7185)
            {
                _7192 = (dDy * dUy) >= (-0.0500000007450580596923828125f);
            }
            else
            {
                _7192 = _7185;
            }
            bool ySmooth = _7192;
            float dxSpan = _step;
            float dySpan = _step;
            float3 _7199;
            if (xSmooth)
            {
                _7199 = (right - left) * 0.5f;
            }
            else
            {
                float3 _7208;
                if (lOk)
                {
                    _7208 = p - left;
                }
                else
                {
                    float3 _7216;
                    if (rOk)
                    {
                        _7216 = right - p;
                    }
                    else
                    {
                        _7216 = float3(_step / max(scale, 0.25f), 0.0f, 0.0f);
                    }
                    _7208 = _7216;
                }
                _7199 = _7208;
            }
            float3 dx = _7199;
            float3 _7233;
            if (ySmooth)
            {
                _7233 = (down - up) * 0.5f;
            }
            else
            {
                float3 _7242;
                if (uOk)
                {
                    _7242 = p - up;
                }
                else
                {
                    float3 _7250;
                    if (dOk)
                    {
                        _7250 = down - p;
                    }
                    else
                    {
                        _7250 = float3(0.0f, _step / max(scale, 0.25f), 0.0f);
                    }
                    _7242 = _7250;
                }
                _7233 = _7242;
            }
            float3 dy = _7233;
            float fineStep = max(1.0f, ambScale);
            bool _7272 = (!lOk) && (!rOk);
            bool _7279;
            if (_7272)
            {
                _7279 = _step > (fineStep + 0.5f);
            }
            else
            {
                _7279 = _7272;
            }
            if (_7279)
            {
                float fineMaxCont = max(1.7999999523162841796875f, (1.35000002384185791015625f * fineStep) / max(scale, 0.25f));
                float2 param_15 = pixel - float2(fineStep, 0.0f);
                float4 lfP = positionAt(param_15);
                float2 param_16 = pixel + float2(fineStep, 0.0f);
                float4 rfP = positionAt(param_16);
                bool _7307 = lfP.w < 0.75f;
                bool _7315;
                if (_7307)
                {
                    _7315 = (lfP.w < 0.25f) == isSprite;
                }
                else
                {
                    _7315 = _7307;
                }
                bool _7326;
                if (_7315)
                {
                    _7326 = abs(p.z - lfP.z) < fineMaxCont;
                }
                else
                {
                    _7326 = _7315;
                }
                bool lfOk = _7326;
                bool _7330 = rfP.w < 0.75f;
                bool _7338;
                if (_7330)
                {
                    _7338 = (rfP.w < 0.25f) == isSprite;
                }
                else
                {
                    _7338 = _7330;
                }
                bool _7349;
                if (_7338)
                {
                    _7349 = abs(rfP.z - p.z) < fineMaxCont;
                }
                else
                {
                    _7349 = _7338;
                }
                bool rfOk = _7349;
                if (lfOk || rfOk)
                {
                    dxSpan = fineStep;
                    float3 _7359;
                    if (lfOk && rfOk)
                    {
                        _7359 = (rfP.xyz - lfP.xyz) * 0.5f;
                    }
                    else
                    {
                        float3 _7370;
                        if (lfOk)
                        {
                            _7370 = p - lfP.xyz;
                        }
                        else
                        {
                            _7370 = rfP.xyz - p;
                        }
                        _7359 = _7370;
                    }
                    dx = _7359;
                }
            }
            hasVertGrad = uOk || dOk;
            bool _7391 = (!uOk) && (!dOk);
            bool _7398;
            if (_7391)
            {
                _7398 = _step > (fineStep + 0.5f);
            }
            else
            {
                _7398 = _7391;
            }
            if (_7398)
            {
                float fineMaxCont_1 = max(1.7999999523162841796875f, (1.35000002384185791015625f * fineStep) / max(scale, 0.25f));
                float2 param_17 = pixel - float2(0.0f, fineStep);
                float4 ufP = positionAt(param_17);
                float2 param_18 = pixel + float2(0.0f, fineStep);
                float4 dfP = positionAt(param_18);
                bool _7425 = ufP.w < 0.75f;
                bool _7433;
                if (_7425)
                {
                    _7433 = (ufP.w < 0.25f) == isSprite;
                }
                else
                {
                    _7433 = _7425;
                }
                bool _7444;
                if (_7433)
                {
                    _7444 = abs(p.z - ufP.z) < fineMaxCont_1;
                }
                else
                {
                    _7444 = _7433;
                }
                bool ufOk = _7444;
                bool _7448 = dfP.w < 0.75f;
                bool _7456;
                if (_7448)
                {
                    _7456 = (dfP.w < 0.25f) == isSprite;
                }
                else
                {
                    _7456 = _7448;
                }
                bool _7467;
                if (_7456)
                {
                    _7467 = abs(dfP.z - p.z) < fineMaxCont_1;
                }
                else
                {
                    _7467 = _7456;
                }
                bool dfOk = _7467;
                hasVertGrad = ufOk || dfOk;
                if (hasVertGrad)
                {
                    dySpan = fineStep;
                    float3 _7478;
                    if (ufOk && dfOk)
                    {
                        _7478 = (dfP.xyz - ufP.xyz) * 0.5f;
                    }
                    else
                    {
                        float3 _7489;
                        if (ufOk)
                        {
                            _7489 = p - ufP.xyz;
                        }
                        else
                        {
                            _7489 = dfP.xyz - p;
                        }
                        _7478 = _7489;
                    }
                    dy = _7478;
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
                bool _7565;
                if (lOk)
                {
                    _7565 = l2P.w < 0.25f;
                }
                else
                {
                    _7565 = lOk;
                }
                bool _7576;
                if (_7565)
                {
                    _7576 = abs(left.z - l2.z) < maxCont;
                }
                else
                {
                    _7576 = _7565;
                }
                bool _7587;
                if (_7576)
                {
                    _7587 = abs(p.z - l2.z) < maxCont2;
                }
                else
                {
                    _7587 = _7576;
                }
                bool _7604;
                if (_7587)
                {
                    _7604 = abs((p.z - left.z) - (left.z - l2.z)) < creaseTol;
                }
                else
                {
                    _7604 = _7587;
                }
                bool l2Ok = _7604;
                bool _7612;
                if (rOk)
                {
                    _7612 = r2P.w < 0.25f;
                }
                else
                {
                    _7612 = rOk;
                }
                bool _7623;
                if (_7612)
                {
                    _7623 = abs(r2.z - right.z) < maxCont;
                }
                else
                {
                    _7623 = _7612;
                }
                bool _7634;
                if (_7623)
                {
                    _7634 = abs(r2.z - p.z) < maxCont2;
                }
                else
                {
                    _7634 = _7623;
                }
                bool _7651;
                if (_7634)
                {
                    _7651 = abs((r2.z - right.z) - (right.z - p.z)) < creaseTol;
                }
                else
                {
                    _7651 = _7634;
                }
                bool r2Ok = _7651;
                bool _7659;
                if (uOk)
                {
                    _7659 = u2P.w < 0.25f;
                }
                else
                {
                    _7659 = uOk;
                }
                bool _7670;
                if (_7659)
                {
                    _7670 = abs(up.z - u2.z) < maxCont;
                }
                else
                {
                    _7670 = _7659;
                }
                bool _7681;
                if (_7670)
                {
                    _7681 = abs(p.z - u2.z) < maxCont2;
                }
                else
                {
                    _7681 = _7670;
                }
                bool _7698;
                if (_7681)
                {
                    _7698 = abs((p.z - up.z) - (up.z - u2.z)) < creaseTol;
                }
                else
                {
                    _7698 = _7681;
                }
                bool u2Ok = _7698;
                bool _7706;
                if (dOk)
                {
                    _7706 = d2P.w < 0.25f;
                }
                else
                {
                    _7706 = dOk;
                }
                bool _7717;
                if (_7706)
                {
                    _7717 = abs(d2.z - down.z) < maxCont;
                }
                else
                {
                    _7717 = _7706;
                }
                bool _7728;
                if (_7717)
                {
                    _7728 = abs(d2.z - p.z) < maxCont2;
                }
                else
                {
                    _7728 = _7717;
                }
                bool _7745;
                if (_7728)
                {
                    _7745 = abs((d2.z - down.z) - (down.z - p.z)) < creaseTol;
                }
                else
                {
                    _7745 = _7728;
                }
                bool d2Ok = _7745;
                if ((xSmooth && l2Ok) && r2Ok)
                {
                    dx = (r2 - l2) * 0.25f;
                }
                else
                {
                    if (((!xSmooth) && lOk) && rOk)
                    {
                        float _7768;
                        if (l2Ok)
                        {
                            _7768 = abs((p.z - left.z) - (left.z - l2.z));
                        }
                        else
                        {
                            _7768 = 10000.0f;
                        }
                        float errL = _7768;
                        float _7788;
                        if (r2Ok)
                        {
                            _7788 = abs((r2.z - right.z) - (right.z - p.z));
                        }
                        else
                        {
                            _7788 = 10000.0f;
                        }
                        float errR = _7788;
                        float3 _7808;
                        if (errR < errL)
                        {
                            float3 _7812;
                            if (r2Ok)
                            {
                                _7812 = (r2 - p) * 0.5f;
                            }
                            else
                            {
                                _7812 = right - p;
                            }
                            _7808 = _7812;
                        }
                        else
                        {
                            float3 _7826;
                            if (l2Ok)
                            {
                                _7826 = (p - l2) * 0.5f;
                            }
                            else
                            {
                                _7826 = p - left;
                            }
                            _7808 = _7826;
                        }
                        dx = _7808;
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
                        float _7861;
                        if (u2Ok)
                        {
                            _7861 = abs((p.z - up.z) - (up.z - u2.z));
                        }
                        else
                        {
                            _7861 = 10000.0f;
                        }
                        float errU = _7861;
                        float _7880;
                        if (d2Ok)
                        {
                            _7880 = abs((d2.z - down.z) - (down.z - p.z));
                        }
                        else
                        {
                            _7880 = 10000.0f;
                        }
                        float errD = _7880;
                        float3 _7900;
                        if (errD < errU)
                        {
                            float3 _7904;
                            if (d2Ok)
                            {
                                _7904 = (d2 - p) * 0.5f;
                            }
                            else
                            {
                                _7904 = down - p;
                            }
                            _7900 = _7904;
                        }
                        else
                        {
                            float3 _7918;
                            if (u2Ok)
                            {
                                _7918 = (p - u2) * 0.5f;
                            }
                            else
                            {
                                _7918 = p - up;
                            }
                            _7900 = _7918;
                        }
                        dy = _7900;
                    }
                }
                float zSum = p.z * 2.0f;
                float zW = 2.0f;
                bool _7943;
                if (lOk)
                {
                    _7943 = xSmooth || (!rOk);
                }
                else
                {
                    _7943 = lOk;
                }
                bool _7953;
                if (_7943)
                {
                    _7953 = abs(left.z - p.z) < 2.2000000476837158203125f;
                }
                else
                {
                    _7953 = _7943;
                }
                if (_7953)
                {
                    zSum += left.z;
                    zW += 1.0f;
                }
                bool _7969;
                if (rOk)
                {
                    _7969 = xSmooth || (!lOk);
                }
                else
                {
                    _7969 = rOk;
                }
                bool _7979;
                if (_7969)
                {
                    _7979 = abs(right.z - p.z) < 2.2000000476837158203125f;
                }
                else
                {
                    _7979 = _7969;
                }
                if (_7979)
                {
                    zSum += right.z;
                    zW += 1.0f;
                }
                bool _7995;
                if (uOk)
                {
                    _7995 = ySmooth || (!dOk);
                }
                else
                {
                    _7995 = uOk;
                }
                bool _8005;
                if (_7995)
                {
                    _8005 = abs(up.z - p.z) < 2.2000000476837158203125f;
                }
                else
                {
                    _8005 = _7995;
                }
                if (_8005)
                {
                    zSum += up.z;
                    zW += 1.0f;
                }
                bool _8021;
                if (dOk)
                {
                    _8021 = ySmooth || (!uOk);
                }
                else
                {
                    _8021 = dOk;
                }
                bool _8031;
                if (_8021)
                {
                    _8031 = abs(down.z - p.z) < 2.2000000476837158203125f;
                }
                else
                {
                    _8031 = _8021;
                }
                if (_8031)
                {
                    zSum += down.z;
                    zW += 1.0f;
                }
                bool _8042 = xSmooth && l2Ok;
                bool _8053;
                if (_8042)
                {
                    _8053 = abs(l2.z - p.z) < 3.0799999237060546875f;
                }
                else
                {
                    _8053 = _8042;
                }
                if (_8053)
                {
                    zSum += (l2.z * 0.5f);
                    zW += 0.5f;
                }
                bool _8065 = xSmooth && r2Ok;
                bool _8075;
                if (_8065)
                {
                    _8075 = abs(r2.z - p.z) < 3.0799999237060546875f;
                }
                else
                {
                    _8075 = _8065;
                }
                if (_8075)
                {
                    zSum += (r2.z * 0.5f);
                    zW += 0.5f;
                }
                bool _8087 = ySmooth && u2Ok;
                bool _8097;
                if (_8087)
                {
                    _8097 = abs(u2.z - p.z) < 3.0799999237060546875f;
                }
                else
                {
                    _8097 = _8087;
                }
                if (_8097)
                {
                    zSum += (u2.z * 0.5f);
                    zW += 0.5f;
                }
                bool _8109 = ySmooth && d2Ok;
                bool _8119;
                if (_8109)
                {
                    _8119 = abs(d2.z - p.z) < 3.0799999237060546875f;
                }
                else
                {
                    _8119 = _8109;
                }
                if (_8119)
                {
                    zSum += (d2.z * 0.5f);
                    zW += 0.5f;
                }
                pSmooth.z = zSum / zW;
            }
            float3 rawCross = cross(dy, dx);
            float rawLen = length(rawCross);
            float3 _8143;
            if (rawLen > 9.9999997473787516355514526367188e-06f)
            {
                _8143 = rawCross / rawLen.xxx;
            }
            else
            {
                _8143 = float3(0.0f, 0.0f, 1.0f);
            }
            float3 n_1 = _8143;
            if (n_1.z < 0.0f)
            {
                n_1 = -n_1;
            }
            nSurf = n_1;
            gradJump = max(abs(dx.z) / max(dxSpan / scale, 0.5f), abs(dy.z) / max(dySpan / scale, 0.5f));
            float3 _8180;
            if (centre.w > 0.25f)
            {
                _8180 = n_1;
            }
            else
            {
                float3 param_23 = n_1;
                _8180 = wrappedNormal(param_23);
            }
            normal = _8180;
        }
    }
    uint _8192_dummy_parameter;
    int2 vSize = int2(spvTextureSize(voxelMap, uint(0), _8192_dummy_parameter));
    bool hasVoxels = vSize.x > 1;
    int _8199;
    if (hasVoxels)
    {
        int2 param_24 = vSize;
        _8199 = voxelAoRows(param_24);
    }
    else
    {
        _8199 = 1;
    }
    int vAoRows = _8199;
    int vHalfH = ((vSize.x / 2) + 128) + (256 * vAoRows);
    float vTopMarginHalf = float(64 + (256 * vAoRows));
    int2 vSliceMax = int2(vSize.x - 1, vHalfH - 1);
    float2 lotSz = max(ambient_drift.zw, 1.0f.xx);
    float occlusion = 1.0f;
    float3 bentNormal = normal;
    bool hasObjectGTAO = false;
    bool worldSpaceAO = true;
    float _8241;
    if (centre.w < 0.25f)
    {
        _8241 = (0.62000000476837158203125f - closedCentreDepth) / 0.0030000000260770320892333984375f;
    }
    else
    {
        _8241 = ((0.62000000476837158203125f - groundMap.Load(int3(fullPx, 0)).x) / 0.0030000000260770320892333984375f) + ambient_view.w;
    }
    float key = _8241;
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
        bool _8293 = ambient_sunLot.w > 0.0f;
        bool _8301;
        if (_8293)
        {
            uint _8298_dummy_parameter;
            _8301 = int2(spvTextureSize(overheadMap, uint(0), _8298_dummy_parameter)).x > 1;
        }
        else
        {
            _8301 = _8293;
        }
        if (_8301)
        {
            float2 param_31 = pixel;
            float gAtHere = groundAt(param_31);
            float _8311;
            if (gAtHere > (-10000.0f))
            {
                float2 param_32 = p.xy;
                float param_33 = gAtHere / 27.7128124237060546875f;
                bool param_34 = true;
                float2 param_35 = ambient_frame.xy;
                _8311 = lotPoint(param_32, param_33, param_34, param_35).z;
            }
            else
            {
                float2 param_36 = here.xy;
                float param_37 = ambient_contact.w;
                _8311 = terrainBaseClamped(param_36, param_37);
            }
            float fallbackBaseZ = _8311;
            float2 param_38 = here.xy;
            float param_39 = fallbackBaseZ;
            float groundBaseZ = terrainBaseAt(param_38, param_39);
            riseHere = max(0.0f, here.z - groundBaseZ) * 40.0f;
        }
        else
        {
            float2 param_40 = pixel;
            bool _8353 = groundAt(param_40) < (-10000.0f);
            bool _8362;
            if (!_8353)
            {
                float2 param_41 = pixel + float2(0.0f, 4.0f);
                _8362 = groundAt(param_41) < (-10000.0f);
            }
            else
            {
                _8362 = _8353;
            }
            float _8363;
            if (_8362)
            {
                _8363 = max(20.0f, (here.z - ambient_contact.w) * 40.0f);
            }
            else
            {
                float2 param_42 = pixel;
                float param_43 = p.z;
                _8363 = riseAt(param_42, param_43);
            }
            riseHere = _8363;
        }
    }
    float _8391;
    if ((centre.w > 0.25f) || (riseHere >= 6.0f))
    {
        _8391 = 1.0f;
    }
    else
    {
        float2 param_44 = pixel;
        float param_45 = here.z;
        float param_46 = scale;
        _8391 = spriteFlatness(param_44, param_45, param_46);
    }
    float onGround = (1.0f - smoothstep(2.0f, 6.0f, riseHere)) * _8391;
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
    float _8456;
    if (candUpperRow < storiesCount)
    {
        int2 param_51 = hereCell;
        int param_52 = candUpperRow;
        float param_53 = -100.0f;
        _8456 = floorAt(param_51, param_52, param_53);
    }
    else
    {
        _8456 = -100.0f;
    }
    float floor2Z = _8456;
    float _8472;
    if (floor2Z > (-50.0f))
    {
        _8472 = (1.0f - smoothstep(0.07999999821186065673828125f, 0.2199999988079071044921875f, abs(here.z - floor2Z))) * smoothstep(0.550000011920928955078125f, 0.819999992847442626953125f, dot(nSurf, float3(0.0f, -0.866025388240814208984375f, 0.5f)));
    }
    else
    {
        _8472 = 0.0f;
    }
    float onLevel2Floor = _8472;
    float _8491;
    if (floor2Z > (-50.0f))
    {
        _8491 = floor2Z;
    }
    else
    {
        float _8499;
        if (candUpperRow < storiesCount)
        {
            _8499 = hereBase0 + (float(candUpperRow) * 2.9500000476837158203125f);
        }
        else
        {
            _8499 = -100.0f;
        }
        _8491 = _8499;
    }
    float seamZ = _8491;
    float rimKeyShift = smoothstep(0.449999988079071044921875f, 0.75f, dot(nSurf, float3(0.0f, -0.866025388240814208984375f, 0.5f))) * 0.100000001490116119384765625f;
    bool _8517 = builtKind == 1;
    bool _8526;
    if (_8517)
    {
        int2 param_54 = hereCell;
        int param_55 = 1;
        int param_56 = 0;
        _8526 = maskCatAt(param_54, param_55, param_56) != 0;
    }
    else
    {
        _8526 = _8517;
    }
    bool _8535;
    if (_8526)
    {
        _8535 = abs(here.z - hereBase0) < 0.1500000059604644775390625f;
    }
    else
    {
        _8535 = _8526;
    }
    float _8536;
    if (_8535)
    {
        _8536 = smoothstep(0.550000011920928955078125f, 0.819999992847442626953125f, dot(nSurf, float3(0.0f, -0.866025388240814208984375f, 0.5f)));
    }
    else
    {
        _8536 = 0.0f;
    }
    float onRaisedFloor = _8536;
    onGround = max(onGround, onRaisedFloor);
    float slabRim = 0.0f;
    float slabDz = 0.0f;
    bool _8556 = ((builtKind == 0) || (builtKind == 1)) && (!onSnow);
    bool _8562;
    if (_8556)
    {
        _8562 = centre.w < 0.25f;
    }
    else
    {
        _8562 = _8556;
    }
    bool _8565 = _8562 && (seamZ > (-50.0f));
    bool _8573;
    if (_8565)
    {
        _8573 = here.z >= (seamZ - 0.0599999986588954925537109375f);
    }
    else
    {
        _8573 = _8565;
    }
    bool _8581;
    if (_8573)
    {
        _8581 = here.z <= (seamZ + 0.23999999463558197021484375f);
    }
    else
    {
        _8581 = _8573;
    }
    if (_8581)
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
            float _8669 = matchArchWall(param_62, param_63, param_64, param_65, param_66, param_67);
            float3 tmpPos = param_66;
            float2 tmpN = param_67;
            float rimWall = _8669;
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
    uint _8689_dummy_parameter;
    bool _8697 = ((int2(spvTextureSize(simMaskMap, uint(0), _8689_dummy_parameter)).x <= 1) && (onDynamicSim < 0.9900000095367431640625f)) && hasVoxels;
    bool _8703;
    if (_8697)
    {
        _8703 = ambient_shadowView.w > 0.5f;
    }
    else
    {
        _8703 = _8697;
    }
    bool _8709;
    if (_8703)
    {
        _8709 = centre.w < 0.25f;
    }
    else
    {
        _8709 = _8703;
    }
    if (_8709)
    {
        float2 wpSelf = ambient_shadowView.xy + (p.xy * ambient_shadowView.z);
        bool _8726 = wpSelf.x >= ambient_dynShadowBounds.x;
        bool _8734;
        if (_8726)
        {
            _8734 = wpSelf.y >= ambient_dynShadowBounds.y;
        }
        else
        {
            _8734 = _8726;
        }
        bool _8742;
        if (_8734)
        {
            _8742 = wpSelf.x <= ambient_dynShadowBounds.z;
        }
        else
        {
            _8742 = _8734;
        }
        bool _8750;
        if (_8742)
        {
            _8750 = wpSelf.y <= ambient_dynShadowBounds.w;
        }
        else
        {
            _8750 = _8742;
        }
        if (_8750)
        {
            uint _8756_dummy_parameter;
            float2 wSize = float2(int2(spvTextureSize(worldDepthMap, uint(0), _8756_dummy_parameter)));
            bool _8760 = all(bool2(wpSelf.x >= 0.0f.xx.x, wpSelf.y >= 0.0f.xx.y));
            bool _8767;
            if (_8760)
            {
                _8767 = all(bool2(wpSelf.x < wSize.x, wpSelf.y < wSize.y));
            }
            else
            {
                _8767 = _8760;
            }
            if (_8767)
            {
                float wSelf = worldDepthMap.Load(int3(clamp(int2(floor(wpSelf)), int2(0, 0), int2(wSize) - int2(1, 1)), 0)).x;
                bool _8784 = wSelf < 0.99989998340606689453125f;
                bool _8794;
                if (_8784)
                {
                    _8794 = abs(((0.62000000476837158203125f - wSelf) / 0.0030000000260770320892333984375f) - key) < 0.07999999821186065673828125f;
                }
                else
                {
                    _8794 = _8784;
                }
                if (_8794)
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
        bool _8829 = builtKind == 0;
        bool _8838;
        if (!_8829)
        {
            _8838 = (builtKind == 1) && (slabRim > 0.5f);
        }
        else
        {
            _8838 = _8829;
        }
        bool _8843 = (_8838 && worldSpaceAO) && (!onSnow);
        bool _8849;
        if (_8843)
        {
            _8849 = centre.w < 0.25f;
        }
        else
        {
            _8849 = _8843;
        }
        if (((_8849 && (onFlatFloor < 0.5f)) && (onDynamicSim < 0.5f)) && (roofSnow < 0.5f))
        {
            float _8866;
            if (hasVertGrad && (slabRim < 0.5f))
            {
                _8866 = dot(nSurf, float3(0.0f, -0.866025388240814208984375f, 0.5f));
            }
            else
            {
                _8866 = 0.0f;
            }
            float upCheck = _8866;
            float wallStoryRel = max(0.0f, (here.z - hereBase0) - (floor(max(0.0f, (here.z - hereBase0) + 0.0500000007450580596923828125f) / 2.9500000476837158203125f) * 2.9500000476837158203125f));
            float midWallBand = smoothstep(0.4600000083446502685546875f, 0.60000002384185791015625f, wallStoryRel) * (1.0f - smoothstep(2.6700000762939453125f, 2.809999942779541015625f, wallStoryRel));
            float upLo = lerp(0.2800000011920928955078125f, 0.560000002384185791015625f, midWallBand);
            float upHi = lerp(0.439999997615814208984375f, 0.7200000286102294921875f, midWallBand);
            if (upCheck < upHi)
            {
                float wallKey = key - (slabRim * rimKeyShift);
                float _8934;
                if (slabRim > 0.5f)
                {
                    _8934 = 0.0f;
                }
                else
                {
                    _8934 = nSurf.x;
                }
                float3 param_71 = here + float3(0.0f, 0.0f, slabDz);
                float2 param_72 = p.xy - float2(0.0f, 40.0f * slabDz);
                float param_73 = wallKey + (0.800000011920928955078125f * slabDz);
                float param_74 = _8934;
                float3 param_75;
                float2 param_76;
                float _8947 = matchArchWall(param_71, param_72, param_73, param_74, param_75, param_76);
                matchedWallPos = param_75;
                matchedWallN = param_76;
                archWallMatch = _8947;
                if (archWallMatch > 0.001000000047497451305389404296875f)
                {
                    if (slabRim > 0.5f)
                    {
                        matchedWallPos.z = here.z;
                    }
                    archWallMatch *= (1.0f - smoothstep(upLo, upHi, upCheck));
                    float _8971;
                    if (slabRim > 0.5f)
                    {
                        _8971 = 0.0f;
                    }
                    else
                    {
                        _8971 = smoothstep(0.02999999932944774627685546875f, 0.100000001490116119384765625f, dot(here.xy - matchedWallPos.xy, matchedWallN));
                    }
                    float frontOfWall = _8971;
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
    bool _9019 = ((!onSnow) && hasVertGrad) && (archWallMatch < 0.5f);
    bool _9025;
    if (_9019)
    {
        _9025 = centre.w < 0.25f;
    }
    else
    {
        _9025 = _9019;
    }
    bool _9028 = _9025 && (onLevel2Floor < 0.25f);
    bool _9034;
    if (_9028)
    {
        _9034 = ambient_sunLot.w > 0.0f;
    }
    else
    {
        _9034 = _9028;
    }
    bool _9038 = _9034 && (riseHere > 108.0f);
    bool _9045;
    if (_9038)
    {
        float3 param_84 = here;
        _9045 = indoors(param_84) < 0.20000000298023223876953125f;
    }
    else
    {
        _9045 = _9038;
    }
    float _9046;
    if (_9045)
    {
        _9046 = (smoothstep(108.0f, 116.0f, riseHere) * smoothstep(0.319999992847442626953125f, 0.60000002384185791015625f, dot(normal, float3(0.0f, -0.866025388240814208984375f, 0.5f)))) * (1.0f - archWallMatch);
    }
    else
    {
        _9046 = 0.0f;
    }
    float highRoof = _9046;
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
    float2 _9111;
    if (length(nLot.xy) > 0.1500000059604644775390625f)
    {
        _9111 = normalize(nLot.xy);
    }
    else
    {
        _9111 = 0.0f.xx;
    }
    float2 horizN = _9111;
    float gableWall = 0.0f;
    bool _9128 = ((worldSpaceAO && (!onSnow)) && hasVertGrad) && (archWallMatch < 0.9900000095367431640625f);
    bool _9134;
    if (_9128)
    {
        _9134 = centre.w < 0.25f;
    }
    else
    {
        _9134 = _9128;
    }
    bool _9143 = ((_9134 && (onFlatFloor < 0.5f)) && (onDynamicSim < 0.5f)) && (roofSnow < 0.5f);
    bool _9149;
    if (_9143)
    {
        _9149 = ambient_sunLot.w > 0.0f;
    }
    else
    {
        _9149 = _9143;
    }
    bool _9153 = _9149 && (riseHere > 102.0f);
    bool _9160;
    if (_9153)
    {
        float3 param_85 = here;
        _9160 = indoors(param_85) < 0.20000000298023223876953125f;
    }
    else
    {
        _9160 = _9153;
    }
    if (_9160)
    {
        float upAbs = abs(nUp);
        bool _9167 = upAbs < 0.319999992847442626953125f;
        bool _9174;
        if (_9167)
        {
            _9174 = length(nLot.xy) > 0.5f;
        }
        else
        {
            _9174 = _9167;
        }
        if (_9174)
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
    float3 _9383;
    if (centre.w > 0.25f)
    {
        _9383 = nSurf;
    }
    else
    {
        _9383 = normalize(lerp(spriteLampNormal, nSurf, onLevel2Floor.xxx));
    }
    float3 lampNormal = _9383;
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
        int _9428 = nextLamp(param_98);
        candidates = param_98;
        int param_99 = _9428;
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
