cbuffer Params : register(b0, space3)
{
    float4 params_face : packoffset(c0);
};

Texture2D<float4> sourceDepth : register(t0, space2);
SamplerState _sourceDepth_sampler : register(s0, space2);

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

void frag_main()
{
    uint _18_dummy_parameter;
    int2 dims = int2(spvTextureSize(sourceDepth, uint(0), _18_dummy_parameter));
    int2 p = int2(gl_FragCoord.xy);
    float stepSize = params_face.x;
    float center = sourceDepth.Load(int3(p, 0)).x;
    float window[49];
    for (int y = 0; y < 7; y++)
    {
        for (int x = 0; x < 7; x++)
        {
            int2 c = clamp(p + int2(x - 3, y - 3), int2(0, 0), dims - int2(1, 1));
            window[(y * 7) + x] = (sourceDepth.Load(int3(c, 0)).x - center) / stepSize;
        }
    }
    float4 best = float4(0.0f, 0.0f, 10000.0f, 0.0f);
    for (int q = 0; q < 4; q++)
    {
        int ox = (q & 1) * 3;
        int oy = (q >> 1) * 3;
        float sum = 0.0f;
        float sumX = 0.0f;
        float sumY = 0.0f;
        float sumSq = 0.0f;
        for (int y_1 = 0; y_1 < 4; y_1++)
        {
            for (int x_1 = 0; x_1 < 4; x_1++)
            {
                float d = window[(((oy + y_1) * 7) + ox) + x_1];
                sum += d;
                sumX += (d * (float(x_1) - 1.5f));
                sumY += (d * (float(y_1) - 1.5f));
                sumSq += (d * d);
            }
        }
        float gx = sumX / 20.0f;
        float gy = sumY / 20.0f;
        float mean = sum / 16.0f;
        float residual = max((sumSq - ((16.0f * mean) * mean)) - (20.0f * ((gx * gx) + (gy * gy))), 0.0f);
        float rms = sqrt(residual / 13.0f);
        if (rms < best.z)
        {
            float2 centerOffset = float2(float(3 - ox), float(3 - oy)) - 1.5f.xx;
            best = float4(gx, gy, rms, mean + dot(float2(gx, gy), centerOffset));
        }
    }
    color = best;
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
