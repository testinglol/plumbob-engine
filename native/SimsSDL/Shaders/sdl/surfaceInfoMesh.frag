#version 450
layout(set = 2, binding = 0) uniform sampler2D art;
layout(location = 0) in vec2 inUV;
layout(location = 1) flat in vec4 inTint;
layout(location = 2) in vec3 inNormal;
layout(location = 3) flat in float inTextureOnly;
layout(location = 4) flat in vec3 inSunDir;
layout(location = 0) out vec4 color;
void main() {
    if (texture(art, inUV).a < 0.01) discard;
    vec3 n = vec3(inNormal.x, inNormal.z, inNormal.y);
    float len = length(n);
    n = len > 1e-4 ? n / len : vec3(0.0, 0.0, 1.0);
    if (inTint.w > 0.4 && inTint.w < 0.6) {
        n = vec3(n.xy, 0.0);
        float h = length(n.xy);
        n = h > 1e-4 ? n / h : vec3(0.70710678, 0.70710678, 0.0);
        if (n.x + n.y < 0.0) n = -n;
    } else if (n.z < 0.0) {
        n = -n;
    }
    color = vec4(n * 0.5 + 0.5, inTint.w);
    gl_FragDepth = max(0.0, gl_FragCoord.z - 0.00001);
}
