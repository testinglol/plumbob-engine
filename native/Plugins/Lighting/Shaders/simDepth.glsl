#ifndef PLUMBOB_SIM_DEPTH_GLSL
#define PLUMBOB_SIM_DEPTH_GLSL

const float SIM_MAX_DEPTH = 1.6;
const float SIM_SHELL_DEPTH = 0.7;

vec4 simSpanOcc(vec4 wFront, vec4 wBack, float kMin, float kMax, float pad, float soft) {
    vec4 valid = step(wFront, vec4(0.9999)) * step(vec4(0.0001), wBack);
    vec4 fKey = (0.62 - wFront) / 0.003;
    vec4 bKey = (0.62 - wBack) / 0.003;
    // The front and back layers can hold two Sims that only overlap on screen, so leave the space between them lit.
    vec4 apart = step(vec4(SIM_MAX_DEPTH), fKey - bKey);
    vec4 nearBack = mix(bKey, fKey - SIM_SHELL_DEPTH, apart);
    vec4 farFront = mix(fKey, bKey + SIM_SHELL_DEPTH, apart);
    vec4 nearSpan = smoothstep(-pad, soft, fKey - kMin) * smoothstep(-pad, soft, kMax - nearBack);
    vec4 farSpan = smoothstep(-pad, soft, farFront - kMin) * smoothstep(-pad, soft, kMax - bKey);
    return valid * max(nearSpan, farSpan);
}

#endif
