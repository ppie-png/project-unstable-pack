#version 330
#extension GL_ARB_separate_shader_objects : require
#include <minecraft:fullscreen_triangle.glsl>
#include <unstable:uhr.glsl>
layout(std140) uniform SamplerInfo { vec2 OutSize; vec2 InSize; };
uniform sampler2D StandSampler; uniform sampler2D WegSampler; uniform sampler2D InSampler;
#include <unstable:spoke.glsl>
#include <unstable:stoss.glsl>
#include <unstable:nass.glsl>
layout(location = 0) out vec2 texCoord;
layout(location = 1) flat out vec4 Stoss;
layout(location = 2) flat out vec4 StossTempo;
layout(location = 3) flat out vec4 Zeit;
layout(location = 4) flat out vec4 Mund;
layout(location = 5) flat out uvec4 Kreis[16];
layout(location = 21) flat out vec4 Kamera;
void main() {
    vec2 p = fullscreen_triangle_position(); gl_Position = vec4(p, 0.0, 1.0); texCoord = p * 0.5 + 0.5; stoss(StandSampler, Stoss, StossTempo); float t = vorher(StandSampler, 0), s = zeige(StandSampler), asp = OutSize.x / OutSize.y; float ab = vorher(StandSampler, 5), w = phi(StandSampler); Kamera = kamerabild(t, s, w, 1.0);
    vec3 h = vec3(0.0); for (int i = 0; i < 5; i++) h += texture(InSampler, vec2(0.18 + 0.16 * float(i), 0.2 + 0.1 * float(i % 3))).rgb * 0.2; Zeit = vec4(t, s, clamp(dot(h, vec3(0.3, 0.59, 0.11)) * 2.6, 0.22, 1.0), w);
    Mund = vec4(wert(WegSampler, 0, 76), wert(WegSampler, 1, 76), wert(WegSampler, 2, 76), 0.0) * 400.0; bool da = (t > 0.0 && t < 1.7 || t > 2.45) && s < AUFPRALL + 0.8 && ab < 0.0;
    for (int i = 0; i < 16; i++) { uvec4 k = uvec4(0u); if (da) for (int j = 0; j < 4; j++) { int n = i * 4 + j; if (n >= TROPFEN) break; vec3 m, o; float r, r1; vec4 q; tropfen(n, t, s, Mund.xyz, w, m, r, q); if (r < 0.02 || m.z > -1.5) continue; tropfen(n, t - 0.012, s < 0.0 ? s : max(s - 0.012, 0.0), Mund.xyz, w, o, r1, q); if (o.z > -1.0 || r1 < 0.01) o = m;
        vec2 a = m.xy * (-F / m.z), b = o.xy * (-F / o.z), c = (a + b) * 0.5; float e = r * 1.75 / max(-max(m.z, o.z) - r * 1.7, 0.6) * F + length(a - b) * 0.5 + 0.002; if (abs(c.x) - e > asp * 0.5 || abs(c.y) - e > 0.5) continue; uvec3 z = uvec3(clamp(vec3(c / 6.0 + 0.5, e / 3.0), 0.0, 1.0) * 1023.0 + 0.5); k[j] = z.x | z.y << 10u | max(z.z, 1u) << 20u; } Kreis[i] = k; }
}
