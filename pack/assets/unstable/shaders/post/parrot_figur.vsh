#version 330
#extension GL_ARB_separate_shader_objects : require
#include <minecraft:fullscreen_triangle.glsl>
#include <unstable:uhr.glsl>
layout(std140) uniform SamplerInfo { vec2 OutSize; vec2 InSize; };
uniform sampler2D StandSampler; uniform sampler2D WegSampler;
#include <unstable:parrot.glsl>
layout(location = 0) out vec2 texCoord;
layout(location = 1) flat out vec4 Feld;
layout(location = 2) flat out vec4 Jetzt[11];
layout(location = 13) flat out vec4 Davor[11];
layout(location = 24) flat out uvec3 Kreis[3];
layout(location = 27) flat out uvec4 Rest;
layout(location = 28) flat out vec4 Glas;
uint packe(vec4 v) { uvec4 u = uvec4(clamp(v * 0.5 + 0.5, 0.0, 1.0) * 255.0 + 0.5); return u.x | u.y << 8u | u.z << 16u | u.w << 24u; }
// Drehungen stehen als halbe Quaternionen da: erst vorzeichenrichtig ergaenzen, dann mischen
vec3 drehung(vec3 k, int y) {
    vec3 a = vec3(wert(WegSampler, int(k.x), y), wert(WegSampler, int(k.x), y + 1), wert(WegSampler, int(k.x), y + 2)), b = vec3(wert(WegSampler, int(k.y), y), wert(WegSampler, int(k.y), y + 1), wert(WegSampler, int(k.y), y + 2));
    vec4 p = vec4(a, sqrt(max(0.0, 1.0 - dot(a, a)))), q = vec4(b, sqrt(max(0.0, 1.0 - dot(b, b)))); p = normalize(mix(p, dot(p, q) < 0.0 ? -q : q, k.z)); return p.w < 0.0 ? -p.xyz : p.xyz;
}
void lies(vec3 k, out vec4 h[11]) {
    float w[44]; for (int i = 0; i < 44; i++) w[i] = i < 3 || i > 26 && i < 40 ? lesen(WegSampler, k, i) : 0.0;
    for (int i = 3; i < 43; i += 3) if (i < 27 || i == 40) { vec3 d = drehung(k, i); w[i] = d.x; w[i + 1] = d.y; w[i + 2] = d.z; if (i == 24) i = 37; }
    for (int i = 0; i < 11; i++) h[i] = vec4(w[i * 4], w[i * 4 + 1], w[i * 4 + 2], w[i * 4 + 3]);
}
vec3 dreh(vec3 k, vec3 v) { vec4 q = vec4(k, sqrt(max(0.0, 1.0 - dot(k, k)))); return v + 2.0 * cross(q.xyz, cross(q.xyz, v) + q.w * v); }
// Mitte jedes Koerperteils in der Kamera, wie in p_figur.fsh
void mitten(vec4 h[11], out vec3 m[9]) {
    vec3 w = h[0].xyz * 400.0, r = vec3(h[0].w, h[1].xy), b = vec3(h[1].zw, h[2].x); vec4 l = vec4(h[7].zw, h[8].xy) * 2.0;
    m[0] = w + dreh(b, vec3(0.0, 6.0, 0.0)); m[1] = w + dreh(b, vec3(0.0, 12.0, 0.0)) + dreh(h[2].yzw, vec3(0.0, 4.5, 0.0)); m[2] = w + dreh(b, vec3(-5.0, 10.0, 0.0)) + dreh(h[3].xyz, vec3(-0.5, -4.0 * l.z, 0.0)); m[3] = w + dreh(b, vec3(5.0, 10.0, 0.0)) + dreh(vec3(h[3].w, h[4].xy), vec3(0.5, -4.0 * l.w, 0.0));
    m[4] = w + dreh(r, vec3(-2.0, 0.0, 0.0)) + dreh(vec3(h[4].zw, h[5].x), vec3(0.0, -6.0 * l.x, 0.0)); m[5] = w + dreh(r, vec3(2.0, 0.0, 0.0)) + dreh(h[5].yzw, vec3(0.0, -6.0 * l.y, 0.0)); m[6] = vec3(h[6].w, h[7].xy) * 400.0; m[7] = m[6]; m[8] = h[9].yzw * 400.0;
}
// Halbmesser einer Kugel im Bild, auch weit aussen im Weitwinkel
float weite(vec3 c, float r) { float d = length(c), sa = min(r / d, 0.99), ca = sqrt(1.0 - sa * sa), ct = -c.z / d, st = sqrt(max(0.0, 1.0 - ct * ct)), n = ct * ca - st * sa; return n < 0.12 ? 9.0 : 0.8 * sa / (ct * n) + 0.011; }
// Nie durch einen Ausdruck mit Minus teilen: Manche Grafiktreiber verlieren es, dann sitzt alles gespiegelt
// die Haltung wird einmal je Bild gelesen, nicht je Bildpunkt
void main() {
    vec2 p = fullscreen_triangle_position(); gl_Position = vec4(p, 0.0, 1.0); texCoord = p * 0.5 + 0.5;
    float t = vorher(StandSampler, 0), da = vorher(StandSampler, 4), vor = 0.0085; vec3 a = spalte(t, da), b = spalte(max(t - vor, 0.0), da < 0.0 ? da : max(da - vor, 0.0));
    float aus = aussen(OutSize, t); Feld = lesen4(WegSampler, a, 60) * 2.0 + vec4(aus, 0.0, aus, 0.0);
    vec2 grund = vec2(lesen(WegSampler, a, 64), lesen(WegSampler, a, 65)) * 2.0 + aus; if (da > BLICK || t < 0.0) { Feld = vec4(9.0, 9.0, -9.0, -9.0); grund = vec2(9.0, -9.0); }
    Rest = uvec4(floatBitsToUint(grund.x), floatBitsToUint(grund.y), packe(lesen4(WegSampler, a, 66)), packe(lesen4(WegSampler, a, 70)));
    vec4 h[11], g[11]; lies(a, h); lies(b, g); { float d = -aus * h[0].z / 0.8; h[0].x += d; h[6].w += d; g[0].x += d; g[6].w += d; } if (t >= wert(WegSampler, 3, 59) * 4.0) h[9].x = 0.0; // ab dem Loslassen zeichnet p_wurf.fsh die Perle
    vec3 m[9], n[9]; mitten(h, m); mitten(g, n); float r[9] = float[9](7.7, 10.0, 6.8 * max(h[8].x * 2.0, 1.0), 6.8 * max(h[8].y * 2.0, 1.0), 6.8 * max(h[7].z * 2.0, 1.0), 6.8 * max(h[7].w * 2.0, 1.0), 10.6, 0.0, h[9].x * 14.5); uint u[9];
    for (int i = 0; i < 9; i++) { vec3 c = (m[i] + n[i]) * 0.5; float e = r[i] + length(m[i] - n[i]) * 0.5; vec3 k = r[i] < 0.01 ? vec3(0.0) : c.z > -e - 1.5 ? vec3(0.0, 0.0, 9.0) : vec3(c.xy * (-0.8 / c.z), weite(c, e)); uvec3 z = uvec3(clamp(vec3(k.xy / 3.2 + 0.5, k.z / 3.2), 0.0, 1.0) * 1023.0 + 0.5); u[i] = z.x | z.y << 10u | z.z << 20u; }
    for (int i = 0; i < 11; i++) { Jetzt[i] = h[i]; Davor[i] = g[i]; } for (int i = 0; i < 3; i++) Kreis[i] = uvec3(u[i * 3], u[i * 3 + 1], u[i * 3 + 2]);
    // Mitte des Okulars im Bild; je naeher, desto weniger verkleinert, am Ende deckt sich der Blick genau mit dem Bildschirm
    vec3 o = vec3(h[6].w, h[7].xy) * 400.0 + dreh(h[6].xyz, vec3(0.0, 0.0, -3.5 - 5.2 * h[8].z)); Glas = vec4(o.xy / max(-o.z, 0.5) * 0.8, lesen(WegSampler, a, 49) * 4.0, da < 0.0 ? 0.0 : lesen(WegSampler, a, 51));
}
