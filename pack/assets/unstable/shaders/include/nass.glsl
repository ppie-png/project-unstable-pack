// Erst Erdkruemel um Spokes Loch, spaeter Wasser in Kloetzchen: 48 Tropfen und 14 Splitter der Perle, alles von der Kamera aus gesehen (rechts, oben, nach hinten), in Texeln
const int TROPFEN = 62;
float hz(int i, float n) { return fract(sin(float(i) * 12.9898 + n * 78.233) * 43758.5453); }
vec4 um4(vec3 a, float w) { return vec4(normalize(a) * sin(w * 0.5), cos(w * 0.5)); }
// Nahe Tropfen bleiben klein, sonst verdeckt einer das Bild
float fein(float r, vec3 m) { return min(r, max(-m.z, 0.0) * 0.034); }
// Mitte, halbe Kante (0 = nicht da) und Drehung. s = Sekunden seit "da", t seit dem Anfang. mund = Oeffnung des Eimers beim Auskippen
void tropfen(int i, float t, float s, vec3 mund, float phi, out vec3 m, out float r, out vec4 q) {
    float a = hz(i, 1.0), b = hz(i, 2.0), c = hz(i, 3.0), e = hz(i, 4.0), g = (0.55 + 0.9 * e * e), w = 6.2832 * a; m = vec3(0.0); r = 0.0; q = um4(vec3(a - 0.5, b - 0.5, c - 0.45), w + (t + max(s, 0.0) * 1.5) * (3.0 + 7.0 * b) * (c > 0.5 ? 1.0 : -1.0));
    if (t < 1.7) { // die Luke geht einen Spalt auf, dann schlaegt sie hinten an und schuettelt den Dreck ab
        bool weg = i > 17; float t0 = weg ? 0.815 + 0.03 * b : i > 11 ? 0.50 + 0.05 * b : 0.02 + 0.06 * b, u = t - t0, v = a * 2.0 - 1.0, L = 0.40 + 0.35 * e; if (i > 43 || u < 0.0 || u > L) return; vec3 p = weg ? vec3(sign(v) * (4.5 + 6.0 * abs(v)), -G + 8.0 + 11.0 * e, -44.5 + 4.0 * c) : vec3(v * 10.0, -G + 1.2, -27.8 - 2.0 * c), d = weg ? vec3(v * 36.0, 12.0 + 58.0 * hz(i, 6.0), 20.0 + 45.0 * b) : vec3(v * 16.0, 26.0 + 42.0 * e, 4.0 + 20.0 * b);
        p += d * u; p.y -= 273.0 * u * u; float k = (0.20 + 0.42 * hz(i, 5.0)) * (1.0 - smoothstep(0.7, 1.0, u / L)); p.y = max(p.y, -G + k); m = um(p, phi); r = k; return; }
    if (i > 47) { // Splitter der Perle
        float u = s - PLATSCH; if (u < 0.0 || u > 0.55) return; vec3 d = normalize(vec3(a - 0.5, b - 0.5, (c - 0.5) * 0.7)); float x = 1.0 - exp(-u / 0.10); m = vec3(-4.2, 2.0, -15.5) + d * (3.0 + 13.0 * e) * x + vec3(0.0, 0.0, -14.0 * u); r = (0.42 + 0.5 * hz(i, 5.0)) * (1.0 - smoothstep(0.28, 0.55, u)); return; }
    if (s < PLATSCH) { // aus dem Eimer hinter dir her
        float u = t - 2.50 - 0.018 * float(i); if (i > 21 || u < 0.0) return; float x = clamp(u / 0.60, 0.0, 1.0); x = 1.0 - (1.0 - x) * (1.0 - x); vec3 z = vec3(3.5 + 11.0 * a, -6.0 + 13.0 * b, -(19.0 + 20.0 * c)); m = mix(mund, z, x) + vec3(0.0, 30.0 * x * (1.0 - x), 0.0) + vec3(sin(t * 5.0 + w), cos(t * 4.3 + w * 2.0), sin(t * 3.7 + w * 3.0)) * 0.7 * x; r = g * 0.85 * smoothstep(0.0, 0.10, u); r = fein(r, m); return; }
    if (s < 0.50 && i < 26) { // Krone vom Platscher, an den Waenden hoch
        float u = s - PLATSCH, x = 1.0 - exp(-u / 0.13), R = mix(8.0, 15.0, sqrt(b)); vec2 d = vec2(cos(w), sin(w)); d /= pow(max(abs(d.x), abs(d.y)), 0.6); m = vec3(d * R, -(8.0 + 6.0 * c) - (18.0 + 62.0 * e) * x); r = g * 1.25 * (1.0 - smoothstep(0.24, 0.40, u)); r = fein(r, m); return; }
    if (s < AUS + 0.02) { // im Strahl: Du schiesst an ihnen vorbei
        float an = i < 26 ? smoothstep(0.46, 0.58, s) : smoothstep(PLATSCH + 0.05, PLATSCH + 0.2, s), R = mix(7.5, 15.6, sqrt(b)), L = 150.0, x = mod(c * L + (9.0 - fahrtwert(s, 77) * 50.0) * BL * (0.62 + 0.33 * e) + s * 10.0, L); vec2 d = vec2(cos(w + s * (b - 0.5) * 2.0), sin(w + s * (b - 0.5) * 2.0)); d /= pow(max(abs(d.x), abs(d.y)), 0.6); m = vec3(d * R, x - L); r = g * (0.55 + 0.5 * a) * an * step(-m.z, fahrtwert(s, 77) * 50.0 * BL + 12.0) * smoothstep(-4.0, -9.0, m.z); r = fein(r, m); return; }
    float u = s - AUS, f = s - AUFPRALL;
    if (f < 0.0 || i < 16) { // in der Luft: Die Tropfen haengen mit dir ueber dem Hof
        if (i > 41) return; vec2 d = vec2((a - 0.5) * 2.0, (b - 0.5) * 2.0); d += sign(d) * vec2(0.24, 0.20); float z = 24.0 + 52.0 * c, x = 1.0 - exp(-u / 0.10); m = vec3(d * vec2(0.86, 0.56) * z * (0.35 + 0.65 * x) + vec2(0.0, 5.0 * (1.0 - x)), -z * (0.55 + 0.45 * x)); m.xy += vec2(sin(u * 2.0 + w), cos(u * 2.6 + w)) * 0.8; if (f >= 0.0) m.y -= 175.0 * f + 273.0 * f * f; r = g * 0.95 * smoothstep(0.0, 0.05, u) * (1.0 - smoothstep(0.16, 0.30, f)); r = fein(r, m); return; }
    if (f < 0.75) { float x = i % 2 == 0 ? 1.0 : -1.0, z = 22.0 + 26.0 * b; m = vec3(x * z * (0.42 + 0.42 * a), -26.8, -z) + vec3(x * (14.0 + 50.0 * c) * f, (62.0 + 105.0 * e) * f - 273.0 * f * f, (b - 0.5) * 30.0 * f); r = m.y < -27.6 ? 0.0 : g * (1.0 - smoothstep(0.35, 0.75, f)); }
}
