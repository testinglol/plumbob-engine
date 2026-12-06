Texture2D<float4> source : register(t0, space2);
SamplerState _source_sampler : register(s0, space2);

static float4 gl_FragCoord;
static float gl_FragDepth;
struct SPIRV_Cross_Input
{
    float4 gl_FragCoord : SV_Position;
};

struct SPIRV_Cross_Output
{
    float gl_FragDepth : SV_Depth;
};

void frag_main()
{
    gl_FragDepth = source.Load(int3(int2(gl_FragCoord.xy), 0)).x;
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    gl_FragCoord = stage_input.gl_FragCoord;
    gl_FragCoord.w = 1.0 / gl_FragCoord.w;
    frag_main();
    SPIRV_Cross_Output stage_output;
    stage_output.gl_FragDepth = gl_FragDepth;
    return stage_output;
}
