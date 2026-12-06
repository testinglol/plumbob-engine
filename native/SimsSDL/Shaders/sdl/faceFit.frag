#version 450
layout(set = 2, binding = 0) uniform sampler2D sourceDepth;
// face.x: depth of one depth-map step.
layout(set = 3, binding = 0) uniform Params {
    vec4 face;
} params;
layout(location = 0) out vec4 color;

void main() {
    ivec2 dims = textureSize(sourceDepth, 0);
    ivec2 p = ivec2(gl_FragCoord.xy);
    float stepSize = params.face.x;
    float center = texelFetch(sourceDepth, p, 0).r;
    float window[49];
    for (int y = 0; y < 7; y++) {
        for (int x = 0; x < 7; x++) {
            ivec2 c = clamp(p + ivec2(x - 3, y - 3), ivec2(0), dims - 1);
            window[y * 7 + x] = (texelFetch(sourceDepth, c, 0).r - center) / stepSize;
        }
    }

    vec4 best = vec4(0.0, 0.0, 1e4, 0.0);
    for (int q = 0; q < 4; q++) {
        int ox = (q & 1) * 3;
        int oy = (q >> 1) * 3;
        float sum = 0.0;
        float sumX = 0.0;
        float sumY = 0.0;
        float sumSq = 0.0;
        for (int y = 0; y < 4; y++) {
            for (int x = 0; x < 4; x++) {
                float d = window[(oy + y) * 7 + ox + x];
                sum += d;
                sumX += d * (float(x) - 1.5);
                sumY += d * (float(y) - 1.5);
                sumSq += d * d;
            }
        }

        float gx = sumX / 20.0;
        float gy = sumY / 20.0;
        float mean = sum / 16.0;
        float residual = max(sumSq - 16.0 * mean * mean - 20.0 * (gx * gx + gy * gy), 0.0);
        float rms = sqrt(residual / 13.0);
        if (rms < best.z) {
            vec2 centerOffset = vec2(float(3 - ox), float(3 - oy)) - 1.5;
            best = vec4(gx, gy, rms, mean + dot(vec2(gx, gy), centerOffset));
        }
    }

    color = best;
}
