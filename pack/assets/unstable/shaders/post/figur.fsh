#version 330
#extension GL_ARB_separate_shader_objects : require
layout(std140) uniform SamplerInfo { vec2 OutSize; vec2 InSize; };
layout(location = 0) in vec2 texCoord;
layout(location = 1) flat in vec4 Feld;
layout(location = 2) flat in vec4 Jetzt[11];
layout(location = 13) flat in vec4 Davor[11];
layout(location = 24) flat in uvec3 Kreis[3];
layout(location = 27) flat in uvec4 Rest;
layout(location = 0) out vec4 fragColor;
uniform sampler2D HautSampler; uniform sampler2D FluegelSampler; uniform sampler2D PerleSampler; uniform sampler2D SanftSampler;
layout(std140) uniform Figur { float Strahlen; float Boden; };
// Minecraft-Figur aus Quadern, per Strahl getroffen. Einheit: Texel des Skins. Kamera im Ursprung, Blick nach -Z
const float F = 0.8;
vec3 dreh(vec4 q, vec3 v) { return v + 2.0 * cross(q.xyz, cross(q.xyz, v) + q.w * v); }
vec4 mal(vec4 a, vec4 b) { return vec4(a.w * b.xyz + b.w * a.xyz + cross(a.xyz, b.xyz), a.w * b.w - dot(a.xyz, b.xyz)); }
vec4 voll(vec3 v) { return vec4(v, sqrt(max(0.0, 1.0 - dot(v, v)))); }
vec4 misch(vec3 a, vec3 b, float k) { vec4 p = voll(a); if (k == 0.0) return p; vec4 q = voll(b); return normalize(mix(p, dot(p, q) < 0.0 ? -q : q, k)); }
float bT; vec3 bN, bC, bO; vec4 bQ; float bFl, bKante; int bI, maske;
// Teile: 0 Brust, 1 Kopf, 2 Arm R, 3 Arm L, 4 Bein R, 5 Bein L, 6 Fluegel R, 7 Fluegel L, 8 Perle
void quat(int i, out vec3 a, out vec3 b) {
    if (i == 0) { a = vec3(Jetzt[1].zw, Jetzt[2].x); b = vec3(Davor[1].zw, Davor[2].x); } else if (i == 1) { a = Jetzt[2].yzw; b = Davor[2].yzw; } else if (i == 2) { a = Jetzt[3].xyz; b = Davor[3].xyz; } else if (i == 3) { a = vec3(Jetzt[3].w, Jetzt[4].xy); b = vec3(Davor[3].w, Davor[4].xy); }
    else if (i == 4) { a = vec3(Jetzt[4].zw, Jetzt[5].x); b = vec3(Davor[4].zw, Davor[5].x); } else if (i == 5) { a = Jetzt[5].yzw; b = Davor[5].yzw; } else if (i == 6) { a = Jetzt[6].xyz; b = Davor[6].xyz; } else if (i == 7) { a = vec3(Jetzt[6].w, Jetzt[7].xy); b = vec3(Davor[6].w, Davor[7].xy); } else { a = Jetzt[10].xyz; b = Davor[10].xyz; }
}
// Gelenk, Drehung und Laenge eines Teils zur Zeit k der Belichtung
void teil(int i, float k, out vec3 o, out vec4 q, out float l) {
    vec3 a, b; quat(i, a, b); q = misch(a, b, k); l = i == 2 ? Jetzt[8].x * 2.0 : i == 3 ? Jetzt[8].y * 2.0 : i == 4 ? Jetzt[7].z * 2.0 : i == 5 ? Jetzt[7].w * 2.0 : 1.0; o = mix(Jetzt[0].xyz, Davor[0].xyz, k) * 400.0; if (i == 0) return; if (i == 8) { o = mix(Jetzt[9].yzw, Davor[9].yzw, k) * 400.0; return; }
    vec4 r = i == 4 || i == 5 ? misch(vec3(Jetzt[0].w, Jetzt[1].xy), vec3(Davor[0].w, Davor[1].xy), k) : misch(vec3(Jetzt[1].zw, Jetzt[2].x), vec3(Davor[1].zw, Davor[2].x), k); float s = (i & 1) == 0 ? -1.0 : 1.0;
    o += dreh(r, i == 1 ? vec3(0.0, 12.0, 0.0) : i < 4 ? vec3(5.0 * s, 10.0, 0.0) : i < 6 ? vec3(2.0 * s, 0.0, 0.0) : vec3(4.2 * s, 11.6, -2.3));
}
void form(int i, out vec3 a, out vec3 g) { a = i == 0 ? vec3(-4.0, 0.0, -2.0) : i == 1 ? vec3(-4.0, 0.0, -4.0) : i == 2 ? vec3(-3.0, -10.0, -2.0) : i == 3 ? vec3(-1.0, -10.0, -2.0) : vec3(-2.0, -12.0, -2.0); g = i == 0 ? vec3(8.0, 12.0, 4.0) : i == 1 ? vec3(8.0) : vec3(4.0, 12.0, 4.0); }
vec4 hautfarbe(ivec2 o, ivec3 g, vec3 r, vec3 n) {
    ivec3 i = ivec3(clamp(r, vec3(0.0), vec3(g) - 0.001)); int y = g.z + g.y - 1 - i.y; ivec2 u;
    if (n.z > 0.5) u = ivec2(g.z + i.x, y); else if (n.z < -0.5) u = ivec2(2 * g.z + 2 * g.x - 1 - i.x, y); else if (n.x < -0.5) u = ivec2(i.z, y);
    else if (n.x > 0.5) u = ivec2(2 * g.z + g.x - 1 - i.z, y); else if (n.y > 0.5) u = ivec2(g.z + i.x, i.z); else u = ivec2(g.z + g.x + i.x, i.z);
    return texelFetch(HautSampler, o + u, 0);
}
// Kante weich brechen, damit sie Licht faengt
vec3 kante(vec3 p, vec3 a, vec3 b, vec3 n, float r) { vec3 u = 1.0 - smoothstep(0.0, r, p - a), v = 1.0 - smoothstep(0.0, r, b - p); return normalize(n + (v - u) * (1.0 - abs(n)) * 0.75); }
// Krone und andere Pixel der zweiten Hautschicht als echte kleine Kloetzchen um den Kopf
bool huelle(vec3 o, vec3 d, vec3 inv, vec4 q) {
    const float dick = 0.62; const vec3 a = vec3(-4.0, 0.0, -4.0), g = vec3(8.0); vec3 u = (a - dick - o) * inv, v = (a + g + dick - o) * inv, lo = min(u, v), hi = max(u, v); float t = max(max(max(lo.x, lo.y), lo.z), 0.0), t1 = min(min(hi.x, hi.y), hi.z); if (t1 <= t || t > bT) return false; vec3 n = -sign(d) * step(lo.yzx, lo.xyz) * step(lo.zxy, lo.xyz);
    for (int i = 0; i < 14; i++) { vec3 r = o + d * (t + 1e-4) - a, aus = max(-r, r - g); float m = max(aus.x, max(aus.y, aus.z)); if (m <= 0.0 || t >= t1 || t > bT) return false;
        vec3 seite = sign(r - g * 0.5) * step(vec3(m), aus); if (abs(seite.x) + abs(seite.y) + abs(seite.z) > 1.5) seite = abs(seite.z) > 0.5 ? vec3(0.0, 0.0, seite.z) : vec3(seite.x, 0.0, 0.0);
        vec4 c = hautfarbe(ivec2(32, 0), ivec3(8), r, seite); if (c.a > 0.5) { bT = t; bN = dreh(q, n); bC = c.rgb; bFl = 0.0; bKante = 0.0; return true; }
        vec3 vorn = step(vec3(0.0), d), w = mix(ceil(r - 1e-4) - 1.0, floor(r + 1e-4) + 1.0, vorn); w = mix(w, vec3(0.0), step(r, vec3(0.0)) * vorn); w = mix(w, g, step(g, r) * (1.0 - vorn)); w = clamp(w, vec3(-dick), g + dick);
        vec3 tt = (a + w - o) * inv; tt = mix(tt, vec3(1e9), step(tt, vec3(t + 1e-5))); float tn = min(tt.x, min(tt.y, tt.z)); if (tn > 1e8) return false; n = -sign(d) * step(tt, vec3(tn)); t = tn; }
    return false;
}
// Gesicht: Brauen als kleine Quader (Hoehe, Neigung je Seite), Lider, Mundoeffnung und Mundwinkel. x nach seiner Linken
vec4 Braue, Miene, Neigung;
vec4 packaus(uint u) { return vec4(uvec4(u, u >> 8u, u >> 16u, u >> 24u) & 255u) / 127.5 - 1.0; }
bool braue(vec3 o, vec3 d, float tmax, out float t, out vec3 n) {
    vec2 e = o.xy + d.xy * ((4.2 - o.z) / d.z); if (abs(e.x) > 4.6 || abs(e.y - 5.0) > 1.9) return false; const vec3 h = vec3(1.2, 0.42, 0.22); float s = e.x < 0.0 ? -1.0 : 1.0; vec2 w = s < 0.0 ? Neigung.xy : Neigung.zw; mat2 m = mat2(w.x, -w.y, w.y, w.x);
    o -= vec3(2.5 * s, 5.0 + (s < 0.0 ? Braue.x : Braue.z), 4.13); o.xy = m * o.xy; d.xy = m * d.xy; d += vec3(equal(d, vec3(0.0))) * 1e-6;
    vec3 inv = 1.0 / d, u = (-h - o) * inv, v = (h - o) * inv, lo = min(u, v), hi = max(u, v); t = max(max(lo.x, lo.y), lo.z); if (min(min(hi.x, hi.y), hi.z) < max(t, 0.0) || t <= 0.0 || t > tmax) return false;
    n = kante(o + d * t, -h, h, -sign(d) * step(lo.yzx, lo.xyz) * step(lo.zxy, lo.xyz), 0.24); n.xy = n.xy * m; return true;
}
vec3 gesicht(vec2 r, vec3 c) {
    float x = abs(r.x - 4.0), lid = r.x < 4.0 ? Miene.x : Miene.y; vec3 haut = texelFetch(HautSampler, ivec2(11, 11), 0).rgb, mund = texelFetch(HautSampler, ivec2(10, 14), 0).rgb;
    if (x > 3.0 && r.y > 3.0 && r.y < 4.0) return abs(r.y - 3.22 - 0.28 * lid) < 0.5 * max(lid, 0.18) ? c : haut;
    if (x < 1.0 && r.y > 2.0 && r.y < 2.0 + Miene.z || r.x > 5.0 && r.x < 6.0 && r.y >= 3.0 && r.y < 3.0 + Miene.w) return mund;
    return c;
}
// flache Textur, einen Texel dick. o, d in Texeln: x nach rechts, y nach unten, z durch die Dicke
bool scheibe(bool perle, vec3 o, vec3 d, ivec2 ab, ivec2 g, float tmax, out float t, out vec3 n, out vec4 c) {
    d += vec3(equal(d, vec3(0.0))) * 1e-6; vec3 inv = 1.0 / d, u = -o * inv, v = (vec3(g, 1.0) - o) * inv, lo = min(u, v), hi = max(u, v); t = max(max(max(lo.x, lo.y), lo.z), 0.0); float t1 = min(min(hi.x, hi.y), hi.z); if (t1 <= t || t > tmax) return false;
    n = -sign(d) * step(lo.yzx, lo.xyz) * step(lo.zxy, lo.xyz); vec2 st = step(vec2(0.0), d.xy), ds = abs(inv.xy); vec3 p = o + d * (t + 1e-4); vec2 i = floor(p.xy), tn = (i + st - o.xy) * inv.xy;
    for (int k = 0; k < 28; k++) { if (i.x >= 0.0 && i.y >= 0.0 && i.x < float(g.x) && i.y < float(g.y)) { c = perle ? texelFetch(PerleSampler, ivec2(i), 0) : texelFetch(FluegelSampler, ab + ivec2(i), 0); if (c.a > 0.5) return true; }
        if (tn.x < tn.y) { t = tn.x; tn.x += ds.x; i.x += sign(d.x); n = vec3(-sign(d.x), 0.0, 0.0); } else { t = tn.y; tn.y += ds.y; i.y += sign(d.y); n = vec3(0.0, -sign(d.y), 0.0); } if (t >= t1 || t > tmax) return false; }
    return false;
}
// alles, was der Strahl treffen kann. Fluegel haben zwei Haelften, damit die Spitze nachfedert
void triff(vec3 rd, float k) {
    bT = 1e5; bKante = 0.0; bFl = 0.0; bI = 0;
    for (int i = 0; i < 9; i++) { if ((maske >> i & 1) == 0) continue; vec3 ort; vec4 q; float l; teil(i, k, ort, q, l);
        if (i < 6) { vec4 z = vec4(-q.xyz, q.w); vec3 o = dreh(z, -ort), d = dreh(z, rd), a, g; o.y /= l; d.y /= l; d += vec3(equal(d, vec3(0.0))) * 1e-6; vec3 inv = 1.0 / d; form(i, a, g); if (i == 1) { if (huelle(o, d, inv, q)) { bI = 1; bO = ort; bQ = q; } { float t; vec3 n; if (braue(o, d, bT, t, n)) { bT = t; bN = dreh(q, n); bC = texelFetch(HautSampler, ivec2(0), 0).rgb; bFl = 0.0; bKante = 0.0; bI = 1; bO = ort; bQ = q; } } }
            vec3 u = (a - o) * inv, v = (a + g - o) * inv, lo = min(u, v), hi = max(u, v); float t0 = max(max(lo.x, lo.y), lo.z), t1 = min(min(hi.x, hi.y), hi.z); if (t1 < t0 || t0 <= 0.0 || t0 > bT) continue;
            vec3 n = lo.x == t0 ? vec3(-sign(d.x), 0.0, 0.0) : lo.y == t0 ? vec3(0.0, -sign(d.y), 0.0) : vec3(0.0, 0.0, -sign(d.z)), p = o + d * t0, kn = kante(p, a, a + g, n, 0.42); ivec2 uv = i == 0 ? ivec2(16, 16) : i == 1 ? ivec2(0) : i == 2 ? ivec2(40, 16) : i == 3 ? ivec2(32, 48) : i == 4 ? ivec2(0, 16) : ivec2(16, 48);
            bT = t0; bC = hautfarbe(uv, ivec3(g), p - a, n).rgb; if (i == 1 && n.z > 0.5) bC = gesicht((p - a).xy, bC); bKante = 1.0 - smoothstep(0.90, 0.995, dot(kn, n)); bN = dreh(q, kn); bFl = 0.0; bI = i; bO = ort; bQ = q;
        } else { bool perle = i == 8; float s = i == 6 ? -1.0 : 1.0, g = Jetzt[9].x * 20.0 / 16.0, kn = (i == 6 ? Jetzt[8].z : Jetzt[8].w) * 1.6; vec3 m = perle ? vec3(1.0, -1.0, 1.0) / g : vec3(-s, -1.0, 1.0) / 1.15, w = ort; vec4 h = q;
            for (int j = 0; j < (perle ? 1 : 2); j++) { vec4 z = vec4(-h.xyz, h.w); vec3 o = dreh(z, -w) * m + (perle ? vec3(8.0, 8.0, 0.5) : vec3(0.0, 0.0, 0.5)), d = dreh(z, rd) * m, n; float t; vec4 c; if (scheibe(perle, o, d, perle ? ivec2(0) : ivec2(0, 10 * j), perle ? ivec2(16) : ivec2(10), bT, t, n, c)) { bT = t; bC = c.rgb; bN = dreh(h, n * sign(m)); bFl = perle ? 2.0 : 1.0; bKante = 0.0; bI = i; bO = ort; bQ = q; } if (j == 0 && !perle) { w += dreh(h, vec3(0.0, -11.5, 0.0)); h = mal(h, vec4(sin(kn), 0.0, 0.0, cos(kn))); } } }
    }
}
// Mitten der Teile und Kugeln fuer die Abschattung, einmal je Bildpunkt und nur wenn getroffen
vec3 M0, M1, M2, M3, M4, M5, M6, M7, A0, A2, A3, A4, A5; bool bereit;
void mitten() {
    bereit = true; vec3 o; vec4 q; float l; teil(0, 0.0, o, q, l); A0 = dreh(q, vec3(0.0, 1.0, 0.0)); M0 = o + A0 * 6.0; teil(1, 0.0, o, q, l); M1 = o + dreh(q, vec3(0.0, 4.0, 0.0)); teil(2, 0.0, o, q, l); A2 = dreh(q, vec3(0.0, 2.5 * l, 0.0)); M2 = o + dreh(q, vec3(-1.0, -4.0 * l, 0.0)); teil(3, 0.0, o, q, l); A3 = dreh(q, vec3(0.0, 2.5 * l, 0.0)); M3 = o + dreh(q, vec3(1.0, -4.0 * l, 0.0));
    teil(4, 0.0, o, q, l); A4 = dreh(q, vec3(0.0, 2.5 * l, 0.0)); M4 = o - A4 * 2.4; teil(5, 0.0, o, q, l); A5 = dreh(q, vec3(0.0, 2.5 * l, 0.0)); M5 = o - A5 * 2.4; teil(6, 0.0, o, q, l); M6 = o + dreh(q, vec3(5.75, -11.5, 0.0)); teil(7, 0.0, o, q, l); M7 = o + dreh(q, vec3(-5.75, -11.5, 0.0));
}
int nah(vec3 c, float r2, vec3 p, vec3 l, int bit) { vec3 m = c - p; float w = dot(m, l), d = dot(m, m); return d - w * w > r2 || w < 0.0 && d > r2 ? 0 : bit; }
float schatten(vec3 p, vec3 l) {
    int m = nah(M0, 58.0, p, l, 1) | nah(M1, 66.0, p, l, 2) | nah(M2, 66.0, p, l, 4) | nah(M3, 50.0, p, l, 8) | nah(M4, 56.0, p, l, 16) | nah(M5, 56.0, p, l, 32) | nah(M6, 202.0, p, l, 64) | nah(M7, 202.0, p, l, 128);
    for (int i = 0; i < 8; i++) { if ((m >> i & 1) == 0) continue; vec3 ort; vec4 q; float la; teil(i, 0.0, ort, q, la); vec4 z = vec4(-q.xyz, q.w); vec3 o = dreh(z, p - ort), d = dreh(z, l); d += vec3(equal(d, vec3(0.0))) * 1e-6;
        if (i < 6) { vec3 a, g; form(i, a, g); o.y /= la; d.y /= la; vec3 inv = 1.0 / d, u = (a - o) * inv, v = (a + g - o) * inv, lo = min(u, v), hi = max(u, v); if (min(min(hi.x, hi.y), hi.z) > max(max(max(lo.x, lo.y), lo.z), 0.02)) return 0.0; float t; vec3 n; if (i == 1 && bI == 1 && braue(o, d, 1e5, t, n)) return 0.45; }
        else { vec3 k = vec3(i == 6 ? 1.0 : -1.0, -1.0, 1.0) / 1.15, n; float t; vec4 c; d *= k; if (scheibe(false, o * k + vec3(0.0, 0.0, 0.5) + d * 0.3, d, ivec2(0), ivec2(10, 20), 200.0, t, n, c)) return 0.25; } }
    return 1.0;
}
float kugel(vec3 p, vec3 n, vec3 c, float r2) { vec3 d = c - p; float l2 = dot(d, d), w = dot(n, d); return w > 0.0 ? w * inversesqrt(l2) * min(r2 / l2, 1.0) : 0.0; }
float ecken(vec3 p, vec3 n) { return exp(-1.15 * (kugel(p, n, M0 + A0 * 2.5, 19.4) + kugel(p, n, M0 - A0 * 3.5, 16.0) + kugel(p, n, M1, 23.0) + kugel(p, n, M2 + A2, 6.8) + kugel(p, n, M2 - A2, 6.8) + kugel(p, n, M3 + A3, 6.8) + kugel(p, n, M3 - A3, 6.8) + kugel(p, n, M4 + A4, 6.8) + kugel(p, n, M4 - A4, 6.8) + kugel(p, n, M5 + A5, 6.8) + kugel(p, n, M5 - A5, 6.8))); }
bool im(uint k, vec2 b) { vec3 z = vec3(k & 1023u, k >> 10u & 1023u, k >> 20u) / 1023.0 * 3.2 - vec3(1.6, 1.6, 0.0); vec2 d = b - z.xy; return z.z > 3.1 || z.z > 0.001 && dot(d, d) < z.z * z.z; }
vec3 lin(vec3 c) { return c * c * (0.3 * c + 0.7); }
void main() {
    fragColor = vec4(0.0); vec2 b = (texCoord - 0.5) * vec2(OutSize.x / OutSize.y, 1.0), Grund = vec2(uintBitsToFloat(Rest.x), uintBitsToFloat(Rest.y)); Braue = packaus(Rest.z); Miene = packaus(Rest.w); Neigung = vec4(cos(Braue.y * -0.7854), sin(Braue.y * -0.7854), cos(Braue.w * 0.7854), sin(Braue.w * 0.7854));
    bool grund = b.y < -0.27 && b.x > Grund.x && b.x < Grund.y; maske = 0;
    if (b.x > Feld.x && b.y > Feld.y && b.x < Feld.z && b.y < Feld.w) for (int i = 0; i < 3; i++) maske |= (im(Kreis[i].x, b) ? 1 : 0) << i * 3 | (im(Kreis[i].y, b) ? 2 : 0) << i * 3 | (im(Kreis[i].z, b) ? 4 : 0) << i * 3;
    if (maske == 0 && !grund) return;
    vec3 himmel = lin(texture(SanftSampler, vec2(0.5, 0.86)).rgb), boden = lin(texture(SanftSampler, vec2(0.5, 0.12)).rgb), links = lin(texture(SanftSampler, vec2(0.12, 0.5)).rgb), rechts = lin(texture(SanftSampler, vec2(0.88, 0.5)).rgb);
    float hell = dot(himmel + boden + links + rechts, vec3(0.3, 0.59, 0.11)) * 0.25, licht = clamp(hell * 2.6, 0.30, 1.0); vec3 ton = mix(vec3(1.0), himmel / max(dot(himmel, vec3(0.3, 0.59, 0.11)), 0.02), 0.22);
    bereit = false; int vI = -1; vec3 vN = vec3(0.0); float vE = 1.0;
    int n = int(Strahlen), z = 0; vec4 s = vec4(0.0), mi = vec4(2.0), ma = vec4(-1.0); float korn = fract(52.9829189 * fract(dot(gl_FragCoord.xy, vec2(0.06711056, 0.00583715))));
    for (int i = 0; i < n; i++) {
        vec2 v = fract(0.5 + float(i) * vec2(0.7548777, 0.5698403)) - 0.5; float k = fract(korn + float(i) * 0.6180340); vec4 e = vec4(0.0); vec3 rd = normalize(vec3(b + v / OutSize.y, -F)), L = normalize(vec3(-0.42, 0.78, 0.58) + vec3(v.y, 0.0, v.x) * 0.22); triff(rd, k); if (!bereit) mitten();
        if (bT > 9e4) { if (grund) { vec3 p = rd * (Boden / rd.y); if (p.z > -75.0) e.a = (1.0 - schatten(p, L)) * 0.42 * smoothstep(-0.27, -0.40, b.y); } }
        else {
            vec3 p = rd * bT, N = dot(bN, rd) > 0.0 && bFl > 0.5 ? -bN : bN, c = lin(bC); vec3 eO; vec4 eQ; float eL; teil(bI, 0.0, eO, eQ, eL); vec3 fest = eO + dreh(eQ, dreh(vec4(-bQ.xyz, bQ.w), p - bO)); // Licht und Schatten in der Haltung bei Belichtungsbeginn
            float nl = max(dot(N, L), 0.0), sch = nl > 0.0 ? schatten(fest + bN * 0.06, L) : 0.0, eck; if (bI != vI || dot(N, vN) < 0.995) { vE = ecken(fest + N * 0.05, N); vI = bI; vN = N; } eck = vE; if (bFl > 0.5) eck = mix(1.0, eck, 0.4);
            vec3 umg = mix(boden, himmel, N.y * 0.5 + 0.5) * 0.65 + mix(links, rechts, N.x * 0.5 + 0.5) * 0.35; umg = mix(vec3(dot(umg, vec3(0.3, 0.59, 0.11))), umg, 0.65) + 0.10 * licht;
            vec3 f = c * (umg * 1.45 * eck + ton * licht * (2.7 * nl * sch + 0.70 * eck * max(dot(N, -rd), 0.0))); if (bFl > 0.5 && bFl < 1.5) f += c * (ton * licht * 0.95 * max(dot(-N, L), 0.0) + himmel * 0.35);
            float rand = 1.0 - max(dot(N, -rd), 0.0); rand *= rand * rand; f += (himmel * 0.55 + 0.10 * licht) * rand * (0.35 + 0.65 * max(N.y, 0.0)) * mix(1.0, eck, 0.7) + ton * licht * mix(0.03, 0.34, bKante) * pow(max(dot(N, normalize(L - rd)), 0.0), 30.0) * sch;
            e = vec4(sqrt(1.0 - exp(-f * 1.6)), 1.0);
        }
        s += e; mi = min(mi, e); ma = max(ma, e); z++; if (i == 2 && all(lessThan(ma - mi, vec4(ma.a < 0.5 ? 0.010 : 0.035)))) break;
    }
    fragColor = s / float(z);
}
