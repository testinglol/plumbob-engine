Texture2D<float4> indoorCells : register(t1, space2);
SamplerState _indoorCells_sampler : register(s1, space2);
Texture2D<float4> lightMap : register(t0, space2);
SamplerState _lightMap_sampler : register(s0, space2);

static float4 gl_FragCoord;
static float2 inGround;
static float inRoomRows;
static float4 inProfile;
static float4 inColor;
static float2 inRoot;
static float4 color;

struct SPIRV_Cross_Input
{
    float4 inColor : TEXCOORD0;
    float4 inProfile : TEXCOORD1;
    nointerpolation float2 inRoot : TEXCOORD2;
    float2 inGround : TEXCOORD3;
    nointerpolation float inRoomRows : TEXCOORD4;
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

bool coversIndoorGround()
{
    int2 at = int2(floor(inGround));
    uint _30_dummy_parameter;
    int columns = int2(spvTextureSize(indoorCells, uint(0), _30_dummy_parameter)).x;
    bool _36 = columns <= 1;
    bool _43;
    if (!_36)
    {
        _43 = at.x < 0;
    }
    else
    {
        _43 = _36;
    }
    bool _51;
    if (!_43)
    {
        _51 = at.x >= columns;
    }
    else
    {
        _51 = _43;
    }
    bool _59;
    if (!_51)
    {
        _59 = at.y < 0;
    }
    else
    {
        _59 = _51;
    }
    bool _70;
    if (!_59)
    {
        _70 = at.y >= int(inRoomRows);
    }
    else
    {
        _70 = _59;
    }
    if (_70)
    {
        return false;
    }
    int3 cell = int3((indoorCells.Load(int3(at, 0)).xyz * 255.0f) + 0.5f.xxx);
    if (cell.x < 2)
    {
        return false;
    }
    int halfTile = cell.z & 7;
    float2 uv = frac(inGround);
    bool _109 = halfTile == 0;
    bool _124;
    if (!_109)
    {
        bool _114 = halfTile == 1;
        bool _123;
        if (_114)
        {
            _123 = uv.x >= uv.y;
        }
        else
        {
            _123 = _114;
        }
        _124 = _123;
    }
    else
    {
        _124 = _109;
    }
    bool _138;
    if (!_124)
    {
        bool _129 = halfTile == 2;
        bool _137;
        if (_129)
        {
            _137 = uv.x <= uv.y;
        }
        else
        {
            _137 = _129;
        }
        _138 = _137;
    }
    else
    {
        _138 = _124;
    }
    bool _155;
    if (!_138)
    {
        bool _144 = halfTile == 3;
        bool _154;
        if (_144)
        {
            _154 = (uv.x + uv.y) <= 1.0f;
        }
        else
        {
            _154 = _144;
        }
        _155 = _154;
    }
    else
    {
        _155 = _138;
    }
    bool _171;
    if (!_155)
    {
        bool _161 = halfTile == 4;
        bool _170;
        if (_161)
        {
            _170 = (uv.x + uv.y) >= 1.0f;
        }
        else
        {
            _170 = _161;
        }
        _171 = _170;
    }
    else
    {
        _171 = _155;
    }
    return _171;
}

void frag_main()
{
    float t = inProfile.y;
    if (t >= 1.0f)
    {
        discard;
    }
    float x = abs(inProfile.x + ((inProfile.z * t) * (1.0f - t)));
    float scale = abs(inProfile.w);
    float aa = max(0.4799999892711639404296875f / scale, 0.070000000298023223876953125f);
    float _212;
    if (inProfile.w > 0.0f)
    {
        _212 = lerp(0.3400000035762786865234375f, 0.100000001490116119384765625f, t * t);
    }
    else
    {
        _212 = 0.25f;
    }
    float width = _212;
    width *= inColor.w;
    float coverage = 1.0f - smoothstep(width - aa, width + aa, x);
    coverage *= clamp((1.0f - t) * 32.0f, 0.0f, 1.0f);
    bool _248 = coverage <= 0.004999999888241291046142578125f;
    bool _253;
    if (!_248)
    {
        _253 = coversIndoorGround();
    }
    else
    {
        _253 = _248;
    }
    if (_253)
    {
        discard;
    }
    float3 light = 1.0f.xxx;
    uint _264_dummy_parameter;
    int2 size = int2(spvTextureSize(lightMap, uint(0), _264_dummy_parameter));
    if (size.x > 1)
    {
        int2 root = clamp(int2(inRoot * float2(size)), int2(0, 0), size - int2(1, 1));
        float4 sampleLight = lightMap.Load(int3(root, 0));
        if (sampleLight.w != 1.0f)
        {
            sampleLight = lightMap.Load(int3(int2(gl_FragCoord.xy), 0));
            if (sampleLight.w != 1.0f)
            {
                discard;
            }
        }
        light = sampleLight.xyz * 2.0f;
    }
    color = float4(inColor.xyz * light, 1.0f) * coverage;
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    gl_FragCoord = stage_input.gl_FragCoord;
    gl_FragCoord.w = 1.0 / gl_FragCoord.w;
    inGround = stage_input.inGround;
    inRoomRows = stage_input.inRoomRows;
    inProfile = stage_input.inProfile;
    inColor = stage_input.inColor;
    inRoot = stage_input.inRoot;
    frag_main();
    SPIRV_Cross_Output stage_output;
    stage_output.color = color;
    return stage_output;
}
