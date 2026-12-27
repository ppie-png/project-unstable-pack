#version 330
#extension GL_ARB_separate_shader_objects : require
#include <minecraft:fullscreen_triangle.glsl>
#include <unstable:uhr.glsl>
layout(std140) uniform SamplerInfo { vec2 OutSize; vec2 InSize; };
uniform sampler2D StandSampler; uniform sampler2D WegSampler;
#include <unstable:parrot.glsl>
#include <unstable:beben.glsl>
layout(location = 0) out vec2 texCoord;
layout(location = 1) flat out vec4 Kamera;
layout(location = 2) flat out vec4 Zeit;
layout(location = 3) flat out vec4 Perle;
layout(location = 4) flat out vec4 PerleVor;
layout(location = 5) flat out vec4 Dreh;
layout(location = 6) flat out vec4 Feld;
layout(location = 7) flat out vec4 Staub[16];
layout(location = 23) flat out vec4 StaubFeld;
layout(location = 24) flat out vec4 Stoss;
layout(location = 25) flat out vec4 StossTempo;
vec4 mal(vec4 a, vec4 b) { return vec4(a.w * b.xyz + b.w * a.xyz + cross(a.xyz, b.xyz), a.w * b.w - dot(a.xyz, b.xyz)); }
vec4 um(vec3 achse, float w) { return vec4(normalize(achse) * sin(w * 0.5), cos(w * 0.5)); }
// Wurf weg von dir. Tempo und Fall stehen genauso in pbew.py
vec4 perle(float t, vec3 los, float ab) { float u = t - ab; if (u < 0.0 || u > 0.9) return vec4(0.0); return vec4(los + vec3(-52.0, 150.0, -250.0) * u - vec3(0.0, 70.0, 0.0) * u * u, 9.0); }
void main() {
    vec2 p = fullscreen_triangle_position(); gl_Position = vec4(p, 0.0, 1.0); texCoord = p * 0.5 + 0.5;
    float t = vorher(StandSampler, 0), da = vorher(StandSampler, 4); vec3 k = spalte(t, da);
    Kamera = lesen4(WegSampler, k, 44); Feld = lesen4(WegSampler, k, 60) * 2.0 + vec4(-0.02, -0.02, 0.02, 0.02); vec2 g = vec2(lesen(WegSampler, k, 64), lesen(WegSampler, k, 65)) * 2.0; { float aus = aussen(OutSize, t); Feld.xz += aus; g += aus; } if (g.x < g.y) Feld = vec4(min(Feld.x, g.x), -0.6, max(Feld.z, g.y), Feld.w); // der Schatten am Boden ragt weiter
    Zeit = vec4(lesen(WegSampler, k, 48), 0.0, t, da);
    vec3 los = vec3(wert(WegSampler, 0, 59), wert(WegSampler, 1, 59), wert(WegSampler, 2, 59)) * 400.0; float ab = wert(WegSampler, 3, 59) * 4.0, u = max(t - ab, 0.0);
    Perle = perle(t, los, ab); PerleVor = t - 0.0085 < ab ? Perle : perle(t - 0.0085, los, ab); Dreh = mal(um(vec3(0.25, 1.0, 0.0), 0.5 * sin(u * 9.0)), um(vec3(0.0, 0.0, 1.0), -u * 11.0));
    // Staub: 16 Teilchen, jedes mit bis zu vier Einsaetzen
    vec4 sf = vec4(9.0, 9.0, -9.0, -9.0); for (int i = 0; i < 16; i++) { vec4 st = vec4(0.0); for (int j = 0; j < 4; j++) { int x = i + 16 * j; float a = wert(WegSampler, x, 52) * 4.0, l = wert(WegSampler, x, 53), v = t - a; if (l > 0.0 && v >= 0.0 && v < l) { bool funke = wert(WegSampler, x, 50) > 0.5; float g = wert(WegSampler, x, 58) * 0.1 * (1.0 - v / l * v / l); st = vec4(wert(WegSampler, x, 54) * 2.0 + wert(WegSampler, x, 56) * 2.0 * (v - v * v * 0.8), wert(WegSampler, x, 55) + wert(WegSampler, x, 57) * 2.0 * v - (funke ? 0.12 : 1.5) * v * v, g, float(x) + (funke ? 100.0 : 0.0)); } } Staub[i] = st; if (st.z > 0.0) sf = vec4(min(sf.xy, st.xy - st.z), max(sf.zw, st.xy + st.z)); }
    stoss(StandSampler, Stoss, StossTempo);
    StaubFeld = sf; if (da > BLICK || t < 0.0) { Feld = vec4(9.0, 9.0, -9.0, -9.0); StaubFeld = Feld; }
}
