Texture2D<float4> art : register(t0, space2);
SamplerState _art_sampler : register(s0, space2);

static float4 gl_FragCoord;
static float gl_FragDepth;
static float2 inUV;
static float3 inNormal;
static float4 inTint;
static float4 color;
static float inTextureOnly;
static float3 inSunDir;

struct SPIRV_Cross_Input
{
    float2 inUV : TEXCOORD0;
    nointerpolation float4 inTint : TEXCOORD1;
    float3 inNormal : TEXCOORD2;
    nointerpolation float inTextureOnly : TEXCOORD3;
    nointerpolation float3 inSunDir : TEXCOORD4;
    float4 gl_FragCoord : SV_Position;
};

struct SPIRV_Cross_Output
{
    float4 color : SV_Target0;
    float gl_FragDepth : SV_Depth;
};

void frag_main()
{
    if (art.Sample(_art_sampler, inUV).w < 0.00999999977648258209228515625f)
    {
        discard;
    }
    float3 n = float3(inNormal.x, inNormal.z, inNormal.y);
    float len = length(n);
    float3 _50;
    if (len > 9.9999997473787516355514526367188e-05f)
    {
        _50 = n / len.xxx;
    }
    else
    {
        _50 = float3(0.0f, 0.0f, 1.0f);
    }
    n = _50;
    bool _67 = inTint.w > 0.4000000059604644775390625f;
    bool _74;
    if (_67)
    {
        _74 = inTint.w < 0.60000002384185791015625f;
    }
    else
    {
        _74 = _67;
    }
    if (_74)
    {
        n = float3(n.xy, 0.0f);
        float h = length(n.xy);
        float3 _88;
        if (h > 9.9999997473787516355514526367188e-05f)
        {
            _88 = n / h.xxx;
        }
        else
        {
            _88 = float3(0.707106769084930419921875f, 0.707106769084930419921875f, 0.0f);
        }
        n = _88;
        if ((n.x + n.y) < 0.0f)
        {
            n = -n;
        }
    }
    else
    {
        if (n.z < 0.0f)
        {
            n = -n;
        }
    }
    color = float4((n * 0.5f) + 0.5f.xxx, inTint.w);
    gl_FragDepth = max(0.0f, gl_FragCoord.z - 9.9999997473787516355514526367188e-06f);
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    gl_FragCoord = stage_input.gl_FragCoord;
    gl_FragCoord.w = 1.0 / gl_FragCoord.w;
    inUV = stage_input.inUV;
    inNormal = stage_input.inNormal;
    inTint = stage_input.inTint;
    inTextureOnly = stage_input.inTextureOnly;
    inSunDir = stage_input.inSunDir;
    frag_main();
    SPIRV_Cross_Output stage_output;
    stage_output.gl_FragDepth = gl_FragDepth;
    stage_output.color = color;
    return stage_output;
}
