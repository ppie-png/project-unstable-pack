#version 330
#extension GL_ARB_separate_shader_objects : require
#include <unstable:uhr.glsl>
layout(std140) uniform SamplerInfo { vec2 OutSize; vec2 InSize; };
layout(location = 0) in vec2 texCoord;
layout(location = 1) flat in vec4 Kamera;
layout(location = 2) flat in vec4 Zeit;
layout(location = 3) flat in vec4 Perle;
layout(location = 4) flat in vec4 PerleVor;
layout(location = 5) flat in vec4 Dreh;
layout(location = 6) flat in vec4 Feld;
layout(location = 7) flat in vec4 Staub[16];
layout(location = 23) flat in vec4 StaubFeld;
layout(location = 24) flat in vec4 Sturz;
layout(location = 25) flat in vec4 Rest;
layout(location = 26) flat in vec4 Stoss;
layout(location = 27) flat in vec4 StossTempo;
layout(location = 0) out vec4 fragColor;
uniform sampler2D StandSampler; uniform sampler2D InSampler; uniform sampler2D AltSampler; uniform sampler2D SanftSampler; uniform sampler2D FigurSampler; uniform sampler2D PerleSampler;
const float F = 0.8, KNALL = 0.085, WEG = 0.20, FLUG = 0.50;
vec3 dreh(vec4 q, vec3 v) { return v + 2.0 * cross(q.xyz, cross(q.xyz, v) + q.w * v); }
vec3 lin(vec3 c) { return c * c * (0.3 * c + 0.7); }
float zufall(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
vec2 spiegel(vec2 u) { return 1.0 - abs(mod(u, 2.0) - 1.0); }
vec3 blick(sampler2D s, vec2 u, float zoom, float spur) { if (spur < 0.0008) return texture(s, spiegel(0.5 + (u - 0.5) / zoom)).rgb; vec3 c = vec3(0.0); for (int i = 0; i < 14; i++) c += texture(s, spiegel(0.5 + (u - 0.5) / (zoom * (1.0 + spur * float(i) / 13.0)))).rgb; return c / 14.0; }
// Ankunft: Bewegungsunschaerfe aus der Kamerafahrt; am Knall und im schnellsten Moment zieht es die Raender zur Mitte
vec3 ankunft(vec2 P, float asp, float da) {
    const float f = 0.714; float sog = 1.0 - clamp((da - 0.09) / 0.42, 0.0, 1.0); sog *= sog * sog; vec2 nick = vec2(P.x * P.y / f, f + P.y * P.y / f), gier = vec2(f + P.x * P.x / f, P.x * P.y / f), roll = vec2(-P.y, P.x); float z = max(Sturz.x, 0.8) * f / max(f * sin(Sturz.z) - P.y * cos(Sturz.z), 0.12);
    P -= (P * Rest.x + vec2(0.0, f * Rest.y)) / z + nick * (Rest.z + Stoss.x) + gier * Stoss.y + roll * Stoss.z; vec2 v = ((P * Sturz.y + vec2(0.0, f * Zeit.y)) / z + nick * (Sturz.w + StossTempo.x) + gier * StossTempo.y + roll * StossTempo.z) / 72.0 + P * (0.34 * sog + 0.26 * Rest.w + (Stoss.w > 0.0 ? 0.20 * exp(-Stoss.w / 0.035) : 0.0));
    // im Wusch zieht die Unschaerfe laenger als eine echte Blende
    float l = length(v); if (l < 0.0012) return texture(InSampler, spiegel(P / vec2(asp, 1.0) + 0.5)).rgb; v *= min(1.0 + 0.9 * smoothstep(0.03, 0.12, l), 0.26 / l); vec3 c = vec3(0.0); float korn = fract(52.9829189 * fract(dot(gl_FragCoord.xy, vec2(0.06711056, 0.00583715))));
    for (int i = 0; i < 20; i++) c += texture(InSampler, spiegel((P + v * ((float(i) + korn) / 20.0 - 0.5)) / vec2(asp, 1.0) + 0.5)).rgb; return c / 20.0;
}
// Druckwelle aus Staub: Pixelwolken rollen vom Aufprall ueber den Boden nach aussen und loesen sich auf. Farbe und Helligkeit kommen vom Boden im Bild
float wolke(vec2 p) { vec2 i = floor(p), f = p - i; f = f * f * (3.0 - 2.0 * f); return mix(mix(zufall(i), zufall(i + vec2(1.0, 0.0)), f.x), mix(zufall(i + vec2(0.0, 1.0)), zufall(i + 1.0), f.x), f.y); }
vec3 staubwelle(vec3 c, vec2 P, float s) {
    const float f = 0.714; float cr = cos(Stoss.z), sr = sin(Stoss.z), n = Sturz.z + Stoss.x, sn = sin(n), cn = cos(n); P = vec2(cr * P.x + sr * P.y, cr * P.y - sr * P.x);
    vec3 d = vec3(P.x, P.y * cn - f * sn, f * cn + P.y * sn); float h = length(d.xz), w = atan(d.x, d.z) - Stoss.y, steil = d.y / h; if (steil > 0.12) return c;
    vec3 boden = (texture(InSampler, vec2(0.22, 0.12)).rgb + texture(InSampler, vec2(0.40, 0.26)).rgb + texture(InSampler, vec2(0.60, 0.26)).rgb + texture(InSampler, vec2(0.70, 0.12)).rgb) * 0.25;
    for (int j = 8; j >= 0; j--) {
        float a = (float(j) + 0.5) / 9.0, R = mix(1.5, 3.4 + 10.0 * a, 1.0 - exp(-s / (0.08 + 0.15 * a))), H = mix(0.4, 2.3 - 0.9 * a, 1.0 - exp(-s / 0.15)), y = (Sturz.x + R * steil) / H; if (y < 0.0 || y > 1.0) continue;
        float z = 30.0 + 26.0 * a; vec2 q = (floor(vec2(w * z, y * H / R * z)) + 0.5) / z; vec2 g = vec2(q.x * (5.0 + 3.0 * a) + float(j) * 9.7, q.y * (5.0 + 3.0 * a) - s * 1.6);
        float t = s / 0.56, m = 0.62 * wolke(g) + 0.38 * wolke(g * 2.3 + 4.1) + 0.10 * (zufall(floor(vec2(w * z, y * H / R * z)) + float(j)) - 0.5), dicht = clamp((m - 0.24 - 0.46 * y - 0.44 * t * t) * 3.4, 0.0, 1.0);
        c = mix(c, boden * (1.10 + 0.34 * y + 0.45 * (m - 0.5)) + vec3(0.050, 0.040, 0.020) * boden.g, floor(dicht * 5.0 + 0.5) / 5.0 * 0.62 * smoothstep(0.0, 0.16, y) * (1.0 - smoothstep(0.72, 1.0, t)));
    }
    return c;
}
// Licht wie auf der Figur
vec3 licht(vec3 c, vec3 n, vec3 rd, vec3 oben, vec3 unten, float hell) { vec3 L = normalize(vec3(-0.42, 0.78, 0.58)); vec3 f = lin(c) * (mix(unten, oben, n.y * 0.5 + 0.5) * 1.1 + hell * (0.55 + 2.6 * max(dot(n, L), 0.0))); f += hell * 0.22 * pow(max(dot(n, normalize(L - rd)), 0.0), 24.0) + oben * 0.35 * pow(1.0 - max(dot(n, -rd), 0.0), 3.0); return sqrt(1.0 - exp(-f * 1.6)); }
// Perle als 16 x 16 x 1 Kloetzchen
bool scheibe(vec3 o, vec3 d, out vec3 n, out vec3 c) {
    d += vec3(equal(d, vec3(0.0))) * 1e-6; vec3 inv = 1.0 / d, u = -o * inv, v = (vec3(16.0, 16.0, 1.0) - o) * inv, lo = min(u, v), hi = max(u, v); float t = max(max(lo.x, lo.y), lo.z), t1 = min(min(hi.x, hi.y), hi.z); if (t1 <= max(t, 0.0)) return false;
    n = -sign(d) * step(lo.yzx, lo.xyz) * step(lo.zxy, lo.xyz); vec2 st = step(vec2(0.0), d.xy), ds = abs(inv.xy), i = floor((o + d * (t + 1e-4)).xy), tn = (i + st - o.xy) * inv.xy;
    for (int k = 0; k < 24; k++) { if (i.x >= 0.0 && i.y >= 0.0 && i.x < 16.0 && i.y < 16.0) { vec4 f = texelFetch(PerleSampler, ivec2(i), 0); if (f.a > 0.5) { c = f.rgb; return true; } } if (tn.x < tn.y) { t = tn.x; tn.x += ds.x; i.x += sign(d.x); n = vec3(-sign(d.x), 0.0, 0.0); } else { t = tn.y; tn.y += ds.y; i.y += sign(d.y); n = vec3(0.0, -sign(d.y), 0.0); } if (t >= t1) return false; }
    return false;
}
// nach dem Knall: jeder Texel fliegt als eigener Wuerfel in einer von vier Ebenen an dir vorbei
bool scherben(vec3 rd, float s, out vec3 N, out vec3 c) {
    float best = 1e5; for (int e = 0; e < 4; e++) { float f = (float(e) + 0.5) / 4.0, z = 5.4 - 5.6 * s * (0.60 + 0.80 * f) * (1.0 + 2.6 * s), w = 0.5625 * (1.0 + s * (4.0 + 7.0 * f) + 9.0 * s * s); if (z < 0.35) continue; vec2 q = rd.xy * (-1.0 / rd.z) * z / w + 8.0, i0 = floor(q - 0.5);
        for (int k = 0; k < 4; k++) { vec2 i = i0 + vec2(k & 1, k >> 1); if (i.x < 0.0 || i.y < 0.0 || i.x > 15.0 || i.y > 15.0 || int(zufall(i + 3.0) * 4.0) != e) continue; vec4 t = texelFetch(PerleSampler, ivec2(i.x, 15.0 - i.y), 0); if (t.a < 0.5) continue;
            vec3 r = vec3(zufall(i + 7.0), zufall(i + 19.0), zufall(i + 31.0)) - 0.5, m = vec3((i - 7.5 + r.xy * min(s * 3.0, 0.5)) * w, -z), a = normalize(r + 1e-3); float b = s * (7.0 + 16.0 * zufall(i + 43.0)); vec4 h = vec4(a * sin(b * 0.5), cos(b * 0.5)), hi = vec4(-h.xyz, h.w);
            float g = 0.2813 * mix(1.0, 0.62 + 0.5 * zufall(i + 57.0), min(s * 6.0, 1.0)); vec3 o = dreh(hi, -m), d = dreh(hi, rd); d += vec3(equal(d, vec3(0.0))) * 1e-6; vec3 inv = 1.0 / d, u = (-g - o) * inv, v = (g - o) * inv, lo = min(u, v), ho = max(u, v); float t0 = max(max(lo.x, lo.y), lo.z), t1 = min(min(ho.x, ho.y), ho.z);
            if (t1 > max(t0, 0.0) && t0 > 0.0 && t0 < best) { best = t0; c = t.rgb; N = dreh(h, -sign(d) * step(lo.yzx, lo.xyz) * step(lo.zxy, lo.xyz)); } } }
    return best < 9e4;
}
void main() {
    float t = Zeit.z, da = Zeit.w, ab = vorher(StandSampler, 5), bleibt = ab >= 0.0 ? 1.0 - weich(ab / 0.45) : 1.0, los = max(da, 0.0), asp = OutSize.x / OutSize.y;
    vec2 P = (texCoord - 0.5) * vec2(asp, 1.0); float ruck = da < 0.0 ? bleibt : max(1.0 - da / 0.12, 0.0), sn = sin(Kamera.z * ruck), cs = cos(Kamera.z * ruck); vec2 K = (mat2(cs, -sn, sn, cs) * P / (1.0 + Kamera.w * bleibt) - Kamera.xy * ruck) / vec2(asp, 1.0) + 0.5;
    // alte Welt mit Figur, beim Treffer ein Zug nach vorn
    float x = clamp(los / WEG, 0.0, 1.0), zoom = 1.0 + 1.3 * x * x * x, spur = 0.45 * x * x, wechsel = da < 0.0 ? 0.0 : smoothstep(0.095, 0.185, da); vec3 welt = vec3(0.0);
    vec3 oben = lin(texture(SanftSampler, vec2(0.5, 0.86)).rgb), unten = lin(texture(SanftSampler, vec2(0.5, 0.12)).rgb); float hell = clamp(dot(oben + unten, vec3(0.3, 0.59, 0.11)) * 1.3, 0.30, 1.0);
    if (wechsel < 1.0) {
        welt = da < 0.0 ? mix(texture(AltSampler, spiegel(K)).rgb, texture(SanftSampler, spiegel(K)).rgb, Zeit.x * bleibt) : blick(SanftSampler, K, zoom, spur); if (da >= 0.0 && Zeit.x < 0.995) welt = mix(blick(AltSampler, K, zoom, spur), welt, Zeit.x);
        if (P.x > StaubFeld.x && P.y > StaubFeld.y && P.x < StaubFeld.z && P.y < StaubFeld.w) for (int i = 0; i < 16; i++) { vec4 s = Staub[i]; vec2 q = (P - s.xy) / max(s.z, 1e-4); if (s.z <= 0.0 || max(abs(q.x), abs(q.y)) >= 0.5) continue; bool funke = s.w > 99.0; if (funke && abs(q.x) > 0.17 && abs(q.y) > 0.17) continue;
            vec3 c = funke ? mix(vec3(1.0, 0.97, 1.0), vec3(0.86, 0.50, 1.0), step(0.5, zufall(vec2(s.w, 2.0)))) : texture(AltSampler, vec2(0.18 + 0.64 * zufall(vec2(s.w, 3.0)), 0.05 + 0.12 * zufall(vec2(s.w, 9.0))) + floor(q * 4.0) / 4.0 * 0.014).rgb * (1.10 + 0.75 * zufall(vec2(s.w, 5.0))); welt = mix(welt, c, bleibt * (funke ? 0.55 + 0.45 * sin(t * 70.0 + s.w * 2.4) : 1.0)); }
        vec4 f = vec4(0.0); vec2 kp = (K - 0.5) * vec2(asp, 1.0) / zoom; if (kp.x < Feld.x || kp.y < Feld.y - 0.1 || kp.x > Feld.z + 0.1 || kp.y > Feld.w) f = vec4(0.0); else if (da < 0.0) f = texture(FigurSampler, K); else { for (int i = 0; i < 20; i++) f += texture(FigurSampler, 0.5 + (K - 0.5) / (zoom * (1.0 + spur * float(i) / 19.0))); f /= 20.0; }
        if (ab >= 0.0) f *= step(zufall(floor(P * 90.0)), 1.0 - ab / 0.28);
        welt = welt * (1.0 - f.a) + f.rgb;
    }
    if (wechsel > 0.0) welt = mix(welt, ankunft(P, asp, da), wechsel);
    if (Stoss.w > 0.0 && Stoss.w < 0.56) welt = staubwelle(welt, P, Stoss.w);
    // Perle: Flug, dann Scherben
    if (Perle.w > 0.0 && (da < 0.0 || da < KNALL + FLUG) && ab < 0.28) {
        float s = da - KNALL; vec4 hq = vec4(-Dreh.xyz, Dreh.w); vec2 pm = Perle.xy * (-F / Perle.z), pv = PerleVor.xy * (-F / PerleVor.z); float nah = max(-Perle.w / Perle.z, -PerleVor.w / PerleVor.z) * F * 0.56 + length(pm - pv) + 0.01; vec4 sum = vec4(0.0), mi = vec4(2.0), ma = vec4(-1.0); int n = s > 0.0 ? 6 : 8, z = 0; float korn = fract(52.9829189 * fract(dot(gl_FragCoord.xy, vec2(0.06711056, 0.00583715))));
        if (s > 0.0 || length(P - pm) < nah) for (int i = 0; i < n; i++) {
            float k = fract(korn + float(i) * 0.6180340); vec3 rd = normalize(vec3(P + (fract(0.5 + float(i) * vec2(0.7548777, 0.5698403)) - 0.5) / OutSize.y, -F)), N, c; bool hit;
            if (s > 0.0) hit = scherben(rd, max(s - k * 0.010, 0.0), N, c); else { vec3 m = mix(Perle.xyz, PerleVor.xyz, k), sk = vec3(1.0, -1.0, 1.0) / (Perle.w / 16.0); hit = scheibe(dreh(hq, -m) * sk + vec3(8.0, 8.0, 0.5), dreh(hq, rd) * sk, N, c); N = dreh(Dreh, N * vec3(1.0, -1.0, 1.0)); }
            vec4 e = hit ? vec4(licht(c, N, rd, oben, unten, hell), 1.0) : vec4(0.0); sum += e; mi = min(mi, e); ma = max(ma, e); z++; if (i == 2 && all(lessThan(ma - mi, vec4(0.035)))) break;
        }
        sum /= float(max(z, 1)); if (ab >= 0.0) sum *= step(zufall(floor(P * 90.0)), 1.0 - ab / 0.28); if (s > 0.0) sum *= 1.0 - smoothstep(FLUG * 0.6, FLUG, s); welt = welt * (1.0 - sum.a) + sum.rgb;
    }
    fragColor = vec4(welt, 1.0);
}
