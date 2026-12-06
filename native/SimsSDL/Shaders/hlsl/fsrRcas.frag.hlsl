cbuffer Params : register(b0, space3)
{
    float4 params_sharpness : packoffset(c0);
};

Texture2D<float4> source : register(t0, space2);
SamplerState _source_sampler : register(s0, space2);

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

float3 fetchPerceptual(int2 dims, int2 c)
{
    return sqrt(max(source.Load(int3(clamp(c, int2(0, 0), dims - int2(1, 1)), 0)).xyz, 0.0f.xxx));
}

void frag_main()
{
    uint _42_dummy_parameter;
    int2 dims = int2(spvTextureSize(source, uint(0), _42_dummy_parameter));
    int2 p = int2(gl_FragCoord.xy);
    int2 param = dims;
    int2 param_1 = p + int2(0, -1);
    float3 b = fetchPerceptual(param, param_1);
    int2 param_2 = dims;
    int2 param_3 = p + int2(-1, 0);
    float3 d = fetchPerceptual(param_2, param_3);
    int2 param_4 = dims;
    int2 param_5 = p;
    float3 e = fetchPerceptual(param_4, param_5);
    int2 param_6 = dims;
    int2 param_7 = p + int2(1, 0);
    float3 f = fetchPerceptual(param_6, param_7);
    int2 param_8 = dims;
    int2 param_9 = p + int2(0, 1);
    float3 h = fetchPerceptual(param_8, param_9);
    float3 mn4 = min(min(b, d), min(f, h));
    float3 mx4 = max(max(b, d), max(f, h));
    float3 hitMin = min(mn4, e) / max(mx4 * 4.0f, 9.9999997473787516355514526367188e-06f.xxx);
    float3 hitMax = (1.0f.xxx - max(mx4, e)) / min((mn4 * 4.0f) - 4.0f.xxx, (-9.9999997473787516355514526367188e-06f).xxx);
    float3 lobeRgb = max(-hitMin, hitMax);
    float lobe = max(-0.1875f, min(max(lobeRgb.x, max(lobeRgb.y, lobeRgb.z)), 0.0f)) * params_sharpness.x;
    float bL = (b.z * 0.5f) + ((b.x * 0.5f) + b.y);
    float dL = (d.z * 0.5f) + ((d.x * 0.5f) + d.y);
    float eL = (e.z * 0.5f) + ((e.x * 0.5f) + e.y);
    float fL = (f.z * 0.5f) + ((f.x * 0.5f) + f.y);
    float hL = (h.z * 0.5f) + ((h.x * 0.5f) + h.y);
    float _noise = (0.25f * (((bL + dL) + fL) + hL)) - eL;
    float range = max(max(max(bL, dL), max(fL, hL)), eL) - min(min(min(bL, dL), min(fL, hL)), eL);
    _noise = clamp(abs(_noise) / max(range, 9.9999997473787516355514526367188e-06f), 0.0f, 1.0f);
    lobe *= (((-0.5f) * _noise) + 1.0f);
    float3 sharpened = (((((b + d) + f) + h) * lobe) + e) / ((4.0f * lobe) + 1.0f).xxx;
    color = float4(sharpened * sharpened, 1.0f);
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
