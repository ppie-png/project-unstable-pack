#version 330
#extension GL_ARB_separate_shader_objects : require
#include <minecraft:fullscreen_triangle.glsl>
#include <unstable:uhr.glsl>
uniform sampler2D StandSampler; uniform sampler2D WegSampler;
#include <unstable:parrot.glsl>
layout(location = 0) out vec2 texCoord;
layout(location = 1) flat out vec4 Flug;
layout(location = 2) flat out vec4 Perle;
layout(location = 3) flat out vec4 Dreh;
layout(location = 4) flat out vec4 Funke[16];
layout(location = 20) flat out vec4 Vor[8];
const float F = 0.714;
float zufall(float n) { return fract(sin(n * 127.1) * 43758.5453); }
vec2 bild(vec3 p) { return p.xy * (-F / p.z); }
void main() {
    vec2 p = fullscreen_triangle_position(); gl_Position = vec4(p, 0.0, 1.0); texCoord = p * 0.5 + 0.5; float da = vorher(StandSampler, 4), b = flug(StandSampler);
    // War die Strecke nicht frei, steht die Kamera schon am Spawn. Dann fliegt nur die Perle, nach der Uhr, und trifft das Glas
    bool steht = da > 0.3 && b < 0.05; float s = clamp(steht ? da - SPAET : b, 0.0, AUFPRALL);
    Flug = vec4(-1.0); Perle = vec4(0.0); Dreh = vec4(0.0, 0.0, 0.0, 1.0); for (int i = 0; i < 16; i++) { Funke[i] = vec4(0.0); Vor[i >> 1] = vec4(0.0); } if (da < 0.0) return;
    // Flug: 0 = an, Tempo in Bloecken je Sekunde, freie Weite bis zu den Waenden, Zoom, der sich im Flug oeffnet
    vec2 k = fahrt(s), v = (fahrt(min(s, AUFPRALL - 0.012) + 0.012) - fahrt(max(min(s, AUFPRALL - 0.012) - 0.012, 0.0))) / 0.024; bool fliegt = (steht || b >= 0.0) && schlag(StandSampler) < 0.0; Flug = vec4(0.0, fliegt && !steht ? length(v) : 0.0, lesen(WegSampler, flugspalte(s), 82) * 100.0, 1.0 + 0.07 * (1.0 - weich((s - 0.2) / 0.9))); if (!fliegt) return;
    vec3 m = voraus(k, s); Perle = vec4(m, 0.95); float w = s * 9.0; Dreh = vec4(0.0, 0.0, sin(w), cos(w));
    // Funken bleiben an der Stelle, an der die Perle vorbeikam, und rauschen dann an dir vorueber
    const float TAKT = 0.026; float n0 = floor(s / TAKT); for (int i = 0; i < 16; i++) { float n = n0 - float(i), g = n * TAKT, a = s - g; if (n < 1.0) continue; vec3 o = (vec3(zufall(n), zufall(n + 41.0), zufall(n + 83.0)) - 0.5) * vec3(1.9, 1.7, 1.0) * (0.30 + 2.6 * a); vec3 q = voraus(k, g) + o, q1 = voraus(k - v * 0.013, g) + o; float r = 0.070 * (0.7 + 0.6 * zufall(n + 19.0)) * (1.0 - smoothstep(0.30, 0.42, a)); if (q.z > -0.5 || r <= 0.0) continue; Funke[i] = vec4(bild(q), min(-r / q.z * F, 0.0075) * smoothstep(1.5, 5.0, -q.z), zufall(n + 7.0)); vec2 e = bild(q1.z > -0.5 ? q : q1); if ((i & 1) == 0) Vor[i >> 1].xy = e; else Vor[i >> 1].zw = e; }
}
