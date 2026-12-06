#version 450
// Robust contrast-adaptive sharpening from AMD FidelityFX Super Resolution 1.0 (RCAS), MIT licensed: see THIRD-PARTY-NOTICES.md.
layout(set = 2, binding = 0) uniform sampler2D source;
// sharpness.x: exp2(-stops), where 0 stops is the strongest sharpening.
layout(set = 3, binding = 0) uniform Params {
    vec4 sharpness;
} params;
layout(location = 0) out vec4 color;

const float rcasLimit = 0.25 - 1.0 / 16.0;

vec3 fetchPerceptual(ivec2 dims, ivec2 c) {
    return sqrt(max(texelFetch(source, clamp(c, ivec2(0), dims - 1), 0).rgb, vec3(0.0)));
}

void main() {
    ivec2 dims = textureSize(source, 0);
    ivec2 p = ivec2(gl_FragCoord.xy);
    vec3 b = fetchPerceptual(dims, p + ivec2(0, -1));
    vec3 d = fetchPerceptual(dims, p + ivec2(-1, 0));
    vec3 e = fetchPerceptual(dims, p);
    vec3 f = fetchPerceptual(dims, p + ivec2(1, 0));
    vec3 h = fetchPerceptual(dims, p + ivec2(0, 1));

    vec3 mn4 = min(min(b, d), min(f, h));
    vec3 mx4 = max(max(b, d), max(f, h));
    vec3 hitMin = min(mn4, e) / max(4.0 * mx4, vec3(1e-5));
    vec3 hitMax = (1.0 - max(mx4, e)) / min(4.0 * mn4 - 4.0, vec3(-1e-5));
    vec3 lobeRgb = max(-hitMin, hitMax);
    float lobe = max(-rcasLimit, min(max(lobeRgb.r, max(lobeRgb.g, lobeRgb.b)), 0.0)) * params.sharpness.x;

    float bL = b.b * 0.5 + (b.r * 0.5 + b.g);
    float dL = d.b * 0.5 + (d.r * 0.5 + d.g);
    float eL = e.b * 0.5 + (e.r * 0.5 + e.g);
    float fL = f.b * 0.5 + (f.r * 0.5 + f.g);
    float hL = h.b * 0.5 + (h.r * 0.5 + h.g);
    float noise = 0.25 * (bL + dL + fL + hL) - eL;
    float range = max(max(max(bL, dL), max(fL, hL)), eL) - min(min(min(bL, dL), min(fL, hL)), eL);
    noise = clamp(abs(noise) / max(range, 1e-5), 0.0, 1.0);
    lobe *= -0.5 * noise + 1.0;

    vec3 sharpened = (lobe * (b + d + f + h) + e) / (4.0 * lobe + 1.0);
    color = vec4(sharpened * sharpened, 1.0);
}
