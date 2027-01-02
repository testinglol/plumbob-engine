static const float _13110[5] = { 0.0625f, 0.25f, 0.375f, 0.25f, 0.0625f };
static const float _13204[3] = { -8.5f, -3.5f, 2.0f };
static const float3 _13544[8] = { float3(0.2199999988079071044921875f, -0.100000001490116119384765625f, 0.039999999105930328369140625f), float3(0.23000000417232513427734375f, 0.100000001490116119384765625f, 0.039999999105930328369140625f), float3(0.25f, 0.0f, 0.14000000059604644775390625f), float3(0.319999992847442626953125f, 0.0f, 0.07999999821186065673828125f), float3(0.2800000011920928955078125f, 0.0f, 0.3400000035762786865234375f), float3(0.449999988079071044921875f, 0.0f, 0.5f), float3(0.300000011920928955078125f, -0.14000000059604644775390625f, -0.2199999988079071044921875f), float3(0.300000011920928955078125f, 0.14000000059604644775390625f, -0.2199999988079071044921875f) };
static const float _13641[8] = { 1.0f, 1.0f, 0.85000002384185791015625f, 0.60000002384185791015625f, 0.7200000286102294921875f, 0.5f, 0.62000000476837158203125f, 0.62000000476837158203125f };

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
Texture2D<float4> voxelMap : register(t9, space2);
SamplerState _voxelMap_sampler : register(s9, space2);
Texture2D<float4> contactMap : register(t4, space2);
SamplerState _contactMap_sampler : register(s4, space2);
Texture2D<float4> heightMap : register(t2, space2);
SamplerState _heightMap_sampler : register(s2, space2);
Texture2D<float4> seasonalSurface : register(t5, space2);
SamplerState _seasonalSurface_sampler : register(s5, space2);
Texture2D<float4> bounceMap : register(t12, space2);
SamplerState _bounceMap_sampler : register(s12, space2);
Texture2D<float4> builtSurfaceMap : register(t15, space2);
SamplerState _builtSurfaceMap_sampler : register(s15, space2);
Texture2D<float4> simMaskMap : register(t10, space2);
SamplerState _simMaskMap_sampler : register(s10, space2);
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
    if ((rawDepth >= 1.0f) && (dL2 >= 1.0f))
    {
        return rawDepth;
    }
    float dR2 = min(depthMap.Load(int3(clamp(fullPx + int2(s1, 0), int2(0, 0), limitPx), 0)).x, depthMap.Load(int3(clamp(fullPx + int2(s2, 0), int2(0, 0), limitPx), 0)).x);
    bool _946 = rawDepth >= 1.0f;
    bool _961;
    if (_946)
    {
        bool _950 = dR2 >= 1.0f;
        bool _960;
        if (!_950)
        {
            _960 = abs(dL2 - dR2) >= 0.00179999996908009052276611328125f;
        }
        else
        {
            _960 = _950;
        }
        _961 = _960;
    }
    else
    {
        _961 = _946;
    }
    if (_961)
    {
        return rawDepth;
    }
    float dU2 = min(depthMap.Load(int3(clamp(fullPx - int2(0, s1), int2(0, 0), limitPx), 0)).x, depthMap.Load(int3(clamp(fullPx - int2(0, s2), int2(0, 0), limitPx), 0)).x);
    float dD2 = min(depthMap.Load(int3(clamp(fullPx + int2(0, s1), int2(0, 0), limitPx), 0)).x, depthMap.Load(int3(clamp(fullPx + int2(0, s2), int2(0, 0), limitPx), 0)).x);
    if (rawDepth >= 1.0f)
    {
        bool _1017 = max(dU2, dD2) < 1.0f;
        bool _1025;
        if (_1017)
        {
            _1025 = abs(dU2 - dD2) < 0.00179999996908009052276611328125f;
        }
        else
        {
            _1025 = _1017;
        }
        if (_1025)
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
    bool _1108 = bridge < 1.0f;
    bool _1116;
    if (_1108)
    {
        _1116 = (rawDepth - bridge) > 0.000349999987520277500152587890625f;
    }
    else
    {
        _1116 = _1108;
    }
    return _1116 ? bridge : rawDepth;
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
    float _614;
    if (terrain)
    {
        _614 = ((16.0f * key) - local.y) / 40.0f;
    }
    else
    {
        _614 = ((16.0f * key) - local.y) / 52.799999237060546875f;
    }
    float h = _614;
    float _637;
    if (terrain)
    {
        _637 = key;
    }
    else
    {
        _637 = key - (0.800000011920928955078125f * h);
    }
    float s = _637;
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
    int _1505;
    if ((orient & 1) == 0)
    {
        _1505 = int(ambient_drift.w + 0.5f);
    }
    else
    {
        _1505 = int(ambient_drift.z + 0.5f);
    }
    int hTiles = _1505;
    int margin = int(ambient_frame.w + 0.5f);
    int _1526;
    if (hTiles > 0)
    {
        _1526 = hTiles + (2 * margin);
    }
    else
    {
        _1526 = size.x;
    }
    return _1526;
}

int indoorStories(int2 size, int bandH)
{
    int _1542;
    if (size.x <= 1)
    {
        _1542 = 2;
    }
    else
    {
        _1542 = max(1, (size.y / (2 * bandH)));
    }
    return _1542;
}

int4 indoorData(int2 at, int row, int width, int bandH)
{
    bool _1592 = width <= 1;
    bool _1599;
    if (!_1592)
    {
        _1599 = at.x < 0;
    }
    else
    {
        _1599 = _1592;
    }
    bool _1606;
    if (!_1599)
    {
        _1606 = at.y < 0;
    }
    else
    {
        _1606 = _1599;
    }
    bool _1614;
    if (!_1606)
    {
        _1614 = at.x >= width;
    }
    else
    {
        _1614 = _1606;
    }
    bool _1622;
    if (!_1614)
    {
        _1622 = at.y >= bandH;
    }
    else
    {
        _1622 = _1614;
    }
    if (_1622)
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
    uint _1953_dummy_parameter;
    int2 size = int2(spvTextureSize(indoorMap, uint(0), _1953_dummy_parameter));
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
    float _1981;
    if (code == 0)
    {
        _1981 = fallback;
    }
    else
    {
        _1981 = (ambient_contact.w + (float(row) * 2.9500000476837158203125f)) + (float(code - 1) / 8.0f);
    }
    return _1981;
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
    bool _2632 = built.w > 0.100000001490116119384765625f;
    bool _2639;
    if (!_2632)
    {
        _2639 = built.x < 0.5f;
    }
    else
    {
        _2639 = _2632;
    }
    if (_2639)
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
    float _1352;
    if (ground < 1.0f)
    {
        _1352 = (((0.62000000476837158203125f - ground) / 0.0030000000260770320892333984375f) + ambient_view.w) * 27.7128124237060546875f;
    }
    else
    {
        _1352 = -100000.0f;
    }
    return _1352;
}

float terrainBaseClamped(float2 _point, float fallback)
{
    float2 size = ambient_drift.zw;
    bool _3127 = size.x <= 0.0f;
    bool _3134;
    if (!_3127)
    {
        _3134 = size.y <= 0.0f;
    }
    else
    {
        _3134 = _3127;
    }
    if (_3134)
    {
        return fallback;
    }
    int orientation = int(ambient_clouds.z + 0.5f);
    float2 _3147;
    if (orientation == 1)
    {
        _3147 = float2(_point.y, size.y - _point.x);
    }
    else
    {
        float2 _3161;
        if (orientation == 2)
        {
            _3161 = size - _point;
        }
        else
        {
            float2 _3170;
            if (orientation == 3)
            {
                _3170 = float2(size.x - _point.y, _point.x);
            }
            else
            {
                _3170 = _point;
            }
            _3161 = _3170;
        }
        _3147 = _3161;
    }
    float2 source = _3147;
    uint _3189_dummy_parameter;
    int2 mapSize = int2(spvTextureSize(overheadMap, uint(0), _3189_dummy_parameter));
    bool _3196 = mapSize.y >= (mapSize.x * 2);
    bool _3202;
    if (_3196)
    {
        _3202 = mapSize.x > 1;
    }
    else
    {
        _3202 = _3196;
    }
    int2 _3203;
    if (_3202)
    {
        _3203 = int2(mapSize.x, mapSize.x);
    }
    else
    {
        _3203 = mapSize;
    }
    int2 baseSize = _3203;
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
    float2 _2992;
    if (orientation == 1)
    {
        _2992 = float2(_point.y, size.y - _point.x);
    }
    else
    {
        float2 _3006;
        if (orientation == 2)
        {
            _3006 = size - _point;
        }
        else
        {
            float2 _3015;
            if (orientation == 3)
            {
                _3015 = float2(size.x - _point.y, _point.x);
            }
            else
            {
                _3015 = _point;
            }
            _3006 = _3015;
        }
        _2992 = _3006;
    }
    float2 source = _2992;
    bool _3033 = any(bool2(source.x < 0.0f.xx.x, source.y < 0.0f.xx.y));
    bool _3041;
    if (!_3033)
    {
        _3041 = any(bool2(source.x >= size.x, source.y >= size.y));
    }
    else
    {
        _3041 = _3033;
    }
    if (_3041)
    {
        return fallback;
    }
    uint _3049_dummy_parameter;
    int2 mapSize = int2(spvTextureSize(overheadMap, uint(0), _3049_dummy_parameter));
    bool _3056 = mapSize.y >= (mapSize.x * 2);
    bool _3062;
    if (_3056)
    {
        _3062 = mapSize.x > 1;
    }
    else
    {
        _3062 = _3056;
    }
    int2 _3063;
    if (_3062)
    {
        _3063 = int2(mapSize.x, mapSize.x);
    }
    else
    {
        _3063 = mapSize;
    }
    int2 baseSize = _3063;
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
    float _4398;
    if (slope > 0.100000001490116119384765625f)
    {
        _4398 = max(0.0f, (z - ground) / ((slope * 4.0f) / 3.0f));
    }
    else
    {
        _4398 = 0.0f;
    }
    return _4398;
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
    float3 _1369;
    if (lift.z > 0.5f)
    {
        _1369 = float3(1.25f, 1.25f, 1.0f) * lift.y;
    }
    else
    {
        _1369 = 0.0f.xxx;
    }
    return _1369;
}

int indoorStories()
{
    uint _1559_dummy_parameter;
    int2 size = int2(spvTextureSize(indoorMap, uint(0), _1559_dummy_parameter));
    int2 param = size;
    int2 param_1 = size;
    int param_2 = indoorBandH(param);
    return indoorStories(param_1, param_2);
}

float matchArchWall(float3 rawHere, float2 sceneXY, float rawKey, float nSurfX, out float3 outWallPos, out float2 outWallN)
{
    outWallPos = rawHere;
    outWallN = 0.0f.xx;
    uint _3275_dummy_parameter;
    int2 mSize = int2(spvTextureSize(indoorMap, uint(0), _3275_dummy_parameter));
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
    float _3419;
    int _3467;
    int _3474;
    int _3496;
    float _3517;
    float _3636;
    float _3657;
    float2 _3677;
    float2 _3684;
    float2 _3695;
    float2 _3711;
    float2 _3722;
    float2 _3729;
    bool _3886;
    float _4047;
    for (int cy = 0; cy <= 1; cy++)
    {
        for (int cx = 0; cx <= 1; cx++)
        {
            int2 cell = baseCell + int2(cx, cy);
            bool _3368 = cell.x < 0;
            bool _3375;
            if (!_3368)
            {
                _3375 = cell.y < 0;
            }
            else
            {
                _3375 = _3368;
            }
            bool _3384;
            if (!_3375)
            {
                _3384 = cell.x >= mSize.x;
            }
            else
            {
                _3384 = _3375;
            }
            bool _3392;
            if (!_3384)
            {
                _3392 = cell.y >= bandH;
            }
            else
            {
                _3392 = _3384;
            }
            if (_3392)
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
                _3419 = terrainBaseAt(param_11, param_12);
            }
            else
            {
                _3419 = ambient_contact.w + (float(baseCode - 1) / 8.0f);
            }
            float base0 = _3419;
            int rBase = clamp(int(floor((shifted.z - base0) / 2.9500000476837158203125f)), 0, stories - 1);
            int wBits = 0;
            for (int rOff = 0; rOff <= 2; rOff++)
            {
                if (rOff == 0)
                {
                    _3467 = rBase;
                }
                else
                {
                    if (rOff == 1)
                    {
                        _3474 = rBase - 1;
                    }
                    else
                    {
                        _3474 = rBase + 1;
                    }
                    _3467 = _3474;
                }
                int r = _3467;
                if ((r < 0) || (r >= stories))
                {
                    continue;
                }
                if (r == 0)
                {
                    _3496 = baseCode;
                }
                else
                {
                    int2 param_13 = cell;
                    int param_14 = 1;
                    int param_15 = r;
                    int2 param_16 = mSize;
                    int param_17 = bandH;
                    int param_18 = stories;
                    _3496 = maskCatFast(param_13, param_14, param_15, param_16, param_17, param_18);
                }
                int rowCode = _3496;
                if (rowCode == 0)
                {
                    _3517 = base0 + (float(r) * 2.9500000476837158203125f);
                }
                else
                {
                    _3517 = (ambient_contact.w + (float(r) * 2.9500000476837158203125f)) + (float(rowCode - 1) / 8.0f);
                }
                float floorZ = _3517;
                bool _3542 = shifted.z < (floorZ - 0.1599999964237213134765625f);
                bool _3553;
                if (!_3542)
                {
                    _3553 = shifted.z > ((floorZ + 2.9500000476837158203125f) + 0.07999999821186065673828125f);
                }
                else
                {
                    _3553 = _3542;
                }
                if (_3553)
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
                bool2 _3631 = (d <= 1).xx;
                float2 wn = float2(_3631.x ? float2(1.0f, 0.0f).x : float2(0.0f, 1.0f).x, _3631.y ? float2(1.0f, 0.0f).y : float2(0.0f, 1.0f).y);
                if (d <= 1)
                {
                    _3636 = clamp(atS.y - cMin.y, -0.20000000298023223876953125f, 1.0f);
                }
                else
                {
                    _3636 = clamp(atS.x - cMin.x, -0.20000000298023223876953125f, 1.0f);
                }
                float pS = _3636;
                if (d <= 1)
                {
                    _3657 = clamp(atR.y - cMin.y, -0.20000000298023223876953125f, 1.0f);
                }
                else
                {
                    _3657 = clamp(atR.x - cMin.x, -0.20000000298023223876953125f, 1.0f);
                }
                float pR = _3657;
                if (d == 0)
                {
                    _3677 = cMin;
                }
                else
                {
                    if (d == 1)
                    {
                        _3684 = float2(cMax.x, cMin.y);
                    }
                    else
                    {
                        if (d == 2)
                        {
                            _3695 = cMin;
                        }
                        else
                        {
                            _3695 = float2(cMin.x, cMax.y);
                        }
                        _3684 = _3695;
                    }
                    _3677 = _3684;
                }
                float2 segA = _3677;
                if (d == 0)
                {
                    _3711 = float2(cMin.x, cMax.y);
                }
                else
                {
                    if (d == 1)
                    {
                        _3722 = cMax;
                    }
                    else
                    {
                        if (d == 2)
                        {
                            _3729 = float2(cMax.x, cMin.y);
                        }
                        else
                        {
                            _3729 = cMax;
                        }
                        _3722 = _3729;
                    }
                    _3711 = _3722;
                }
                float2 segB = _3711;
                float2 clS = lerp(segA, segB, pS.xx);
                float2 clR = lerp(segA, segB, pR.xx);
                float dS = length(atS - clS);
                float dR = length(atR - clR);
                bool useR = (dot(atR - clR, wn) >= (-0.0199999995529651641845703125f)) && (dR < dS);
                float dist = useR ? dR : dS;
                float w = 1.0f - smoothstep(0.07999999821186065673828125f, 0.1599999964237213134765625f, dist);
                if (w > 0.0f)
                {
                    bool2 _3793 = useR.xx;
                    float2 closest = float2(_3793.x ? clR.x : clS.x, _3793.y ? clR.y : clS.y);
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
                            _3886 = (column > 0.0f) || (column < (-1.0f));
                        }
                        else
                        {
                            _3886 = (column < 0.0f) || (column > 1.0f);
                        }
                        bestOverhangs = _3886;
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
                    bool2 _4004 = useR_1.xx;
                    float2 closest_1 = float2(_4004.x ? clR_1.x : clS_1.x, _4004.y ? clR_1.y : clS_1.y);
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
                        _4047 = (camDelta_1 < (-0.20000000298023223876953125f)) ? 0.449999988079071044921875f : 0.14000000059604644775390625f;
                    }
                    else
                    {
                        _4047 = 0.0f;
                    }
                    float endPen_1 = _4047;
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
                    bool2 _4185 = useR_2.xx;
                    float2 closest_2 = float2(_4185.x ? clR_2.x : clS_2.x, _4185.y ? clR_2.y : clS_2.y);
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
    bool _2145 = max(n.x, n.y) > 0.89999997615814208984375f;
    bool _2156;
    if (_2145)
    {
        _2156 = max(abs(delta.x), abs(delta.y)) < 0.100000001490116119384765625f;
    }
    else
    {
        _2156 = _2145;
    }
    if (_2156)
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
    bool _6341 = any(bool2(op0.x < 0.0f.xx.x, op0.y < 0.0f.xx.y));
    bool _6351;
    if (!_6341)
    {
        _6351 = op0.x >= float(oSize.x);
    }
    else
    {
        _6351 = _6341;
    }
    bool _6360;
    if (!_6351)
    {
        _6360 = op0.y >= float(halfH);
    }
    else
    {
        _6360 = _6351;
    }
    if (_6360)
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
    bool _6424 = any(bool2(op1.x < 0.0f.xx.x, op1.y < 0.0f.xx.y));
    bool _6434;
    if (!_6424)
    {
        _6434 = op1.x >= float(oSize.x);
    }
    else
    {
        _6434 = _6424;
    }
    bool _6443;
    if (!_6434)
    {
        _6443 = op1.y >= float(halfH);
    }
    else
    {
        _6443 = _6434;
    }
    if (_6443)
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
    uint _2393_dummy_parameter;
    int2 mSize = int2(spvTextureSize(indoorMap, uint(0), _2393_dummy_parameter));
    int2 param = mSize;
    int bandH = indoorBandH(param);
    int2 param_1 = mSize;
    int param_2 = bandH;
    int stories = indoorStories(param_1, param_2);
    float2 cell = (lot.xy + ambient_frame.w.xx) - 0.5f.xx;
    int2 base = int2(floor(cell));
    float2 f = clamp(((frac(cell) - 0.5f.xx) / 0.20000000298023223876953125f.xx) + 0.5f.xx, 0.0f.xx, 1.0f.xx);
    float sum = 0.0f;
    float _2443;
    float _2456;
    float2 _2590;
    float2 _2596;
    for (int i = 0; i < 4; i++)
    {
        if ((i & 1) == 1)
        {
            _2443 = f.x;
        }
        else
        {
            _2443 = 1.0f - f.x;
        }
        if ((i >> 1) == 1)
        {
            _2456 = f.y;
        }
        else
        {
            _2456 = 1.0f - f.y;
        }
        float weight = _2443 * _2456;
        int2 at = base + int2(i & 1, i >> 1);
        int2 param_3 = at;
        int param_4 = 0;
        int param_5 = mSize.x;
        int param_6 = bandH;
        int4 data = indoorData(param_3, param_4, param_5, param_6);
        bool _2486 = i == 0;
        bool _2493;
        if (_2486)
        {
            int4 param_7 = data;
            _2493 = structureDistance(param_7) >= 2;
        }
        else
        {
            _2493 = _2486;
        }
        if (_2493)
        {
            return 0.0f;
        }
        int baseCode = data.y;
        bool _2501 = baseCode == 0;
        bool _2509;
        if (!_2501)
        {
            _2509 = (data.w & 2) == 0;
        }
        else
        {
            _2509 = _2501;
        }
        if (_2509)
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
            _2590 = float2(1.0f, -1.0f);
        }
        else
        {
            if (part == 2)
            {
                _2596 = float2(-1.0f, 1.0f);
            }
            else
            {
                bool2 _2602 = (part == 3).xx;
                _2596 = float2(_2602.x ? (-1.0f).xx.x : 1.0f.xx.x, _2602.y ? (-1.0f).xx.y : 1.0f.xx.y);
            }
            _2590 = _2596;
        }
        float2 toward = _2590;
        sum += (weight * smoothstep(-0.0599999986588954925537109375f, 0.0599999986588954925537109375f, dot(((lot.xy + ambient_frame.w.xx) - float2(at)) - 0.5f.xx, toward)));
    }
    return sum;
}

int cellRoom(int4 data, float2 localU)
{
    int room = data.x >> 1;
    int part = data.z & 7;
    if ((room == 0) || (part == 0))
    {
        return room;
    }
    float2 _1746;
    if (part == 1)
    {
        _1746 = float2(1.0f, -1.0f);
    }
    else
    {
        float2 _1754;
        if (part == 2)
        {
            _1754 = float2(-1.0f, 1.0f);
        }
        else
        {
            bool2 _1764 = (part == 3).xx;
            _1754 = float2(_1764.x ? (-1.0f).xx.x : 1.0f.xx.x, _1764.y ? (-1.0f).xx.y : 1.0f.xx.y);
        }
        _1746 = _1754;
    }
    float2 toward = _1746;
    return (dot(localU - 0.5f.xx, toward) >= 0.0f) ? room : 0;
}

int4 indoorCell(int2 at, int row)
{
    uint _1649_dummy_parameter;
    int2 size = int2(spvTextureSize(indoorMap, uint(0), _1649_dummy_parameter));
    int2 param = size;
    int bandH = indoorBandH(param);
    bool _1655 = row < 0;
    bool _1666;
    if (!_1655)
    {
        int2 param_1 = size;
        int param_2 = bandH;
        _1666 = row >= indoorStories(param_1, param_2);
    }
    else
    {
        _1666 = _1655;
    }
    if (_1666)
    {
        return int4(0, 0, 0, 0);
    }
    int2 param_3 = at;
    int param_4 = row;
    int param_5 = size.x;
    int param_6 = bandH;
    return indoorData(param_3, param_4, param_5, param_6);
}

int effectiveRoomAt(int2 cell, int row, float2 localU)
{
    int2 param = cell;
    int param_1 = row;
    int4 param_2 = indoorCell(param, param_1);
    float2 param_3 = localU;
    return cellRoom(param_2, param_3);
}

float floorWallAO(float3 here)
{
    float2 at = here.xy + ambient_frame.w.xx;
    int2 cell = int2(floor(at));
    float2 u = frac(at);
    uint _11395_dummy_parameter;
    int2 size = int2(spvTextureSize(indoorMap, uint(0), _11395_dummy_parameter));
    int2 param = size;
    int band = indoorBandH(param);
    int2 param_1 = size;
    int param_2 = band;
    int stories = indoorStories(param_1, param_2);
    int2 param_3 = cell;
    int param_4 = 0;
    int param_5 = size.x;
    int param_6 = band;
    int4 data = indoorData(param_3, param_4, param_5, param_6);
    int4 param_7 = data;
    if (structureDistance(param_7) >= 2)
    {
        return 0.0f;
    }
    int param_8 = data.y;
    int param_9 = 0;
    float param_10 = here.z;
    float base = floorHeight(param_8, param_9, param_10);
    int row = clamp(int(floor(((here.z - base) + 0.1500000059604644775390625f) / 2.9500000476837158203125f)), 0, stories - 1);
    if (row > 0)
    {
        int2 param_11 = cell;
        int param_12 = row;
        int param_13 = size.x;
        int param_14 = band;
        data = indoorData(param_11, param_12, param_13, param_14);
    }
    int2 param_15 = cell;
    int param_16 = stories + row;
    int param_17 = size.x;
    int param_18 = band;
    int4 edges = indoorData(param_15, param_16, param_17, param_18);
    int wallEdges = edges.x;
    int fenceEdges = edges.y;
    int4 param_19 = data;
    float2 param_20 = u;
    int rHere = cellRoom(param_19, param_20);
    uint _11486_dummy_parameter;
    float2 gridSize = float2(int2(spvTextureSize(heightMap, uint(0), _11486_dummy_parameter)));
    float occ = 0.0f;
    float _11500;
    float _11508;
    float _11517;
    int2 _11614;
    int2 _11621;
    float2 _11635;
    float2 _11644;
    float2 _11653;
    float2 _11694;
    float2 _11703;
    float2 _11712;
    for (int d = 0; d < 4; d++)
    {
        if (d == 0)
        {
            _11500 = u.x;
        }
        else
        {
            if (d == 1)
            {
                _11508 = 1.0f - u.x;
            }
            else
            {
                if (d == 2)
                {
                    _11517 = u.y;
                }
                else
                {
                    _11517 = 1.0f - u.y;
                }
                _11508 = _11517;
            }
            _11500 = _11508;
        }
        float dist = _11500;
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
                _11614 = int2(-1, 0);
            }
            else
            {
                if (d == 1)
                {
                    _11621 = int2(1, 0);
                }
                else
                {
                    bool2 _11628 = (d == 2).xx;
                    _11621 = int2(_11628.x ? int2(0, -1).x : int2(0, 1).x, _11628.y ? int2(0, -1).y : int2(0, 1).y);
                }
                _11614 = _11621;
            }
            int2 _step = _11614;
            if (d == 0)
            {
                _11635 = float2(0.9900000095367431640625f, u.y);
            }
            else
            {
                if (d == 1)
                {
                    _11644 = float2(0.00999999977648258209228515625f, u.y);
                }
                else
                {
                    if (d == 2)
                    {
                        _11653 = float2(u.x, 0.9900000095367431640625f);
                    }
                    else
                    {
                        _11653 = float2(u.x, 0.00999999977648258209228515625f);
                    }
                    _11644 = _11653;
                }
                _11635 = _11644;
            }
            float2 nbrU = _11635;
            int2 param_21 = cell + _step;
            int param_22 = row;
            float2 param_23 = nbrU;
            int rNbr = effectiveRoomAt(param_21, param_22, param_23);
            bool _11678 = rHere == rNbr;
            bool _11687;
            if (!_11678)
            {
                _11687 = (rHere == 0) && (rNbr == 0);
            }
            else
            {
                _11687 = _11678;
            }
            if (_11687)
            {
                continue;
            }
            if (d == 0)
            {
                _11694 = float2(0.0f, u.y);
            }
            else
            {
                if (d == 1)
                {
                    _11703 = float2(1.0f, u.y);
                }
                else
                {
                    if (d == 2)
                    {
                        _11712 = float2(u.x, 0.0f);
                    }
                    else
                    {
                        _11712 = float2(u.x, 1.0f);
                    }
                    _11703 = _11712;
                }
                _11694 = _11703;
            }
            float2 edgeLocal = _11694;
            float2 edgePos = float2(cell) + edgeLocal;
            float2 dirF = float2(_step);
            float hA = ((0.5f - heightMap.SampleLevel(_heightMap_sampler, ((edgePos + (dirF * 0.0500000007450580596923828125f)) * ambient_frame.z) / gridSize, 0.0f).x) * 128.0f) - here.z;
            float hB = ((0.5f - heightMap.SampleLevel(_heightMap_sampler, ((edgePos - (dirF * 0.0500000007450580596923828125f)) * ambient_frame.z) / gridSize, 0.0f).x) * 128.0f) - here.z;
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
            int part = data.z & 7;
            if (part != 0)
            {
                float _11985;
                if (part <= 2)
                {
                    _11985 = abs(u.x - u.y) * 0.707106769084930419921875f;
                }
                else
                {
                    _11985 = abs((u.x + u.y) - 1.0f) * 0.707106769084930419921875f;
                }
                float dist_5 = _11985;
                if (dist_5 < 0.560000002384185791015625f)
                {
                    float2 _12012;
                    if (part <= 2)
                    {
                        _12012 = (0.5f * (u.x + u.y)).xx;
                    }
                    else
                    {
                        _12012 = float2(0.5f * ((u.x - u.y) + 1.0f), 0.5f * ((u.y - u.x) + 1.0f));
                    }
                    float2 edgeLocal_1 = _12012;
                    float2 edgePos_1 = float2(cell) + edgeLocal_1;
                    float hD = ((0.5f - heightMap.SampleLevel(_heightMap_sampler, (edgePos_1 * ambient_frame.z) / gridSize, 0.0f).x) * 128.0f) - here.z;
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

float dynamicSimOccAt(float3 q, float pad)
{
    if (ambient_shadowView.w <= 0.5f)
    {
        return 0.0f;
    }
    float2 scene = float2(32.0f * (q.x - q.y), (16.0f * (q.x + q.y)) - (40.0f * q.z)) + ambient_frame.xy;
    uint _6119_dummy_parameter;
    float2 wSize = float2(int2(spvTextureSize(worldDepthMap, uint(0), _6119_dummy_parameter)));
    float2 wp = ambient_shadowView.xy + (scene * ambient_shadowView.z);
    bool _6132 = any(bool2(wp.x < 0.5f.xx.x, wp.y < 0.5f.xx.y));
    bool _6142;
    if (!_6132)
    {
        float2 _6139 = wSize - 0.5f.xx;
        _6142 = any(bool2(wp.x >= _6139.x, wp.y >= _6139.y));
    }
    else
    {
        _6142 = _6132;
    }
    if (_6142)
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
    float4 param = wFront;
    float4 param_1 = wBack;
    float param_2 = key;
    float param_3 = key;
    float param_4 = pad;
    float param_5 = 0.039999999105930328369140625f;
    float4 inSim = simSpanOcc(param, param_1, param_2, param_3, param_4, param_5);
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
    bool _12977 = wpC.x < (ambient_dynShadowBounds.x - 8.0f);
    bool _12987;
    if (!_12977)
    {
        _12987 = wpC.y < (ambient_dynShadowBounds.y - 8.0f);
    }
    else
    {
        _12987 = _12977;
    }
    bool _12997;
    if (!_12987)
    {
        _12997 = wpC.x > (ambient_dynShadowBounds.z + 8.0f);
    }
    else
    {
        _12997 = _12987;
    }
    bool _13007;
    if (!_12997)
    {
        _13007 = wpC.y > (ambient_dynShadowBounds.w + 8.0f);
    }
    else
    {
        _13007 = _12997;
    }
    if (_13007)
    {
        return 0.0f;
    }
    uint _13014_dummy_parameter;
    float2 wSize = float2(int2(spvTextureSize(worldDepthMap, uint(0), _13014_dummy_parameter)));
    bool _13019 = any(bool2(wpC.x < 8.0f.xx.x, wpC.y < 8.0f.xx.y));
    bool _13029;
    if (!_13019)
    {
        float2 _13026 = wSize - 8.0f.xx;
        _13029 = any(bool2(wpC.x >= _13026.x, wpC.y >= _13026.y));
    }
    else
    {
        _13029 = _13019;
    }
    if (_13029)
    {
        return 0.0f;
    }
    float2 param = wpC;
    float2 param_1 = wSize;
    if (!coversCaster(param, param_1))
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
        float wy = _13110[iy + 2];
        for (int ix = -2; ix <= 2; ix++)
        {
            float3 q = float3(here.xy + (float2(float(ix), float(iy)) * 0.0500000007450580596923828125f), here.z + 0.054999999701976776123046875f);
            float3 param_2 = q;
            float param_3 = 0.100000001490116119384765625f;
            acc += (dynamicSimOccAt(param_2, param_3) * (_13110[ix + 2] * wy));
        }
    }
    return clamp(1.0f - exp((-acc) * 2.599999904632568359375f), 0.0f, 1.0f);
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
    bool _12783 = p.x < (-0.5f);
    bool _12790;
    if (!_12783)
    {
        _12790 = p.y < (-0.5f);
    }
    else
    {
        _12790 = _12783;
    }
    bool _12799;
    if (!_12790)
    {
        _12799 = p.x >= float(aoSize);
    }
    else
    {
        _12799 = _12790;
    }
    bool _12808;
    if (!_12799)
    {
        _12808 = p.y >= float(aoSize);
    }
    else
    {
        _12808 = _12799;
    }
    if (_12808)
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

float voxelGroundAO(float3 here, float simContact, int levelRow, int2 vSize, out float outContact)
{
    float2 param = here.xy;
    int param_1 = levelRow;
    int2 param_2 = vSize;
    float3 baked = sampleBakedGroundAO(param, param_1, param_2);
    float staticContact = clamp(baked.x * 0.7799999713897705078125f, 0.0f, 1.0f);
    float combinedContact = max(staticContact, simContact);
    outContact = staticContact + ((combinedContact - staticContact) * lerp(1.0f, 0.519999980926513671875f, staticContact));
    float staticHemi = clamp(baked.z, 0.0f, 1.0f);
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
        float sy = ambient_view.y + ((snapScene.y + _13204[r]) * scale);
        bool _13215 = sy < 0.0f;
        bool _13224;
        if (!_13215)
        {
            _13224 = sy > float(limit.y);
        }
        else
        {
            _13224 = _13215;
        }
        if (_13224)
        {
            continue;
        }
        int iy = int(floor(sy));
        for (int c = -6; c <= 6; c++)
        {
            float sx = ambient_view.x + ((snapScene.x + (float(c) * 2.5f)) * scale);
            bool _13254 = sx < 0.0f;
            bool _13263;
            if (!_13254)
            {
                _13263 = sx > float(limit.x);
            }
            else
            {
                _13263 = _13254;
            }
            if (_13263)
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

int storyRowAt(int2 cell, float z, float fallbackBase, float margin)
{
    int stories = indoorStories();
    int2 param = cell;
    int param_1 = 0;
    float param_2 = fallbackBase;
    float base0 = floorAt(param, param_1, param_2);
    return clamp(int(floor(((z - base0) + margin) / 2.9500000476837158203125f)), 0, stories - 1);
}

float wallCornerAO(float3 here, float2 horizN)
{
    float2 planePos = here.xy + ambient_frame.w.xx;
    float2 at = planePos + (horizN * 0.100000001490116119384765625f);
    int2 baseCell = int2(floor(at - 0.5f.xx));
    float occ = 0.0f;
    int2 _12350;
    int2 _12356;
    float2 _12383;
    float2 _12390;
    float2 _12401;
    float2 _12417;
    float2 _12428;
    float2 _12435;
    float2 _12469;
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
                    _12350 = int2(-1, 0);
                }
                else
                {
                    if (d == 1)
                    {
                        _12356 = int2(1, 0);
                    }
                    else
                    {
                        bool2 _12362 = (d == 2).xx;
                        _12356 = int2(_12362.x ? int2(0, -1).x : int2(0, 1).x, _12362.y ? int2(0, -1).y : int2(0, 1).y);
                    }
                    _12350 = _12356;
                }
                int2 _step = _12350;
                float perpWeight = 1.0f - smoothstep(0.7599999904632568359375f, 0.949999988079071044921875f, -dot(float2(_step), horizN));
                if (perpWeight <= 0.001000000047497451305389404296875f)
                {
                    continue;
                }
                if (d == 0)
                {
                    _12383 = cMin;
                }
                else
                {
                    if (d == 1)
                    {
                        _12390 = float2(cMax.x, cMin.y);
                    }
                    else
                    {
                        if (d == 2)
                        {
                            _12401 = cMin;
                        }
                        else
                        {
                            _12401 = float2(cMin.x, cMax.y);
                        }
                        _12390 = _12401;
                    }
                    _12383 = _12390;
                }
                float2 segA = _12383;
                if (d == 0)
                {
                    _12417 = float2(cMin.x, cMax.y);
                }
                else
                {
                    if (d == 1)
                    {
                        _12428 = cMax;
                    }
                    else
                    {
                        if (d == 2)
                        {
                            _12435 = float2(cMax.x, cMin.y);
                        }
                        else
                        {
                            _12435 = cMax;
                        }
                        _12428 = _12435;
                    }
                    _12417 = _12428;
                }
                float2 segB = _12417;
                float frontHemi = smoothstep(0.14000000059604644775390625f, 0.449999988079071044921875f, max(dot(segA - planePos, horizN), dot(segB - planePos, horizN)));
                if (frontHemi <= 0.001000000047497451305389404296875f)
                {
                    continue;
                }
                if (d <= 1)
                {
                    _12469 = float2(segA.x, clamp(at.y, cMin.y, cMax.y));
                }
                else
                {
                    _12469 = float2(clamp(at.x, cMin.x, cMax.x), segA.y);
                }
                float2 closest = _12469;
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

float foundationFenceAO(float3 here, float2 normal, float groundZ)
{
    float2 at = here.xy + ambient_frame.w.xx;
    int2 post = int2(floor(at + 0.5f.xx));
    float2 delta = at - float2(post);
    float depthShift = dot(delta, normal) / (normal.x + normal.y);
    float2 offset = delta - depthShift.xx;
    float dist = length(offset);
    if (dist >= 0.2599999904632568359375f)
    {
        return 0.0f;
    }
    bool diagonal = min(normal.x, normal.y) > 0.5f;
    int _2279;
    if (diagonal)
    {
        _2279 = 5;
    }
    else
    {
        _2279 = (normal.x > 0.5f) ? 4 : 1;
    }
    int outward = _2279;
    int2 param = post;
    int param_1 = 4;
    int param_2 = 0;
    int fences = maskCatAt(param, param_1, param_2);
    if ((fences & (outward | 16)) == 0)
    {
        return 0.0f;
    }
    int2 slab = int2(floor((float2(post) + offset) - (normal * 0.039999999105930328369140625f)));
    int2 param_3 = slab;
    int param_4 = 2;
    int param_5 = 0;
    if ((maskCatAt(param_3, param_4, param_5) & 8) == 0)
    {
        return 0.0f;
    }
    float z = here.z - (0.800000011920928955078125f * depthShift);
    int2 param_6 = slab;
    int param_7 = 0;
    float param_8 = groundZ;
    if (z > (floorAt(param_6, param_7, param_8) + 0.0199999995529651641845703125f))
    {
        return 0.0f;
    }
    int2 param_9 = post;
    int param_10 = 0;
    float param_11 = groundZ;
    float base = floorAt(param_9, param_10, param_11);
    float height = z - base;
    float coverage = smoothstep(-0.0599999986588954925537109375f, 0.0199999995529651641845703125f, height) * (1.0f - smoothstep(1.019999980926513671875f, 1.17999994754791259765625f, height));
    float soft = 1.0f - (dist / 0.2599999904632568359375f);
    return (coverage * ((0.36000001430511474609375f * exp((-dist) / 0.054999999701976776123046875f)) + ((0.23999999463558197021484375f * soft) * soft))) * (1.0f - smoothstep(0.1599999964237213134765625f, 0.2599999904632568359375f, dist));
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
    float _5057;
    if (f00 == 0)
    {
        _5057 = 0.0f;
    }
    else
    {
        _5057 = smoothstep(-pad, 0.039999999105930328369140625f, ((float(f00) / 256.0f) - 16.0f) - key) * smoothstep(-pad, 0.039999999105930328369140625f, key - ((float((r00.z * 256) + r00.w) / 256.0f) - 16.0f));
    }
    float v00 = _5057;
    float _5089;
    if (f10 == 0)
    {
        _5089 = 0.0f;
    }
    else
    {
        _5089 = smoothstep(-pad, 0.039999999105930328369140625f, ((float(f10) / 256.0f) - 16.0f) - key) * smoothstep(-pad, 0.039999999105930328369140625f, key - ((float((r10.z * 256) + r10.w) / 256.0f) - 16.0f));
    }
    float v10 = _5089;
    float _5121;
    if (f01 == 0)
    {
        _5121 = 0.0f;
    }
    else
    {
        _5121 = smoothstep(-pad, 0.039999999105930328369140625f, ((float(f01) / 256.0f) - 16.0f) - key) * smoothstep(-pad, 0.039999999105930328369140625f, key - ((float((r01.z * 256) + r01.w) / 256.0f) - 16.0f));
    }
    float v01 = _5121;
    float _5153;
    if (f11 == 0)
    {
        _5153 = 0.0f;
    }
    else
    {
        _5153 = smoothstep(-pad, 0.039999999105930328369140625f, ((float(f11) / 256.0f) - 16.0f) - key) * smoothstep(-pad, 0.039999999105930328369140625f, key - ((float((r11.z * 256) + r11.w) / 256.0f) - 16.0f));
    }
    float v11 = _5153;
    return lerp(lerp(v00, v10, f.x), lerp(v01, v11, f.x), f.y);
}

float dualViewHullAtPrecomp(float3 q, int2 oSize, int halfH, float topMarginHalf, int2 sliceMax, float2 lotSz, float spreadPx)
{
    float pad = 0.180000007152557373046875f + (0.0199999995529651641845703125f * spreadPx);
    float2 op0 = float2(((q.x - q.y) + lotSz.x) * 16.0f, (((q.x + q.y) * 8.0f) - (q.z * 20.0f)) + topMarginHalf);
    bool _5911 = any(bool2(op0.x < 0.0f.xx.x, op0.y < 0.0f.xx.y));
    bool _5921;
    if (!_5911)
    {
        _5921 = op0.x >= float(oSize.x);
    }
    else
    {
        _5921 = _5911;
    }
    bool _5930;
    if (!_5921)
    {
        _5930 = op0.y >= float(halfH);
    }
    else
    {
        _5930 = _5921;
    }
    if (_5930)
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
    bool _5997 = any(bool2(op1.x < 0.0f.xx.x, op1.y < 0.0f.xx.y));
    bool _6007;
    if (!_5997)
    {
        _6007 = op1.x >= float(oSize.x);
    }
    else
    {
        _6007 = _5997;
    }
    bool _6016;
    if (!_6007)
    {
        _6016 = op1.y >= float(halfH);
    }
    else
    {
        _6016 = _6007;
    }
    if (_6016)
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
    float _13620;
    for (int i = 0; i < 8; i++)
    {
        float3 o = _13544[i];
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
            _13620 = dualViewHullAtPrecomp(param_10, param_11, param_12, param_13, param_14, param_15, param_16);
        }
        else
        {
            _13620 = 0.0f;
        }
        float occ = _13620;
        sum += (occ * _13641[i]);
        wSum += _13641[i];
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
    bool _13705 = wp.x < (ambient_dynShadowBounds.x - 8.0f);
    bool _13715;
    if (!_13705)
    {
        _13715 = wp.y < (ambient_dynShadowBounds.y - 8.0f);
    }
    else
    {
        _13715 = _13705;
    }
    bool _13725;
    if (!_13715)
    {
        _13725 = wp.x > (ambient_dynShadowBounds.z + 8.0f);
    }
    else
    {
        _13725 = _13715;
    }
    bool _13735;
    if (!_13725)
    {
        _13735 = wp.y > (ambient_dynShadowBounds.w + 8.0f);
    }
    else
    {
        _13735 = _13725;
    }
    if (_13735)
    {
        return 0.0f;
    }
    uint _13742_dummy_parameter;
    float2 wSize = float2(int2(spvTextureSize(worldDepthMap, uint(0), _13742_dummy_parameter)));
    bool _13747 = any(bool2(wp.x < 6.0f.xx.x, wp.y < 6.0f.xx.y));
    bool _13757;
    if (!_13747)
    {
        float2 _13754 = wSize - 6.0f.xx;
        _13757 = any(bool2(wp.x >= _13754.x, wp.y >= _13754.y));
    }
    else
    {
        _13757 = _13747;
    }
    if (_13757)
    {
        return 0.0f;
    }
    float2 param_1 = wp;
    float2 param_2 = wSize;
    if (!coversCaster(param_1, param_2))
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
    float3 param_3 = float3(here.xy + (horizN * 0.14000000059604644775390625f), here.z);
    float param_4 = 0.14000000059604644775390625f;
    float o0 = dynamicSimOccAt(param_3, param_4);
    float3 param_5 = float3((here.xy + (horizN * 0.25f)) + (tang * 0.100000001490116119384765625f), here.z + 0.039999999105930328369140625f);
    float param_6 = 0.1500000059604644775390625f;
    float o1 = dynamicSimOccAt(param_5, param_6);
    float3 param_7 = float3((here.xy + (horizN * 0.25f)) - (tang * 0.100000001490116119384765625f), here.z + 0.039999999105930328369140625f);
    float param_8 = 0.1500000059604644775390625f;
    float o2 = dynamicSimOccAt(param_7, param_8);
    float3 param_9 = float3(here.xy + (horizN * 0.37999999523162841796875f), here.z - 0.0599999986588954925537109375f);
    float param_10 = 0.1599999964237213134765625f;
    float o3 = dynamicSimOccAt(param_9, param_10);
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
    float _12155;
    float _12163;
    float _12172;
    for (int d = 0; d < 4; d++)
    {
        if ((wEdges & (1 << d)) == 0)
        {
            continue;
        }
        if (d == 0)
        {
            _12155 = u.x;
        }
        else
        {
            if (d == 1)
            {
                _12163 = 1.0f - u.x;
            }
            else
            {
                if (d == 2)
                {
                    _12172 = u.y;
                }
                else
                {
                    _12172 = 1.0f - u.y;
                }
                _12163 = _12172;
            }
            _12155 = _12163;
        }
        float dist = _12155;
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

bool inCellPart(int part, float2 localU)
{
    if (part == 0)
    {
        return true;
    }
    float2 _2743;
    if (part == 1)
    {
        _2743 = float2(1.0f, -1.0f);
    }
    else
    {
        float2 _2749;
        if (part == 2)
        {
            _2749 = float2(-1.0f, 1.0f);
        }
        else
        {
            bool2 _2755 = (part == 3).xx;
            _2749 = float2(_2755.x ? (-1.0f).xx.x : 1.0f.xx.x, _2755.y ? (-1.0f).xx.y : 1.0f.xx.y);
        }
        _2743 = _2749;
    }
    float2 toward = _2743;
    return dot(localU - 0.5f.xx, toward) >= 0.0f;
}

float lampFoundationVis(float3 here, float3 lampLot, float topZ)
{
    bool3 _7124 = (here.z < lampLot.z).xxx;
    float3 lo = float3(_7124.x ? here.x : lampLot.x, _7124.y ? here.y : lampLot.y, _7124.z ? here.z : lampLot.z);
    bool3 _7134 = (here.z < lampLot.z).xxx;
    float3 hi = float3(_7134.x ? lampLot.x : here.x, _7134.y ? lampLot.y : here.y, _7134.z ? lampLot.z : here.z);
    if (topZ < (-1000.0f))
    {
        return 1.0f;
    }
    float depth = topZ - lo.z;
    bool _7148 = depth < 0.0599999986588954925537109375f;
    bool _7157;
    if (!_7148)
    {
        _7157 = hi.z < (topZ + 0.0500000007450580596923828125f);
    }
    else
    {
        _7157 = _7148;
    }
    if (_7157)
    {
        return 1.0f;
    }
    float t = depth / (hi.z - lo.z);
    float2 dirXY = hi.xy - lo.xy;
    float lenXY = length(dirXY);
    float2 _7187;
    if (lenXY > 9.9999997473787516355514526367188e-05f)
    {
        _7187 = (dirXY / lenXY.xx) * 0.039999999105930328369140625f;
    }
    else
    {
        _7187 = 0.0f.xx;
    }
    float2 p = ((lo.xy + (dirXY * t)) + _7187) + ambient_frame.w.xx;
    int2 c = int2(floor(p));
    int2 param = c;
    int param_1 = 0;
    int4 slab = indoorCell(param, param_1);
    bool _7214 = (slab.z & 8) == 0;
    bool _7230;
    if (!_7214)
    {
        int param_2 = slab.y;
        int param_3 = 0;
        float param_4 = topZ - 1.0f;
        _7230 = abs(floorHeight(param_2, param_3, param_4) - topZ) > 0.20000000298023223876953125f;
    }
    else
    {
        _7230 = _7214;
    }
    bool _7245;
    if (!_7230)
    {
        int param_5 = slab.z & 7;
        float2 param_6 = p - float2(c);
        _7245 = !inCellPart(param_5, param_6);
    }
    else
    {
        _7245 = _7230;
    }
    if (_7245)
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
    float _7416;
    for (int s = sMin; s <= sMax; s++)
    {
        float nomZ = base0 + (float(s) * 2.9500000476837158203125f);
        bool _7375 = nomZ > (zMin + 0.0500000007450580596923828125f);
        bool _7382;
        if (_7375)
        {
            _7382 = nomZ < (zMax - 0.0500000007450580596923828125f);
        }
        else
        {
            _7382 = _7375;
        }
        bool between = _7382;
        bool _7385 = onFlatFloor > 0.5f;
        bool _7394;
        if (_7385)
        {
            _7394 = lampLot.z < (here.z - 0.20000000298023223876953125f);
        }
        else
        {
            _7394 = _7385;
        }
        bool _7403;
        if (_7394)
        {
            _7403 = abs(here.z - nomZ) < 0.23999999463558197021484375f;
        }
        else
        {
            _7403 = _7394;
        }
        bool underReceiverFloor = _7403;
        if ((!between) && (!underReceiverFloor))
        {
            continue;
        }
        if (abs(dz) > 9.9999997473787516355514526367188e-05f)
        {
            _7416 = clamp((nomZ - lampLot.z) / dz, 0.0f, 1.0f);
        }
        else
        {
            _7416 = 1.0f;
        }
        float t = _7416;
        float2 p = lerp(lampLot.xy, here.xy, t.xx) + ambient_frame.w.xx;
        int2 c = int2(floor(p));
        int2 param_9 = c;
        int param_10 = s;
        int4 slab = indoorCell(param_9, param_10);
        int param_11 = slab.y;
        int param_12 = s;
        float param_13 = nomZ;
        float slabZ = floorHeight(param_11, param_12, param_13);
        bool _7463 = slabZ > (zMin + 0.0500000007450580596923828125f);
        bool _7470;
        if (_7463)
        {
            _7470 = slabZ < (zMax - 0.0500000007450580596923828125f);
        }
        else
        {
            _7470 = _7463;
        }
        bool slabBetween = _7470;
        bool _7473 = onFlatFloor > 0.5f;
        bool _7481;
        if (_7473)
        {
            _7481 = lampLot.z < (slabZ - 0.20000000298023223876953125f);
        }
        else
        {
            _7481 = _7473;
        }
        bool _7490;
        if (_7481)
        {
            _7490 = abs(here.z - slabZ) < 0.23999999463558197021484375f;
        }
        else
        {
            _7490 = _7481;
        }
        bool slabUnderFloor = _7490;
        bool _7493 = slabBetween || slabUnderFloor;
        bool _7499;
        if (_7493)
        {
            _7499 = slab.y != 0;
        }
        else
        {
            _7499 = _7493;
        }
        bool _7512;
        if (_7499)
        {
            int param_14 = slab.z & 7;
            float2 param_15 = p - float2(c);
            _7512 = inCellPart(param_14, param_15);
        }
        else
        {
            _7512 = _7499;
        }
        if (_7512)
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

int rayRoom(int2 cell, int4 ground, int row, float2 localU)
{
    bool _1780 = ground.y == 0;
    bool _1788;
    if (!_1780)
    {
        _1788 = (ground.w & 2) == 0;
    }
    else
    {
        _1788 = _1780;
    }
    if (_1788)
    {
        return 0;
    }
    int4 _1794;
    if (row == 0)
    {
        _1794 = ground;
    }
    else
    {
        int2 param = cell;
        int param_1 = row;
        _1794 = indoorCell(param, param_1);
    }
    int4 param_2 = _1794;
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
    uint _7556_dummy_parameter;
    int2 maskTexSize = int2(spvTextureSize(indoorMap, uint(0), _7556_dummy_parameter));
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
    float _7710;
    int _7766;
    float _7787;
    float _7810;
    float _7886;
    int2 _7958;
    float2 _8036;
    for (int i = 0; i < 28; i++)
    {
        bool _7650 = cell.x < 0;
        bool _7656;
        if (_7650)
        {
            _7656 = stepDir.x <= 0;
        }
        else
        {
            _7656 = _7650;
        }
        bool _7671;
        if (!_7656)
        {
            bool _7664 = cell.x >= maskTexSize.x;
            bool _7670;
            if (_7664)
            {
                _7670 = stepDir.x >= 0;
            }
            else
            {
                _7670 = _7664;
            }
            _7671 = _7670;
        }
        else
        {
            _7671 = _7656;
        }
        bool _7684;
        if (!_7671)
        {
            bool _7677 = cell.y < 0;
            bool _7683;
            if (_7677)
            {
                _7683 = stepDir.y <= 0;
            }
            else
            {
                _7683 = _7677;
            }
            _7684 = _7683;
        }
        else
        {
            _7684 = _7671;
        }
        bool _7698;
        if (!_7684)
        {
            bool _7691 = cell.y >= maskBandH;
            bool _7697;
            if (_7691)
            {
                _7697 = stepDir.y >= 0;
            }
            else
            {
                _7697 = _7691;
            }
            _7698 = _7697;
        }
        else
        {
            _7698 = _7684;
        }
        if (_7698)
        {
            break;
        }
        bool alongX = next.x < next.y;
        if (alongX)
        {
            _7710 = next.x;
        }
        else
        {
            _7710 = next.y;
        }
        float t = _7710;
        float segEnd = min(t, maxT);
        int cellCode0 = cellData.y;
        if ((segEnd > tPrev) && (cellCode0 != 0))
        {
            float zMid = here.z + ((0.5f * (tPrev + segEnd)) * rise);
            float cellBase0 = ambient_contact.w + (float(cellCode0 - 1) / 8.0f);
            int rowCell = clamp(int(floor(((zMid - cellBase0) + 0.0500000007450580596923828125f) / 2.9500000476837158203125f)), 0, stories - 1);
            if (rowCell == 0)
            {
                _7766 = cellData.z;
            }
            else
            {
                int2 param_9 = cell;
                int param_10 = 2;
                int param_11 = rowCell;
                _7766 = maskCatAt(param_9, param_10, param_11);
            }
            int part = _7766 & 7;
            if (part != 0)
            {
                if (part <= 2)
                {
                    _7787 = direction.x - direction.y;
                }
                else
                {
                    _7787 = direction.x + direction.y;
                }
                float denom = _7787;
                if (abs(denom) > 9.9999997473787516355514526367188e-05f)
                {
                    if (part <= 2)
                    {
                        _7810 = ((start.y - float(cell.y)) - (start.x - float(cell.x))) / denom;
                    }
                    else
                    {
                        _7810 = ((1.0f - (start.x - float(cell.x))) - (start.y - float(cell.y))) / denom;
                    }
                    float tDiag = _7810;
                    bool _7850 = tDiag > max(tPrev, 0.02999999932944774627685546875f);
                    bool _7857;
                    if (_7850)
                    {
                        _7857 = tDiag <= (segEnd + 9.9999997473787516355514526367188e-05f);
                    }
                    else
                    {
                        _7857 = _7850;
                    }
                    if (_7857)
                    {
                        float2 uDiag = (start + (direction * tDiag)) - float2(cell);
                        bool _7873 = all(bool2(uDiag.x >= (-0.00999999977648258209228515625f).xx.x, uDiag.y >= (-0.00999999977648258209228515625f).xx.y));
                        bool _7880;
                        if (_7873)
                        {
                            _7880 = all(bool2(uDiag.x <= 1.0099999904632568359375f.xx.x, uDiag.y <= 1.0099999904632568359375f.xx.y));
                        }
                        else
                        {
                            _7880 = _7873;
                        }
                        if (_7880)
                        {
                            if (rowCell == 0)
                            {
                                _7886 = cellBase0;
                            }
                            else
                            {
                                int2 param_12 = cell;
                                int param_13 = rowCell;
                                float param_14 = cellBase0 + (float(rowCell) * 2.9500000476837158203125f);
                                _7886 = floorAt(param_12, param_13, param_14);
                            }
                            float floorH = _7886;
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
            _7958 = int2(stepDir.x, 0);
        }
        else
        {
            _7958 = int2(0, stepDir.y);
        }
        int2 to = cell + _7958;
        int2 param_15 = to;
        int param_16 = 0;
        int param_17 = maskTexSize.x;
        int param_18 = maskBandH;
        int4 toData = indoorData(param_15, param_16, param_17, param_18);
        int toCode0 = toData.y;
        bool _7984 = t > 0.02999999932944774627685546875f;
        bool _7994;
        if (_7984)
        {
            _7994 = ((cellData.w | toData.w) & 2) != 0;
        }
        else
        {
            _7994 = _7984;
        }
        bool _8001;
        if (_7994)
        {
            _8001 = (cellCode0 | toCode0) != 0;
        }
        else
        {
            _8001 = _7994;
        }
        if (_8001)
        {
            float zCross = here.z + (t * rise);
            int param_19 = cellCode0;
            int param_20 = toCode0;
            float base0 = wallBase(param_19, param_20);
            int row = clamp(int(floor(((zCross - base0) + 0.0500000007450580596923828125f) / 2.9500000476837158203125f)), 0, stories - 1);
            float2 crossing = start + (direction * t);
            if (alongX)
            {
                _8036 = float2(float(stepDir.x), 0.0f);
            }
            else
            {
                _8036 = float2(0.0f, float(stepDir.y));
            }
            float2 edgeStep = _8036;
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
            bool _8083 = roomA != roomB;
            bool _8091;
            if (_8083)
            {
                _8091 = (roomA > 0) || (roomB > 0);
            }
            else
            {
                _8091 = _8083;
            }
            if (_8091)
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
    bool _5247 = xy.x < (-0.449999988079071044921875f);
    bool _5254;
    if (!_5247)
    {
        _5254 = xy.y < (-0.449999988079071044921875f);
    }
    else
    {
        _5254 = _5247;
    }
    bool _5264;
    if (!_5254)
    {
        _5264 = xy.x > (lotSz.x + 0.449999988079071044921875f);
    }
    else
    {
        _5264 = _5254;
    }
    bool _5274;
    if (!_5264)
    {
        _5274 = xy.y > (lotSz.y + 0.449999988079071044921875f);
    }
    else
    {
        _5274 = _5264;
    }
    if (_5274)
    {
        return false;
    }
    float2 param = xy;
    int param_1 = size;
    int2 cell = voxelCell(param, param_1);
    int2 delta = abs(cell - cachedCell);
    bool _5291 = cachedBounds.x == 0;
    bool _5302;
    if (_5291)
    {
        _5302 = max(delta.x, delta.y) < cachedBounds.y;
    }
    else
    {
        _5302 = _5291;
    }
    if (_5302)
    {
        return false;
    }
    int2 param_2 = cell;
    int2 param_3 = cachedCell;
    int4 param_4 = cachedBounds;
    int4 _5313 = voxelColumn(param_2, param_3, param_4);
    cachedCell = param_3;
    cachedBounds = param_4;
    int4 bounds = _5313;
    bool _5318 = bounds.x == 0;
    bool _5332;
    if (!_5318)
    {
        _5332 = qMinZ > ((float(bounds.x - 1) * 0.125f) - 3.61999988555908203125f);
    }
    else
    {
        _5332 = _5318;
    }
    if (_5332)
    {
        return false;
    }
    bool _5338 = bounds.y > 0;
    bool _5350;
    if (_5338)
    {
        _5350 = qMaxZ < ((float(bounds.y - 1) * 0.125f) - 4.38000011444091796875f);
    }
    else
    {
        _5350 = _5338;
    }
    if (_5350)
    {
        return false;
    }
    bool _5356 = bounds.z == 0;
    bool _5368;
    if (!_5356)
    {
        _5368 = qMinZ > ((float(bounds.z - 1) * 0.125f) - 3.61999988555908203125f);
    }
    else
    {
        _5368 = _5356;
    }
    if (_5368)
    {
        bool _5373 = bounds.w == 0;
        bool _5385;
        if (!_5373)
        {
            _5385 = qMaxZ < ((float(bounds.w - 1) * 0.125f) - 4.38000011444091796875f);
        }
        else
        {
            _5385 = _5373;
        }
        if (_5385)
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
    bool _5454 = maxR < 0.5f;
    bool _5465;
    if (!_5454)
    {
        _5465 = (maxR - 14.8999996185302734375f) < (kMin - pad);
    }
    else
    {
        _5465 = _5454;
    }
    if (_5465)
    {
        return 0.0f;
    }
    float4 gG = 0.0f.xxxx;
    bool _5475 = (kMin - pad) < (-15.0f);
    bool _5495;
    if (!_5475)
    {
        float4 param = floor(gR + 0.5f.xxxx) - 16.0f.xxxx;
        float param_1 = kMin - pad;
        float param_2 = kMin + kTop;
        _5495 = hullNeedsFraction(param, param_1, param_2);
    }
    else
    {
        _5495 = _5475;
    }
    if (_5495)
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
    bool _5703 = any(bool2(op0.x < 0.0f.xx.x, op0.y < 0.0f.xx.y));
    bool _5713;
    if (!_5703)
    {
        _5713 = op0.x >= float(oSize.x);
    }
    else
    {
        _5713 = _5703;
    }
    bool _5722;
    if (!_5713)
    {
        _5722 = op0.y >= float(halfH);
    }
    else
    {
        _5722 = _5713;
    }
    if (_5722)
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
    bool _5810 = any(bool2(op1.x < 0.0f.xx.x, op1.y < 0.0f.xx.y));
    bool _5820;
    if (!_5810)
    {
        _5820 = op1.x >= float(oSize.x);
    }
    else
    {
        _5820 = _5810;
    }
    bool _5829;
    if (!_5820)
    {
        _5829 = op1.y >= float(halfH);
    }
    else
    {
        _5829 = _5820;
    }
    if (_5829)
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
    float2 _6879 = (-marginPx).xx;
    bool _6881 = any(bool2(op0Mid.x < _6879.x, op0Mid.y < _6879.y));
    bool _6893;
    if (!_6881)
    {
        _6893 = op0Mid.x >= (float(oSize.x) + marginPx);
    }
    else
    {
        _6893 = _6881;
    }
    bool _6904;
    if (!_6893)
    {
        _6904 = op0Mid.y >= (float(halfH) + marginPx);
    }
    else
    {
        _6904 = _6893;
    }
    if (_6904)
    {
        return;
    }
    float3 qBMid = float3(lotSz.y - qMid.y, qMid.x, qMid.z);
    float2 op1Mid = float2(((qBMid.x - qBMid.y) + lotSz.x) * 16.0f, (((qBMid.x + qBMid.y) * 8.0f) - (qBMid.z * 20.0f)) + topMarginHalf);
    float2 _6945 = (-marginPx).xx;
    bool _6947 = any(bool2(op1Mid.x < _6945.x, op1Mid.y < _6945.y));
    bool _6959;
    if (!_6947)
    {
        _6959 = op1Mid.x >= (float(oSize.x) + marginPx);
    }
    else
    {
        _6959 = _6947;
    }
    bool _6970;
    if (!_6959)
    {
        _6970 = op1Mid.y >= (float(halfH) + marginPx);
    }
    else
    {
        _6970 = _6959;
    }
    if (_6970)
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
    float3 _7058[4] = { -offA, -offB, offB, offA };
    float3 offsets[4] = _7058;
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
        float4 _7107 = min(laneLit, (1.0f - occ).xxxx);
        int4 _7110 = i.xxxx;
        bool4 _7111 = bool4(int4(0, 1, 2, 3).x == _7110.x, int4(0, 1, 2, 3).y == _7110.y, int4(0, 1, 2, 3).z == _7110.z, int4(0, 1, 2, 3).w == _7110.w);
        laneLit = float4(_7111.x ? _7107.x : laneLit.x, _7111.y ? _7107.y : laneLit.y, _7111.z ? _7107.z : laneLit.z, _7111.w ? _7107.w : laneLit.w);
    }
}

float dynamicSimOccInterval(float2 wp, float2 wSize, float kMin, float kMax, float pad)
{
    bool _6536 = any(bool2(wp.x < 0.5f.xx.x, wp.y < 0.5f.xx.y));
    bool _6546;
    if (!_6536)
    {
        float2 _6543 = wSize - 0.5f.xx;
        _6546 = any(bool2(wp.x >= _6543.x, wp.y >= _6543.y));
    }
    else
    {
        _6546 = _6536;
    }
    if (_6546)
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
    bool _6662 = wpMid.x < (ambient_dynShadowBounds.x - rBound);
    bool _6673;
    if (!_6662)
    {
        _6673 = wpMid.y < (ambient_dynShadowBounds.y - rBound);
    }
    else
    {
        _6673 = _6662;
    }
    bool _6684;
    if (!_6673)
    {
        _6684 = wpMid.x > (ambient_dynShadowBounds.z + rBound);
    }
    else
    {
        _6684 = _6673;
    }
    bool _6695;
    if (!_6684)
    {
        _6695 = wpMid.y > (ambient_dynShadowBounds.w + rBound);
    }
    else
    {
        _6695 = _6684;
    }
    if (_6695)
    {
        return;
    }
    bool _6703 = any(bool2(wpMid.x < (-3.0f).xx.x, wpMid.y < (-3.0f).xx.y));
    bool _6713;
    if (!_6703)
    {
        float2 _6710 = wSize + 3.0f.xx;
        _6713 = any(bool2(wpMid.x >= _6710.x, wpMid.y >= _6710.y));
    }
    else
    {
        _6713 = _6703;
    }
    if (_6713)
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
    bool _4465 = any(bool2(wp.x < 1.0f.xx.x, wp.y < 1.0f.xx.y));
    bool _4475;
    if (!_4465)
    {
        float2 _4472 = wSize - 1.0f.xx;
        _4475 = any(bool2(wp.x >= _4472.x, wp.y >= _4472.y));
    }
    else
    {
        _4475 = _4465;
    }
    if (_4475)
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
        uint _4715_dummy_parameter;
        float2 wSize = float2(int2(spvTextureSize(worldDepthMap, uint(0), _4715_dummy_parameter)));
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
    bool _4786 = any(bool2(pixel.x < 0.0f.xx.x, pixel.y < 0.0f.xx.y));
    bool _4795;
    if (!_4786)
    {
        _4795 = pixel.x >= ambient_extent.x;
    }
    else
    {
        _4795 = _4786;
    }
    bool _4804;
    if (!_4795)
    {
        _4804 = pixel.y >= ambient_extent.y;
    }
    else
    {
        _4804 = _4795;
    }
    if (_4804)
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
    uint _8268_dummy_parameter;
    float2 gridSize = float2(int2(spvTextureSize(heightMap, uint(0), _8268_dummy_parameter)));
    int2 hMax = int2(gridSize) - int2(1, 1);
    uint _8278_dummy_parameter;
    int2 vSize = int2(spvTextureSize(voxelMap, uint(0), _8278_dummy_parameter));
    bool hasVoxels = vSize.x > 1;
    float2 invVSize = 1.0f.xx / float2(max(vSize, int2(1, 1)));
    uint _8292_dummy_parameter;
    float2 wSize = float2(int2(spvTextureSize(worldDepthMap, uint(0), _8292_dummy_parameter)));
    int _8296;
    if (hasVoxels)
    {
        int2 param = vSize;
        _8296 = voxelAoRows(param);
    }
    else
    {
        _8296 = 1;
    }
    int vAoRows = _8296;
    int vHalfH = ((vSize.x / 2) + 128) + (256 * vAoRows);
    uint _8315_dummy_parameter;
    int columnSize = int2(spvTextureSize(contactMap, uint(0), _8315_dummy_parameter)).x;
    bool hasColBounds = hasVoxels && (columnSize > 1);
    int2 cachedColumn = int2(-1, -1);
    int4 cachedBounds = int4(0, 0, 0, 0);
    float vTopMarginHalf = float(64 + (256 * vAoRows));
    int2 vSliceMax = int2(vSize.x - 1, vHalfH - 1);
    float2 lotSz = max(ambient_drift.zw, 1.0f.xx);
    float2 rayProj = float2(32.0f * (outDir.x - outDir.y), (16.0f * (outDir.x + outDir.y)) - (40.0f * outDir.z));
    float projLen = length(rayProj);
    float2 _8366;
    if (projLen > 0.001000000047497451305389404296875f)
    {
        _8366 = rayProj / projLen.xx;
    }
    else
    {
        _8366 = float2(1.0f, 0.0f);
    }
    float2 rayDirPx = _8366;
    float2 rayPerp = float2(-rayDirPx.y, rayDirPx.x);
    float wScale = max(ambient_shadowView.z, 0.5f);
    float drBase = clamp(1.5f / max(projLen, 20.0f), 0.05200000107288360595703125f, 0.0719999969005584716796875f);
    float spanR = rEnd - rStart;
    float farAccel = max(0.0f, (spanR - (32.0f * drBase)) / 496.0f);
    float signedKeyRate = (outDir.x + outDir.y) + (0.800000011920928955078125f * outDir.z);
    float keyRate = abs(signedKeyRate);
    float keyPerPx = signedKeyRate / max(projLen * wScale, 1.0f);
    float horizLen = length(outDir.xy);
    float2 _8433;
    if (horizLen > 9.9999997473787516355514526367188e-05f)
    {
        _8433 = outDir.xy / horizLen.xx;
    }
    else
    {
        _8433 = float2(1.0f, 0.0f);
    }
    float2 lampAzimuth = _8433;
    float2 _8446;
    if (horizLen > 9.9999997473787516355514526367188e-05f)
    {
        _8446 = (float2(-outDir.y, outDir.x) / horizLen.xx) * 1.4500000476837158203125f;
    }
    else
    {
        _8446 = float2(1.4500000476837158203125f, 0.0f);
    }
    float2 perpTexel = _8446;
    float lightRadiusScenePx = isFire ? 11.0f : 7.0f;
    float2 diskJitter = 0.0f.xx;
    bool3 _8475 = (abs(outDir.z) < 0.920000016689300537109375f).xxx;
    float3 refAxis = float3(_8475.x ? float3(0.0f, 0.0f, 1.0f).x : float3(1.0f, 0.0f, 0.0f).x, _8475.y ? float3(0.0f, 0.0f, 1.0f).y : float3(1.0f, 0.0f, 0.0f).y, _8475.z ? float3(0.0f, 0.0f, 1.0f).z : float3(1.0f, 0.0f, 0.0f).z);
    float3 coneU = normalize(cross(outDir, refAxis));
    float3 coneV = cross(outDir, coneU);
    float4 laneLit = 1.0f.xxxx;
    float2 simLaneLit = 1.0f.xx;
    float lampChebRate = max(max(abs(outDir.x), abs(outDir.y)), 9.9999997473787516355514526367188e-05f);
    float r = rStart;
    float solidRun = 0.0f;
    float lit = 1.0f;
    float _8611;
    float _8715;
    float _9014;
    float _9216;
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
        if (hasColBounds && false)
        {
            float3 qStart = lampLot + (outDir * r);
            float3 param_1 = qStart;
            float3 param_2 = lampLot;
            bool param_3 = isFire;
            bool _8555 = lampSampleMode(param_1, param_2, param_3) == 1;
            bool _8561;
            if (_8555)
            {
                _8561 = qStart.x >= 0.0f;
            }
            else
            {
                _8561 = _8555;
            }
            bool _8567;
            if (_8561)
            {
                _8567 = qStart.y >= 0.0f;
            }
            else
            {
                _8567 = _8561;
            }
            bool _8575;
            if (_8567)
            {
                _8575 = qStart.x < lotSz.x;
            }
            else
            {
                _8575 = _8567;
            }
            bool _8583;
            if (_8575)
            {
                _8583 = qStart.y < lotSz.y;
            }
            else
            {
                _8583 = _8575;
            }
            if (_8583)
            {
                float2 param_4 = qStart.xy;
                int param_5 = columnSize;
                int2 param_6 = voxelCell(param_4, param_5);
                int2 param_7 = cachedColumn;
                int4 param_8 = cachedBounds;
                int4 _8598 = voxelColumn(param_6, param_7, param_8);
                cachedColumn = param_7;
                cachedBounds = param_8;
                int4 column = _8598;
                if (column.x == 0)
                {
                    int dCheb = column.y;
                    if (dCheb >= 2)
                    {
                        _8611 = min(r + max(dr, (float(dCheb - 1) * 0.125f) / lampChebRate), rEnd);
                    }
                    else
                    {
                        _8611 = rNext;
                    }
                    r = _8611;
                    continue;
                }
            }
        }
        float rMid = r + (0.5f * stepLen);
        float3 q = lampLot + (outDir * rMid);
        float3 param_9 = q;
        float3 param_10 = lampLot;
        bool param_11 = isFire;
        int sampleMode = lampSampleMode(param_9, param_10, param_11);
        if (sampleMode != 0)
        {
            float2 texel = (q.xy + ambient_frame.w.xx) * ambient_frame.z;
            bool _8665 = all(bool2(texel.x >= 1.0f.xx.x, texel.y >= 1.0f.xx.y));
            bool _8674;
            if (_8665)
            {
                float2 _8671 = gridSize - 1.0f.xx;
                _8674 = all(bool2(texel.x <= _8671.x, texel.y <= _8671.y));
            }
            else
            {
                _8674 = _8665;
            }
            if (_8674)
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
                        _8715 = smoothstep(0.4199999868869781494140625f, 0.7200000286102294921875f, radial);
                    }
                    else
                    {
                        _8715 = (1.0f - smoothstep(0.2599999904632568359375f, 0.4199999868869781494140625f, radial)) * smoothstep(0.5f, 0.680000007152557373046875f, lampLot.z - q.z);
                    }
                    sourceFade *= _8715;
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
                        bool _8784 = !hasColBounds;
                        bool _8812;
                        if (!_8784)
                        {
                            float2 param_12 = q.xy;
                            float param_13 = q.z - halfDz;
                            float param_14 = q.z + halfDz;
                            int param_15 = columnSize;
                            float2 param_16 = lotSz;
                            int2 param_17 = cachedColumn;
                            int4 param_18 = cachedBounds;
                            bool _8809 = voxelColumnOverlap(param_12, param_13, param_14, param_15, param_16, param_17, param_18);
                            cachedColumn = param_17;
                            cachedBounds = param_18;
                            _8812 = _8809;
                        }
                        else
                        {
                            _8812 = _8784;
                        }
                        if (_8812)
                        {
                            float3 param_19 = q;
                            float3 param_20 = dQ;
                            float3 param_21 = coneU;
                            float3 param_22 = coneV;
                            float param_23 = rTiles;
                            float param_24 = pad;
                            float param_25 = kTop;
                            float param_26 = fade;
                            int2 param_27 = vSize;
                            int param_28 = vHalfH;
                            float param_29 = vTopMarginHalf;
                            int2 param_30 = vSliceMax;
                            float2 param_31 = lotSz;
                            float2 param_32 = invVSize;
                            float4 param_33 = laneLit;
                            stepHullCone4(param_19, param_20, param_21, param_22, param_23, param_24, param_25, param_26, param_27, param_28, param_29, param_30, param_31, param_32, param_33);
                            laneLit = param_33;
                        }
                    }
                    else
                    {
                        float3 qA = float3(lampLot.xy + (lampAzimuth * 0.4199999868869781494140625f), q.z);
                        float3 qB = float3(lampLot.xy - (lampAzimuth * 0.4199999868869781494140625f), q.z);
                        bool _8871 = !hasColBounds;
                        bool _8926;
                        if (!_8871)
                        {
                            float2 param_34 = qA.xy;
                            float param_35 = q.z - halfDz;
                            float param_36 = q.z + halfDz;
                            int param_37 = columnSize;
                            float2 param_38 = lotSz;
                            int2 param_39 = cachedColumn;
                            int4 param_40 = cachedBounds;
                            bool _8896 = voxelColumnOverlap(param_34, param_35, param_36, param_37, param_38, param_39, param_40);
                            cachedColumn = param_39;
                            cachedBounds = param_40;
                            bool _8925;
                            if (_8896)
                            {
                                float2 param_41 = qB.xy;
                                float param_42 = q.z - halfDz;
                                float param_43 = q.z + halfDz;
                                int param_44 = columnSize;
                                float2 param_45 = lotSz;
                                int2 param_46 = cachedColumn;
                                int4 param_47 = cachedBounds;
                                bool _8922 = voxelColumnOverlap(param_41, param_42, param_43, param_44, param_45, param_46, param_47);
                                cachedColumn = param_46;
                                cachedBounds = param_47;
                                _8925 = _8922;
                            }
                            else
                            {
                                _8925 = _8896;
                            }
                            _8926 = _8925;
                        }
                        else
                        {
                            _8926 = _8871;
                        }
                        if (_8926)
                        {
                            float4 litA = laneLit;
                            float4 litB = laneLit;
                            float3 param_48 = qA;
                            float3 param_49 = dQ;
                            float3 param_50 = coneU;
                            float3 param_51 = coneV;
                            float param_52 = rTiles;
                            float param_53 = pad;
                            float param_54 = kTop;
                            float param_55 = fade;
                            int2 param_56 = vSize;
                            int param_57 = vHalfH;
                            float param_58 = vTopMarginHalf;
                            int2 param_59 = vSliceMax;
                            float2 param_60 = lotSz;
                            float2 param_61 = invVSize;
                            float4 param_62 = litA;
                            stepHullCone4(param_48, param_49, param_50, param_51, param_52, param_53, param_54, param_55, param_56, param_57, param_58, param_59, param_60, param_61, param_62);
                            litA = param_62;
                            if (any(bool4(litA.x < laneLit.x, litA.y < laneLit.y, litA.z < laneLit.z, litA.w < laneLit.w)))
                            {
                                float3 param_63 = qB;
                                float3 param_64 = dQ;
                                float3 param_65 = coneU;
                                float3 param_66 = coneV;
                                float param_67 = rTiles;
                                float param_68 = pad;
                                float param_69 = kTop;
                                float param_70 = fade;
                                int2 param_71 = vSize;
                                int param_72 = vHalfH;
                                float param_73 = vTopMarginHalf;
                                int2 param_74 = vSliceMax;
                                float2 param_75 = lotSz;
                                float2 param_76 = invVSize;
                                float4 param_77 = litB;
                                stepHullCone4(param_63, param_64, param_65, param_66, param_67, param_68, param_69, param_70, param_71, param_72, param_73, param_74, param_75, param_76, param_77);
                                litB = param_77;
                                laneLit = max(litA, litB);
                            }
                        }
                    }
                    if (true && (sampleMode == 1))
                    {
                        if (onSim > 0.5f)
                        {
                            _9014 = smoothstep(0.4000000059604644775390625f, 0.64999997615814208984375f, dToReceiver);
                        }
                        else
                        {
                            _9014 = 1.0f;
                        }
                        float simLampGuard = _9014;
                        if (simLampGuard > 0.00999999977648258209228515625f)
                        {
                            float rSimPx = clamp(0.3499999940395355224609375f + ((isFire ? 2.400000095367431640625f : 1.75f) * coneFrac), 0.3499999940395355224609375f, 2.400000095367431640625f) * wScale;
                            float3 param_78 = lampLot + (simRay * rMid);
                            float3 param_79 = simRay * stepLen;
                            float param_80 = 0.180000007152557373046875f;
                            float param_81 = rSimPx;
                            float2 param_82 = rayPerp;
                            float param_83 = (((onFlatFloor > 0.5f) && (onSim < 0.5f)) ? sourceFade : fade) * simLampGuard;
                            float2 param_84 = wSize;
                            float2 param_85 = simLaneLit;
                            stepSimCone2(param_78, param_79, param_80, param_81, param_82, param_83, param_84, param_85);
                            simLaneLit = param_85;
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
                    bool _9097 = sampleMode == 1;
                    bool _9105;
                    if (_9097)
                    {
                        _9105 = (onSim < 0.5f) || (dToReceiver > 0.449999988079071044921875f);
                    }
                    else
                    {
                        _9105 = _9097;
                    }
                    if (_9105)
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
                                _9216 = solidRun + stepLen;
                            }
                            else
                            {
                                _9216 = max(0.0f, solidRun - (2.0f * stepLen));
                            }
                            solidRun = _9216;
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
                        float3 param_86 = q;
                        float param_87 = spreadPx;
                        float2 param_88 = rayPerp;
                        float2 param_89 = rayDirPx;
                        float param_90 = keyPerPx;
                        float param_91 = shellDepth;
                        float param_92 = frontSoft;
                        float2 param_93 = diskJitter;
                        float2 seen = hiddenAtSoft(param_86, param_87, param_88, param_89, param_90, param_91, param_92, param_93);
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

float3 snowLampLight(float3 light, float coverage)
{
    float peak = max(light.x, max(light.y, light.z));
    if ((peak <= 0.2199999988079071044921875f) || (coverage <= 0.001000000047497451305389404296875f))
    {
        return light;
    }
    float excess = peak - 0.2199999988079071044921875f;
    float compressed = 0.2199999988079071044921875f + (excess / (1.0f + (2.7999999523162841796875f * excess)));
    return light * lerp(1.0f, compressed / peak, smoothstep(0.001000000047497451305389404296875f, 0.3499999940395355224609375f, coverage));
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
    float4 tap = bounceMap.SampleLevel(_bounceMap_sampler, uv, 0.0f);
    float3 _13968;
    if (tap.w > 0.0199999995529651641845703125f)
    {
        _13968 = tap.xyz / max(tap.w, 0.0500000007450580596923828125f).xxx;
    }
    else
    {
        _13968 = 0.0f.xxx;
    }
    return _13968;
}

float3 gatherRoomBounceGI(float3 here, float2 horizN, float2 nLotXY, float isVertical, float onFlatFloor, float onDynamicSim, int storiesCount)
{
    uint _13985_dummy_parameter;
    int2 bSize = int2(spvTextureSize(bounceMap, uint(0), _13985_dummy_parameter));
    bool _13988 = bSize.x <= 1;
    bool _13996;
    if (!_13988)
    {
        _13996 = ambient_skyExtra.w <= 0.001000000047497451305389404296875f;
    }
    else
    {
        _13996 = _13988;
    }
    if (_13996)
    {
        return 0.0f.xxx;
    }
    int orient = int(ambient_clouds.z + 0.5f);
    float2 _14009;
    if ((orient & 1) == 0)
    {
        _14009 = ambient_drift.zw;
    }
    else
    {
        _14009 = ambient_drift.wz;
    }
    float2 camLotSz = max(_14009, 1.0f.xx);
    bool2 _14026 = (length(horizN) > 0.1500000059604644775390625f).xx;
    float2 surfFwd = normalize(lerp(0.707106769084930419921875f.xx, float2(_14026.x ? horizN.x : 0.707106769084930419921875f.xx.x, _14026.y ? horizN.y : 0.707106769084930419921875f.xx.y), isVertical.xx));
    float frontPush = lerp(0.300000011920928955078125f, 0.0f, max(onFlatFloor, onDynamicSim));
    float2 probeXY = here.xy + (surfFwd * frontPush);
    float2 atHere = probeXY + ambient_frame.w.xx;
    int2 cellHere = int2(floor(atHere));
    int2 param = cellHere;
    int param_1 = 0;
    int4 data = indoorCell(param, param_1);
    int param_2 = data.y;
    int param_3 = 0;
    float param_4 = here.z;
    float base = floorHeight(param_2, param_3, param_4);
    int levelRow = clamp(int(floor(((here.z - base) + 0.180000007152557373046875f) / 2.9500000476837158203125f)), 0, storiesCount - 1);
    int4 param_5 = data;
    bool clearFloor = structureDistance(param_5) >= 3;
    if (levelRow > 0)
    {
        int2 param_6 = cellHere;
        int param_7 = levelRow;
        data = indoorCell(param_6, param_7);
    }
    int4 param_8 = data;
    float2 param_9 = atHere - float2(cellHere);
    int roomHere = cellRoom(param_8, param_9);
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
    float2 _14203;
    float2 _14210;
    float2 _14217;
    float _14234;
    float _14241;
    float _14249;
    float _14257;
    for (int k = 0; k < 5; k++)
    {
        if (k == 0)
        {
            _14203 = off0;
        }
        else
        {
            if (k == 1)
            {
                _14210 = off1;
            }
            else
            {
                if (k == 2)
                {
                    _14217 = off2;
                }
                else
                {
                    bool2 _14226 = (k == 3).xx;
                    _14217 = float2(_14226.x ? off3.x : off4.x, _14226.y ? off3.y : off4.y);
                }
                _14210 = _14217;
            }
            _14203 = _14210;
        }
        float2 offK = _14203;
        if (k == 0)
        {
            _14234 = w0;
        }
        else
        {
            if (k == 1)
            {
                _14241 = w14.x;
            }
            else
            {
                if (k == 2)
                {
                    _14249 = w14.y;
                }
                else
                {
                    if (k == 3)
                    {
                        _14257 = w14.z;
                    }
                    else
                    {
                        _14257 = w14.w;
                    }
                    _14249 = _14257;
                }
                _14241 = _14249;
            }
            _14234 = _14241;
        }
        float wK = _14234;
        float2 qXY = probeXY + offK;
        bool _14275 = any(bool2(qXY.x < 0.0f.xx.x, qXY.y < 0.0f.xx.y));
        bool _14283;
        if (!_14275)
        {
            _14283 = any(bool2(qXY.x >= camLotSz.x, qXY.y >= camLotSz.y));
        }
        else
        {
            _14283 = _14275;
        }
        if (_14283)
        {
            continue;
        }
        float2 qAt = qXY + ambient_frame.w.xx;
        int2 qCell = int2(floor(qAt));
        bool _14298 = !clearFloor;
        bool _14313;
        if (_14298)
        {
            int2 param_10 = qCell;
            int param_11 = levelRow;
            float2 param_12 = qAt - float2(qCell);
            _14313 = effectiveRoomAt(param_10, param_11, param_12) != roomHere;
        }
        else
        {
            _14313 = _14298;
        }
        if (_14313)
        {
            continue;
        }
        float2 param_13 = qXY;
        int param_14 = levelRow;
        int param_15 = storiesCount;
        float2 param_16 = camLotSz;
        int2 param_17 = bSize;
        float3 b = sampleStoryBounce(param_13, param_14, param_15, param_16, param_17);
        acc += (b * wK);
        wSum += wK;
    }
    float3 _14341;
    if (wSum > 0.00999999977648258209228515625f)
    {
        _14341 = acc / wSum.xxx;
    }
    else
    {
        _14341 = 0.0f.xxx;
    }
    return _14341;
}

float2 lotSource(float2 camera)
{
    float2 size = ambient_drift.zw;
    int orientation = int(ambient_clouds.z + 0.5f);
    float2 _2694;
    if (orientation == 1)
    {
        _2694 = float2(camera.y, size.y - camera.x);
    }
    else
    {
        float2 _2708;
        if (orientation == 2)
        {
            _2708 = size - camera;
        }
        else
        {
            float2 _2717;
            if (orientation == 3)
            {
                _2717 = float2(size.x - camera.y, camera.x);
            }
            else
            {
                _2717 = camera;
            }
            _2708 = _2717;
        }
        _2694 = _2708;
    }
    return _2694;
}

bool pavedGround(float2 here)
{
    float2 param = here;
    float2 lot = lotSource(param);
    bool _9842 = any(bool2(lot.x < 1.0f.xx.x, lot.y < 1.0f.xx.y));
    bool _9854;
    if (!_9842)
    {
        float2 _9851 = ambient_drift.zw - 1.0f.xx;
        _9854 = any(bool2(lot.x >= _9851.x, lot.y >= _9851.y));
    }
    else
    {
        _9854 = _9842;
    }
    if (_9854)
    {
        float margin = ambient_drift.y;
        if (margin <= 0.0f)
        {
            return false;
        }
        int2 at = int2(floor(lot + margin.xx));
        bool _9874 = any(bool2(at.x < int2(0, 0).x, at.y < int2(0, 0).y));
        bool _9885;
        if (!_9874)
        {
            uint _9882_dummy_parameter;
            int2 _9882 = int2(spvTextureSize(seasonalSurface, uint(0), _9882_dummy_parameter));
            _9885 = any(bool2(at.x >= _9882.x, at.y >= _9882.y));
        }
        else
        {
            _9885 = _9874;
        }
        if (_9885)
        {
            return false;
        }
        int bits = int((seasonalSurface.Load(int3(at, 0)).x * 255.0f) + 0.5f);
        bool paved = (bits & 80) != 0;
        bool waterOrSidewalk = (bits & 160) != 0;
        return paved && (!waterOrSidewalk);
    }
    float2 at_1 = here + ambient_frame.w.xx;
    int2 param_1 = int2(floor(at_1));
    int param_2 = 2;
    int param_3 = 0;
    int floorBits = maskCatAt(param_1, param_2, param_3);
    bool _9930 = (floorBits & 176) == 16;
    bool _9940;
    if (_9930)
    {
        int param_4 = floorBits & 7;
        float2 param_5 = frac(at_1);
        _9940 = inCellPart(param_4, param_5);
    }
    else
    {
        _9940 = _9930;
    }
    return _9940;
}

float2 windowSource(float3 glass, int room, int row)
{
    float2 power = 0.0f.xx;
    float2 _9442;
    for (int i = 0; i < 64; i++)
    {
        if (i >= int(ambient_lamp.x))
        {
            break;
        }
        float4 lamp = ambient_lamps[i];
        float2 param = lamp.xy;
        float param_1 = lamp.z;
        bool param_2 = false;
        float2 param_3 = ambient_frame.xy;
        float3 pos = lotPoint(param, param_1, param_2, param_3);
        float2 at = pos.xy + ambient_frame.w.xx;
        int2 cell = int2(floor(at));
        float _distance = length(pos.xy - glass.xy);
        bool _9391 = _distance >= 7.0f;
        bool _9405;
        if (!_9391)
        {
            int2 param_4 = cell;
            int param_5 = row;
            float2 param_6 = frac(at);
            _9405 = effectiveRoomAt(param_4, param_5, param_6) != room;
        }
        else
        {
            _9405 = _9391;
        }
        if (_9405)
        {
            continue;
        }
        int2 param_7 = cell;
        int param_8 = row;
        float param_9 = glass.z - 1.5f;
        float z = pos.z - floorAt(param_7, param_8, param_9);
        if ((z < (-0.0500000007450580596923828125f)) || (z >= 2.9500000476837158203125f))
        {
            continue;
        }
        float hit = abs(lamp.w) * (1.0f - smoothstep(0.5f, 7.0f, _distance));
        if (lamp.w < 0.0f)
        {
            _9442 = float2(0.0f, hit);
        }
        else
        {
            _9442 = float2(hit, 0.0f);
        }
        power += _9442;
    }
    float total = power.x + power.y;
    return float2(1.0f - exp((-2.599999904632568359375f) * total), power.y / max(total, 9.9999997473787516355514526367188e-05f));
}

float windowVisibility(float3 here, float3 glass)
{
    float3 ray = glass - here;
    float span = length(ray.xy);
    if (span <= 0.3499999940395355224609375f)
    {
        return 1.0f;
    }
    float limit = 1.0f - (0.3499999940395355224609375f / span);
    float2 start = (here.xy + ambient_frame.w.xx) * ambient_frame.z;
    float2 delta = ray.xy * ambient_frame.z;
    uint _9724_dummy_parameter;
    float2 invSize = 1.0f.xx / float2(int2(spvTextureSize(heightMap, uint(0), _9724_dummy_parameter)));
    int steps = int(ceil(limit * max(abs(delta.x), abs(delta.y))));
    float blocked = 0.0f;
    for (int i = 0; i < steps; i++)
    {
        float t = (limit * (float(i) + 0.5f)) / float(steps);
        float2 texel = start + (delta * t);
        float4 tops = (0.5f.xxxx - heightMap.GatherRed(_heightMap_sampler, texel * invSize)) * 128.0f;
        float z = (here.z + (ray.z * t)) + 0.07999999821186065673828125f;
        float penumbra = 0.0599999986588954925537109375f + (0.7200000286102294921875f * t);
        float4 cover = smoothstep((z - penumbra).xxxx, (z + penumbra).xxxx, tops);
        float2 f = frac(texel - 0.5f.xx);
        float sampleCover = lerp(lerp(cover.w, cover.z, f.x), lerp(cover.x, cover.y, f.x), f.y);
        blocked = max(blocked, sampleCover);
        if (blocked > 0.99500000476837158203125f)
        {
            break;
        }
    }
    return 1.0f - blocked;
}

float2 windowGroundLight(float3 here, bool reflectGround, inout float reflection)
{
    reflection = 0.0f;
    float3 reflectedGlass = 0.0f.xxx;
    float2 at = here.xy + ambient_frame.w.xx;
    int2 cell = int2(floor(at));
    int2 param = cell;
    int param_1 = 0;
    float2 param_2 = frac(at);
    if (effectiveRoomAt(param, param_1, param_2) != 0)
    {
        return 0.0f.xx;
    }
    float2 best = 0.0f.xx;
    float3 glass = 0.0f.xxx;
    float2 halfPane = 0.0f.xx;
    uint _9972_dummy_parameter;
    int2 size = int2(spvTextureSize(indoorMap, uint(0), _9972_dummy_parameter));
    int2 param_3 = size;
    int bandH = indoorBandH(param_3);
    int2 param_4 = size;
    int param_5 = bandH;
    int stories = indoorStories(param_4, param_5);
    int2 scan = clamp(cell, int2(0, 0), int2(size.x, bandH) - int2(1, 1));
    int2 param_6 = scan;
    int param_7 = stories;
    int param_8 = size.x;
    int param_9 = bandH;
    int rows = indoorData(param_6, param_7, param_8, param_9).w;
    float2 normal;
    float2 _10137;
    float2 _10143;
    int room;
    float2 _10209;
    while (rows != 0)
    {
        int y = (scan.y + firstbitlow(rows)) - 3;
        rows &= (rows - 1);
        if (abs(y - cell.y) > 3)
        {
            continue;
        }
        int2 param_10 = int2(scan.x, y);
        int param_11 = stories;
        int param_12 = size.x;
        int param_13 = bandH;
        int columns = indoorData(param_10, param_11, param_12, param_13).z;
        while (columns != 0)
        {
            int x = (scan.x + firstbitlow(columns)) - 3;
            columns &= (columns - 1);
            if (abs(x - cell.x) > 3)
            {
                continue;
            }
            int2 tile = int2(x, y);
            int2 param_14 = tile;
            int param_15 = 4;
            int param_16 = 0;
            int edges = maskCatAt(param_14, param_15, param_16) & 192;
            int2 param_17 = tile;
            int param_18 = 0;
            int param_19 = size.x;
            int param_20 = bandH;
            int4 data = indoorData(param_17, param_18, param_19, param_20);
            int code = data.x;
            for (int axis = 0; axis < 3; axis++)
            {
                float2 center = float2(tile) + 0.5f.xx;
                if (axis == 2)
                {
                    if (((code & 1) == 0) || (code < 2))
                    {
                        continue;
                    }
                    int part = data.z & 7;
                    if (part == 0)
                    {
                        continue;
                    }
                    if (part == 1)
                    {
                        _10137 = float2(-1.0f, 1.0f);
                    }
                    else
                    {
                        if (part == 2)
                        {
                            _10143 = float2(1.0f, -1.0f);
                        }
                        else
                        {
                            bool2 _10149 = (part == 3).xx;
                            _10143 = float2(_10149.x ? 1.0f.xx.x : (-1.0f).xx.x, _10149.y ? 1.0f.xx.y : (-1.0f).xx.y);
                        }
                        _10137 = _10143;
                    }
                    normal = _10137 * 0.707107007503509521484375f;
                    room = code >> 1;
                }
                else
                {
                    if ((edges & ((axis == 0) ? 64 : 128)) == 0)
                    {
                        continue;
                    }
                    bool2 _10170 = (axis == 0).xx;
                    float2 stepDir = float2(_10170.x ? float2(1.0f, 0.0f).x : float2(0.0f, 1.0f).x, _10170.y ? float2(1.0f, 0.0f).y : float2(0.0f, 1.0f).y);
                    center -= (stepDir * 0.5f);
                    int4 param_21 = data;
                    float2 param_22 = 0.5f.xx - (stepDir * 0.4900000095367431640625f);
                    int a = cellRoom(param_21, param_22);
                    int2 param_23 = tile - int2(stepDir);
                    int param_24 = 0;
                    float2 param_25 = 0.5f.xx + (stepDir * 0.4900000095367431640625f);
                    int b = effectiveRoomAt(param_23, param_24, param_25);
                    if ((a == 0) == (b == 0))
                    {
                        continue;
                    }
                    if (a == 0)
                    {
                        _10209 = stepDir;
                    }
                    else
                    {
                        _10209 = -stepDir;
                    }
                    normal = _10209;
                    room = max(a, b);
                }
                float depth = dot(at - center, normal);
                float side = abs(dot(at - center, float2(-normal.y, normal.x)));
                float width = (axis == 2) ? 0.540000021457672119140625f : 0.4000000059604644775390625f;
                int2 inner = int2(floor(center - (normal * 0.25f)));
                int2 param_26 = inner;
                int param_27 = 0;
                float param_28 = ambient_contact.w + 0.0f;
                float base = floorAt(param_26, param_27, param_28);
                float mirror = 0.0f;
                float travel = 0.0f;
                if ((depth <= 0.0f) || (depth >= 3.0f))
                {
                    continue;
                }
                float weight = smoothstep(0.07999999821186065673828125f, 0.85000002384185791015625f, depth) * (1.0f - smoothstep(0.60000002384185791015625f, 3.0f, depth));
                weight *= (1.0f - smoothstep(width - 0.1599999964237213134765625f, (width + 0.119999997317790985107421875f) + (depth * 0.37999999523162841796875f), side));
                float facing = normal.x + normal.y;
                if (reflectGround && (facing > 0.5f))
                {
                    travel = depth / facing;
                    float h = (here.z + (0.800000011920928955078125f * travel)) - base;
                    float u = abs(dot((at - travel.xx) - center, float2(-normal.y, normal.x)));
                    float blur = 0.180000007152557373046875f + (0.100000001490116119384765625f * travel);
                    mirror = (((1.0f - smoothstep(width - blur, width + blur, u)) * smoothstep(0.430000007152557373046875f, 0.9700000286102294921875f, h)) * (1.0f - smoothstep(1.87000000476837158203125f, 2.4300000667572021484375f, h))) * (1.0f - smoothstep(2.400000095367431640625f, 3.0f, depth));
                }
                bool _10358 = weight <= best.x;
                bool _10364;
                if (_10358)
                {
                    _10364 = mirror <= reflection;
                }
                else
                {
                    _10364 = _10358;
                }
                if (_10364)
                {
                    continue;
                }
                float3 candidate = float3(center - ambient_frame.w.xx, base + 1.5f);
                float3 param_29 = candidate;
                int param_30 = room;
                int param_31 = 0;
                float2 source = windowSource(param_29, param_30, param_31);
                if ((mirror * source.x) > reflection)
                {
                    reflection = mirror * source.x;
                    reflectedGlass = here + float3(-travel, -travel, 0.800000011920928955078125f * travel);
                }
                if ((weight * source.x) > best.x)
                {
                    best = float2(weight * source.x, source.y);
                    glass = candidate;
                    halfPane = float2(-normal.y, normal.x) * (0.699999988079071044921875f * width);
                }
            }
        }
    }
    if (reflection > 0.0f)
    {
        float3 param_32 = here;
        float3 param_33 = reflectedGlass;
        reflection *= windowVisibility(param_32, param_33);
    }
    if (best.x <= 0.0f)
    {
        return best;
    }
    float3 offset = float3(halfPane, 0.0f);
    float3 param_34 = here;
    float3 param_35 = glass;
    float3 param_36 = here;
    float3 param_37 = glass - offset;
    float3 param_38 = here;
    float3 param_39 = glass + offset;
    best.x *= ((0.5f * windowVisibility(param_34, param_35)) + (0.25f * (windowVisibility(param_36, param_37) + windowVisibility(param_38, param_39))));
    return best;
}

bool nearWindow(int2 at, float2 u, int row, int2 size, int bandH, int stories)
{
    int2 param = at;
    int param_1 = 4;
    int param_2 = row;
    int2 param_3 = size;
    int param_4 = bandH;
    int param_5 = stories;
    int here = maskCatFast(param, param_1, param_2, param_3, param_4, param_5);
    bool _1837 = u.x < 0.2199999988079071044921875f;
    bool _1844;
    if (_1837)
    {
        _1844 = (here & 64) != 0;
    }
    else
    {
        _1844 = _1837;
    }
    if (_1844)
    {
        return true;
    }
    bool _1851 = u.y < 0.2199999988079071044921875f;
    bool _1858;
    if (_1851)
    {
        _1858 = (here & 128) != 0;
    }
    else
    {
        _1858 = _1851;
    }
    if (_1858)
    {
        return true;
    }
    bool _1865 = u.x > 0.7799999713897705078125f;
    bool _1884;
    if (_1865)
    {
        int2 param_6 = at + int2(1, 0);
        int param_7 = 4;
        int param_8 = row;
        int2 param_9 = size;
        int param_10 = bandH;
        int param_11 = stories;
        _1884 = (maskCatFast(param_6, param_7, param_8, param_9, param_10, param_11) & 64) != 0;
    }
    else
    {
        _1884 = _1865;
    }
    if (_1884)
    {
        return true;
    }
    bool _1890 = u.y > 0.7799999713897705078125f;
    bool _1909;
    if (_1890)
    {
        int2 param_12 = at + int2(0, 1);
        int param_13 = 4;
        int param_14 = row;
        int2 param_15 = size;
        int param_16 = bandH;
        int param_17 = stories;
        _1909 = (maskCatFast(param_12, param_13, param_14, param_15, param_16, param_17) & 128) != 0;
    }
    else
    {
        _1909 = _1890;
    }
    if (_1909)
    {
        return true;
    }
    bool _1919 = abs(u.x - u.y) >= 0.2199999988079071044921875f;
    bool _1930;
    if (_1919)
    {
        _1930 = abs((u.x + u.y) - 1.0f) >= 0.2199999988079071044921875f;
    }
    else
    {
        _1930 = _1919;
    }
    if (_1930)
    {
        return false;
    }
    int2 param_18 = at;
    int param_19 = 0;
    int param_20 = row;
    int2 param_21 = size;
    int param_22 = bandH;
    int param_23 = stories;
    return (maskCatFast(param_18, param_19, param_20, param_21, param_22, param_23) & 1) != 0;
}

float paneEdge(int2 pixel, int2 limit, float depth, float reach)
{
    int2 dx = int2(max(1, int(round(reach))), 0);
    int2 dy = int2(0, max(1, int(round(1.35000002384185791015625f * reach))));
    float left = depthMap.Load(int3(max((pixel - dx), int2(0, 0)), 0)).x;
    float right = depthMap.Load(int3(min((pixel + dx), limit), 0)).x;
    float above = depthMap.Load(int3(max((pixel - dy), int2(0, 0)), 0)).x;
    float below = depthMap.Load(int3(min((pixel + dy), limit), 0)).x;
    float3 gap = smoothstep(0.000600000028498470783233642578125f.xxx, 0.00150000001303851604461669921875f.xxx, float3(max(left, right), above, below) - depth.xxx);
    return max(0.7200000286102294921875f * gap.x, max(gap.y, 0.439999997615814208984375f * gap.z));
}

float windowRim(float3 here, int2 pixel, int2 limit)
{
    float2 at = here.xy + ambient_frame.w.xx;
    int2 cell = int2(floor(at));
    uint _9568_dummy_parameter;
    int2 size = int2(spvTextureSize(indoorMap, uint(0), _9568_dummy_parameter));
    int2 param = cell;
    float param_1 = here.z;
    float param_2 = ambient_contact.w;
    float param_3 = 0.0f;
    int row = storyRowAt(param, param_1, param_2, param_3);
    int2 param_4 = size;
    int2 param_5 = cell;
    float2 param_6 = frac(at);
    int param_7 = row;
    int2 param_8 = size;
    int param_9 = indoorBandH(param_4);
    int param_10 = indoorStories();
    if (!nearWindow(param_5, param_6, param_7, param_8, param_9, param_10))
    {
        return 0.0f;
    }
    float2 inner = at - 0.20000000298023223876953125f.xx;
    float2 outer = at + 0.20000000298023223876953125f.xx;
    int2 param_11 = int2(floor(inner));
    int param_12 = row;
    float2 param_13 = frac(inner);
    int room = effectiveRoomAt(param_11, param_12, param_13);
    bool _9620 = room == 0;
    bool _9635;
    if (!_9620)
    {
        int2 param_14 = int2(floor(outer));
        int param_15 = row;
        float2 param_16 = frac(outer);
        _9635 = effectiveRoomAt(param_14, param_15, param_16) != 0;
    }
    else
    {
        _9635 = _9620;
    }
    if (_9635)
    {
        return 0.0f;
    }
    float depth = depthMap.Load(int3(pixel, 0)).x;
    int2 param_17 = pixel;
    int2 param_18 = limit;
    float param_19 = depth;
    float param_20 = 0.699999988079071044921875f * ambient_view.z;
    int2 param_21 = pixel;
    int2 param_22 = limit;
    float param_23 = depth;
    float param_24 = 1.5f * ambient_view.z;
    float edge = (0.64999997615814208984375f * paneEdge(param_17, param_18, param_19, param_20)) + (0.3499999940395355224609375f * paneEdge(param_21, param_22, param_23, param_24));
    if (edge <= 0.0f)
    {
        return 0.0f;
    }
    float3 param_25 = here;
    int param_26 = room;
    int param_27 = row;
    return edge * windowSource(param_25, param_26, param_27).x;
}

float architecturalExposure(float3 _point)
{
    float2 size = ambient_drift.zw;
    int orientation = int(ambient_clouds.z + 0.5f);
    float2 _2779;
    if (orientation == 1)
    {
        _2779 = float2(_point.y, size.y - _point.x);
    }
    else
    {
        float2 _2793;
        if (orientation == 2)
        {
            _2793 = size - _point.xy;
        }
        else
        {
            float2 _2803;
            if (orientation == 3)
            {
                _2803 = float2(size.x - _point.y, _point.x);
            }
            else
            {
                _2803 = _point.xy;
            }
            _2793 = _2803;
        }
        _2779 = _2793;
    }
    float2 source = _2779;
    bool _2823 = any(bool2(source.x < 0.0f.xx.x, source.y < 0.0f.xx.y));
    bool _2831;
    if (!_2823)
    {
        _2831 = any(bool2(source.x >= size.x, source.y >= size.y));
    }
    else
    {
        _2831 = _2823;
    }
    if (_2831)
    {
        return 1.0f;
    }
    uint _2839_dummy_parameter;
    int2 mapSize = int2(spvTextureSize(overheadMap, uint(0), _2839_dummy_parameter));
    bool _2846 = mapSize.y >= (mapSize.x * 2);
    bool _2852;
    if (_2846)
    {
        _2852 = mapSize.x > 1;
    }
    else
    {
        _2852 = _2846;
    }
    bool hasBand1 = _2852;
    int2 _2855;
    if (hasBand1)
    {
        _2855 = int2(mapSize.x, mapSize.x);
    }
    else
    {
        _2855 = mapSize;
    }
    int2 baseSize = _2855;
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
        bool _10701 = length(pT - pixel) < (0.699999988079071044921875f * rP);
        bool _10712;
        if (!_10701)
        {
            _10712 = length(pL - pR) < (0.75f * wP);
        }
        else
        {
            _10712 = _10701;
        }
        if (_10712)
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
        bool _10738 = qML.w < 0.25f;
        bool _10749;
        if (_10738)
        {
            _10749 = abs(qML.z - p0.z) < 14.0f;
        }
        else
        {
            _10749 = _10738;
        }
        bool _10755;
        if (_10749)
        {
            _10755 = qMR.w < 0.25f;
        }
        else
        {
            _10755 = _10749;
        }
        bool _10765;
        if (_10755)
        {
            _10765 = abs(qMR.z - p0.z) < 14.0f;
        }
        else
        {
            _10765 = _10755;
        }
        bool _10771;
        if (_10765)
        {
            _10771 = qT.w < 0.25f;
        }
        else
        {
            _10771 = _10765;
        }
        bool _10782;
        if (_10771)
        {
            _10782 = abs(qT.z - p0.z) < 22.0f;
        }
        else
        {
            _10782 = _10771;
        }
        bool _10788;
        if (_10782)
        {
            _10788 = qL.w < 0.25f;
        }
        else
        {
            _10788 = _10782;
        }
        bool _10798;
        if (_10788)
        {
            _10798 = abs(qL.z - p0.z) < 22.0f;
        }
        else
        {
            _10798 = _10788;
        }
        bool _10804;
        if (_10798)
        {
            _10804 = qR.w < 0.25f;
        }
        else
        {
            _10804 = _10798;
        }
        bool _10814;
        if (_10804)
        {
            _10814 = abs(qR.z - p0.z) < 22.0f;
        }
        else
        {
            _10814 = _10804;
        }
        bool _10825;
        if (_10814)
        {
            _10825 = abs(qL.z - qR.z) < 7.5f;
        }
        else
        {
            _10825 = _10814;
        }
        if (_10825)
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
                bool _10864 = (wFacing > 0.319999992847442626953125f) && (wFacing < 0.89999997615814208984375f);
                bool _10870;
                if (_10864)
                {
                    _10870 = nW.z > 0.3499999940395355224609375f;
                }
                else
                {
                    _10870 = _10864;
                }
                bool _10877;
                if (_10870)
                {
                    _10877 = abs(nW.x) > 0.1500000059604644775390625f;
                }
                else
                {
                    _10877 = _10870;
                }
                if (_10877)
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
            bool _11018 = any(bool2(pML_1.x < 0.5f.xx.x, pML_1.y < 0.5f.xx.y));
            bool _11026;
            if (!_11018)
            {
                _11026 = any(bool2(pML_1.x > maxPx.x, pML_1.y > maxPx.y));
            }
            else
            {
                _11026 = _11018;
            }
            bool _11033;
            if (!_11026)
            {
                _11033 = any(bool2(pMR_1.x < 0.5f.xx.x, pMR_1.y < 0.5f.xx.y));
            }
            else
            {
                _11033 = _11026;
            }
            bool _11041;
            if (!_11033)
            {
                _11041 = any(bool2(pMR_1.x > maxPx.x, pMR_1.y > maxPx.y));
            }
            else
            {
                _11041 = _11033;
            }
            bool _11048;
            if (!_11041)
            {
                _11048 = any(bool2(pT_1.x < 0.5f.xx.x, pT_1.y < 0.5f.xx.y));
            }
            else
            {
                _11048 = _11041;
            }
            bool _11056;
            if (!_11048)
            {
                _11056 = any(bool2(pT_1.x > maxPx.x, pT_1.y > maxPx.y));
            }
            else
            {
                _11056 = _11048;
            }
            bool _11063;
            if (!_11056)
            {
                _11063 = any(bool2(pL_1.x < 0.5f.xx.x, pL_1.y < 0.5f.xx.y));
            }
            else
            {
                _11063 = _11056;
            }
            bool _11071;
            if (!_11063)
            {
                _11071 = any(bool2(pL_1.x > maxPx.x, pL_1.y > maxPx.y));
            }
            else
            {
                _11071 = _11063;
            }
            bool _11078;
            if (!_11071)
            {
                _11078 = any(bool2(pR_1.x < 0.5f.xx.x, pR_1.y < 0.5f.xx.y));
            }
            else
            {
                _11078 = _11071;
            }
            bool _11086;
            if (!_11078)
            {
                _11086 = any(bool2(pR_1.x > maxPx.x, pR_1.y > maxPx.y));
            }
            else
            {
                _11086 = _11078;
            }
            if (_11086)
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
            bool _11112 = qML_1.w < 0.25f;
            bool _11123;
            if (_11112)
            {
                _11123 = abs(qML_1.z - p0.z) < 28.0f;
            }
            else
            {
                _11123 = _11112;
            }
            bool _11129;
            if (_11123)
            {
                _11129 = qMR_1.w < 0.25f;
            }
            else
            {
                _11129 = _11123;
            }
            bool _11139;
            if (_11129)
            {
                _11139 = abs(qMR_1.z - p0.z) < 28.0f;
            }
            else
            {
                _11139 = _11129;
            }
            bool _11145;
            if (_11139)
            {
                _11145 = qT_1.w < 0.25f;
            }
            else
            {
                _11145 = _11139;
            }
            bool _11156;
            if (_11145)
            {
                _11156 = abs(qT_1.z - p0.z) < 48.0f;
            }
            else
            {
                _11156 = _11145;
            }
            bool _11162;
            if (_11156)
            {
                _11162 = qL_1.w < 0.25f;
            }
            else
            {
                _11162 = _11156;
            }
            bool _11172;
            if (_11162)
            {
                _11172 = abs(qL_1.z - p0.z) < 48.0f;
            }
            else
            {
                _11172 = _11162;
            }
            bool _11178;
            if (_11172)
            {
                _11178 = qR_1.w < 0.25f;
            }
            else
            {
                _11178 = _11172;
            }
            bool _11188;
            if (_11178)
            {
                _11188 = abs(qR_1.z - p0.z) < 48.0f;
            }
            else
            {
                _11188 = _11178;
            }
            bool _11198;
            if (_11188)
            {
                _11198 = abs(qL_1.z - qR_1.z) < 20.0f;
            }
            else
            {
                _11198 = _11188;
            }
            if (_11198)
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
                    bool _11234 = wFacing_1 >= 0.920000016689300537109375f;
                    bool _11240;
                    if (_11234)
                    {
                        _11240 = nW_1.z > 0.3499999940395355224609375f;
                    }
                    else
                    {
                        _11240 = _11234;
                    }
                    if (_11240)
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

float hash12(float2 q)
{
    float3 r = frac(q.xyx * 0.103100001811981201171875f);
    r += dot(r, r.yzx + 33.3300018310546875f.xxx).xxx;
    return frac((r.x + r.y) * r.z);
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

float3 wetWindowLight(float2 here, float3 albedo, float reflection)
{
    float2 wave = float2(here.x - here.y, here.x + here.y);
    float2 param = wave * float2(2.400000095367431640625f, 6.0f);
    float2 param_1 = wave * float2(1.10000002384185791015625f, 2.7000000476837158203125f);
    float sheen = (0.36000001430511474609375f + (0.839999973773956298828125f * smoothNoise(param))) + (0.319999992847442626953125f * smoothNoise(param_1));
    return (float3(0.185000002384185791015625f, 0.100000001490116119384765625f, 0.04500000178813934326171875f) * (reflection * sheen)) / max(albedo, 0.07999999821186065673828125f.xxx);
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

void frag_main()
{
    float _14356;
    if (ambient_extent.w > 0.5f)
    {
        _14356 = ambient_extent.w;
    }
    else
    {
        _14356 = 1.0f;
    }
    float ambScale = _14356;
    float2 param = floor(gl_FragCoord.xy);
    float param_1 = ambScale;
    float2 rawPx = termPixel(param, param_1);
    bool _14379 = rawPx.x >= (ambient_extent.x + ambScale);
    bool _14390;
    if (!_14379)
    {
        _14390 = rawPx.y >= (ambient_extent.y + ambScale);
    }
    else
    {
        _14390 = _14379;
    }
    if (_14390)
    {
        color = float4(0.5f, 0.5f, 0.5f, 1.0f);
        return;
    }
    int2 limitPx = max((int2(ambient_extent.xy) - int2(1, 1)), int2(0, 0));
    int2 fullPx = clamp(int2(floor(rawPx)), int2(0, 0), limitPx);
    float2 pixel = float2(fullPx) + 0.5f.xx;
    float2 param_2 = pixel;
    float4 centre = positionAt(param_2);
    if (centre.w > 0.75f)
    {
        color = float4(0.5f, 0.5f, 0.5f, 1.0f);
        return;
    }
    float scale = ambient_view.z;
    bool _14432 = ambient_drift.y <= 0.0f;
    bool _14440;
    if (_14432)
    {
        uint _14437_dummy_parameter;
        _14440 = int2(spvTextureSize(seasonalSurface, uint(0), _14437_dummy_parameter)).x > 1;
    }
    else
    {
        _14440 = _14432;
    }
    float4 _14441;
    if (_14440)
    {
        _14441 = seasonalSurface.Load(int3(fullPx, 0));
    }
    else
    {
        _14441 = 0.0f.xxxx;
    }
    float4 lift = _14441;
    bool onSnow = lift.z > 0.5f;
    float4 built = builtSurfaceMap.Load(int3(fullPx, 0));
    int kind = int((built.w * 4.0f) + 0.5f);
    int2 param_3 = fullPx;
    int2 param_4 = limitPx;
    int param_5 = kind;
    bool param_6 = onSnow;
    float4 param_7 = centre;
    float _14477 = receiverDepth(param_3, param_4, param_5, param_6, param_7);
    centre = param_7;
    float closedCentreDepth = _14477;
    int builtKind = ((centre.w < 0.25f) && (!onSnow)) ? kind : 0;
    float3 p = centre.xyz;
    float3 pSmooth = p;
    bool hasVertGrad = true;
    float3 nSurf;
    float3 normal;
    float gradJump;
    if (builtKind == 1)
    {
        nSurf = float3(0.0f, -0.866025388240814208984375f, 0.5f);
        float3 param_8 = nSurf;
        normal = wrappedNormal(param_8);
        gradJump = 0.0f;
    }
    else
    {
        bool isSprite = centre.w < 0.25f;
        float _14511;
        if (isSprite)
        {
            _14511 = clamp(2.599999904632568359375f * scale, max(2.599999904632568359375f, ambScale * 1.35000002384185791015625f), max(5.5f, 2.599999904632568359375f * scale));
        }
        else
        {
            _14511 = clamp(1.75f * scale, max(1.75f, ambScale), max(4.0f, 1.75f * scale));
        }
        float _step = _14511;
        float maxCont = max(3.5f, (1.35000002384185791015625f * _step) / max(scale, 0.25f));
        float2 param_9 = pixel - float2(_step, 0.0f);
        float4 leftP = positionAt(param_9);
        float2 param_10 = pixel + float2(_step, 0.0f);
        float4 rightP = positionAt(param_10);
        float2 param_11 = pixel - float2(0.0f, _step);
        float4 upP = positionAt(param_11);
        float2 param_12 = pixel + float2(0.0f, _step);
        float4 downP = positionAt(param_12);
        float3 left = leftP.xyz;
        float3 right = rightP.xyz;
        float3 up = upP.xyz;
        float3 down = downP.xyz;
        bool _14585 = leftP.w < 0.75f;
        bool _14593;
        if (_14585)
        {
            _14593 = (leftP.w < 0.25f) == isSprite;
        }
        else
        {
            _14593 = _14585;
        }
        bool _14604;
        if (_14593)
        {
            _14604 = abs(p.z - left.z) < maxCont;
        }
        else
        {
            _14604 = _14593;
        }
        bool lOk = _14604;
        bool _14608 = rightP.w < 0.75f;
        bool _14616;
        if (_14608)
        {
            _14616 = (rightP.w < 0.25f) == isSprite;
        }
        else
        {
            _14616 = _14608;
        }
        bool _14627;
        if (_14616)
        {
            _14627 = abs(right.z - p.z) < maxCont;
        }
        else
        {
            _14627 = _14616;
        }
        bool rOk = _14627;
        bool _14631 = upP.w < 0.75f;
        bool _14639;
        if (_14631)
        {
            _14639 = (upP.w < 0.25f) == isSprite;
        }
        else
        {
            _14639 = _14631;
        }
        bool _14650;
        if (_14639)
        {
            _14650 = abs(p.z - up.z) < maxCont;
        }
        else
        {
            _14650 = _14639;
        }
        bool uOk = _14650;
        bool _14654 = downP.w < 0.75f;
        bool _14662;
        if (_14654)
        {
            _14662 = (downP.w < 0.25f) == isSprite;
        }
        else
        {
            _14662 = _14654;
        }
        bool _14673;
        if (_14662)
        {
            _14673 = abs(down.z - p.z) < maxCont;
        }
        else
        {
            _14673 = _14662;
        }
        bool dOk = _14673;
        float creaseTol = max(2.2000000476837158203125f, (0.550000011920928955078125f * _step) / max(scale, 0.25f));
        float dLx = p.z - left.z;
        float dRx = right.z - p.z;
        float dUy = p.z - up.z;
        float dDy = down.z - p.z;
        bool _14709 = lOk && rOk;
        bool _14718;
        if (_14709)
        {
            _14718 = abs(dRx - dLx) < creaseTol;
        }
        else
        {
            _14718 = _14709;
        }
        bool _14725;
        if (_14718)
        {
            _14725 = (dRx * dLx) >= (-0.0500000007450580596923828125f);
        }
        else
        {
            _14725 = _14718;
        }
        bool xSmooth = _14725;
        bool _14729 = uOk && dOk;
        bool _14738;
        if (_14729)
        {
            _14738 = abs(dDy - dUy) < creaseTol;
        }
        else
        {
            _14738 = _14729;
        }
        bool _14745;
        if (_14738)
        {
            _14745 = (dDy * dUy) >= (-0.0500000007450580596923828125f);
        }
        else
        {
            _14745 = _14738;
        }
        bool ySmooth = _14745;
        float dxSpan = _step;
        float dySpan = _step;
        float3 _14752;
        if (xSmooth)
        {
            _14752 = (right - left) * 0.5f;
        }
        else
        {
            float3 _14761;
            if (lOk)
            {
                _14761 = p - left;
            }
            else
            {
                float3 _14769;
                if (rOk)
                {
                    _14769 = right - p;
                }
                else
                {
                    _14769 = float3(_step / max(scale, 0.25f), 0.0f, 0.0f);
                }
                _14761 = _14769;
            }
            _14752 = _14761;
        }
        float3 dx = _14752;
        float3 _14786;
        if (ySmooth)
        {
            _14786 = (down - up) * 0.5f;
        }
        else
        {
            float3 _14795;
            if (uOk)
            {
                _14795 = p - up;
            }
            else
            {
                float3 _14803;
                if (dOk)
                {
                    _14803 = down - p;
                }
                else
                {
                    _14803 = float3(0.0f, _step / max(scale, 0.25f), 0.0f);
                }
                _14795 = _14803;
            }
            _14786 = _14795;
        }
        float3 dy = _14786;
        float fineStep = max(1.0f, ambScale);
        bool _14825 = (!lOk) && (!rOk);
        bool _14832;
        if (_14825)
        {
            _14832 = _step > (fineStep + 0.5f);
        }
        else
        {
            _14832 = _14825;
        }
        if (_14832)
        {
            float fineMaxCont = max(1.7999999523162841796875f, (1.35000002384185791015625f * fineStep) / max(scale, 0.25f));
            float2 param_13 = pixel - float2(fineStep, 0.0f);
            float4 lfP = positionAt(param_13);
            float2 param_14 = pixel + float2(fineStep, 0.0f);
            float4 rfP = positionAt(param_14);
            bool _14860 = lfP.w < 0.75f;
            bool _14868;
            if (_14860)
            {
                _14868 = (lfP.w < 0.25f) == isSprite;
            }
            else
            {
                _14868 = _14860;
            }
            bool _14879;
            if (_14868)
            {
                _14879 = abs(p.z - lfP.z) < fineMaxCont;
            }
            else
            {
                _14879 = _14868;
            }
            bool lfOk = _14879;
            bool _14883 = rfP.w < 0.75f;
            bool _14891;
            if (_14883)
            {
                _14891 = (rfP.w < 0.25f) == isSprite;
            }
            else
            {
                _14891 = _14883;
            }
            bool _14902;
            if (_14891)
            {
                _14902 = abs(rfP.z - p.z) < fineMaxCont;
            }
            else
            {
                _14902 = _14891;
            }
            bool rfOk = _14902;
            if (lfOk || rfOk)
            {
                dxSpan = fineStep;
                float3 _14912;
                if (lfOk && rfOk)
                {
                    _14912 = (rfP.xyz - lfP.xyz) * 0.5f;
                }
                else
                {
                    float3 _14923;
                    if (lfOk)
                    {
                        _14923 = p - lfP.xyz;
                    }
                    else
                    {
                        _14923 = rfP.xyz - p;
                    }
                    _14912 = _14923;
                }
                dx = _14912;
            }
        }
        hasVertGrad = uOk || dOk;
        bool _14944 = (!uOk) && (!dOk);
        bool _14951;
        if (_14944)
        {
            _14951 = _step > (fineStep + 0.5f);
        }
        else
        {
            _14951 = _14944;
        }
        if (_14951)
        {
            float fineMaxCont_1 = max(1.7999999523162841796875f, (1.35000002384185791015625f * fineStep) / max(scale, 0.25f));
            float2 param_15 = pixel - float2(0.0f, fineStep);
            float4 ufP = positionAt(param_15);
            float2 param_16 = pixel + float2(0.0f, fineStep);
            float4 dfP = positionAt(param_16);
            bool _14978 = ufP.w < 0.75f;
            bool _14986;
            if (_14978)
            {
                _14986 = (ufP.w < 0.25f) == isSprite;
            }
            else
            {
                _14986 = _14978;
            }
            bool _14997;
            if (_14986)
            {
                _14997 = abs(p.z - ufP.z) < fineMaxCont_1;
            }
            else
            {
                _14997 = _14986;
            }
            bool ufOk = _14997;
            bool _15001 = dfP.w < 0.75f;
            bool _15009;
            if (_15001)
            {
                _15009 = (dfP.w < 0.25f) == isSprite;
            }
            else
            {
                _15009 = _15001;
            }
            bool _15020;
            if (_15009)
            {
                _15020 = abs(dfP.z - p.z) < fineMaxCont_1;
            }
            else
            {
                _15020 = _15009;
            }
            bool dfOk = _15020;
            hasVertGrad = ufOk || dfOk;
            if (hasVertGrad)
            {
                dySpan = fineStep;
                float3 _15031;
                if (ufOk && dfOk)
                {
                    _15031 = (dfP.xyz - ufP.xyz) * 0.5f;
                }
                else
                {
                    float3 _15042;
                    if (ufOk)
                    {
                        _15042 = p - ufP.xyz;
                    }
                    else
                    {
                        _15042 = dfP.xyz - p;
                    }
                    _15031 = _15042;
                }
                dy = _15031;
            }
        }
        if (isSprite)
        {
            float step2 = _step * 2.0f;
            float maxCont2 = max(6.0f, (1.5499999523162841796875f * step2) / max(scale, 0.25f));
            float2 param_17 = pixel - float2(step2, 0.0f);
            float4 l2P = positionAt(param_17);
            float2 param_18 = pixel + float2(step2, 0.0f);
            float4 r2P = positionAt(param_18);
            float2 param_19 = pixel - float2(0.0f, step2);
            float4 u2P = positionAt(param_19);
            float2 param_20 = pixel + float2(0.0f, step2);
            float4 d2P = positionAt(param_20);
            float3 l2 = l2P.xyz;
            float3 r2 = r2P.xyz;
            float3 u2 = u2P.xyz;
            float3 d2 = d2P.xyz;
            bool _15117;
            if (lOk)
            {
                _15117 = l2P.w < 0.25f;
            }
            else
            {
                _15117 = lOk;
            }
            bool _15128;
            if (_15117)
            {
                _15128 = abs(left.z - l2.z) < maxCont;
            }
            else
            {
                _15128 = _15117;
            }
            bool _15139;
            if (_15128)
            {
                _15139 = abs(p.z - l2.z) < maxCont2;
            }
            else
            {
                _15139 = _15128;
            }
            bool _15156;
            if (_15139)
            {
                _15156 = abs((p.z - left.z) - (left.z - l2.z)) < creaseTol;
            }
            else
            {
                _15156 = _15139;
            }
            bool l2Ok = _15156;
            bool _15164;
            if (rOk)
            {
                _15164 = r2P.w < 0.25f;
            }
            else
            {
                _15164 = rOk;
            }
            bool _15175;
            if (_15164)
            {
                _15175 = abs(r2.z - right.z) < maxCont;
            }
            else
            {
                _15175 = _15164;
            }
            bool _15186;
            if (_15175)
            {
                _15186 = abs(r2.z - p.z) < maxCont2;
            }
            else
            {
                _15186 = _15175;
            }
            bool _15203;
            if (_15186)
            {
                _15203 = abs((r2.z - right.z) - (right.z - p.z)) < creaseTol;
            }
            else
            {
                _15203 = _15186;
            }
            bool r2Ok = _15203;
            bool _15211;
            if (uOk)
            {
                _15211 = u2P.w < 0.25f;
            }
            else
            {
                _15211 = uOk;
            }
            bool _15222;
            if (_15211)
            {
                _15222 = abs(up.z - u2.z) < maxCont;
            }
            else
            {
                _15222 = _15211;
            }
            bool _15233;
            if (_15222)
            {
                _15233 = abs(p.z - u2.z) < maxCont2;
            }
            else
            {
                _15233 = _15222;
            }
            bool _15250;
            if (_15233)
            {
                _15250 = abs((p.z - up.z) - (up.z - u2.z)) < creaseTol;
            }
            else
            {
                _15250 = _15233;
            }
            bool u2Ok = _15250;
            bool _15258;
            if (dOk)
            {
                _15258 = d2P.w < 0.25f;
            }
            else
            {
                _15258 = dOk;
            }
            bool _15269;
            if (_15258)
            {
                _15269 = abs(d2.z - down.z) < maxCont;
            }
            else
            {
                _15269 = _15258;
            }
            bool _15280;
            if (_15269)
            {
                _15280 = abs(d2.z - p.z) < maxCont2;
            }
            else
            {
                _15280 = _15269;
            }
            bool _15297;
            if (_15280)
            {
                _15297 = abs((d2.z - down.z) - (down.z - p.z)) < creaseTol;
            }
            else
            {
                _15297 = _15280;
            }
            bool d2Ok = _15297;
            if ((xSmooth && l2Ok) && r2Ok)
            {
                dx = (r2 - l2) * 0.25f;
            }
            else
            {
                if (((!xSmooth) && lOk) && rOk)
                {
                    float _15320;
                    if (l2Ok)
                    {
                        _15320 = abs((p.z - left.z) - (left.z - l2.z));
                    }
                    else
                    {
                        _15320 = 10000.0f;
                    }
                    float errL = _15320;
                    float _15340;
                    if (r2Ok)
                    {
                        _15340 = abs((r2.z - right.z) - (right.z - p.z));
                    }
                    else
                    {
                        _15340 = 10000.0f;
                    }
                    float errR = _15340;
                    float3 _15360;
                    if (errR < errL)
                    {
                        float3 _15364;
                        if (r2Ok)
                        {
                            _15364 = (r2 - p) * 0.5f;
                        }
                        else
                        {
                            _15364 = right - p;
                        }
                        _15360 = _15364;
                    }
                    else
                    {
                        float3 _15378;
                        if (l2Ok)
                        {
                            _15378 = (p - l2) * 0.5f;
                        }
                        else
                        {
                            _15378 = p - left;
                        }
                        _15360 = _15378;
                    }
                    dx = _15360;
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
                    float _15413;
                    if (u2Ok)
                    {
                        _15413 = abs((p.z - up.z) - (up.z - u2.z));
                    }
                    else
                    {
                        _15413 = 10000.0f;
                    }
                    float errU = _15413;
                    float _15432;
                    if (d2Ok)
                    {
                        _15432 = abs((d2.z - down.z) - (down.z - p.z));
                    }
                    else
                    {
                        _15432 = 10000.0f;
                    }
                    float errD = _15432;
                    float3 _15452;
                    if (errD < errU)
                    {
                        float3 _15456;
                        if (d2Ok)
                        {
                            _15456 = (d2 - p) * 0.5f;
                        }
                        else
                        {
                            _15456 = down - p;
                        }
                        _15452 = _15456;
                    }
                    else
                    {
                        float3 _15470;
                        if (u2Ok)
                        {
                            _15470 = (p - u2) * 0.5f;
                        }
                        else
                        {
                            _15470 = p - up;
                        }
                        _15452 = _15470;
                    }
                    dy = _15452;
                }
            }
            float zSum = p.z * 2.0f;
            float zW = 2.0f;
            bool _15495;
            if (lOk)
            {
                _15495 = xSmooth || (!rOk);
            }
            else
            {
                _15495 = lOk;
            }
            bool _15505;
            if (_15495)
            {
                _15505 = abs(left.z - p.z) < 2.2000000476837158203125f;
            }
            else
            {
                _15505 = _15495;
            }
            if (_15505)
            {
                zSum += left.z;
                zW += 1.0f;
            }
            bool _15521;
            if (rOk)
            {
                _15521 = xSmooth || (!lOk);
            }
            else
            {
                _15521 = rOk;
            }
            bool _15531;
            if (_15521)
            {
                _15531 = abs(right.z - p.z) < 2.2000000476837158203125f;
            }
            else
            {
                _15531 = _15521;
            }
            if (_15531)
            {
                zSum += right.z;
                zW += 1.0f;
            }
            bool _15547;
            if (uOk)
            {
                _15547 = ySmooth || (!dOk);
            }
            else
            {
                _15547 = uOk;
            }
            bool _15557;
            if (_15547)
            {
                _15557 = abs(up.z - p.z) < 2.2000000476837158203125f;
            }
            else
            {
                _15557 = _15547;
            }
            if (_15557)
            {
                zSum += up.z;
                zW += 1.0f;
            }
            bool _15573;
            if (dOk)
            {
                _15573 = ySmooth || (!uOk);
            }
            else
            {
                _15573 = dOk;
            }
            bool _15583;
            if (_15573)
            {
                _15583 = abs(down.z - p.z) < 2.2000000476837158203125f;
            }
            else
            {
                _15583 = _15573;
            }
            if (_15583)
            {
                zSum += down.z;
                zW += 1.0f;
            }
            bool _15594 = xSmooth && l2Ok;
            bool _15605;
            if (_15594)
            {
                _15605 = abs(l2.z - p.z) < 3.0799999237060546875f;
            }
            else
            {
                _15605 = _15594;
            }
            if (_15605)
            {
                zSum += (l2.z * 0.5f);
                zW += 0.5f;
            }
            bool _15617 = xSmooth && r2Ok;
            bool _15627;
            if (_15617)
            {
                _15627 = abs(r2.z - p.z) < 3.0799999237060546875f;
            }
            else
            {
                _15627 = _15617;
            }
            if (_15627)
            {
                zSum += (r2.z * 0.5f);
                zW += 0.5f;
            }
            bool _15639 = ySmooth && u2Ok;
            bool _15649;
            if (_15639)
            {
                _15649 = abs(u2.z - p.z) < 3.0799999237060546875f;
            }
            else
            {
                _15649 = _15639;
            }
            if (_15649)
            {
                zSum += (u2.z * 0.5f);
                zW += 0.5f;
            }
            bool _15661 = ySmooth && d2Ok;
            bool _15671;
            if (_15661)
            {
                _15671 = abs(d2.z - p.z) < 3.0799999237060546875f;
            }
            else
            {
                _15671 = _15661;
            }
            if (_15671)
            {
                zSum += (d2.z * 0.5f);
                zW += 0.5f;
            }
            pSmooth.z = zSum / zW;
        }
        float3 rawCross = cross(dy, dx);
        float rawLen = length(rawCross);
        float3 _15695;
        if (rawLen > 9.9999997473787516355514526367188e-06f)
        {
            _15695 = rawCross / rawLen.xxx;
        }
        else
        {
            _15695 = float3(0.0f, 0.0f, 1.0f);
        }
        float3 n = _15695;
        if (n.z < 0.0f)
        {
            n = -n;
        }
        nSurf = n;
        gradJump = max(abs(dx.z) / max(dxSpan / scale, 0.5f), abs(dy.z) / max(dySpan / scale, 0.5f));
        float3 _15732;
        if (centre.w > 0.25f)
        {
            _15732 = n;
        }
        else
        {
            float3 param_21 = n;
            _15732 = wrappedNormal(param_21);
        }
        normal = _15732;
    }
    uint _15744_dummy_parameter;
    int2 vSize = int2(spvTextureSize(voxelMap, uint(0), _15744_dummy_parameter));
    bool hasVoxels = vSize.x > 1;
    int _15751;
    if (hasVoxels)
    {
        int2 param_22 = vSize;
        _15751 = voxelAoRows(param_22);
    }
    else
    {
        _15751 = 1;
    }
    int vAoRows = _15751;
    int vHalfH = ((vSize.x / 2) + 128) + (256 * vAoRows);
    float vTopMarginHalf = float(64 + (256 * vAoRows));
    int2 vSliceMax = int2(vSize.x - 1, vHalfH - 1);
    float2 lotSz = max(ambient_drift.zw, 1.0f.xx);
    bool _15787 = centre.w < 0.25f;
    bool _15796;
    if (_15787)
    {
        uint _15793_dummy_parameter;
        _15796 = int2(spvTextureSize(simMaskMap, uint(0), _15793_dummy_parameter)).x > 1;
    }
    else
    {
        _15796 = _15787;
    }
    float _15797;
    if (_15796)
    {
        _15797 = simMaskMap.SampleLevel(_simMaskMap_sampler, pixel / ambient_extent.xy, 0.0f).x;
    }
    else
    {
        _15797 = 0.0f;
    }
    float simMaskVal = _15797;
    float onAvatarMask = smoothstep(0.100000001490116119384765625f, 0.449999988079071044921875f, simMaskVal);
    float radius = ambient_params.x;
    float thickness = ambient_params.w;
    float visibility = 1.0f;
    float3 bentNormal = normal;
    bool hasObjectGTAO = false;
    bool worldSpaceAO = ambient_sunLot.w > 0.0f;
    bool _15829 = !worldSpaceAO;
    bool _15835;
    if (_15829)
    {
        _15835 = ambient_params.y > 0.001000000047497451305389404296875f;
    }
    else
    {
        _15835 = _15829;
    }
    bool runScreenGTAO = _15835 && (onAvatarMask < 0.5f);
    if (runScreenGTAO)
    {
        visibility = 0.0f;
        float3 bentAccum = 0.0f.xxx;
        float3 _15847;
        if (centre.w < 0.25f)
        {
            _15847 = pSmooth + (normal * 0.949999988079071044921875f);
        }
        else
        {
            _15847 = p;
        }
        float3 pAO = _15847;
        float _15861;
        if (centre.w > 0.25f)
        {
            _15861 = radius * 1.85000002384185791015625f;
        }
        else
        {
            _15861 = radius;
        }
        float aoDistLimit = _15861;
        float2 _15941;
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
                    _15941 = direction;
                }
                else
                {
                    _15941 = -direction;
                }
                float2 sideDirection = _15941;
                float best = -1.0f;
                for (int i = 0; i < 4; i++)
                {
                    float t = (float(i) + sliceRadialShift) / 4.0f;
                    float2 offset = (sideDirection * (((radius * t) * t) + 1.5f)) * scale;
                    float2 samplePixel = pixel + offset;
                    bool _15981 = any(bool2(samplePixel.x < 0.0f.xx.x, samplePixel.y < 0.0f.xx.y));
                    bool _15990;
                    if (!_15981)
                    {
                        _15990 = samplePixel.x >= ambient_extent.x;
                    }
                    else
                    {
                        _15990 = _15981;
                    }
                    bool _15999;
                    if (!_15990)
                    {
                        _15999 = samplePixel.y >= ambient_extent.y;
                    }
                    else
                    {
                        _15999 = _15990;
                    }
                    if (_15999)
                    {
                        break;
                    }
                    float2 param_23 = samplePixel;
                    float4 samplePos = positionAt(param_23);
                    bool _16009 = samplePos.w > 0.75f;
                    bool _16022;
                    if (!_16009)
                    {
                        bool _16015 = centre.w < 0.25f;
                        bool _16021;
                        if (_16015)
                        {
                            _16021 = samplePos.w > 0.25f;
                        }
                        else
                        {
                            _16021 = _16015;
                        }
                        _16022 = _16021;
                    }
                    else
                    {
                        _16022 = _16009;
                    }
                    if (_16022)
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
    float _16211;
    if (centre.w < 0.25f)
    {
        _16211 = (0.62000000476837158203125f - closedCentreDepth) / 0.0030000000260770320892333984375f;
    }
    else
    {
        _16211 = ((0.62000000476837158203125f - groundMap.Load(int3(fullPx, 0)).x) / 0.0030000000260770320892333984375f) + ambient_view.w;
    }
    float key = _16211;
    float2 param_24 = p.xy;
    float param_25 = key;
    bool param_26 = centre.w > 0.25f;
    float2 param_27 = ambient_frame.xy;
    float3 here = lotPoint(param_24, param_25, param_26, param_27);
    if (centre.w < 0.25f)
    {
        float3 param_28 = here;
        float4 param_29 = built;
        here = roomPoint(param_28, param_29);
    }
    float riseHere;
    if (centre.w > 0.25f)
    {
        riseHere = 0.0f;
    }
    else
    {
        bool _16263 = ambient_sunLot.w > 0.0f;
        bool _16271;
        if (_16263)
        {
            uint _16268_dummy_parameter;
            _16271 = int2(spvTextureSize(overheadMap, uint(0), _16268_dummy_parameter)).x > 1;
        }
        else
        {
            _16271 = _16263;
        }
        if (_16271)
        {
            float2 param_30 = pixel;
            float gAtHere = groundAt(param_30);
            float _16281;
            if (gAtHere > (-10000.0f))
            {
                float2 param_31 = p.xy;
                float param_32 = gAtHere / 27.7128124237060546875f;
                bool param_33 = true;
                float2 param_34 = ambient_frame.xy;
                _16281 = lotPoint(param_31, param_32, param_33, param_34).z;
            }
            else
            {
                float2 param_35 = here.xy;
                float param_36 = ambient_contact.w;
                _16281 = terrainBaseClamped(param_35, param_36);
            }
            float fallbackBaseZ = _16281;
            float2 param_37 = here.xy;
            float param_38 = fallbackBaseZ;
            float groundBaseZ = terrainBaseAt(param_37, param_38);
            riseHere = max(0.0f, here.z - groundBaseZ) * 40.0f;
        }
        else
        {
            float2 param_39 = pixel;
            bool _16323 = groundAt(param_39) < (-10000.0f);
            bool _16332;
            if (!_16323)
            {
                float2 param_40 = pixel + float2(0.0f, 4.0f);
                _16332 = groundAt(param_40) < (-10000.0f);
            }
            else
            {
                _16332 = _16323;
            }
            float _16333;
            if (_16332)
            {
                _16333 = max(20.0f, (here.z - ambient_contact.w) * 40.0f);
            }
            else
            {
                float2 param_41 = pixel;
                float param_42 = p.z;
                _16333 = riseAt(param_41, param_42);
            }
            riseHere = _16333;
        }
    }
    float _16361;
    if ((centre.w > 0.25f) || (riseHere >= 6.0f))
    {
        _16361 = 1.0f;
    }
    else
    {
        float2 param_43 = pixel;
        float param_44 = here.z;
        float param_45 = scale;
        _16361 = spriteFlatness(param_43, param_44, param_45);
    }
    float onGround = (1.0f - smoothstep(2.0f, 6.0f, riseHere)) * _16361;
    float4 param_46 = lift;
    float3 snowOffset = snowSurfaceOffset(param_46);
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
    int2 param_47 = hereCell;
    int param_48 = 0;
    float param_49 = here.z;
    float hereBase0 = floorAt(param_47, param_48, param_49);
    int candUpperRow = clamp(int(floor(((here.z - hereBase0) / 2.9500000476837158203125f) + 0.5f)), 1, max(1, (storiesCount - 1)));
    float _16426;
    if (candUpperRow < storiesCount)
    {
        int2 param_50 = hereCell;
        int param_51 = candUpperRow;
        float param_52 = -100.0f;
        _16426 = floorAt(param_50, param_51, param_52);
    }
    else
    {
        _16426 = -100.0f;
    }
    float floor2Z = _16426;
    float _16442;
    if (floor2Z > (-50.0f))
    {
        _16442 = (1.0f - smoothstep(0.07999999821186065673828125f, 0.2199999988079071044921875f, abs(here.z - floor2Z))) * smoothstep(0.550000011920928955078125f, 0.819999992847442626953125f, dot(nSurf, float3(0.0f, -0.866025388240814208984375f, 0.5f)));
    }
    else
    {
        _16442 = 0.0f;
    }
    float onLevel2Floor = _16442;
    float _16461;
    if (floor2Z > (-50.0f))
    {
        _16461 = floor2Z;
    }
    else
    {
        float _16469;
        if (candUpperRow < storiesCount)
        {
            _16469 = hereBase0 + (float(candUpperRow) * 2.9500000476837158203125f);
        }
        else
        {
            _16469 = -100.0f;
        }
        _16461 = _16469;
    }
    float seamZ = _16461;
    float rimKeyShift = smoothstep(0.449999988079071044921875f, 0.75f, dot(nSurf, float3(0.0f, -0.866025388240814208984375f, 0.5f))) * 0.100000001490116119384765625f;
    bool _16487 = builtKind == 1;
    bool _16496;
    if (_16487)
    {
        int2 param_53 = hereCell;
        int param_54 = 1;
        int param_55 = 0;
        _16496 = maskCatAt(param_53, param_54, param_55) != 0;
    }
    else
    {
        _16496 = _16487;
    }
    bool _16505;
    if (_16496)
    {
        _16505 = abs(here.z - hereBase0) < 0.1500000059604644775390625f;
    }
    else
    {
        _16505 = _16496;
    }
    float _16506;
    if (_16505)
    {
        _16506 = smoothstep(0.550000011920928955078125f, 0.819999992847442626953125f, dot(nSurf, float3(0.0f, -0.866025388240814208984375f, 0.5f)));
    }
    else
    {
        _16506 = 0.0f;
    }
    float onRaisedFloor = _16506;
    onGround = max(onGround, onRaisedFloor);
    float slabRim = 0.0f;
    float slabDz = 0.0f;
    bool _16526 = ((builtKind == 0) || (builtKind == 1)) && (!onSnow);
    bool _16532;
    if (_16526)
    {
        _16532 = centre.w < 0.25f;
    }
    else
    {
        _16532 = _16526;
    }
    bool _16535 = _16532 && (seamZ > (-50.0f));
    bool _16543;
    if (_16535)
    {
        _16543 = here.z >= (seamZ - 0.0599999986588954925537109375f);
    }
    else
    {
        _16543 = _16535;
    }
    bool _16551;
    if (_16543)
    {
        _16551 = here.z <= (seamZ + 0.23999999463558197021484375f);
    }
    else
    {
        _16551 = _16543;
    }
    if (_16551)
    {
        float rimStep = max(max(4.0f, ambScale * 1.75f), ((max(0.0f, here.z - seamZ) * 40.0f) + 6.5f) * scale);
        float2 param_56 = pixel + float2(0.0f, rimStep);
        float4 belowP = positionAt(param_56);
        bool dropsBelow = belowP.w >= 0.25f;
        if (!dropsBelow)
        {
            float2 param_57 = belowP.xy;
            float param_58 = belowP.z / 27.7128124237060546875f;
            bool param_59 = false;
            float2 param_60 = ambient_frame.xy;
            float3 belowLot = lotPoint(param_57, param_58, param_59, param_60);
            dropsBelow = belowLot.z < (seamZ - 0.070000000298023223876953125f);
        }
        if (dropsBelow)
        {
            float testDz = max(0.0f, (seamZ + 0.180000007152557373046875f) - here.z);
            float3 param_61 = here + float3(0.0f, 0.0f, testDz);
            float2 param_62 = p.xy - float2(0.0f, 40.0f * testDz);
            float param_63 = (key - rimKeyShift) + (0.800000011920928955078125f * testDz);
            float param_64 = 0.0f;
            float3 param_65;
            float2 param_66;
            float _16638 = matchArchWall(param_61, param_62, param_63, param_64, param_65, param_66);
            float3 tmpPos = param_65;
            float2 tmpN = param_66;
            float rimWall = _16638;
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
    uint _16658_dummy_parameter;
    bool _16665 = ((int2(spvTextureSize(simMaskMap, uint(0), _16658_dummy_parameter)).x <= 1) && (onDynamicSim < 0.9900000095367431640625f)) && hasVoxels;
    bool _16671;
    if (_16665)
    {
        _16671 = ambient_shadowView.w > 0.5f;
    }
    else
    {
        _16671 = _16665;
    }
    bool _16677;
    if (_16671)
    {
        _16677 = centre.w < 0.25f;
    }
    else
    {
        _16677 = _16671;
    }
    if (_16677)
    {
        float2 wpSelf = ambient_shadowView.xy + (p.xy * ambient_shadowView.z);
        bool _16694 = wpSelf.x >= ambient_dynShadowBounds.x;
        bool _16702;
        if (_16694)
        {
            _16702 = wpSelf.y >= ambient_dynShadowBounds.y;
        }
        else
        {
            _16702 = _16694;
        }
        bool _16710;
        if (_16702)
        {
            _16710 = wpSelf.x <= ambient_dynShadowBounds.z;
        }
        else
        {
            _16710 = _16702;
        }
        bool _16718;
        if (_16710)
        {
            _16718 = wpSelf.y <= ambient_dynShadowBounds.w;
        }
        else
        {
            _16718 = _16710;
        }
        if (_16718)
        {
            uint _16724_dummy_parameter;
            float2 wSize = float2(int2(spvTextureSize(worldDepthMap, uint(0), _16724_dummy_parameter)));
            bool _16728 = all(bool2(wpSelf.x >= 0.0f.xx.x, wpSelf.y >= 0.0f.xx.y));
            bool _16735;
            if (_16728)
            {
                _16735 = all(bool2(wpSelf.x < wSize.x, wpSelf.y < wSize.y));
            }
            else
            {
                _16735 = _16728;
            }
            if (_16735)
            {
                float wSelf = worldDepthMap.Load(int3(clamp(int2(floor(wpSelf)), int2(0, 0), int2(wSize) - int2(1, 1)), 0)).x;
                bool _16752 = wSelf < 0.99989998340606689453125f;
                bool _16762;
                if (_16752)
                {
                    _16762 = abs(((0.62000000476837158203125f - wSelf) / 0.0030000000260770320892333984375f) - key) < 0.07999999821186065673828125f;
                }
                else
                {
                    _16762 = _16752;
                }
                if (_16762)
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
        float2 param_67 = p.xy;
        float param_68 = key;
        float2 param_69 = matchedWallN;
        matchedWallPos = builtWallPoint(param_67, param_68, param_69);
        archWallMatch = 1.0f;
    }
    else
    {
        bool _16797 = builtKind == 0;
        bool _16806;
        if (!_16797)
        {
            _16806 = (builtKind == 1) && (slabRim > 0.5f);
        }
        else
        {
            _16806 = _16797;
        }
        bool _16811 = (_16806 && worldSpaceAO) && (!onSnow);
        bool _16817;
        if (_16811)
        {
            _16817 = centre.w < 0.25f;
        }
        else
        {
            _16817 = _16811;
        }
        if (((_16817 && (onFlatFloor < 0.5f)) && (onDynamicSim < 0.5f)) && (roofSnow < 0.5f))
        {
            float _16834;
            if (hasVertGrad && (slabRim < 0.5f))
            {
                _16834 = dot(nSurf, float3(0.0f, -0.866025388240814208984375f, 0.5f));
            }
            else
            {
                _16834 = 0.0f;
            }
            float upCheck = _16834;
            float wallStoryRel = max(0.0f, (here.z - hereBase0) - (floor(max(0.0f, (here.z - hereBase0) + 0.0500000007450580596923828125f) / 2.9500000476837158203125f) * 2.9500000476837158203125f));
            float midWallBand = smoothstep(0.4600000083446502685546875f, 0.60000002384185791015625f, wallStoryRel) * (1.0f - smoothstep(2.6700000762939453125f, 2.809999942779541015625f, wallStoryRel));
            float upLo = lerp(0.2800000011920928955078125f, 0.560000002384185791015625f, midWallBand);
            float upHi = lerp(0.439999997615814208984375f, 0.7200000286102294921875f, midWallBand);
            if (upCheck < upHi)
            {
                float wallKey = key - (slabRim * rimKeyShift);
                float _16899;
                if (slabRim > 0.5f)
                {
                    _16899 = 0.0f;
                }
                else
                {
                    _16899 = nSurf.x;
                }
                float3 param_70 = here + float3(0.0f, 0.0f, slabDz);
                float2 param_71 = p.xy - float2(0.0f, 40.0f * slabDz);
                float param_72 = wallKey + (0.800000011920928955078125f * slabDz);
                float param_73 = _16899;
                float3 param_74;
                float2 param_75;
                float _16912 = matchArchWall(param_70, param_71, param_72, param_73, param_74, param_75);
                matchedWallPos = param_74;
                matchedWallN = param_75;
                archWallMatch = _16912;
                if (archWallMatch > 0.001000000047497451305389404296875f)
                {
                    if (slabRim > 0.5f)
                    {
                        matchedWallPos.z = here.z;
                    }
                    archWallMatch *= (1.0f - smoothstep(upLo, upHi, upCheck));
                    float _16936;
                    if (slabRim > 0.5f)
                    {
                        _16936 = 0.0f;
                    }
                    else
                    {
                        _16936 = smoothstep(0.02999999932944774627685546875f, 0.100000001490116119384765625f, dot(here.xy - matchedWallPos.xy, matchedWallN));
                    }
                    float frontOfWall = _16936;
                    if (hasVoxels && (frontOfWall > 0.001000000047497451305389404296875f))
                    {
                        float3 param_76 = here;
                        int2 param_77 = vSize;
                        int param_78 = vHalfH;
                        float param_79 = vTopMarginHalf;
                        int2 param_80 = vSliceMax;
                        float2 param_81 = lotSz;
                        float param_82 = 0.07999999821186065673828125f;
                        float selfHull = frontOfWall * dualViewHullSolid(param_76, param_77, param_78, param_79, param_80, param_81, param_82);
                        archWallMatch *= (1.0f - smoothstep(0.180000007152557373046875f, 0.579999983310699462890625f, selfHull));
                    }
                }
            }
        }
    }
    bool _16984 = ((!onSnow) && hasVertGrad) && (archWallMatch < 0.5f);
    bool _16990;
    if (_16984)
    {
        _16990 = centre.w < 0.25f;
    }
    else
    {
        _16990 = _16984;
    }
    bool _16993 = _16990 && (onLevel2Floor < 0.25f);
    bool _16999;
    if (_16993)
    {
        _16999 = ambient_sunLot.w > 0.0f;
    }
    else
    {
        _16999 = _16993;
    }
    bool _17003 = _16999 && (riseHere > 108.0f);
    bool _17010;
    if (_17003)
    {
        float3 param_83 = here;
        _17010 = indoors(param_83) < 0.20000000298023223876953125f;
    }
    else
    {
        _17010 = _17003;
    }
    float _17011;
    if (_17010)
    {
        _17011 = (smoothstep(108.0f, 116.0f, riseHere) * smoothstep(0.319999992847442626953125f, 0.60000002384185791015625f, dot(normal, float3(0.0f, -0.866025388240814208984375f, 0.5f)))) * (1.0f - archWallMatch);
    }
    else
    {
        _17011 = 0.0f;
    }
    float highRoof = _17011;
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
    bool _17055 = (onFlatFloor > 0.5f) && worldSpaceAO;
    bool _17072;
    if (_17055)
    {
        bool _17060 = ambient_params.y > 0.001000000047497451305389404296875f;
        bool _17071;
        if (!_17060)
        {
            bool _17070;
            if (onSnow)
            {
                _17070 = ambient_contact.y > 0.0f;
            }
            else
            {
                _17070 = onSnow;
            }
            _17071 = _17070;
        }
        else
        {
            _17071 = _17060;
        }
        _17072 = _17071;
    }
    else
    {
        _17072 = _17055;
    }
    if (_17072)
    {
        float3 param_84 = here;
        wallFloor = floorWallAO(param_84);
        bool _17079 = !onSnow;
        bool _17085;
        if (_17079)
        {
            _17085 = ambient_params.y > 0.001000000047497451305389404296875f;
        }
        else
        {
            _17085 = _17079;
        }
        if (_17085)
        {
            occlusion *= (1.0f - ((0.4199999868869781494140625f * clamp(ambient_params.y, 0.0f, 1.0f)) * clamp(wallFloor, 0.0f, 1.35000002384185791015625f)));
        }
    }
    float simContact = 0.0f;
    float contact = 1.0f;
    if (worldSpaceAO)
    {
        bool _17113 = (((centre.w > 0.25f) || onSnow) || (onLevel2Floor > 0.5f)) || (onRaisedFloor > 0.5f);
        bool _17133;
        if (_17113)
        {
            bool _17118 = ambient_contact.y > 0.0f;
            bool _17132;
            if (!_17118)
            {
                bool _17125 = (!onSnow) && hasVoxels;
                bool _17131;
                if (_17125)
                {
                    _17131 = ambient_params.y > 0.001000000047497451305389404296875f;
                }
                else
                {
                    _17131 = _17125;
                }
                _17132 = _17131;
            }
            else
            {
                _17132 = _17118;
            }
            _17133 = _17132;
        }
        else
        {
            _17133 = _17113;
        }
        if (_17133)
        {
            float3 param_85 = here - snowOffset;
            simContact = simFootAO(param_85);
            if (hasVoxels)
            {
                int levelRow = (onLevel2Floor > 0.5f) ? candUpperRow : 0;
                float voxelContact = 0.0f;
                float3 param_86 = here;
                float param_87 = simContact;
                int param_88 = levelRow;
                int2 param_89 = vSize;
                float param_90;
                float _17160 = voxelGroundAO(param_86, param_87, param_88, param_89, param_90);
                voxelContact = param_90;
                float voxelHemi = _17160;
                float borderDist = min(min(here.x, lotSz.x - here.x), min(here.y, lotSz.y - here.y));
                if ((onLevel2Floor <= 0.5f) && (borderDist < 0.3499999940395355224609375f))
                {
                    float wOff = 1.0f - smoothstep(-0.0500000007450580596923828125f, 0.3499999940395355224609375f, borderDist);
                    float offContact = 0.0f;
                    float3 param_91 = here;
                    float param_92 = scale;
                    float param_93;
                    float _17198 = offLotGroundAO(param_91, param_92, param_93);
                    offContact = param_93;
                    float offHemi = _17198;
                    voxelContact = max(voxelContact, offContact * wOff);
                    voxelHemi = max(voxelHemi, offHemi * wOff);
                }
                bool _17211 = !onSnow;
                bool _17217;
                if (_17211)
                {
                    _17217 = ambient_params.y > 0.001000000047497451305389404296875f;
                }
                else
                {
                    _17217 = _17211;
                }
                if (_17217)
                {
                    float voxelVis = 1.0f - ((0.89999997615814208984375f * clamp(ambient_params.y, 0.0f, 1.0f)) * voxelHemi);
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
                    uint _17265_dummy_parameter;
                    int2 footSize = int2(spvTextureSize(contactMap, uint(0), _17265_dummy_parameter));
                    float2 invFootSize = 1.0f.xx / float2(footSize);
                    float2 at = (here.xy + ambient_frame.w.xx) * detail;
                    float best_1 = 0.0f;
                    float sum = 0.0f;
                    int2 base = int2(floor(at - 1.5f.xx));
                    float _17378;
                    float _17386;
                    float _17394;
                    int2 _17413;
                    int2 _17419;
                    for (int qy = 0; qy < 4; qy += 2)
                    {
                        for (int qx = 0; qx < 4; qx += 2)
                        {
                            int2 qb = base + int2(qx, qy);
                            bool _17313 = (qb.x + 1) < 0;
                            bool _17321;
                            if (!_17313)
                            {
                                _17321 = (qb.y + 1) < 0;
                            }
                            else
                            {
                                _17321 = _17313;
                            }
                            bool _17330;
                            if (!_17321)
                            {
                                _17330 = qb.x >= footSize.x;
                            }
                            else
                            {
                                _17330 = _17321;
                            }
                            bool _17339;
                            if (!_17330)
                            {
                                _17339 = qb.y >= footSize.y;
                            }
                            else
                            {
                                _17339 = _17330;
                            }
                            if (_17339)
                            {
                                continue;
                            }
                            float4 g = contactMap.GatherRed(_contactMap_sampler, (float2(qb) + 1.0f.xx) * invFootSize);
                            if (min(min(g.x, g.y), min(g.z, g.w)) >= 1.0f)
                            {
                                continue;
                            }
                            for (int k = 0; k < 4; k++)
                            {
                                if (k == 0)
                                {
                                    _17378 = g.x;
                                }
                                else
                                {
                                    if (k == 1)
                                    {
                                        _17386 = g.y;
                                    }
                                    else
                                    {
                                        if (k == 2)
                                        {
                                            _17394 = g.z;
                                        }
                                        else
                                        {
                                            _17394 = g.w;
                                        }
                                        _17386 = _17394;
                                    }
                                    _17378 = _17386;
                                }
                                float stored = _17378;
                                if (stored >= 1.0f)
                                {
                                    continue;
                                }
                                if (k == 0)
                                {
                                    _17413 = int2(0, 1);
                                }
                                else
                                {
                                    if (k == 1)
                                    {
                                        _17419 = int2(1, 1);
                                    }
                                    else
                                    {
                                        bool2 _17425 = (k == 2).xx;
                                        _17419 = int2(_17425.x ? int2(1, 0).x : int2(0, 0).x, _17425.y ? int2(1, 0).y : int2(0, 0).y);
                                    }
                                    _17413 = _17419;
                                }
                                int2 qo = _17413;
                                int2 texel = qb + qo;
                                bool _17435 = any(bool2(texel.x < int2(0, 0).x, texel.y < int2(0, 0).y));
                                bool _17443;
                                if (!_17435)
                                {
                                    _17443 = any(bool2(texel.x >= footSize.x, texel.y >= footSize.y));
                                }
                                else
                                {
                                    _17443 = _17435;
                                }
                                if (_17443)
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
                    float feet = max(clamp((0.819999992847442626953125f * best_1) + (0.0350000001490116119384765625f * sum), 0.0f, 1.0f), simContact);
                    uint _17501_dummy_parameter;
                    float2 gridSize = float2(int2(spvTextureSize(heightMap, uint(0), _17501_dummy_parameter)));
                    float2 hCenter = (here.xy + ambient_frame.w.xx) * ambient_frame.z;
                    float over = ((0.5f - heightMap.SampleLevel(_heightMap_sampler, hCenter / gridSize, 0.0f).x) * 128.0f) - here.z;
                    float under = smoothstep(0.20000000298023223876953125f, 0.4000000059604644775390625f, over) * (1.0f - smoothstep(2.0f, 2.599999904632568359375f, over));
                    contact = 1.0f - (ambient_contact.y * clamp(feet + (0.3499999940395355224609375f * under), 0.0f, 1.0f));
                }
            }
        }
    }
    else
    {
        bool _17543 = onGround > 0.0f;
        bool _17549;
        if (_17543)
        {
            _17549 = ambient_contact.y > 0.0f;
        }
        else
        {
            _17549 = _17543;
        }
        if (_17549)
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
                    bool _17616 = any(bool2(samplePixel_1.x < 0.0f.xx.x, samplePixel_1.y < 0.0f.xx.y));
                    bool _17625;
                    if (!_17616)
                    {
                        _17625 = samplePixel_1.x >= ambient_extent.x;
                    }
                    else
                    {
                        _17625 = _17616;
                    }
                    bool _17634;
                    if (!_17625)
                    {
                        _17634 = samplePixel_1.y >= ambient_extent.y;
                    }
                    else
                    {
                        _17634 = _17625;
                    }
                    if (_17634)
                    {
                        break;
                    }
                    float2 param_94 = samplePixel_1;
                    float4 q = positionAt(param_94);
                    if (q.w > 0.75f)
                    {
                        continue;
                    }
                    float2 param_95 = samplePixel_1;
                    float param_96 = q.z;
                    float rise = riseAt(param_95, param_96);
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
    float2 _17740;
    if (length(nLot.xy) > 0.1500000059604644775390625f)
    {
        _17740 = normalize(nLot.xy);
    }
    else
    {
        _17740 = 0.0f.xx;
    }
    float2 horizN = _17740;
    float gableWall = 0.0f;
    bool _17757 = ((worldSpaceAO && (!onSnow)) && hasVertGrad) && (archWallMatch < 0.9900000095367431640625f);
    bool _17763;
    if (_17757)
    {
        _17763 = centre.w < 0.25f;
    }
    else
    {
        _17763 = _17757;
    }
    bool _17772 = ((_17763 && (onFlatFloor < 0.5f)) && (onDynamicSim < 0.5f)) && (roofSnow < 0.5f);
    bool _17778;
    if (_17772)
    {
        _17778 = ambient_sunLot.w > 0.0f;
    }
    else
    {
        _17778 = _17772;
    }
    bool _17782 = _17778 && (riseHere > 102.0f);
    bool _17789;
    if (_17782)
    {
        float3 param_97 = here;
        _17789 = indoors(param_97) < 0.20000000298023223876953125f;
    }
    else
    {
        _17789 = _17782;
    }
    if (_17789)
    {
        float upAbs = abs(nUp);
        bool _17796 = upAbs < 0.319999992847442626953125f;
        bool _17803;
        if (_17796)
        {
            _17803 = length(nLot.xy) > 0.5f;
        }
        else
        {
            _17803 = _17796;
        }
        if (_17803)
        {
            gableWall = (smoothstep(102.0f, 112.0f, riseHere) * (1.0f - smoothstep(0.180000007152557373046875f, 0.319999992847442626953125f, upAbs))) * (1.0f - archWallMatch);
            if (hasVoxels && (gableWall > 0.001000000047497451305389404296875f))
            {
                float3 param_98 = here;
                int2 param_99 = vSize;
                int param_100 = vHalfH;
                float param_101 = vTopMarginHalf;
                int2 param_102 = vSliceMax;
                float2 param_103 = lotSz;
                float param_104 = 0.1599999964237213134765625f;
                float gHull = dualViewHullSolid(param_98, param_99, param_100, param_101, param_102, param_103, param_104);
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
            float3 param_105 = wallViewN;
            normal = normalize(lerp(normal, wrappedNormal(param_105), archWallMatch.xxx));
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
        float3 param_106 = hereSurf + float3(insideOffset, 0.0f);
        inside = indoors(param_106);
    }
    float2 param_107 = hereSurf.xy;
    float param_108 = hereSurf.z;
    float hereRelZ = hereSurf.z - terrainBaseAt(param_107, param_108);
    float vertSkyLift = 1.0f;
    bool _17992 = ((isVertical > 0.00999999977648258209228515625f) && (!onSnow)) && (onDynamicSim < 0.5f);
    bool _17998;
    if (_17992)
    {
        _17998 = ambient_params.y > 0.001000000047497451305389404296875f;
    }
    else
    {
        _17998 = _17992;
    }
    if (_17998)
    {
        float3 _18008;
        if ((centre.w < 0.25f) && (!worldSpaceAO))
        {
            float2 param_109 = p.xy;
            float param_110 = pSmooth.z / 27.7128124237060546875f;
            bool param_111 = false;
            float2 param_112 = ambient_frame.xy;
            _18008 = lotPoint(param_109, param_110, param_111, param_112);
        }
        else
        {
            _18008 = hereSurf;
        }
        float3 hereWall = _18008;
        float2 param_113 = hereWall.xy;
        float param_114 = hereWall.z;
        float wallRelZ = hereWall.z - terrainBaseAt(param_113, param_114);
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
        float _18108;
        if (worldSpaceAO)
        {
            float3 param_115 = hereWall;
            float2 param_116 = horizN;
            _18108 = wallCornerAO(param_115, param_116);
        }
        else
        {
            _18108 = 0.0f;
        }
        float cornerOcc = _18108;
        if (worldSpaceAO && (builtKind == 2))
        {
            float3 param_117 = here;
            float2 param_118 = horizN;
            float param_119 = hereWall.z - wallRelZ;
            cornerOcc = max(cornerOcc, foundationFenceAO(param_117, param_118, param_119));
        }
        float cornerAO = 1.0f - ((0.3400000035762786865234375f * aoStr) * cornerOcc);
        float wallFloorZ = (hereWall.z - wallRelZ) + (storyIdx * 2.9500000476837158203125f);
        float _18154;
        if (hasVoxels && worldSpaceAO)
        {
            float3 param_120 = hereWall;
            float2 param_121 = horizN;
            float param_122 = wallFloorZ;
            int2 param_123 = vSize;
            int param_124 = vHalfH;
            float param_125 = vTopMarginHalf;
            int2 param_126 = vSliceMax;
            float2 param_127 = lotSz;
            _18154 = voxelWallAO(param_120, param_121, param_122, param_123, param_124, param_125, param_126, param_127) * (1.0f - (0.7200000286102294921875f * cornerOcc));
        }
        else
        {
            _18154 = 0.0f;
        }
        float staticWallOcc = _18154;
        float _18182;
        if (worldSpaceAO)
        {
            float3 param_128 = hereWall;
            float2 param_129 = horizN;
            _18182 = simWallProximityAO(param_128, param_129) * (1.0f - (0.64999997615814208984375f * cornerOcc));
        }
        else
        {
            _18182 = 0.0f;
        }
        float simWallOcc = _18182;
        float combinedWallOcc = max(staticWallOcc, simWallOcc);
        float vWallOcc = staticWallOcc + ((combinedWallOcc - staticWallOcc) * 0.5f);
        float vWallAO = 1.0f - ((0.439999997615814208984375f * aoStr) * vWallOcc);
        occlusion = lerp(occlusion, 1.0f, (0.7200000286102294921875f * isVertical) * cornerOcc);
        occlusion = max(((occlusion * baseAO) * cornerAO) * vWallAO, 0.2199999988079071044921875f);
    }
    float isObjectSprite = (((float(centre.w < 0.25f) * (1.0f - onFlatFloor)) * (1.0f - isVertical)) * (1.0f - roofCalm)) * (1.0f - onDynamicSim);
    bool _18250 = ((!onSnow) && (isObjectSprite > 0.00999999977648258209228515625f)) && worldSpaceAO;
    bool _18256;
    if (_18250)
    {
        _18256 = ambient_params.y > 0.001000000047497451305389404296875f;
    }
    else
    {
        _18256 = _18250;
    }
    if (_18256)
    {
        float aoParam = clamp(ambient_params.y, 0.0f, 1.0f);
        uint _18267_dummy_parameter;
        float _18270;
        if (int2(spvTextureSize(objectAoMap, uint(0), _18267_dummy_parameter)).x > 1)
        {
            _18270 = (1.0f - objectAoMap.Load(int3(int2(gl_FragCoord.xy), 0)).x) * isObjectSprite;
        }
        else
        {
            _18270 = 0.0f;
        }
        float creviceOcc = _18270;
        float2 fineScene = (pixel - ambient_view.xy) / max(scale, 0.25f).xx;
        float2 param_130 = fineScene;
        float param_131 = pSmooth.z / 27.7128124237060546875f;
        bool param_132 = false;
        float2 param_133 = ambient_frame.xy;
        float3 hereObj = lotPoint(param_130, param_131, param_132, param_133);
        float2 param_134 = hereObj.xy;
        float param_135 = hereObj.z;
        float hereObjRelZ = hereObj.z - terrainBaseAt(param_134, param_135);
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
            bool _18370;
            if (hasVoxels)
            {
                _18370 = all(bool2(hereObj.xy.x >= 0.0f.xx.x, hereObj.xy.y >= 0.0f.xx.y));
            }
            else
            {
                _18370 = hasVoxels;
            }
            bool _18378;
            if (_18370)
            {
                _18378 = all(bool2(hereObj.xy.x < lotSz.x, hereObj.xy.y < lotSz.y));
            }
            else
            {
                _18378 = _18370;
            }
            if (_18378)
            {
                float2 param_136 = hereObj.xy;
                int param_137 = spriteRow;
                int2 param_138 = vSize;
                float3 selfGround = sampleBakedGroundAO(param_136, param_137, param_138);
                selfBase = clamp((0.23999999463558197021484375f + (selfGround.x * 0.579999983310699462890625f)) + (selfGround.y * 0.36000001430511474609375f), 0.0f, 1.0f);
            }
            float rootFade = 1.0f - smoothstep(0.0199999995529651641845703125f, 0.2599999904632568359375f, storySpriteZ);
            worldSpriteOcc += ((0.25f * selfBase) * rootFade);
        }
        float3 param_139 = hereObj;
        int param_140 = spriteRow;
        float param_141 = storySpriteZ;
        float wallCrevice = spriteWallProximityAO(param_139, param_140, param_141) * (1.0f - smoothstep(2.599999904632568359375f, 2.9500000476837158203125f, storySpriteZ));
        worldSpriteOcc += (0.25f * wallCrevice);
        worldSpriteOcc = clamp(worldSpriteOcc, 0.0f, 0.439999997615814208984375f) * isObjectSprite;
        float combinedObjOcc = 1.0f - ((1.0f - creviceOcc) * (1.0f - (worldSpriteOcc * (1.0f - (0.449999988079071044921875f * creviceOcc)))));
        occlusion = max(occlusion * (1.0f - (aoParam * combinedObjOcc)), 0.2199999988079071044921875f);
    }
    float lit = 1.0f;
    float litColumn = 1.0f;
    float litShell = 1.0f;
    float window = 0.0f;
    bool _18453 = ambient_sunLot.w > 0.0f;
    bool _18459;
    if (_18453)
    {
        _18459 = ambient_params.z > 0.001000000047497451305389404296875f;
    }
    else
    {
        _18459 = _18453;
    }
    bool _18468;
    if (_18459)
    {
        uint _18465_dummy_parameter;
        _18468 = int2(spvTextureSize(sunShadowMap, uint(0), _18465_dummy_parameter)).x > 1;
    }
    else
    {
        _18468 = _18459;
    }
    if (_18468)
    {
        float4 sunTap = sunShadowMap.Load(int3(int2(gl_FragCoord.xy), 0));
        lit = sunTap.x;
        window = sunTap.y;
        litColumn = sunTap.z;
        litShell = sunTap.w;
    }
    float boltLit = lit;
    if (ambient_tone.z > 0.5f)
    {
        litColumn = 1.0f;
        lit = 1.0f;
    }
    float shadowStr = clamp(((ambient_params.z * lerp(1.0f, 0.680000007152557373046875f, inside)) * (1.0f + ((0.2800000011920928955078125f * isVertical) * (1.0f - (0.550000011920928955078125f * inside))))) * lerp(1.0f, 0.7200000286102294921875f, roofCalm), 0.0f, 0.85000002384185791015625f);
    float shadow = lerp(1.0f, lit, shadowStr);
    float3 lampLight = 0.0f.xxx;
    float3 fireLight = 0.0f.xxx;
    float3 roomGlow = 0.0f.xxx;
    float maxNearBulb = 0.0f;
    int lampCount = int(ambient_lamp.x);
    float reach = ambient_lamp.y;
    bool sides = ambient_sunLot.w > 0.0f;
    float tFire = ambient_weather.z;
    float3 pLamp = float3(p.xy, ((here.x + here.y) + (0.800000011920928955078125f * here.z)) * 27.7128124237060546875f);
    float3 spriteLampNormal = normalize(lerp(nSurf, float3(0.0f, 0.0f, 1.0f), max(lerp(0.36000001430511474609375f, 0.85000002384185791015625f, onDynamicSim), 0.7799999713897705078125f * isObjectSprite).xxx));
    float3 _18564;
    if (centre.w > 0.25f)
    {
        _18564 = nSurf;
    }
    else
    {
        _18564 = normalize(lerp(spriteLampNormal, nSurf, onLevel2Floor.xxx));
    }
    float3 lampNormal = _18564;
    bool _18577 = lampCount > 0;
    bool _18583;
    if (_18577)
    {
        _18583 = centre.w > 0.25f;
    }
    else
    {
        _18583 = _18577;
    }
    if ((_18583 && (kind != 2)) && (onGround > 0.5f))
    {
        float2 param_142 = pixel;
        float3 param_143 = lampNormal;
        lampNormal = groundLampNormal(param_142, param_143);
    }
    float fireGainEst = ambient_lamp.z * lerp(2.349999904632568359375f, 1.14999997615814208984375f, smoothstep(0.3499999940395355224609375f, 1.35000002384185791015625f, ambient_lamp.z));
    bool _18607 = lampCount > 0;
    bool _18620;
    if (_18607)
    {
        bool _18612 = ambient_lamp.z > 0.001000000047497451305389404296875f;
        bool _18619;
        if (!_18612)
        {
            _18619 = ambient_extent.z > 5.5f;
        }
        else
        {
            _18619 = _18612;
        }
        _18620 = _18619;
    }
    else
    {
        _18620 = _18607;
    }
    if (_18620)
    {
        float2 param_144 = pixel;
        uint2 candidates = lampsAt(param_144);
        float _18720;
        float _18776;
        float _18817;
        while ((candidates.x | candidates.y) != 0u)
        {
            uint2 param_145 = candidates;
            int _18641 = nextLamp(param_145);
            candidates = param_145;
            int index = _18641;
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
                _18720 = reach * (1.41999995708465576171875f + (0.07999999821186065673828125f * flicker01));
            }
            else
            {
                _18720 = reach * 1.35000002384185791015625f;
            }
            float lampReach = _18720;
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
                _18776 = clamp((dot(lampNormal, direction_2) * 0.64999997615814208984375f) + 0.3499999940395355224609375f, 0.0f, 1.0f);
            }
            else
            {
                _18776 = clamp((dot(lampNormal, direction_2) * 0.7200000286102294921875f) + 0.2800000011920928955078125f, 0.0f, 1.0f);
            }
            float facing = _18776;
            facing = lerp(facing, 1.0f, nearBulb);
            float rawContrib = ((strength * flicker) * falloff_1) * facing;
            if (rawContrib < 0.00120000005699694156646728515625f)
            {
                continue;
            }
            bool _18812 = ambient_extent.z < 0.5f;
            bool _18828;
            if (_18812)
            {
                if (isFire)
                {
                    _18817 = fireGainEst;
                }
                else
                {
                    _18817 = ambient_lamp.z;
                }
                _18828 = (rawContrib * _18817) < 0.0005000000237487256526947021484375f;
            }
            else
            {
                _18828 = _18812;
            }
            if (_18828)
            {
                continue;
            }
            float3 lampLot = 0.0f.xxx;
            float sameSide = 1.0f;
            if (sides)
            {
                float2 param_146 = lamp.xy;
                float param_147 = lamp.z;
                bool param_148 = false;
                float2 param_149 = ambient_frame.xy;
                lampLot = lotPoint(param_146, param_147, param_148, param_149);
                bool _18850 = roofCalm > 0.20000000298023223876953125f;
                bool _18865;
                if (!_18850)
                {
                    bool _18855 = inside < 0.25f;
                    bool _18864;
                    if (_18855)
                    {
                        _18864 = hereSurf.z > (lampLot.z + 1.0f);
                    }
                    else
                    {
                        _18864 = _18855;
                    }
                    _18865 = _18864;
                }
                else
                {
                    _18865 = _18850;
                }
                bool _18872;
                if (_18865)
                {
                    float3 param_150 = lampLot;
                    _18872 = indoors(param_150) > 0.25f;
                }
                else
                {
                    _18872 = _18865;
                }
                if (_18872)
                {
                    continue;
                }
                float3 param_151 = hereSurf;
                float3 param_152 = lampLot;
                float param_153 = onFlatFloor;
                sameSide = lampFloorVis(param_151, param_152, param_153);
                if (sameSide <= 0.00999999977648258209228515625f)
                {
                    continue;
                }
                float3 param_154 = hereSurf;
                float3 param_155 = lampLot;
                float param_156 = onFlatFloor;
                float2 param_157 = horizN;
                sameSide *= lampWallVis(param_154, param_155, param_156, param_157);
                if (sameSide <= 0.00999999977648258209228515625f)
                {
                    continue;
                }
            }
            bool3 _18907 = isFire.xxx;
            roomGlow += (float3(_18907.x ? float3(1.0f, 0.3400000035762786865234375f, 0.0500000007450580596923828125f).x : float3(1.0f, 0.819999992847442626953125f, 0.579999983310699462890625f).x, _18907.y ? float3(1.0f, 0.3400000035762786865234375f, 0.0500000007450580596923828125f).y : float3(1.0f, 0.819999992847442626953125f, 0.579999983310699462890625f).y, _18907.z ? float3(1.0f, 0.3400000035762786865234375f, 0.0500000007450580596923828125f).z : float3(1.0f, 0.819999992847442626953125f, 0.579999983310699462890625f).z) * ((((strength * win) * win) * sameSide) * smoothstep(0.00120000005699694156646728515625f, 0.008000000379979610443115234375f, rawContrib * sameSide)));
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
                float3 param_158 = hereSurf;
                float3 param_159 = snowOffset;
                float3 param_160 = lampLot;
                float param_161 = onFlatFloor;
                float param_162 = isVertical;
                float param_163 = nUp;
                float2 param_164 = lerp(horizN, 0.0f.xx, onDynamicSim.xx);
                bool param_165 = isFire;
                float param_166 = onDynamicSim;
                open = lampMarch(param_158, param_159, param_160, param_161, param_162, param_163, param_164, param_165, param_166);
            }
            else
            {
                for (int i_2 = 1; i_2 < 16; i_2++)
                {
                    float t_2 = ((float(i_2) - 0.5f) / 16.0f) * _distance_1;
                    bool _18997;
                    if (isFire)
                    {
                        _18997 = (_distance_1 - t_2) < 22.0f;
                    }
                    else
                    {
                        _18997 = isFire;
                    }
                    if (_18997)
                    {
                        continue;
                    }
                    float3 q_1 = pLamp + (direction_2 * t_2);
                    float2 samplePixel_2 = ambient_view.xy + (q_1.xy * scale);
                    bool _19018 = any(bool2(samplePixel_2.x < 0.0f.xx.x, samplePixel_2.y < 0.0f.xx.y));
                    bool _19027;
                    if (!_19018)
                    {
                        _19027 = samplePixel_2.x >= ambient_extent.x;
                    }
                    else
                    {
                        _19027 = _19018;
                    }
                    bool _19036;
                    if (!_19027)
                    {
                        _19036 = samplePixel_2.y >= ambient_extent.y;
                    }
                    else
                    {
                        _19036 = _19027;
                    }
                    if (_19036)
                    {
                        break;
                    }
                    float2 param_167 = samplePixel_2;
                    float4 samplePos_1 = positionAt(param_167);
                    float sampleZ = samplePos_1.z;
                    bool _19049 = samplePos_1.w > 0.25f;
                    bool _19055;
                    if (_19049)
                    {
                        _19055 = samplePos_1.w < 0.75f;
                    }
                    else
                    {
                        _19055 = _19049;
                    }
                    if (_19055)
                    {
                        float2 param_168 = samplePos_1.xy;
                        float param_169 = samplePos_1.z / 27.7128124237060546875f;
                        bool param_170 = true;
                        float2 param_171 = ambient_frame.xy;
                        float3 sampleLot = lotPoint(param_168, param_169, param_170, param_171);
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
                float3 coreLampCol = lerp(float3(1.10000002384185791015625f, 0.959999978542327880859375f, 0.7799999713897705078125f), float3(1.0f, 0.819999992847442626953125f, 0.579999983310699462890625f), smoothstep(0.0500000007450580596923828125f, 0.4799999892711639404296875f, normD).xxx);
                lampLight += (coreLampCol * ((((strength * falloff_1) * facing) * open) * sameSide));
            }
        }
    }
    float nightFactor = clamp(ambient_weather.w, 0.0f, 1.0f);
    float lowSun = 1.0f - smoothstep(0.119999997317790985107421875f, 0.519999980926513671875f, ambient_sunLot.z);
    float _19169;
    if (ambient_tone.w >= 0.0f)
    {
        _19169 = clamp(ambient_tone.w, 0.0f, 1.0f);
    }
    else
    {
        _19169 = 0.5f + (0.449999988079071044921875f * lowSun);
    }
    float dayProgress = _19169;
    float param_172 = dayProgress;
    float3 param_173;
    float3 param_174;
    float3 param_175;
    dayPalette(param_172, param_173, param_174, param_175);
    float3 warmSun = param_173;
    float3 coolShade = param_174;
    float3 dayWindowColor = param_175;
    float3 moonWindowColor = float3(0.680000007152557373046875f, 0.819999992847442626953125f, 1.17999994754791259765625f);
    float3 windowColor = lerp(dayWindowColor, moonWindowColor, smoothstep(0.550000011920928955078125f, 0.89999997615814208984375f, nightFactor).xxx);
    float fireBoost = lerp(2.349999904632568359375f, 1.14999997615814208984375f, smoothstep(0.3499999940395355224609375f, 1.35000002384185791015625f, ambient_lamp.z));
    float3 param_176 = lampLight * ambient_lamp.z;
    float param_177 = -lift.z;
    float3 lamps = snowLampLight(param_176, param_177);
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
    float3 totalLamps = lamplight + fires;
    float outdoor = 1.0f - inside;
    float sunWeight = lerp(1.0f, 0.699999988079071044921875f, inside);
    float3 sunViewDir = normalize(ambient_light.xyz + float3(0.0f, 0.0f, 9.9999997473787516355514526367188e-05f));
    float keyWrap = dot(normal, sunViewDir);
    float _19305;
    if (runScreenGTAO || hasObjectGTAO)
    {
        _19305 = lerp(1.0f, smoothstep(-0.4199999868869781494140625f, 0.519999980926513671875f, dot(bentNormal, sunViewDir)), 0.4199999868869781494140625f * isObjectSprite);
    }
    else
    {
        _19305 = 1.0f;
    }
    float bentSunOcc = _19305;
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
    float3 surfaceColor = 0.3499999940395355224609375f.xxx;
    float3 bounceAlbedo = 0.2800000011920928955078125f.xxx;
    bool hasSceneAlbedo = false;
    bool _19448 = !onSnow;
    bool _19457;
    if (_19448)
    {
        uint _19454_dummy_parameter;
        _19457 = int2(spvTextureSize(sceneColorMap, uint(0), _19454_dummy_parameter)).x > 1;
    }
    else
    {
        _19457 = _19448;
    }
    if (_19457)
    {
        float4 baseCol = sceneColorMap.Load(int3(fullPx, 0));
        if (baseCol.w > 0.0199999995529651641845703125f)
        {
            surfaceColor = baseCol.xyz;
            float3 rawAlb = clamp(baseCol.xyz, 0.02999999932944774627685546875f.xxx, 0.87999999523162841796875f.xxx);
            float rawLum = max(dot(rawAlb, float3(0.2125999927520751953125f, 0.715200006961822509765625f, 0.072200000286102294921875f)), 9.9999997473787516355514526367188e-05f);
            bounceAlbedo = clamp(rawAlb * (lerp(0.3400000035762786865234375f, rawLum, 0.4600000083446502685546875f) / rawLum), 0.0500000007450580596923828125f.xxx, 0.7599999904632568359375f.xxx);
            hasSceneAlbedo = true;
        }
    }
    float3 _19500;
    if (((!onSnow) && hasSceneAlbedo) && (occlusion < 0.999000012874603271484375f))
    {
        float param_178 = occlusion;
        float3 param_179 = bounceAlbedo;
        _19500 = lerp(occlusion.xxx, multiBounceAO(param_178, param_179), lerp(0.63999998569488525390625f, 0.2599999904632568359375f, isObjectSprite).xxx);
    }
    else
    {
        _19500 = occlusion.xxx;
    }
    float3 mbOcc = _19500;
    bool _19526 = ((builtKind != 3) && (!onSnow)) && worldSpaceAO;
    bool _19532;
    if (_19526)
    {
        _19532 = ambient_params.y > 0.001000000047497451305389404296875f;
    }
    else
    {
        _19532 = _19526;
    }
    float3 _19533;
    if (_19532)
    {
        float3 param_180 = hereSurf;
        float2 param_181 = horizN;
        float2 param_182 = nLot.xy;
        float param_183 = isVertical;
        float param_184 = onFlatFloor;
        float param_185 = onDynamicSim;
        int param_186 = storiesCount;
        _19533 = gatherRoomBounceGI(param_180, param_181, param_182, param_183, param_184, param_185, param_186);
    }
    else
    {
        _19533 = 0.0f.xxx;
    }
    float3 roomBounceGI = _19533;
    float bounceShadeMask = (1.0f - ((0.680000007152557373046875f * lit) * clamp(shadowStr * 1.60000002384185791015625f, 0.0f, 1.0f))) * lerp(0.2199999988079071044921875f, 1.0f, inside);
    float3 giTerm = (roomBounceGI * ((0.300000011920928955078125f * clamp(ambient_params.y, 0.0f, 1.2000000476837158203125f)) * bounceShadeMask)) * lerp(1.0f.xxx, mbOcc, 0.449999988079071044921875f.xxx);
    float effVertGrad = lerp(lerp(vertSkyLift, lerp(vertSkyLift, 1.0299999713897705078125f, 0.2199999988079071044921875f), lit * shadowActive), 1.0f, 0.64999997615814208984375f * maxNearBulb);
    float3 envBase = lerp(1.0f.xxx, hemiGI, giStrength.xxx) * (((dirShade * effVertGrad) * sunBloom) * ambient_lamp.w);
    float3 skyTerm = envBase * (1.0f - shadowStr);
    float3 sunTerm = envBase * (shadowStr * lit);
    float3 sunPatch = lerp(float3(1.41999995708465576171875f, 1.230000019073486328125f, 0.949999988079071044921875f), 1.0f.xxx, nightFactor.xxx);
    float3 windowTerm = (windowColor * ((0.2199999988079071044921875f * ambient_contact.z) * window)) * sunPatch;
    float3 ambOcc = lerp(mbOcc * contact, 1.0f.xxx, maxNearBulb.xxx);
    float roomFill = 0.85000002384185791015625f * inside;
    float sunOccCouple = max(max(lerp(0.07999999821186065673828125f, 0.37999999523162841796875f, isVertical), 0.680000007152557373046875f * isObjectSprite), roomFill);
    float3 sunMicroOcc = lerp(lerp(1.0f.xxx, mbOcc, sunOccCouple.xxx) * lerp(1.0f, contact, max(0.2599999904632568359375f, roomFill)), 1.0f.xxx, maxNearBulb.xxx);
    float3 lampOcc = lerp(lerp(1.0f.xxx, mbOcc, 0.519999980926513671875f.xxx) * lerp(1.0f, contact, 0.579999983310699462890625f), 1.0f.xxx, maxNearBulb.xxx);
    float3 light = ((((ambOcc * skyTerm) + (sunMicroOcc * sunTerm)) + windowTerm) + (lampOcc * totalLamps)) + giTerm;
    light *= (1.0f - (min(1.4500000476837158203125f * ambient_contact.y, 0.5f) * simContact));
    float daylight = 1.0f - nightFactor;
    float3 sunTint = lerp(coolShade, warmSun, lit.xxx);
    sunTint /= dot(sunTint, float3(0.2125999927520751953125f, 0.715200006961822509765625f, 0.072200000286102294921875f)).xxx;
    float fireShare = dot(fires, float3(0.2125999927520751953125f, 0.715200006961822509765625f, 0.072200000286102294921875f)) / ((ambient_lamp.w + dot(fires, float3(0.2125999927520751953125f, 0.715200006961822509765625f, 0.072200000286102294921875f))) + 9.9999997473787516355514526367188e-05f);
    float3 tint = lerp(1.0f.xxx, sunTint, (((clamp(ambient_tone.x, 0.0f, 1.35000002384185791015625f) * daylight) * lerp(1.0f, 0.64999997615814208984375f, inside)) * (1.0f - (0.85000002384185791015625f * fireShare))).xxx);
    float _19739;
    if (dayProgress < 0.5f)
    {
        _19739 = smoothstep(0.550000011920928955078125f, 0.800000011920928955078125f, nightFactor) * (1.0f - smoothstep(0.85000002384185791015625f, 0.980000019073486328125f, nightFactor));
    }
    else
    {
        _19739 = smoothstep(0.2800000011920928955078125f, 0.579999983310699462890625f, nightFactor) * (1.0f - smoothstep(0.7200000286102294921875f, 0.959999978542327880859375f, nightFactor));
    }
    float twilight = _19739;
    float3 blueHour = float3(0.863165557384490966796875f, 0.99945485591888427734375f, 1.40832269191741943359375f);
    float lampShare = dot(totalLamps, float3(0.2125999927520751953125f, 0.715200006961822509765625f, 0.072200000286102294921875f)) / ((ambient_lamp.w + dot(totalLamps, float3(0.2125999927520751953125f, 0.715200006961822509765625f, 0.072200000286102294921875f))) + 9.9999997473787516355514526367188e-05f);
    tint = lerp(tint, blueHour, ((((twilight * lerp(1.0f, 0.3499999940395355224609375f, inside)) * ambient_tone.x) * 0.699999988079071044921875f) * (1.0f - lampShare)).xxx);
    float3 moonLit = float3(0.62999999523162841796875f, 0.910000026226043701171875f, 1.7200000286102294921875f);
    float3 moonShade = float3(0.5099999904632568359375f, 0.810000002384185791015625f, 1.7799999713897705078125f);
    float3 moon = lerp(moonShade, moonLit, lit.xxx);
    tint = lerp(tint, moon, (((nightFactor * lerp(1.0f, 0.4199999868869781494140625f, inside)) * 0.87999999523162841796875f) * (1.0f - lampShare)).xxx);
    light *= tint;
    float _19820;
    if (ambient_skyExtra.x > 0.5f)
    {
        _19820 = 0.0f;
    }
    else
    {
        _19820 = ambient_weather.y * outdoor;
    }
    float rawWet = _19820;
    bool _19831 = rawWet > 0.0f;
    bool _19837;
    if (_19831)
    {
        _19837 = ambient_clouds.y > 0.5f;
    }
    else
    {
        _19837 = _19831;
    }
    bool _19843;
    if (_19837)
    {
        _19843 = centre.w > 0.25f;
    }
    else
    {
        _19843 = _19837;
    }
    bool _19846 = _19843 && (onGround > 0.5f);
    bool _19853;
    if (_19846)
    {
        float2 param_187 = here.xy;
        _19853 = pavedGround(param_187);
    }
    else
    {
        _19853 = _19846;
    }
    bool wetPaving = _19853;
    float reflectedWindow = 0.0f;
    float2 spill = 0.0f.xx;
    bool _19866 = (((builtKind < 2) && (onDynamicSim < 0.5f)) && (roofCalm < 0.5f)) && (nightFactor > 0.0500000007450580596923828125f);
    bool _19872;
    if (_19866)
    {
        _19872 = ambient_sunLot.w > 0.0f;
    }
    else
    {
        _19872 = _19866;
    }
    if (_19872 && (lampCount > 0))
    {
        if (onGround > 0.5f)
        {
            float3 param_188 = hereSurf;
            bool param_189 = wetPaving;
            float param_190;
            float2 _19887 = windowGroundLight(param_188, param_189, param_190);
            reflectedWindow = param_190;
            spill = _19887;
            float3 spillColor = lerp(float3(1.0f, 0.64999997615814208984375f, 0.300000011920928955078125f), float3(1.0f, 0.3400000035762786865234375f, 0.0500000007450580596923828125f), spill.y.xxx);
            light += (spillColor * (((lerp(0.449999988079071044921875f, 1.0f, occlusion) * 0.86000001430511474609375f) * nightFactor) * spill.x));
        }
        else
        {
            if ((((ambient_clouds.y > 0.5f) && (builtKind == 0)) && (onFlatFloor < 0.5f)) && (riseHere > 8.0f))
            {
                float3 param_191 = hereSurf;
                int2 param_192 = fullPx;
                int2 param_193 = limitPx;
                float rim = windowRim(param_191, param_192, param_193);
                light += (float3(0.13500000536441802978515625f, 0.064000003039836883544921875f, 0.0199999995529651641845703125f) * (nightFactor * rim));
            }
        }
    }
    float flashLight = 0.75f * lerp(0.550000011920928955078125f, 1.0f, outdoor);
    if (ambient_tone.z > 0.5f)
    {
        float boltFacing = 0.449999988079071044921875f + (0.75f * clamp(dot(lerp(nLot, float3(0.0f, 0.0f, 1.0f), onFlatFloor.xxx), ambient_sunLot.xyz), 0.0f, 1.0f));
        flashLight = (0.2599999904632568359375f * lerp(0.449999988079071044921875f, 1.0f, outdoor)) + ((1.2000000476837158203125f * boltLit) * lerp(boltFacing, 0.85000002384185791015625f, max(0.60000002384185791015625f * isObjectSprite, onDynamicSim)));
    }
    light += ((float3(0.85000002384185791015625f, 0.949999988079071044921875f, 1.25f) * occlusion) * (ambient_tone.y * flashLight));
    float3 param_194 = here;
    float wet = rawWet * architecturalExposure(param_194);
    float standing = 0.0f;
    if (rawWet > 0.0f)
    {
        bool _19997 = centre.w < 0.25f;
        bool _20003;
        if (_19997)
        {
            _20003 = ambient_sunLot.w > 0.0f;
        }
        else
        {
            _20003 = _19997;
        }
        bool _20015;
        if (_20003)
        {
            float2 param_195 = pixel;
            float3 param_196 = p;
            float3 param_197 = here;
            float3 param_198 = nSurf;
            _20015 = isRainRoofPixel(param_195, param_196, param_197, param_198);
        }
        else
        {
            _20015 = _20003;
        }
        bool onRoof = _20015;
        if (onRoof)
        {
            float3 param_199 = here + float3(0.0f, 0.0f, 0.449999988079071044921875f);
            float roofWet = rawWet * architecturalExposure(param_199);
            float2 param_200 = here.xy;
            float2 source = lotSource(param_200);
            float2 a = mul(source, float2x2(float2(0.800000011920928955078125f, 0.60000002384185791015625f), float2(-0.60000002384185791015625f, 0.800000011920928955078125f)));
            float2 b = mul(source, float2x2(float2(0.2800000011920928955078125f, -0.959999978542327880859375f), float2(0.959999978542327880859375f, 0.2800000011920928955078125f)));
            float2 param_201 = (a / 1.89999997615814208984375f.xx) + 5.30000019073486328125f.xx;
            float2 param_202 = (b / 0.85000002384185791015625f.xx) + 19.700000762939453125f.xx;
            float2 param_203 = float2((source.x * 2.599999904632568359375f) + (here.z * 0.4000000059604644775390625f), (source.y * 2.599999904632568359375f) - (here.z * 0.4000000059604644775390625f));
            float roofField = ((0.550000011920928955078125f * smoothNoise(param_201)) + (0.300000011920928955078125f * smoothNoise(param_202))) + (0.1500000059604644775390625f * smoothNoise(param_203));
            float spread = smoothstep(0.07999999821186065673828125f, 0.819999992847442626953125f, roofWet);
            float roofPatch = smoothstep(lerp(0.62000000476837158203125f, 0.07999999821186065673828125f, spread), lerp(0.800000011920928955078125f, 0.3400000035762786865234375f, spread), roofField) * smoothstep(0.0500000007450580596923828125f, 0.2599999904632568359375f, roofWet);
            float roofFull = smoothstep(0.449999988079071044921875f, 0.87999999523162841796875f, roofWet);
            float roofSoak = max(roofPatch, roofFull * (0.800000011920928955078125f + (0.20000000298023223876953125f * smoothstep(0.20000000298023223876953125f, 0.800000011920928955078125f, roofField))));
            float3 roofTint = lerp(float3(0.62000000476837158203125f, 0.64999997615814208984375f, 0.699999988079071044921875f), float3(0.5f, 0.540000021457672119140625f, 0.60000002384185791015625f), ((roofFull * 0.64999997615814208984375f) + (smoothstep(0.449999988079071044921875f, 0.85000002384185791015625f, roofField) * 0.3499999940395355224609375f)).xxx);
            light *= lerp(1.0f.xxx, roofTint, roofSoak.xxx);
            standing = clamp(roofSoak * lerp(0.3499999940395355224609375f, 0.7200000286102294921875f, smoothstep(0.3499999940395355224609375f, 0.800000011920928955078125f, roofField)), 0.0f, 0.7799999713897705078125f);
            if ((ambient_weather.x <= 0.0f) || (roofSoak <= 0.20000000298023223876953125f))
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
                    float2 param_204 = here.xy;
                    float2 source_1 = lotSource(param_204);
                    float2 a_1 = mul(source_1, float2x2(float2(0.800000011920928955078125f, 0.60000002384185791015625f), float2(-0.60000002384185791015625f, 0.800000011920928955078125f)));
                    float2 b_1 = mul(source_1, float2x2(float2(0.2800000011920928955078125f, -0.959999978542327880859375f), float2(0.959999978542327880859375f, 0.2800000011920928955078125f)));
                    float2 c = mul(source_1, float2x2(float2(-0.60000002384185791015625f, 0.800000011920928955078125f), float2(-0.800000011920928955078125f, -0.60000002384185791015625f)));
                    float2 param_205 = a_1 / 2.400000095367431640625f.xx;
                    float2 param_206 = (b_1 / 1.14999997615814208984375f.xx) + 13.0f.xx;
                    float2 param_207 = (c / 0.550000011920928955078125f.xx) + 29.0f.xx;
                    float field = ((0.519999980926513671875f * smoothNoise(param_205)) + (0.3300000131130218505859375f * smoothNoise(param_206))) + (0.1500000059604644775390625f * smoothNoise(param_207));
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
                    if ((ambient_clouds.y > 0.5f) && (!wetPaving))
                    {
                        standing *= (0.100000001490116119384765625f + (0.310000002384185791015625f * pool));
                    }
                    if (reflectedWindow > 0.0f)
                    {
                        float2 param_208 = here.xy;
                        float3 param_209 = surfaceColor;
                        float param_210 = (reflectedWindow * nightFactor) * standing;
                        light += wetWindowLight(param_208, param_209, param_210);
                    }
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
        float4 _20352;
        if (built.w > 0.100000001490116119384765625f)
        {
            _20352 = float4(built.xyz, 1.0f);
        }
        else
        {
            _20352 = float4(0.119999997317790985107421875f, 0.119999997317790985107421875f, 0.119999997317790985107421875f, 1.0f);
        }
        color = _20352;
        return;
    }
    if (mode > 14.5f)
    {
        color = float4(clamp((roomBounceGI * 1.7999999523162841796875f) + ((mbOcc - occlusion.xxx) * 1.39999997615814208984375f), 0.0f.xxx, 1.0f.xxx), 1.0f);
        return;
    }
    if (mode > 13.5f)
    {
        uint _20395_dummy_parameter;
        int2 oSize = int2(spvTextureSize(voxelMap, uint(0), _20395_dummy_parameter));
        float2 lotSz_1 = max(ambient_drift.zw, 1.0f.xx);
        float gDepth = groundMap.SampleLevel(_groundMap_sampler, pixel / ambient_extent.xy, 0.0f).x;
        float3 _20413;
        if (gDepth < 0.99989998340606689453125f)
        {
            float2 param_211 = p.xy;
            float param_212 = (0.62000000476837158203125f - gDepth) / 0.0030000000260770320892333984375f;
            bool param_213 = true;
            float2 param_214 = ambient_frame.xy;
            _20413 = lotPoint(param_211, param_212, param_213, param_214);
        }
        else
        {
            _20413 = here;
        }
        float3 rayBase = _20413;
        bool _20436 = frac(rayBase.x) < 0.039999999105930328369140625f;
        bool _20444;
        if (!_20436)
        {
            _20444 = frac(rayBase.y) < 0.039999999105930328369140625f;
        }
        else
        {
            _20444 = _20436;
        }
        float gridLine = _20444 ? 1.14999997615814208984375f : 1.0f;
        float3 litGround = float3(0.4600000083446502685546875f, 0.5f, 0.439999997615814208984375f) * gridLine;
        float3 shadowGround = float3(0.0599999986588954925537109375f, 0.07999999821186065673828125f, 0.14000000059604644775390625f) * gridLine;
        float3 baseCol_1 = lerp(shadowGround, litGround, clamp(lit, 0.0f, 1.0f).xxx);
        bool _20463 = oSize.x > 1;
        bool _20469;
        if (_20463)
        {
            _20469 = ambient_shadowView.w > 0.5f;
        }
        else
        {
            _20469 = _20463;
        }
        if (_20469)
        {
            uint _20475_dummy_parameter;
            float2 wSize_1 = float2(int2(spvTextureSize(worldDepthMap, uint(0), _20475_dummy_parameter)));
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
                    float3 param_215 = q_2;
                    int2 param_216 = oSize;
                    float2 param_217 = lotSz_1;
                    float2 param_218 = 0.0f.xx;
                    float param_219 = 0.0f;
                    float oOcc = dualViewHullAt(param_215, param_216, param_217, param_218, param_219);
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
                bool3 _20603 = hit.xxx;
                color = float4(float3(_20603.x ? hitCol.x : float3(0.85000002384185791015625f, 0.20000000298023223876953125f, 0.449999988079071044921875f).x, _20603.y ? hitCol.y : float3(0.85000002384185791015625f, 0.20000000298023223876953125f, 0.449999988079071044921875f).y, _20603.z ? hitCol.z : float3(0.85000002384185791015625f, 0.20000000298023223876953125f, 0.449999988079071044921875f).z), 1.0f);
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
        color = float4(0.0f, spill.x, spill.y, 1.0f);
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
        int2 param_220 = dbgCell;
        float param_221 = here.z;
        float param_222 = here.z;
        float param_223 = 0.1500000059604644775390625f;
        int dbgRow = storyRowAt(param_220, param_221, param_222, param_223);
        int2 param_224 = dbgCell;
        int param_225 = 0;
        int param_226 = dbgRow;
        int cellMask = maskCatAt(param_224, param_225, param_226);
        int2 param_227 = dbgCell;
        int param_228 = 4;
        int param_229 = dbgRow;
        color = float4(window, (((cellMask & 1) | (maskCatAt(param_227, param_228, param_229) & 192)) != 0) ? 0.60000002384185791015625f : 0.0f, inside * 0.5f, 1.0f);
        return;
    }
    if (mode > 9.5f)
    {
        color = float4(litColumn, lit, litShell, 1.0f);
        return;
    }
    if (mode > 8.5f)
    {
        uint _20706_dummy_parameter;
        float2 gridSize_1 = float2(int2(spvTextureSize(heightMap, uint(0), _20706_dummy_parameter)));
        float top = (0.5f - heightMap.SampleLevel(_heightMap_sampler, ((here.xy + ambient_frame.w.xx) * ambient_frame.z) / gridSize_1, 0.0f).x) * 128.0f;
        color = float4(clamp(top / 6.0f, 0.0f, 1.0f), frac(top), float(top < (-16.0f)), 1.0f);
        return;
    }
    if (mode > 7.5f)
    {
        float depth = depthMap.Load(int3(int2(pixel), 0)).x;
        float ground = groundMap.Load(int3(int2(pixel), 0)).x;
        float _20757;
        if (depth < 1.0f)
        {
            _20757 = (0.62000000476837158203125f - depth) / 0.0030000000260770320892333984375f;
        }
        else
        {
            _20757 = ((0.62000000476837158203125f - ground) / 0.0030000000260770320892333984375f) + ambient_view.w;
        }
        float key_1 = _20757;
        float2 param_230 = p.xy;
        float param_231 = key_1;
        bool param_232 = depth >= 1.0f;
        float2 param_233 = ambient_frame.xy;
        float3 lot = lotPoint(param_230, param_231, param_232, param_233);
        float2 grid = step(0.89999997615814208984375f.xx, frac(lot.xy));
        color = float4(grid, step(0.5f, frac(lot.z)), 1.0f);
        float4 _20799 = color;
        float3 param_234 = lot;
        float3 _20807 = lerp(_20799.xyz, float3(1.0f, 0.800000011920928955078125f, 0.20000000298023223876953125f), (0.60000002384185791015625f * indoors(param_234)).xxx);
        color.x = _20807.x;
        color.y = _20807.y;
        color.z = _20807.z;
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
        float _20860;
        if ((centre.w < 0.25f) && (ground_1 < 1.0f))
        {
            _20860 = ((0.62000000476837158203125f - depthMap.Load(int3(int2(pixel), 0)).x) - (0.62000000476837158203125f - ground_1)) / 0.0030000000260770320892333984375f;
        }
        else
        {
            _20860 = 0.0f;
        }
        float difference = _20860;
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
