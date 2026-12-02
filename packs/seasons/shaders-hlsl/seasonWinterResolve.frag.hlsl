static const int2 _295[8] = { int2(-1, 0), int2(1, 0), int2(0, -1), int2(0, 1), int2(-1, -1), int2(1, -1), int2(-1, 1), int2(1, 1) };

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

Texture2D<float4> origMap : register(t3, space2);
SamplerState _origMap_sampler : register(s3, space2);
Texture2D<float4> stageMap : register(t1, space2);
SamplerState _stageMap_sampler : register(s1, space2);
Texture2D<float4> stageLiftMap : register(t2, space2);
SamplerState _stageLiftMap_sampler : register(s2, space2);
Texture2D<float4> spriteMap : register(t4, space2);
SamplerState _spriteMap_sampler : register(s4, space2);
Texture2D<float4> depthMap : register(t0, space2);
SamplerState _depthMap_sampler : register(s0, space2);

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

float3 unlitOutdoor(float3 c)
{
    return c / max(ambient_outdoorTint.xyz, 0.0199999995529651641845703125f.xxx);
}

float greenOf(float3 c)
{
    return smoothstep(0.0599999986588954925537109375f, 0.2199999988079071044921875f, (c.y - max(c.x, c.z)) / max(c.y, 0.039999999105930328369140625f));
}

float foliageOf(float3 c)
{
    float3 param = c;
    float g = greenOf(param);
    float olive = (smoothstep(1.2999999523162841796875f, 1.7999999523162841796875f, c.y / max(c.z, 0.008000000379979610443115234375f)) * smoothstep(1.10000002384185791015625f, 0.959999978542327880859375f, c.x / max(c.y, 0.008000000379979610443115234375f))) * smoothstep(0.014999999664723873138427734375f, 0.04500000178813934326171875f, c.y);
    return max(g, 0.85000002384185791015625f * olive);
}

float3 recolor(float3 like, float3 hue)
{
    return hue * (dot(like, float3(0.2125999927520751953125f, 0.715200006961822509765625f, 0.072200000286102294921875f)) / max(dot(hue, float3(0.2125999927520751953125f, 0.715200006961822509765625f, 0.072200000286102294921875f)), 0.001000000047497451305389404296875f));
}

void frag_main()
{
    int2 ip = int2(floor(gl_FragCoord.xy));
    float2 pixel = float2(ip) + 0.5f.xx;
    bool _145 = pixel.x >= ambient_extent.x;
    bool _154;
    if (!_145)
    {
        _154 = pixel.y >= ambient_extent.y;
    }
    else
    {
        _154 = _145;
    }
    if (_154)
    {
        color = float4(origMap.Load(int3(ip, 0)).xyz, 0.0f);
        return;
    }
    int2 maxI = max((int2(ambient_extent.xy) - int2(1, 1)), int2(0, 0));
    ip = clamp(ip, int2(0, 0), maxI);
    float3 pre = stageMap.Load(int3(ip, 0)).xyz;
    float4 stLift = stageLiftMap.Load(int3(ip, 0));
    float3 orig = origMap.Load(int3(ip, 0)).xyz;
    float _213;
    if (stLift.z < (-0.00200000009499490261077880859375f))
    {
        _213 = -stLift.z;
    }
    else
    {
        _213 = 0.0f;
    }
    float capCover = _213;
    float snowAct = (stLift.z > 0.5f) ? 1.0f : capCover;
    uint _233_dummy_parameter;
    bool hasSpriteLayer = int2(spvTextureSize(spriteMap, uint(0), _233_dummy_parameter)).x > 4;
    bool _240 = ambient_view.z >= 1.35000002384185791015625f;
    bool _247;
    if (_240)
    {
        _247 = stLift.z < (-0.0005000000237487256526947021484375f);
    }
    else
    {
        _247 = _240;
    }
    if (_247)
    {
        float dC = depthMap.Load(int3(ip, 0)).x;
        float dTol = lerp(0.00179999996908009052276611328125f, 0.004999999888241291046142578125f, clamp(stLift.x, 0.0f, 1.0f));
        float3 accCol = pre * 0.4799999892711639404296875f;
        float accCov = capCover * 0.4799999892711639404296875f;
        float accW = 0.4799999892711639404296875f;
        float _319;
        for (int k = 0; k < 8; k++)
        {
            int2 np = clamp(ip + _295[k], int2(0, 0), maxI);
            float4 nLift = stageLiftMap.Load(int3(np, 0));
            if (nLift.z >= (-0.0005000000237487256526947021484375f))
            {
                continue;
            }
            if (nLift.z < (-0.00200000009499490261077880859375f))
            {
                _319 = -nLift.z;
            }
            else
            {
                _319 = 0.0f;
            }
            float nCov = _319;
            float pairSnow = max(capCover, nCov);
            if (pairSnow < 0.02999999932944774627685546875f)
            {
                continue;
            }
            float dN = depthMap.Load(int3(np, 0)).x;
            float dzW = 1.0f - smoothstep(0.550000011920928955078125f * dTol, dTol, abs(dN - dC));
            float matW = 1.0f - smoothstep(0.25f, 0.64999997615814208984375f, abs(nLift.x - stLift.x));
            float spW = (k < 4) ? 0.104999996721744537353515625f : 0.054999999701976776123046875f;
            float w = ((spW * dzW) * matW) * smoothstep(0.02999999932944774627685546875f, 0.180000007152557373046875f, pairSnow);
            if (w <= 9.9999997473787516355514526367188e-05f)
            {
                continue;
            }
            accCol += (stageMap.Load(int3(np, 0)).xyz * w);
            accCov += (w * nCov);
            accW += w;
        }
        pre = accCol / accW.xxx;
        snowAct = max(snowAct, accCov / accW);
    }
    else
    {
        bool _422;
        if (hasSpriteLayer)
        {
            _422 = stLift.z >= (-0.0005000000237487256526947021484375f);
        }
        else
        {
            _422 = hasSpriteLayer;
        }
        if (_422)
        {
            float4 sp = spriteMap.Load(int3(ip, 0));
            bool _434 = sp.w > 0.0040000001899898052215576171875f;
            bool _441;
            if (_434)
            {
                _441 = sp.w < 0.9900000095367431640625f;
            }
            else
            {
                _441 = _434;
            }
            if (_441)
            {
                float3 F = clamp(sp.xyz / sp.w.xxx, 0.0f.xxx, 1.0f.xxx);
                float3 param = F;
                float3 F_unlit = unlitOutdoor(param);
                float3 param_1 = F_unlit;
                float fFol = foliageOf(param_1);
                float fBlos = smoothstep(0.07999999821186065673828125f, 0.1599999964237213134765625f, F_unlit.z) * smoothstep(0.680000007152557373046875f, 0.920000016689300537109375f, F_unlit.z / max(F_unlit.y, 0.0199999995529651641845703125f));
                float fPlant = clamp(max(fFol, fBlos), 0.0f, 1.0f);
                bool hasDrift = stLift.z > 0.5f;
                float _489;
                if (hasDrift)
                {
                    _489 = stLift.y;
                }
                else
                {
                    _489 = -1.0f;
                }
                float driftH = _489;
                float coreW = 0.0f;
                float snowCovSum = 0.0f;
                float3 snowColSum = 0.0f.xxx;
                float _569;
                float _576;
                float _592;
                float _601;
                for (int oy = -2; oy <= 2; oy++)
                {
                    for (int ox = -2; ox <= 2; ox++)
                    {
                        int r2 = (ox * ox) + (oy * oy);
                        if ((r2 == 0) || (r2 > 5))
                        {
                            continue;
                        }
                        int2 np_1 = clamp(ip + int2(ox, oy), int2(0, 0), maxI);
                        float4 nLift_1 = stageLiftMap.Load(int3(np_1, 0));
                        if (nLift_1.z >= (-0.0005000000237487256526947021484375f))
                        {
                            continue;
                        }
                        bool _562;
                        if (hasDrift)
                        {
                            _562 = nLift_1.y <= (driftH + 0.0599999986588954925537109375f);
                        }
                        else
                        {
                            _562 = hasDrift;
                        }
                        if (_562)
                        {
                            continue;
                        }
                        if (r2 == 1)
                        {
                            _569 = 2.0f;
                        }
                        else
                        {
                            if (r2 == 2)
                            {
                                _576 = 1.2000000476837158203125f;
                            }
                            else
                            {
                                _576 = (r2 == 4) ? 0.550000011920928955078125f : 0.3499999940395355224609375f;
                            }
                            _569 = _576;
                        }
                        float w_1 = _569;
                        if (nLift_1.x > 0.300000011920928955078125f)
                        {
                            _592 = smoothstep(0.0500000007450580596923828125f, 0.25f, fPlant);
                        }
                        else
                        {
                            if (r2 <= 2)
                            {
                                _601 = 1.0f - smoothstep(0.20000000298023223876953125f, 0.5f, fFol);
                            }
                            else
                            {
                                _601 = 0.0f;
                            }
                            _592 = _601;
                        }
                        float matW_1 = _592;
                        float cw = w_1 * matW_1;
                        if (cw <= 9.9999997473787516355514526367188e-05f)
                        {
                            continue;
                        }
                        coreW += cw;
                        if (nLift_1.z < (-0.00200000009499490261077880859375f))
                        {
                            float nc = -nLift_1.z;
                            float3 nCol = stageMap.Load(int3(np_1, 0)).xyz;
                            snowCovSum += (cw * nc);
                            snowColSum += (nCol * (cw * nc));
                        }
                    }
                }
                bool _655 = coreW > 9.9999997473787516355514526367188e-05f;
                bool _669;
                if (_655)
                {
                    bool _661 = (snowCovSum > 9.9999997473787516355514526367188e-05f) || hasDrift;
                    bool _668;
                    if (!_661)
                    {
                        _668 = stLift.x > 0.5f;
                    }
                    else
                    {
                        _668 = _661;
                    }
                    _669 = _668;
                }
                else
                {
                    _669 = _655;
                }
                if (_669)
                {
                    float avgCov = clamp(snowCovSum / coreW, 0.0f, 1.0f);
                    bool _685;
                    if (!hasDrift)
                    {
                        _685 = stLift.x > 0.5f;
                    }
                    else
                    {
                        _685 = hasDrift;
                    }
                    float3 _686;
                    if (_685)
                    {
                        _686 = pre;
                    }
                    else
                    {
                        _686 = clamp((orig - sp.xyz) / max(1.0f - sp.w, 0.0199999995529651641845703125f).xxx, 0.0f.xxx, 1.0f.xxx);
                    }
                    float3 B_winter = _686;
                    float3 param_2 = F;
                    float3 param_3 = float3(0.300000011920928955078125f, 0.4199999868869781494140625f, 0.36000001430511474609375f);
                    float3 param_4 = F_unlit;
                    float3 F_dull = lerp(F, recolor(param_2, param_3), ((0.37999999523162841796875f * greenOf(param_4)) * smoothstep(0.0f, 0.3499999940395355224609375f, ambient_season.y)).xxx);
                    float3 _727;
                    if (avgCov > 0.004999999888241291046142578125f)
                    {
                        _727 = lerp(F_dull, snowColSum / max(snowCovSum, 9.9999997473787516355514526367188e-05f).xxx, avgCov.xxx);
                    }
                    else
                    {
                        _727 = F_dull;
                    }
                    float3 F_snow = _727;
                    pre = (F_snow * sp.w) + (B_winter * (1.0f - sp.w));
                    float _753;
                    if (hasDrift)
                    {
                        _753 = 1.0f;
                    }
                    else
                    {
                        _753 = max(snowAct, sp.w * avgCov);
                    }
                    snowAct = _753;
                }
            }
        }
    }
    float3 param_5 = pre - orig;
    snowAct = max(snowAct, smoothstep(0.02500000037252902984619140625f, 0.14000000059604644775390625f, length(unlitOutdoor(param_5))));
    color = float4(pre, clamp(snowAct, 0.0f, 1.0f));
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
