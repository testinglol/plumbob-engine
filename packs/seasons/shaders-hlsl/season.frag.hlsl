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
    float4 ambient_season : packoffset(c12);
    float4 ambient_lamps[16] : packoffset(c13);
    float4 ambient_prints[16] : packoffset(c29);
    float4 ambient_seasonExtra : packoffset(c45);
    float4 ambient_seasonExtra2 : packoffset(c46);
    float4 ambient_shadowView : packoffset(c47);
    float4 ambient_prevView : packoffset(c48);
    float4 ambient_outdoorTint : packoffset(c49);
};

Texture2D<float4> depthMap : register(t0, space2);
SamplerState _depthMap_sampler : register(s0, space2);
Texture2D<float4> groundMap : register(t1, space2);
SamplerState _groundMap_sampler : register(s1, space2);
Texture2D<float4> indoorMap : register(t2, space2);
SamplerState _indoorMap_sampler : register(s2, space2);
Texture2D<float4> overheadMap : register(t4, space2);
SamplerState _overheadMap_sampler : register(s4, space2);
Texture2D<float4> source : register(t3, space2);
SamplerState _source_sampler : register(s3, space2);
Texture2D<float4> simMap : register(t5, space2);
SamplerState _simMap_sampler : register(s5, space2);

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

float3 unlitOutdoor(float3 c)
{
    return c / max(ambient_outdoorTint.xyz, 0.0199999995529651641845703125f.xxx);
}

float3 lotPoint(float2 scene, float key, bool terrain, float2 frame)
{
    float2 local = scene - frame;
    float _88;
    if (terrain)
    {
        _88 = ((16.0f * key) - local.y) / 40.0f;
    }
    else
    {
        _88 = ((16.0f * key) - local.y) / 52.799999237060546875f;
    }
    float h = _88;
    float _112;
    if (terrain)
    {
        _112 = key;
    }
    else
    {
        _112 = key - (0.800000011920928955078125f * h);
    }
    float s = _112;
    float u = local.x / 32.0f;
    return float3(0.5f * (s + u), 0.5f * (s - u), h);
}

int indoorBandH(int2 size)
{
    if (size.x <= 1)
    {
        return max(1, (size.y / 10));
    }
    int orient = int(ambient_clouds.z + 0.5f);
    int _287;
    if ((orient & 1) == 0)
    {
        _287 = int(ambient_drift.w + 0.5f);
    }
    else
    {
        _287 = int(ambient_drift.z + 0.5f);
    }
    int hTiles = _287;
    int margin = int(ambient_frame.w + 0.5f);
    int _309;
    if (hTiles > 0)
    {
        _309 = hTiles + (2 * margin);
    }
    else
    {
        _309 = size.x;
    }
    return _309;
}

int maskCatFast(int2 at, int cat, int row, int2 size, int bandH, int stories)
{
    bool _328 = (row < 0) || (row >= stories);
    bool _335;
    if (!_328)
    {
        _335 = at.x < 0;
    }
    else
    {
        _335 = _328;
    }
    bool _342;
    if (!_335)
    {
        _342 = at.y < 0;
    }
    else
    {
        _342 = _335;
    }
    bool _351;
    if (!_342)
    {
        _351 = at.x >= size.x;
    }
    else
    {
        _351 = _342;
    }
    bool _359;
    if (!_351)
    {
        _359 = at.y >= bandH;
    }
    else
    {
        _359 = _351;
    }
    if (_359)
    {
        return 0;
    }
    int band = (cat * stories) + row;
    bool _370 = band < 0;
    bool _381;
    if (!_370)
    {
        _381 = ((band + 1) * bandH) > size.y;
    }
    else
    {
        _381 = _370;
    }
    if (_381)
    {
        return 0;
    }
    return int((indoorMap.Load(int3(int2(at.x, at.y + (band * bandH)), 0)).x * 255.0f) + 0.5f);
}

float indoors(float3 lot)
{
    uint _408_dummy_parameter;
    int2 mSize = int2(spvTextureSize(indoorMap, uint(0), _408_dummy_parameter));
    int2 param = mSize;
    int bandH = indoorBandH(param);
    int stories = max(1, (mSize.y / max(1, (5 * bandH))));
    float2 cell = (lot.xy + ambient_frame.w.xx) - 0.5f.xx;
    int2 base = int2(floor(cell));
    float2 f = clamp(((frac(cell) - 0.5f.xx) / 0.20000000298023223876953125f.xx) + 0.5f.xx, 0.0f.xx, 1.0f.xx);
    float sum = 0.0f;
    float _462;
    float _475;
    float2 _589;
    float2 _597;
    for (int i = 0; i < 4; i++)
    {
        if ((i & 1) == 1)
        {
            _462 = f.x;
        }
        else
        {
            _462 = 1.0f - f.x;
        }
        if ((i >> 1) == 1)
        {
            _475 = f.y;
        }
        else
        {
            _475 = 1.0f - f.y;
        }
        float weight = _462 * _475;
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
            _589 = float2(1.0f, -1.0f);
        }
        else
        {
            if (part == 2)
            {
                _597 = float2(-1.0f, 1.0f);
            }
            else
            {
                bool2 _607 = (part == 3).xx;
                _597 = float2(_607.x ? (-1.0f).xx.x : 1.0f.xx.x, _607.y ? (-1.0f).xx.y : 1.0f.xx.y);
            }
            _589 = _597;
        }
        float2 toward = _589;
        sum += (weight * smoothstep(-0.0599999986588954925537109375f, 0.0599999986588954925537109375f, dot(((lot.xy + ambient_frame.w.xx) - float2(at)) - 0.5f.xx, toward)));
    }
    return sum;
}

float architecturalExposure(float3 _point)
{
    float2 size = ambient_drift.zw;
    int orientation = int(ambient_clouds.z + 0.5f);
    float2 _744;
    if (orientation == 1)
    {
        _744 = float2(_point.y, size.y - _point.x);
    }
    else
    {
        float2 _758;
        if (orientation == 2)
        {
            _758 = size - _point.xy;
        }
        else
        {
            float2 _768;
            if (orientation == 3)
            {
                _768 = float2(size.x - _point.y, _point.x);
            }
            else
            {
                _768 = _point.xy;
            }
            _758 = _768;
        }
        _744 = _758;
    }
    float2 source_1 = _744;
    bool _788 = any(bool2(source_1.x < 0.0f.xx.x, source_1.y < 0.0f.xx.y));
    bool _796;
    if (!_788)
    {
        _796 = any(bool2(source_1.x >= size.x, source_1.y >= size.y));
    }
    else
    {
        _796 = _788;
    }
    if (_796)
    {
        return 1.0f;
    }
    uint _804_dummy_parameter;
    int2 mapSize = int2(spvTextureSize(overheadMap, uint(0), _804_dummy_parameter));
    bool _811 = mapSize.y >= (mapSize.x * 2);
    bool _817;
    if (_811)
    {
        _817 = mapSize.x > 1;
    }
    else
    {
        _817 = _811;
    }
    bool hasBand1 = _817;
    int2 _820;
    if (hasBand1)
    {
        _820 = int2(mapSize.x, mapSize.x);
    }
    else
    {
        _820 = mapSize;
    }
    int2 baseSize = _820;
    float2 texelsPerTile = float2(baseSize) / max(size, 1.0f.xx);
    int2 at = int2(floor(source_1 * texelsPerTile));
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

float surfaceSkyExposure(float3 _point)
{
    float3 param = _point;
    float exp0 = architecturalExposure(param);
    if (exp0 > 0.5f)
    {
        return 1.0f;
    }
    uint _1043_dummy_parameter;
    int2 mSize = int2(spvTextureSize(indoorMap, uint(0), _1043_dummy_parameter));
    if (mSize.x <= 1)
    {
        return exp0;
    }
    int2 param_1 = mSize;
    int bandH = indoorBandH(param_1);
    int stories = max(1, (mSize.y / max(1, (5 * bandH))));
    int2 iAt = int2(floor(_point.xy + ambient_frame.w.xx));
    int2 param_2 = iAt;
    int param_3 = 1;
    int param_4 = 0;
    int2 param_5 = mSize;
    int param_6 = bandH;
    int param_7 = stories;
    int baseCode = maskCatFast(param_2, param_3, param_4, param_5, param_6, param_7);
    if (baseCode == 0)
    {
        return exp0;
    }
    float ground = ambient_contact.w + (float(baseCode - 1) / 8.0f);
    int row = clamp(int(floor(((_point.z - ground) + 0.099899999797344207763671875f) / 2.9500000476837158203125f)), 0, stories - 1);
    int2 param_8 = iAt;
    int param_9 = 0;
    int param_10 = row;
    int2 param_11 = mSize;
    int param_12 = bandH;
    int param_13 = stories;
    if (maskCatFast(param_8, param_9, param_10, param_11, param_12, param_13) < 2)
    {
        return exp0;
    }
    int2 param_14 = iAt;
    int param_15 = 2;
    int param_16 = row;
    int2 param_17 = mSize;
    int param_18 = bandH;
    int param_19 = stories;
    int part = maskCatFast(param_14, param_15, param_16, param_17, param_18, param_19) & 7;
    if (part == 0)
    {
        return exp0;
    }
    float2 _1150;
    if (part == 1)
    {
        _1150 = float2(1.0f, -1.0f);
    }
    else
    {
        float2 _1156;
        if (part == 2)
        {
            _1156 = float2(-1.0f, 1.0f);
        }
        else
        {
            bool2 _1162 = (part == 3).xx;
            _1156 = float2(_1162.x ? (-1.0f).xx.x : 1.0f.xx.x, _1162.y ? (-1.0f).xx.y : 1.0f.xx.y);
        }
        _1150 = _1156;
    }
    float2 toward = _1150;
    float d = dot(((_point.xy + ambient_frame.w.xx) - float2(iAt)) - 0.5f.xx, toward);
    if (d >= 0.0599999986588954925537109375f)
    {
        return 0.0f;
    }
    float2 outStep = (-normalize(toward)) * 0.7799999713897705078125f;
    float3 param_20 = float3(_point.xy + outStep, _point.z);
    float nbrExp = architecturalExposure(param_20);
    return nbrExp * (1.0f - smoothstep(-0.0599999986588954925537109375f, 0.0599999986588954925537109375f, d));
}

float2 lotSource(float2 camera)
{
    float2 size = ambient_drift.zw;
    int orientation = int(ambient_clouds.z + 0.5f);
    float2 _691;
    if (orientation == 1)
    {
        _691 = float2(camera.y, size.y - camera.x);
    }
    else
    {
        float2 _705;
        if (orientation == 2)
        {
            _705 = size - camera;
        }
        else
        {
            float2 _714;
            if (orientation == 3)
            {
                _714 = float2(size.x - camera.y, camera.x);
            }
            else
            {
                _714 = camera;
            }
            _705 = _714;
        }
        _691 = _705;
    }
    return _691;
}

float pondWaterOf(float3 c)
{
    return (smoothstep(1.17999994754791259765625f, 1.64999997615814208984375f, c.z / max(c.x, 0.0007999999797903001308441162109375f)) * smoothstep(0.920000016689300537109375f, 1.2200000286102294921875f, c.z / max(c.y, 0.0007999999797903001308441162109375f))) * smoothstep(0.0030000000260770320892333984375f, 0.00999999977648258209228515625f, c.z);
}

float3 srgbToLinear(float3 c)
{
    return lerp(c / 12.9200000762939453125f.xxx, pow((c + 0.054999999701976776123046875f.xxx) / 1.05499994754791259765625f.xxx, 2.400000095367431640625f.xxx), step(0.040449999272823333740234375f.xxx, c));
}

float3 recolor(float3 like, float3 hue)
{
    return hue * (dot(like, float3(0.2125999927520751953125f, 0.715200006961822509765625f, 0.072200000286102294921875f)) / max(dot(hue, float3(0.2125999927520751953125f, 0.715200006961822509765625f, 0.072200000286102294921875f)), 0.001000000047497451305389404296875f));
}

float hash12(float2 q)
{
    float3 r = frac(q.xyx * 0.103100001811981201171875f);
    r += dot(r, r.yzx + 33.3300018310546875f.xxx).xxx;
    return frac((r.x + r.y) * r.z);
}

float valueNoise(float2 q)
{
    float2 i = floor(q);
    float2 f = frac(q);
    f = (f * f) * (3.0f.xx - (f * 2.0f));
    float2 param = i;
    float2 param_1 = i + float2(1.0f, 0.0f);
    float2 param_2 = i + float2(0.0f, 1.0f);
    float2 param_3 = i + 1.0f.xx;
    return lerp(lerp(hash12(param), hash12(param_1), f.x), lerp(hash12(param_2), hash12(param_3), f.x), f.y);
}

float3 litOutdoor(float3 c)
{
    return c * clamp(ambient_outdoorTint.xyz, 0.0f.xxx, 1.0f.xxx);
}

void frag_main()
{
    int2 ip = int2(floor(gl_FragCoord.xy));
    float4 orig = source.Load(int3(ip, 0));
    float2 pixel = float2(ip) + 0.5f.xx;
    bool _1233 = pixel.x >= ambient_extent.x;
    bool _1242;
    if (!_1233)
    {
        _1242 = pixel.y >= ambient_extent.y;
    }
    else
    {
        _1242 = _1233;
    }
    if (_1242)
    {
        color = orig;
        return;
    }
    float2 param = pixel;
    float4 centre = positionAt(param);
    if (centre.w > 0.75f)
    {
        color = orig;
        return;
    }
    float3 param_1 = orig.xyz;
    float3 src = unlitOutdoor(param_1);
    bool ground = centre.w > 0.25f;
    bool mapped = ambient_sunLot.w > 0.0f;
    float _1277;
    if (ground)
    {
        _1277 = ((0.62000000476837158203125f - groundMap.Load(int3(ip, 0)).x) / 0.0030000000260770320892333984375f) + ambient_view.w;
    }
    else
    {
        _1277 = (0.62000000476837158203125f - depthMap.Load(int3(ip, 0)).x) / 0.0030000000260770320892333984375f;
    }
    float key = _1277;
    float2 param_2 = centre.xy;
    float param_3 = key;
    bool param_4 = ground;
    float2 param_5 = ambient_frame.xy;
    float3 here = lotPoint(param_2, param_3, param_4, param_5);
    float _1314;
    if (mapped)
    {
        float3 param_6 = here;
        _1314 = 1.0f - indoors(param_6);
    }
    else
    {
        _1314 = 1.0f;
    }
    float outdoor = _1314;
    if (mapped && (!ground))
    {
        float3 param_7 = here - float3(0.0f, 0.0f, 0.25f);
        outdoor = min(outdoor, 1.0f - indoors(param_7));
    }
    if (outdoor <= 0.0f)
    {
        color = orig;
        return;
    }
    float _1345;
    if (mapped)
    {
        float3 _1349;
        if (ground)
        {
            _1349 = here;
        }
        else
        {
            _1349 = here + float3(0.0f, 0.0f, 0.449999988079071044921875f);
        }
        float3 param_8 = _1349;
        _1345 = surfaceSkyExposure(param_8);
    }
    else
    {
        _1345 = 1.0f;
    }
    float skyExposed = _1345;
    if (skyExposed <= 0.001000000047497451305389404296875f)
    {
        color = orig;
        return;
    }
    float2 param_9 = here.xy;
    float2 lot = lotSource(param_9);
    float springBloom = clamp(ambient_seasonExtra.y, 0.0f, 1.0f);
    float frost = clamp(ambient_seasonExtra2.y, 0.0f, 1.0f);
    float lum = dot(src, float3(0.2125999927520751953125f, 0.715200006961822509765625f, 0.072200000286102294921875f));
    float _1388;
    if (ground)
    {
        float3 param_10 = src;
        _1388 = pondWaterOf(param_10);
    }
    else
    {
        _1388 = 0.0f;
    }
    float srcPondBlue = _1388;
    float green = smoothstep(0.0599999986588954925537109375f, 0.2199999988079071044921875f, (src.y - max(src.x, src.z)) / max(src.y, 0.039999999105930328369140625f)) * (1.0f - srcPondBlue);
    float3 result = src;
    uint _1421_dummy_parameter;
    bool _1423 = int2(spvTextureSize(simMap, uint(0), _1421_dummy_parameter)).x > 1;
    bool _1432;
    if (_1423)
    {
        _1432 = simMap.Load(int3(ip, 0)).x > 0.5f;
    }
    else
    {
        _1432 = _1423;
    }
    bool sim = _1432;
    if (((springBloom > 0.00999999977648258209228515625f) && ground) && (green > 0.0500000007450580596923828125f))
    {
        float3 param_11 = float3(0.3400000035762786865234375f, 0.449999988079071044921875f, 0.180000007152557373046875f);
        float3 param_12 = src;
        float3 param_13 = srgbToLinear(param_11);
        result = lerp(src, recolor(param_12, param_13), (((green * skyExposed) * springBloom) * 0.180000007152557373046875f).xxx);
    }
    if (((frost > 0.0199999995529651641845703125f) && (!sim)) && (green > 0.0500000007450580596923828125f))
    {
        float2 param_14 = lot * 6.0f;
        float2 param_15 = (lot * 19.0f) + 7.099999904632568359375f.xx;
        float rime = smoothstep(0.3499999940395355224609375f, 0.819999992847442626953125f, (valueNoise(param_14) * 0.550000011920928955078125f) + (valueNoise(param_15) * 0.449999988079071044921875f));
        float3 param_16 = float3(0.7799999713897705078125f, 0.86000001430511474609375f, 0.949999988079071044921875f);
        float3 frostTint = srgbToLinear(param_16) * clamp(lum / 0.119999997317790985107421875f, 0.3499999940395355224609375f, 1.25f);
        result = lerp(result, frostTint, ((((frost * rime) * green) * skyExposed) * (ground ? 0.3400000035762786865234375f : 0.2199999988079071044921875f)).xxx);
    }
    if (ambient_params.y < 0.00999999977648258209228515625f)
    {
        float overcastDim = (1.0f - (0.23999999463558197021484375f * clamp(ambient_clouds.x, 0.0f, 1.0f))) - (0.119999997317790985107421875f * clamp(ambient_weather.x, 0.0f, 1.0f));
        float wetDark = 1.0f - ((0.2199999988079071044921875f * clamp(ambient_weather.y, 0.0f, 1.0f)) * (ground ? 1.0f : 0.550000011920928955078125f));
        result *= lerp(1.0f, overcastDim * wetDark, skyExposed);
    }
    float3 _1554 = abs(result - src);
    if (all(bool3(_1554.x < 9.9999997473787516355514526367188e-05f.xxx.x, _1554.y < 9.9999997473787516355514526367188e-05f.xxx.y, _1554.z < 9.9999997473787516355514526367188e-05f.xxx.z)))
    {
        color = orig;
        return;
    }
    float3 param_17 = result;
    color = float4(litOutdoor(param_17), 1.0f);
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
