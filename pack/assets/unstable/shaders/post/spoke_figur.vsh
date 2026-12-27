#version 330
#extension GL_ARB_separate_shader_objects : require
#include <minecraft:fullscreen_triangle.glsl>
#include <unstable:uhr.glsl>
layout(std140) uniform SamplerInfo { vec2 OutSize; vec2 InSize; };
uniform sampler2D StandSampler; uniform sampler2D WegSampler;
#include <unstable:spoke.glsl>
layout(location = 0) flat out vec4 Kamera;
layout(location = 1) flat out vec4 Blick;
layout(location = 2) flat out vec4 Jetzt[11];
layout(location = 13) flat out vec4 Davor[11];
layout(location = 24) flat out uvec3 Kreis[3];
layout(location = 27) flat out vec4 Miene;
layout(location = 28) flat out vec4 Boden;
// Drehungen stehen als halbe Quaternionen da: erst vorzeichenrichtig ergaenzen, dann mischen
vec3 drehung(vec3 k, int y) {
    vec3 a = vec3(wert(WegSampler, int(k.x), y), wert(WegSampler, int(k.x), y + 1), wert(WegSampler, int(k.x), y + 2)), b = vec3(wert(WegSampler, int(k.y), y), wert(WegSampler, int(k.y), y + 1), wert(WegSampler, int(k.y), y + 2));
    vec4 p = vec4(a, sqrt(max(0.0, 1.0 - dot(a, a)))), q = vec4(b, sqrt(max(0.0, 1.0 - dot(b, b)))); p = normalize(mix(p, dot(p, q) < 0.0 ? -q : q, k.z)); return p.w < 0.0 ? -p.xyz : p.xyz;
}
// Eimer, Deckel, Perle und Lachs: Hoehe -400 heisst nicht da. Dazwischen gibt es nichts, sonst zieht einer beim Auftauchen eine Schliere durchs Bild
const int DA[4] = int[4](21, 28, 34, 40);
void lies(vec3 k, out vec4 h[11]) {
    float w[44]; for (int i = 0; i < 44; i++) w[i] = lesen(WegSampler, k, i);
    for (int j = 0; j < 8; j++) { int i = j < 4 ? 3 + 3 * j : j == 4 ? 17 : j == 5 ? 24 : j == 6 ? 30 : 36; vec3 d = drehung(k, i); w[i] = d.x; w[i + 1] = d.y; w[i + 2] = d.z; }
    for (int j = 0; j < 4; j++) { int i = DA[j]; if (min(wert(WegSampler, int(k.x), i), wert(WegSampler, int(k.y), i)) < -0.97) w[i] = -1.0; }
    float voll = wert(WegSampler, int(k.x), 23), leer = wert(WegSampler, int(k.y), 23); if (voll * leer < 0.0) w[23] = k.z < 0.5 ? voll : leer; // negativ = leerer Eimer. Dazwischen waere er winzig
    for (int i = 0; i < 11; i++) h[i] = vec4(w[i * 4], w[i * 4 + 1], w[i * 4 + 2], w[i * 4 + 3]);
}
vec3 dreh(vec3 k, vec3 v) { vec4 q = vec4(k, sqrt(max(0.0, 1.0 - dot(k, k)))); return v + 2.0 * cross(q.xyz, cross(q.xyz, v) + q.w * v); }
// Beim Warten im Fall bleiben Spoke, sein Eimer und der Deckel zurueck
void zurueck(inout vec4 h[11], float weit, bool da) { vec3 d = (da ? vec3(0.0, 0.0, -weit) : vec3(0.0, weit, 0.0)) / 400.0; h[0].xyz += d; h[5].xyz += d; h[6].w += d.x; h[7].xy += d.yz; }
// Mitte jedes Teils von der Kamera aus, wie in s_figur.fsh: 0 Brust, 1 Kopf, 2 Arm R, 3 Arm L, 4 Eimer, 5 Deckel, 6 Perle, 7 Lachs, 8 Beine
void mitten(vec4 h[11], out vec3 m[9]) {
    vec3 w = h[0].xyz * 400.0, b = vec3(h[0].w, h[1].xy);
    m[0] = w + dreh(b, vec3(0.0, 6.0, 0.0)); m[1] = w + dreh(b, vec3(0.0, 12.0, 0.0)) + dreh(vec3(h[1].zw, h[2].x), vec3(0.0, 4.2, 0.0)); m[2] = w + dreh(b, vec3(-5.0, 10.0, 0.0)) + dreh(h[2].yzw, vec3(-0.5, -8.0 * h[3].w, 0.0)); m[3] = w + dreh(b, vec3(5.0, 10.0, 0.0)) + dreh(h[3].xyz, vec3(0.5, -8.0 * h[4].x, 0.0));
    m[4] = h[5].xyz * 400.0; m[5] = vec3(h[6].w, h[7].xy) * 400.0; m[6] = vec3(h[8].yzw) * 400.0; m[7] = vec3(h[9].w, h[10].xy) * 400.0; m[8] = w - vec3(0.0, 6.0, 0.0);
}
// Halbmesser einer Kugel im Bild, auch weit aussen im Weitwinkel
float weite(vec3 c, float r) { float d = length(c), sa = min(r / d, 0.99), ca = sqrt(1.0 - sa * sa), ct = -c.z / d, st = sqrt(max(0.0, 1.0 - ct * ct)), n = ct * ca - st * sa; return n < 0.12 ? 9.0 : F * sa / (ct * n) + 0.011; }
// Nie durch einen Ausdruck mit Minus teilen: Manche Grafiktreiber verlieren es, dann sitzt alles gespiegelt
// die Haltung wird einmal je Bild gelesen, nicht je Bildpunkt
void main() {
    vec2 p = fullscreen_triangle_position(); gl_Position = vec4(p, 0.0, 1.0);
    float t = vorher(StandSampler, 0), s = zeige(StandSampler), vor = 0.0085, t0 = max(t - vor, 0.0), s0 = max(s - vor, 0.0), e = WARTE / BILDER, w0 = phi(StandSampler); bool da = s >= 0.0; vec3 a = spalte(t, s), b = spalte(t0, da ? s0 : s);
    vec4 h[11], g[11]; lies(a, h); lies(b, g); for (int j = 0; j < 4; j++) { int i = DA[j]; if (g[i / 4][i % 4] < -0.97) for (int k = i - 1; k < i + 2; k++) g[k / 4][k % 4] = h[k / 4][k % 4]; } zurueck(h, TEMPO * BL * max(t - e, 0.0), da); zurueck(g, TEMPO * BL * max(t0 - e, 0.0), da);
    Miene = lesen4(WegSampler, a, 53); Blick = da ? vec4(0.0) : vec4(neigung(t, w0), neigung(t0, w0), rollen(t), rollen(t0)); Boden = vec4(G - tiefe(t) * BL, G - tiefe(t0) * BL, da ? 1.0 : 0.0, w0);
    float ab = vorher(StandSampler, 5); Kamera = kamerabild(t, s, w0, ab >= 0.0 ? 1.0 - weich(ab / 0.45) : 1.0);
    vec3 m[9], n[9]; mitten(h, m); mitten(g, n); float r[9] = float[9](7.7, 8.4, 6.8 * max(h[3].w * 2.0, 1.0), 6.8 * max(h[4].x * 2.0, 1.0), 7.8, 15.6, 5.0, 13.6, 7.7); uint u[9];
    for (int i = 0; i < 9; i++) { vec3 c = roll(um((m[i] + n[i]) * 0.5, -Blick.x), -Blick.z); float d = r[i] + length(m[i] - n[i]) * 0.5 + length(c) * abs(Blick.x - Blick.y); bool fort = t < 0.0 || m[i].y < -390.0 || s > PLATSCH + 0.02 && i != 7; vec3 k = fort ? vec3(0.0) : c.z > -d - 1.5 ? vec3(0.0, 0.0, 9.0) : vec3(c.xy * (-F / c.z), weite(c, d)); uvec3 z = uvec3(clamp(vec3(k.xy / 3.2 + 0.5, k.z / 3.2), 0.0, 1.0) * 1023.0 + 0.5); u[i] = z.x | z.y << 10u | z.z << 20u; }
    for (int i = 0; i < 11; i++) { Jetzt[i] = h[i]; Davor[i] = g[i]; } for (int i = 0; i < 3; i++) Kreis[i] = uvec3(u[i * 3], u[i * 3 + 1], u[i * 3 + 2]);
}
