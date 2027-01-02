struct TerrainVertex
{
    float2 position;
    float2 grass;
    float4 color;
    float4 dark;
};

cbuffer Lawn : register(b0, space1)
{
    float4 lawn_rect : packoffset(c0);
    float4 lawn_canvas : packoffset(c1);
    float4 lawn_wind : packoffset(c2);
    float4 lawn_sun : packoffset(c3);
    float4 lawn_tint : packoffset(c4);
    float4 lawn_season : packoffset(c5);
    float4 lawn_phase : packoffset(c6);
    float4 lawn_outerGrid : packoffset(c7);
    float4 lawn_rooms : packoffset(c8);
    uint4 lawn_patches[128] : packoffset(c9);
};

ByteAddressBuffer _703 : register(t0, space0);

static float4 gl_Position;
static int gl_VertexIndex;
static int gl_InstanceIndex;
static float4 outProfile;
static float4 outColor;
static float2 outRoot;
static float2 outGround;
static float outRoomRows;

struct SPIRV_Cross_Input
{
    uint gl_VertexIndex : SV_VertexID;
    uint gl_InstanceIndex : SV_InstanceID;
};

struct SPIRV_Cross_Output
{
    float4 outColor : TEXCOORD0;
    float4 outProfile : TEXCOORD1;
    nointerpolation float2 outRoot : TEXCOORD2;
    float2 outGround : TEXCOORD3;
    nointerpolation float outRoomRows : TEXCOORD4;
    float4 gl_Position : SV_Position;
};

// Returns the inverse of a matrix, by using the algorithm of calculating the classical
// adjoint and dividing by the determinant. The contents of the matrix are changed.
float2x2 spvInverse(float2x2 m)
{
    float2x2 adj;	// The adjoint matrix (inverse after dividing by determinant)

    // Create the transpose of the cofactors, as the classical adjoint of the matrix.
    adj[0][0] =  m[1][1];
    adj[0][1] = -m[0][1];

    adj[1][0] = -m[1][0];
    adj[1][1] =  m[0][0];

    // Calculate the determinant as a combination of the cofactors of the first row.
    float det = (adj[0][0] * m[0][0]) + (adj[0][1] * m[1][0]);

    // Divide the classical adjoint matrix by the determinant.
    // If determinant is zero, matrix is not invertable, so leave it unchanged.
    return (det != 0.0f) ? (adj * (1.0f / det)) : m;
}

uint hash(int2 _point, uint salt)
{
    uint value = ((uint(_point.x) * 2376512323u) ^ (uint(_point.y) * 3625334849u)) ^ (salt * 3407524639u);
    value ^= (value >> uint(16));
    value *= 2146121005u;
    value ^= (value >> uint(15));
    value *= 2221713035u;
    return value ^ (value >> uint(16));
}

int2 diamond(uint index, int size)
{
    uint total = uint(size * size);
    bool front = index >= (total / 2u);
    uint _107;
    if (front)
    {
        _107 = (total - 1u) - index;
    }
    else
    {
        _107 = index;
    }
    int n = int(_107);
    int y = int(sqrt(float(n) * 0.5f));
    int x = (n - ((2 * y) * (y + 1))) - 1;
    float2 right = lawn_canvas.zw;
    int2 cell = int2(x, y);
    if ((right.x * right.y) > 0.0f)
    {
        int2 _165;
        if (x < (-1))
        {
            _165 = int2((2 * y) - size, (((size / 2) + x) + y) + 1);
        }
        else
        {
            _165 = int2(((2 * y) + 1) - size, ((size / 2) + x) - y);
        }
        cell = _165;
    }
    int2 _199;
    if (front != (right.y > 0.0f))
    {
        _199 = int2(-1, size - 1) - cell;
    }
    else
    {
        _199 = cell;
    }
    return _199;
}

float rand01(int2 _point, uint salt)
{
    int2 param = _point;
    uint param_1 = salt;
    return float(hash(param, param_1) & 16777215u) * 5.9604644775390625e-08f;
}

float2 grassWind(float2 p)
{
    if (lawn_wind.w == 0.0f)
    {
        return 0.0f.xx;
    }
    float2 forward = lawn_wind.xy;
    float2 across = float2(-forward.y, forward.x);
    float2 field = float2(dot(p, forward), dot(p, across));
    float clock = lawn_wind.z / 3600.0f;
    float travel = (field.x * 0.125f) - lawn_phase.x;
    float curl = sin((field.y * 0.7799999713897705078125f) - lawn_phase.y);
    float swell = sin(((field.x * 0.3300000131130218505859375f) + (field.y * 0.4900000095367431640625f)) - lawn_phase.z);
    float phase = (travel + (0.085000000894069671630859375f * curl)) + (0.070000000298023223876953125f * swell);
    float d = frac(phase + 0.64999997615814208984375f) - 0.64999997615814208984375f;
    float crest = smoothstep(-0.36000001430511474609375f, 0.0f, d) * (1.0f - smoothstep(0.0f, 0.180000007152557373046875f, d));
    float rebound = 1.0f - smoothstep(0.0f, 0.14000000059604644775390625f, abs(d + 0.37999999523162841796875f));
    float ripple = sin((6.283185482025146484375f * ((4.0f * phase) + (113.0f * clock))) + (field.y * 1.7000000476837158203125f));
    float pressure = (crest * (0.87999999523162841796875f + (0.180000007152557373046875f * swell))) - (0.119999997317790985107421875f * rebound);
    float sway = lawn_wind.w * ((0.0900000035762786865234375f + pressure) + (0.039999999105930328369140625f * ripple));
    float turn = lawn_phase.w + (0.23000000417232513427734375f * curl);
    float2 wind = (forward + (across * turn)) * sway;
    float2 right = lawn_canvas.zw;
    return float2(dot(wind, right), dot(wind, float2(-right.y, right.x)));
}

float3 toLinear(float3 c)
{
    return lerp(c / 12.9200000762939453125f.xxx, pow((c + 0.054999999701976776123046875f.xxx) / 1.05499994754791259765625f.xxx, 2.400000095367431640625f.xxx), step(0.040449999272823333740234375f.xxx, c));
}

void vert_main()
{
    uint tile = lawn_patches[gl_InstanceIndex >> 2][gl_InstanceIndex & 3];
    uint pitch = uint(lawn_outerGrid.x);
    uint _423;
    if (pitch > 0u)
    {
        _423 = tile;
    }
    else
    {
        _423 = (tile & 65535u) * 6u;
    }
    uint first = _423;
    uint blade = uint(gl_VertexIndex) / 3u;
    uint corner = uint(gl_VertexIndex) % 3u;
    bool seasonal = lawn_tint.w > 0.0f;
    bool dense = lawn_sun.w > 1.5f;
    bool paired = seasonal && dense;
    uint _459;
    if (paired)
    {
        _459 = (blade & 1u) * 37u;
    }
    else
    {
        _459 = 0u;
    }
    uint salt = _459;
    int size = int(lawn_season.z);
    float cells = float(size * size);
    int2 cell = int2(int((tile >> uint(16)) & 255u), int(tile >> uint(24)));
    if (pitch > 0u)
    {
        cell = int2(int(tile % pitch), int(tile / pitch)) - int(lawn_outerGrid.y).xx;
    }
    uint _509;
    if (paired)
    {
        _509 = blade >> uint(1);
    }
    else
    {
        _509 = blade;
    }
    uint index = _509;
    float lod = lawn_rect.w;
    float growthScale = 1.0f;
    if (lod > 0.0f)
    {
        uint stride = uint(lawn_season.w);
        index *= stride;
        int2 param = cell;
        uint param_1 = index >> uint(2);
        uint pick = hash(param, param_1);
        index |= (pick & (stride - 1u));
        bool _548 = stride < 4u;
        bool _557;
        if (_548)
        {
            _557 = ((index ^ pick) & stride) != 0u;
        }
        else
        {
            _557 = _548;
        }
        if (_557)
        {
            growthScale = 1.0f - smoothstep(0.0f, 0.800000011920928955078125f, lod - float(stride - 1u));
        }
    }
    uint param_2 = index;
    int param_3 = size;
    int2 rc = diamond(param_2, param_3);
    int2 origin = int2(((cell.x - cell.y) * 32) + 34, ((cell.x + cell.y) * 16) + 158);
    int2 pixel = rc + (origin * (size / 32).xx);
    int2 param_4 = pixel;
    uint param_5 = 1u + salt;
    float chance = rand01(param_4, param_5);
    float maxCount = dense ? 1200.0f : 800.0f;
    float _615;
    if (seasonal)
    {
        float _622;
        if (paired)
        {
            _622 = (salt == 0u) ? 0.699999988079071044921875f : 0.300000011920928955078125f;
        }
        else
        {
            _622 = 1.0f;
        }
        _615 = (maxCount / 1024.0f) * _622;
    }
    else
    {
        _615 = 1.0f - exp((-maxCount) / cells);
    }
    float limit = _615;
    gl_Position = float4(0.0f, 0.0f, -1.0f, 1.0f);
    outProfile = 0.0f.xxxx;
    outColor = 0.0f.xxxx;
    outRoot = 0.0f.xx;
    outGround = 0.0f.xx;
    outRoomRows = 0.0f;
    if (chance >= limit)
    {
        return;
    }
    int2 param_6 = pixel;
    uint param_7 = 71u + salt;
    int2 param_8 = pixel;
    uint param_9 = 72u + salt;
    float2 samplePoint = float2(rc) + float2(rand01(param_6, param_7), rand01(param_8, param_9));
    float2 uv = (samplePoint.y.xx + (float2(0.5f, -0.5f) * samplePoint.x)) / float(size).xx;
    TerrainVertex _707;
    _707.position = asfloat(_703.Load2(first * 48 + 0));
    _707.grass = asfloat(_703.Load2(first * 48 + 8));
    _707.color = asfloat(_703.Load4(first * 48 + 16));
    _707.dark = asfloat(_703.Load4(first * 48 + 32));
    TerrainVertex a;
    a.position = _707.position;
    a.grass = _707.grass;
    a.color = _707.color;
    a.dark = _707.dark;
    int halfTile = int(a.color.w) - 1;
    bool _723 = halfTile == 1;
    bool _731;
    if (_723)
    {
        _731 = uv.x < uv.y;
    }
    else
    {
        _731 = _723;
    }
    bool _745;
    if (!_731)
    {
        bool _736 = halfTile == 2;
        bool _744;
        if (_736)
        {
            _744 = uv.x >= uv.y;
        }
        else
        {
            _744 = _736;
        }
        _745 = _744;
    }
    else
    {
        _745 = _731;
    }
    bool _760;
    if (!_745)
    {
        bool _750 = halfTile == 3;
        bool _759;
        if (_750)
        {
            _759 = (uv.x + uv.y) > 1.0f;
        }
        else
        {
            _759 = _750;
        }
        _760 = _759;
    }
    else
    {
        _760 = _745;
    }
    bool _775;
    if (!_760)
    {
        bool _765 = halfTile == 4;
        bool _774;
        if (_765)
        {
            _774 = (uv.x + uv.y) <= 1.0f;
        }
        else
        {
            _774 = _765;
        }
        _775 = _774;
    }
    else
    {
        _775 = _760;
    }
    if (_775)
    {
        return;
    }
    bool xFirst = uv.x > uv.y;
    uint _788;
    if (xFirst)
    {
        _788 = 1u;
    }
    else
    {
        _788 = (pitch > 0u) ? pitch : 4u;
    }
    TerrainVertex _799;
    _799.position = asfloat(_703.Load2((first + _788) * 48 + 0));
    _799.grass = asfloat(_703.Load2((first + _788) * 48 + 8));
    _799.color = asfloat(_703.Load4((first + _788) * 48 + 16));
    _799.dark = asfloat(_703.Load4((first + _788) * 48 + 32));
    TerrainVertex b;
    b.position = _799.position;
    b.grass = _799.grass;
    b.color = _799.color;
    b.dark = _799.dark;
    uint _812;
    if (pitch > 0u)
    {
        _812 = pitch + 1u;
    }
    else
    {
        _812 = 2u;
    }
    TerrainVertex _821;
    _821.position = asfloat(_703.Load2((first + _812) * 48 + 0));
    _821.grass = asfloat(_703.Load2((first + _812) * 48 + 8));
    _821.color = asfloat(_703.Load4((first + _812) * 48 + 16));
    _821.dark = asfloat(_703.Load4((first + _812) * 48 + 32));
    TerrainVertex c;
    c.position = _821.position;
    c.grass = _821.grass;
    c.color = _821.color;
    c.dark = _821.dark;
    float3 w = float3(1.0f - max(uv.x, uv.y), abs(uv.x - uv.y), min(uv.x, uv.y));
    float wear = dot(float3(a.grass.x, b.grass.x, c.grass.x), w) * 255.0f;
    float _864;
    if (seasonal)
    {
        _864 = wear;
    }
    else
    {
        _864 = floor(wear + 0.5f);
    }
    float growth = clamp((200.0f - _864) / 158.0f, 0.0f, 1.0f);
    float count = lerp(dense ? 500.0f : 300.0f, maxCount, growth);
    float density = count / 1024.0f;
    float _890;
    if (paired)
    {
        _890 = (density * 0.300000011920928955078125f) * growth;
    }
    else
    {
        _890 = 0.0f;
    }
    float second = _890;
    float _901;
    if (seasonal)
    {
        float _906;
        if (salt == 0u)
        {
            _906 = density - second;
        }
        else
        {
            _906 = second;
        }
        _901 = _906;
    }
    else
    {
        _901 = 1.0f - exp((-floor(count)) / cells);
    }
    float threshold = _901;
    if (chance >= threshold)
    {
        return;
    }
    float2 root = ((a.position * w.x) + (b.position * w.y)) + (c.position * w.z);
    float4 dark = ((a.dark * w.x) + (b.dark * w.y)) + (c.dark * w.z);
    float3 light = ((a.color.xyz * w.x) + (b.color.xyz * w.y)) + (c.color.xyz * w.z);
    float2 p = float2(cell) + uv;
    float2 param_10 = p;
    float2 bend = grassWind(param_10);
    float wet = lawn_sun.z;
    float t = (corner == 2u) ? 1.64999997615814208984375f : 0.0f;
    float lean;
    float height;
    float shade;
    if (seasonal)
    {
        float green = (smoothstep(0.004999999888241291046142578125f, 0.0320000015199184417724609375f, light.y - light.x) * smoothstep(0.07999999821186065673828125f, 0.180000007152557373046875f, light.y - light.z)) * growth;
        light = clamp(lerp(light, (light * float3(0.949999988079071044921875f, 1.03999996185302734375f, 0.959999978542327880859375f)) + float3(0.0f, 0.00999999977648258209228515625f, 0.00200000009499490261077880859375f), (0.60000002384185791015625f * green).xxx), 0.0f.xxx, 1.0f.xxx);
        float4 _1045 = dark;
        float4 _1047 = dark;
        float3 _1056 = lerp(_1045.xyz, _1047.xyz * float3(0.930000007152557373046875f, 1.0299999713897705078125f, 0.959999978542327880859375f), (0.60000002384185791015625f * green).xxx);
        dark.x = _1056.x;
        dark.y = _1056.y;
        dark.z = _1056.z;
        float flow = 0.12999999523162841796875f * sin((root.x * 0.085000000894069671630859375f) + (0.75f * sin(root.y * 0.104999996721744537353515625f)));
        int2 param_11 = pixel;
        uint param_12 = 5u + salt;
        lean = ((rand01(param_11, param_12) - 0.5f) * 0.36000001430511474609375f) + flow;
        int2 param_13 = pixel;
        uint param_14 = 4u + salt;
        height = lerp(1.5f, 2.0f, rand01(param_13, param_14)) * lerp(0.7200000286102294921875f, 1.0f, smoothstep(0.0f, 0.449999988079071044921875f, growth));
        int2 param_15 = pixel;
        uint param_16 = 6u + salt;
        shade = (lerp(0.0599999986588954925537109375f, 0.430000007152557373046875f, rand01(param_15, param_16)) + 0.14000000059604644775390625f) - (0.2599999904632568359375f * t);
    }
    else
    {
        int2 param_17 = pixel;
        uint param_18 = 2u;
        uint random = hash(param_17, param_18);
        float spread = float((random >> uint(8)) % 31u);
        float _1140;
        if ((random & 65536u) != 0u)
        {
            _1140 = -spread;
        }
        else
        {
            _1140 = spread;
        }
        float base = 30.0f + _1140;
        shade = lerp(min(base + 12.0f, 60.0f), max(base - 8.0f, 0.0f), t) / 128.0f;
        height = ((wear >= 200.0f) ? 1.5f : 2.0f) - (0.5f * float(random & 1u));
        int2 param_19 = pixel;
        uint param_20 = 5u;
        lean = (rand01(param_19, param_20) - 0.5f) * 0.36000001430511474609375f;
    }
    int2 param_21 = pixel;
    uint param_22 = 81u + salt;
    uint shape = hash(param_21, param_22);
    float lengthScale = float(shape & 255u) / 255.0f;
    bend *= (0.86000001430511474609375f + (0.23999999463558197021484375f * lengthScale));
    float widthScale = 0.800000011920928955078125f + (0.4000000059604644775390625f * (float((shape >> uint(8)) & 255u) / 255.0f));
    widthScale *= (1.0f + (0.5f * lod));
    float tuft = sin(dot(p, float2(6.69999980926513671875f, -4.099999904632568359375f)) + (1.60000002384185791015625f * sin(dot(p, float2(2.400000095367431640625f, 8.30000019073486328125f)))));
    height *= (((1.2000000476837158203125f + (1.64999997615814208984375f * lengthScale)) + (0.319999992847442626953125f * tuft)) * growthScale);
    height *= ((1.0f - (0.14000000059604644775390625f * wet)) * rsqrt(1.0f + dot(bend, bend)));
    lean += ((0.1599999964237213134765625f * tuft) + (0.319999992847442626953125f * ((float(shape >> uint(24)) / 255.0f) - 0.5f)));
    float offset = lean + (bend.x * height);
    float rise = height * t;
    float extent = (((seasonal ? 0.5299999713897705078125f : 0.660000026226043701171875f) * widthScale) + (0.4000000059604644775390625f * abs(offset))) + (0.64999997615814208984375f / lawn_rect.z);
    float _1289;
    if (corner == 0u)
    {
        _1289 = -extent;
    }
    else
    {
        _1289 = (corner == 1u) ? extent : 0.0f;
    }
    float side = _1289;
    float2 local = (root + float2(side + (offset * t), ((bend.y * 0.5f) - 1.0f) * rise)) * lawn_rect.z;
    float2 screen = lawn_rect.xy + (round(local * 256.0f) / 256.0f.xx);
    float depth = (dark.w + 0.00018000000272877514362335205078125f) - (rise * (6.1237245972733944654464721679688e-05f + ((bend.y * 0.0030000000260770320892333984375f) / 32.0f)));
    gl_Position = float4((((screen / lawn_canvas.xy) * 2.0f) - 1.0f.xx) * float2(1.0f, -1.0f), depth, 1.0f);
    float _1364;
    if (seasonal)
    {
        _1364 = lawn_rect.z;
    }
    else
    {
        _1364 = -lawn_rect.z;
    }
    outProfile = float4(side, t, offset, _1364);
    outRoot = (lawn_rect.xy + ((root + float2(0.0f, 0.3499999940395355224609375f)) * lawn_rect.z)) / lawn_canvas.xy;
    float2 ab = b.position - a.position;
    float2 bc = c.position - b.position;
    float2x2 _1406;
    if (xFirst)
    {
        _1406 = float2x2(float2(ab), float2(bc));
    }
    else
    {
        _1406 = float2x2(float2(bc), float2(ab));
    }
    float2x2 groundProjection = _1406;
    if (abs(determinant(groundProjection)) > 1.0f)
    {
        float2 ground = p + mul(((screen - lawn_rect.xy) / lawn_rect.z.xx) - root, spvInverse(groundProjection));
        int orientation = int(lawn_rooms.z);
        float2 size_1 = lawn_rooms.xy;
        if (orientation == 1)
        {
            ground = float2(size_1.y - ground.y, ground.x);
        }
        if (orientation == 2)
        {
            ground = size_1 - ground;
        }
        if (orientation == 3)
        {
            ground = float2(ground.y, size_1.x - ground.x);
        }
        outGround = ground + lawn_rooms.w.xx;
        float _1499;
        if ((orientation & 1) == 0)
        {
            _1499 = size_1.y;
        }
        else
        {
            _1499 = size_1.x;
        }
        outRoomRows = _1499 + (2.0f * lawn_rooms.w);
    }
    float tilt = smoothstep(0.004999999888241291046142578125f, 0.17000000178813934326171875f, dot(bend, bend));
    shade -= ((tilt - 0.100000001490116119384765625f) * (0.04500000178813934326171875f + (0.100000001490116119384765625f * t)));
    shade += ((wet * 0.0350000001490116119384765625f) - ((t * dot(bend, lawn_sun.xy)) * (0.07999999821186065673828125f + (0.039999999105930328369140625f * wet))));
    float3 rgb = clamp(lerp(light, dark.xyz, shade.xxx), 0.0f.xxx, 1.0f.xxx);
    if (!seasonal)
    {
        rgb = floor((rgb * 255.0f) + 0.5f.xxx) / 255.0f.xxx;
    }
    float3 param_23 = rgb;
    float3 color = toLinear(param_23);
    bool _1572 = lawn_season.x > 0.0f;
    bool _1579;
    if (!_1572)
    {
        _1579 = lawn_season.y > 0.0f;
    }
    else
    {
        _1579 = _1572;
    }
    if (_1579)
    {
        float lum = dot(color, float3(0.2125999927520751953125f, 0.715200006961822509765625f, 0.072200000286102294921875f));
        float green_1 = smoothstep(0.0599999986588954925537109375f, 0.2199999988079071044921875f, (color.y - max(color.x, color.z)) / max(color.y, 0.039999999105930328369140625f));
        float3 _1608;
        if (lawn_season.x > 0.0f)
        {
            float3 param_24 = float3(0.40799999237060546875f, 0.23499999940395355224609375f, 0.125f);
            float3 param_25 = float3(0.564999997615814208984375f, 0.477999985218048095703125f, 0.2199999988079071044921875f);
            _1608 = lerp(toLinear(param_24), toLinear(param_25), smoothstep(0.02500000037252902984619140625f, 0.12999999523162841796875f, lum).xxx);
        }
        else
        {
            float3 param_26 = float3(0.3400000035762786865234375f, 0.449999988079071044921875f, 0.180000007152557373046875f);
            _1608 = toLinear(param_26);
        }
        float3 hue = _1608;
        float amount = min(0.7799999713897705078125f, (0.7200000286102294921875f * lawn_season.x) + (0.180000007152557373046875f * lawn_season.y));
        color = lerp(color, hue * (lum / dot(hue, float3(0.2125999927520751953125f, 0.715200006961822509765625f, 0.072200000286102294921875f))), (green_1 * amount).xxx);
    }
    outColor = float4(color * lawn_tint.xyz, widthScale);
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    gl_VertexIndex = int(stage_input.gl_VertexIndex);
    gl_InstanceIndex = int(stage_input.gl_InstanceIndex);
    vert_main();
    SPIRV_Cross_Output stage_output;
    stage_output.gl_Position = gl_Position;
    stage_output.outProfile = outProfile;
    stage_output.outColor = outColor;
    stage_output.outRoot = outRoot;
    stage_output.outGround = outGround;
    stage_output.outRoomRows = outRoomRows;
    return stage_output;
}
