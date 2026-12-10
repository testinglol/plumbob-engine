#version 450
layout(set = 2, binding = 0) uniform sampler2D drawnDepth;
layout(location = 0) in vec2 inUV;
layout(location = 1) flat in vec4 inTint;
layout(location = 2) in vec3 inNormal;
layout(location = 3) flat in float inTextureOnly;
layout(location = 4) flat in vec3 inSunDir;
void main() {
    if (abs(texelFetch(drawnDepth, ivec2(gl_FragCoord.xy), 0).r - gl_FragCoord.z - inTint.x) > 0.00001) discard;
}
