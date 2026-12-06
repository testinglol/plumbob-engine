#version 450
layout(set = 2, binding = 0) uniform sampler2D source;
layout(set = 3, binding = 0) uniform Params {
    vec4 unused;
} params;
layout(location = 0) out vec4 color;

void main() {
    color = texelFetch(source, ivec2(gl_FragCoord.xy), 0);
}
