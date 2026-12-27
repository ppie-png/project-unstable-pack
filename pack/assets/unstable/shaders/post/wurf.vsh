#version 330
#extension GL_ARB_separate_shader_objects : require
#include <minecraft:fullscreen_triangle.glsl>
#include <unstable:uhr.glsl>
#include <unstable:weg.glsl>
uniform sampler2D StandSampler; uniform sampler2D WegSampler;
layout(location = 0) out vec2 texCoord;
layout(location = 1) flat out vec4 Kamera;
layout(location = 2) flat out vec4 Zeit;
layout(location = 3) flat out vec4 Perle;
layout(location = 4) flat out vec4 PerleVor;
layout(location = 5) flat out vec4 Dreh;
layout(location = 6) flat out vec4 Feld;
layout(location = 7) flat out vec4 Staub[16];
layout(location = 23) flat out vec4 StaubFeld;
layout(location = 24) flat out vec4 Sturz;
layout(location = 25) flat out vec4 Rest;
layout(location = 26) flat out vec4 Stoss;
layout(location = 27) flat out vec4 StossTempo;
const float KNALL = 0.085;
vec4 mal(vec4 a, vec4 b) { return vec4(a.w * b.xyz + b.w * a.xyz + cross(a.xyz, b.xyz), a.w * b.w - dot(a.xyz, b.xyz)); }
vec4 um(vec3 achse, float w) { return vec4(normalize(achse) * sin(w * 0.5), cos(w * 0.5)); }
// Nie durch einen Ausdruck mit Minus teilen: Manche Grafiktreiber verlieren es, dann sitzt alles gespiegelt
// Flugbahn: erst schnell aus der Hand, dann Zeitlupe, beim Treffer ins Gesicht
vec4 perle(float t, float da, vec3 los, float ab) {
    float u = t - ab; if (u < 0.0) return vec4(0.0); float s = 0.36 * (1.0 - exp(-u / 0.020)) + 0.64 * (1.0 - pow(1.0 - clamp(u / 0.86, 0.0, 1.0), 1.5)), q = 1.0 - exp(-u / 0.055);
    vec3 h = vec3(0.35, 0.10 + 0.12 * sin(t * 2.6), -12.4 + 1.0 * (1.0 - exp(-max(u - 0.7, 0.0) * 0.8))); float z = mix(los.z, h.z, s); vec2 b = mix(los.xy * (-1.0 / los.z), h.xy * (-1.0 / h.z), q) + vec2(0.0, 1.0 * q * (1.0 - q)); vec3 p = vec3(b * -z, z);
    if (da >= 0.0) { float x = clamp(da / KNALL, 0.0, 1.0); p = mix(p, vec3(0.0, 0.0, -5.4), x * x * (0.35 + 0.65 * x)); }
    return vec4(p, 9.0);
}
// Aufprall: ein harter Schlag nach unten, dann klingt das Zittern in einer halben Sekunde aus (Neigung, Gier, Rollen in Bogenmass)
vec3 beben(float s) {
    if (s <= 0.0) return vec3(0.0);
    return vec3(0.036 * exp(-s / 0.12) * cos(s * 53.0) + 0.012 * exp(-s / 0.15) * sin(s * 118.0 + 0.7), 0.028 * exp(-s / 0.15) * sin(s * 66.0 + 0.9) + 0.008 * exp(-s / 0.17) * sin(s * 139.0 + 2.1), 0.044 * exp(-s / 0.16) * sin(s * 41.0 + 0.5));
}
void main() {
    vec2 p = fullscreen_triangle_position(); gl_Position = vec4(p, 0.0, 1.0); texCoord = p * 0.5 + 0.5;
    float t = vorher(StandSampler, 0), da = vorher(StandSampler, 4); vec3 k = spalte(t);
    Kamera = lesen4(WegSampler, k, 44); Feld = lesen4(WegSampler, k, 60) * 2.0 + vec4(-0.02, -0.02, 0.02, 0.02); vec2 g = vec2(lesen(WegSampler, k, 64), lesen(WegSampler, k, 65)) * 2.0; if (g.x < g.y) Feld = vec4(min(Feld.x, g.x), -0.6, max(Feld.z, g.y), Feld.w); // der Schatten am Boden ragt weiter
    Zeit = vec4(lesen(WegSampler, k, 48), 0.0, t, da);
    // Kamerafahrt in den Spawn. Sturz = Hoehe der Augen, Tempo in Blickrichtung, Neigung, Drehung je Sekunde; Zeit.y = Tempo nach unten im Bild
    { float b = bahn(StandSampler), u = b < 0.0 ? max(da, 0.0) : b, p0 = anteil(); vec3 e = fahrt(WegSampler, u), v = (fahrt(WegSampler, u + 0.012) - fahrt(WegSampler, u - 0.012)) / 0.024; Sturz = vec4(1.0, 0.0, 0.0, 0.0); Rest = vec4(0.0);
    if (da >= 0.0) { float sn = sin(e.y), cs = cos(e.y); Sturz = vec4(e.x + 1.62, v.z * cs - v.x * sn, e.y, v.y); Zeit.y = -v.x * cs - v.z * sn; Rest.w = smoothstep(0.4, 6.0, -v.y);
        // Zwischen zwei Ticks gleitet der Client auf einer Geraden: Rest = was zur weichen Kurve fehlt (nach vorn, nach unten, Drehung), dahinter die Staerke des Wuschs
        if (b >= 0.0) { vec3 r = e - mix(fahrt(WegSampler, u - p0 * 0.05), fahrt(WegSampler, u + (1.0 - p0) * 0.05), p0); Rest.xyz = vec3(r.z * cs - r.x * sn, -r.x * cs - r.z * sn, r.y); } } }
    { float b = bahn(StandSampler), s = da < 0.0 ? 0.0 : (b < 0.0 ? da : b) - AUFPRALL; vec3 j = beben(s); Stoss = vec4(j, s); StossTempo = vec4((beben(s + 0.004) - beben(s - 0.004)) / 0.008, 0.0); if (s <= 0.004) StossTempo = vec4(0.0); }
    vec3 los = vec3(wert(WegSampler, 0, 59), wert(WegSampler, 1, 59), wert(WegSampler, 2, 59)) * 400.0; float ab = wert(WegSampler, 3, 59) * 4.0, u = max(t - ab, 0.0);
    Perle = perle(t, da, los, ab); PerleVor = perle(max(t - 0.0085, ab), da < 0.0 ? da : max(da - 0.0085, 0.0), los, ab);
    float ruhig = da < 0.0 ? 1.0 : 1.0 - clamp(da / KNALL * 1.15, 0.0, 1.0), w = 5.6 * (1.0 - exp(-u * 5.0)) + u * 0.9; w -= 6.28319 * floor(w / 6.28319 + 0.5);
    Dreh = mal(um(vec3(0.25, 1.0, 0.0), (0.50 * sin(u * 2.1 + 0.3) - 0.80 * exp(-u * 4.5)) * ruhig), um(vec3(0.0, 0.0, 1.0), w * ruhig));
    // Staub: 16 Teilchen, jedes mit bis zu vier Einsaetzen
    vec4 sf = vec4(9.0, 9.0, -9.0, -9.0); for (int i = 0; i < 16; i++) { vec4 st = vec4(0.0); for (int j = 0; j < 4; j++) { int x = i + 16 * j; float a = wert(WegSampler, x, 52) * 4.0, l = wert(WegSampler, x, 53), v = t - a; if (l > 0.0 && v >= 0.0 && v < l) { bool funke = wert(WegSampler, x, 50) > 0.5; float g = wert(WegSampler, x, 58) * 0.1 * (1.0 - v / l * v / l); st = vec4(wert(WegSampler, x, 54) * 2.0 + wert(WegSampler, x, 56) * 2.0 * (v - v * v * 0.8), wert(WegSampler, x, 55) + wert(WegSampler, x, 57) * 2.0 * v - (funke ? 0.12 : 1.5) * v * v, g, float(x) + (funke ? 100.0 : 0.0)); } } Staub[i] = st; if (st.z > 0.0) sf = vec4(min(sf.xy, st.xy - st.z), max(sf.zw, st.xy + st.z)); }
    StaubFeld = da < 0.0 ? sf : vec4(9.0, 9.0, -9.0, -9.0); if (da > 0.2) Feld = vec4(9.0, 9.0, -9.0, -9.0);
}
