#version 330
#extension GL_ARB_separate_shader_objects : require
#include <minecraft:fullscreen_triangle.glsl>
#include <unstable:uhr.glsl>
layout(std140) uniform SamplerInfo { vec2 OutSize; vec2 InSize; };
uniform sampler2D StandSampler; uniform sampler2D WegSampler; uniform sampler2D ScherbenSampler;
#include <unstable:parrot.glsl>
#include <unstable:beben.glsl>
#include <unstable:glas.glsl>
layout(location = 0) out vec2 texCoord;
layout(location = 1) flat out vec4 Stoss;
layout(location = 2) flat out vec4 StossTempo;
layout(location = 3) flat out uvec4 Kreis[16];
// Wo eine Scherbe im Bild sein kann: Mitte und Halbmesser, je zehn Bit
uint kreis(int i, vec2 asp, float s) {
    vec2 c; float r; platz(i, asp, c, r); if (r <= 0.0) return 0u; vec3 m, n; vec4 q; scherbe(i, c, s, m, q); scherbe(i, c, max(s - 0.010, 0.0), n, q); if (m.z > -0.10) return 0u;
    vec2 a = m.xy * (-GF / m.z), b = n.xy * (-GF / n.z); float e = r / max(-m.z - r * 0.7, 0.10) * GF + length(a - b) + 0.02; if (abs(a.x) - e > asp.x * 0.5 || abs(a.y) - e > 0.5) return 0u;
    uvec3 z = uvec3(clamp(vec3(a / 6.0 + 0.5, e / 3.0), 0.0, 1.0) * 1023.0 + 0.5); return z.x | z.y << 10u | max(z.z, 1u) << 20u;
}
void main() {
    vec2 p = fullscreen_triangle_position(); gl_Position = vec4(p, 0.0, 1.0); texCoord = p * 0.5 + 0.5; stoss(StandSampler, Stoss, StossTempo); float s = StossTempo.w; vec2 asp = vec2(OutSize.x / OutSize.y, 1.0);
    for (int i = 0; i < 16; i++) { uvec4 k = uvec4(0u); if (s >= 0.0 && s < 0.6) for (int j = 0; j < 4; j++) k[j] = kreis(i * 4 + j, asp, s); Kreis[i] = k; }
}
