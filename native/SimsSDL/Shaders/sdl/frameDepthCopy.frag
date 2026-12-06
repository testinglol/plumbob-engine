#version 450
layout(set = 2, binding = 0) uniform sampler2D source;

void main() {
    gl_FragDepth = texelFetch(source, ivec2(gl_FragCoord.xy), 0).r;
}
