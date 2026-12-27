#version 330
#extension GL_ARB_separate_shader_objects : require
#include <unstable:uhr.glsl>
uniform sampler2D StandSampler; uniform sampler2D WegSampler;
#include <unstable:spoke.glsl>
layout(std140) uniform SamplerInfo { vec2 OutSize; vec2 InSize; };
layout(location = 0) in vec2 texCoord;
layout(location = 1) flat in vec4 Zeit;
layout(location = 2) flat in vec4 Kamera;
layout(location = 3) flat in vec4 Blick;
layout(location = 4) flat in vec4 Hoehe;
layout(location = 5) flat in vec4 Himmel;
layout(location = 6) flat in vec4 Grund;
layout(location = 7) flat in vec4 Fahrt;
layout(location = 8) flat in float Arm;
layout(location = 0) out vec4 fragColor;
uniform sampler2D InSampler; uniform sampler2D AltSampler; uniform sampler2D SanftSampler; uniform sampler2D FigurSampler; uniform sampler2D StoffSampler; uniform sampler2D TiefeSampler;
#include <unstable:hand.glsl>
float zufall(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
vec2 spiegel(vec2 u) { return 1.0 - abs(mod(u, 2.0) - 1.0); }
vec2 Asp;
// Der Schacht: Bloecke des Spiels, oben deine eigene Bodenkante. tief = Bloecke unter dem Rand
vec3 wand(vec2 q, bool x, float tief, bool neu) {
    float u = (x ? q.y : q.x) + 1.0, seite = (x ? 2.0 : 0.0) + (x ? step(0.0, q.x) : step(0.0, q.y)), b = floor(tief) + (tief > 2.0 ? step(0.55, zufall(vec2(floor(u) + seite * 7.0, 3.0))) : 0.0); vec2 f = fract(vec2(u, tief)); ivec2 z = ivec2(f * 15.999);
    ivec2 ab = neu ? (b < 1.0 ? ivec2(48, 0) : b < 2.0 ? ivec2(32, 32) : ivec2(32, 0)) : b < 4.5 ? ivec2(0) : ivec2(16, 0); if (!neu && b >= 4.5) { float erz = zufall(vec2(floor(u) + seite * 5.0, b + 40.0)); ab = erz > 0.95 ? ivec2(32, 48) : erz > 0.88 ? ivec2(48, 48) : ab; } vec3 c = texelFetch(StoffSampler, ab + z, 0).rgb;
    float r = zufall(vec2(floor(u * 16.0), seite)); if (!neu) { c = mix(c, c * Grund.rgb / max(dot(Grund.rgb, vec3(0.3, 0.59, 0.11)), 0.05), 0.35 * smoothstep(0.02, -0.04, Grund.g - max(Grund.r, Grund.b))); // im Nether roetlich, im End gelblich
        if (tief * 16.0 < 1.6 + r * 2.0) c = Grund.rgb * (0.85 + 0.35 * r); }
    float ecke = min(u, 2.0 - u), ao = (1.0 - 0.42 * exp(-ecke * 4.5)) * mix(0.74, 1.0, exp(-tief * 0.13)), sonne = (x ? step(0.0, q.x) : step(q.y, 0.0)) * smoothstep(1.35, 1.25, tief + 0.25 * u);
    return c * ao * ((x ? 0.80 : 0.96) + 0.34 * sonne) * 1.12;
}
// Der alte Ort in eine beliebige Richtung: das gemerkte Bild, darueber hinaus der Himmel
vec3 umwelt(vec3 d) {
    vec3 v = um(d, Hoehe.z), hoch = Himmel.rgb * mix(vec3(1.0), vec3(0.74, 0.86, 1.02), smoothstep(0.35, 1.0, d.y)); if (v.z > -0.05) return hoch; vec2 u = v.xy * (-F / v.z) / Asp + 0.5; vec3 c = texture(AltSampler, spiegel(u)).rgb;
    float k = max(smoothstep(0.93, 1.02, u.y), smoothstep(0.48, 0.56, abs(u.x - 0.5))); if (k > 0.0) c = mix(c, texture(SanftSampler, clamp(u, 0.03, 0.97)).rgb, k); return mix(c, hoch, smoothstep(0.98, 1.35, u.y));
}
vec3 rasen(vec2 p) { vec3 v = um(vec3(p.x, -G, p.y), Hoehe.z); vec2 u = v.xy / max(-v.z, 0.5) * F / Asp + 0.5; float k = max(smoothstep(0.03, -0.03, u.y), smoothstep(0.48, 0.56, abs(u.x - 0.5))); vec3 c = texture(AltSampler, spiegel(u)).rgb; return k > 0.0 || v.z > -1.0 ? mix(c, texture(SanftSampler, clamp(u, 0.03, 0.97)).rgb, v.z > -1.0 ? 1.0 : k) : c; }
// Die beiden Haelften der Falltuer unter dir schwingen auf und haengen dann links und rechts im Schacht. o ist ihr Scharnier von der Kamera aus
bool fluegel(vec3 d, float h, out vec3 c) {
    float s = d.x < 0.0 ? -1.0 : 1.0, u = max(Zeit.z - FALLE, 0.0), w = 1.5708 * (1.0 - min(u * u / 0.0121, 1.0)) + 0.16 * exp(-max(u - 0.11, 0.0) / 0.07) * sin(max(u - 0.11, 0.0) * 40.0), cs = cos(w), sn = sin(w);
    vec2 o = vec2(BL, -h - 0.4), e = vec2(d.x * s, d.y); vec3 v = vec3(e.x * cs + e.y * sn, -e.x * sn + e.y * cs, d.z), q = vec3(-(o.x * cs + o.y * sn), o.x * sn - o.y * cs, 0.0); v += vec3(equal(v, vec3(0.0))) * 1e-6; vec3 inv = 1.0 / v, a = (vec3(-3.0, -BL, -BL) - q) * inv, b = (vec3(0.0, 0.0, BL) - q) * inv, lo = min(a, b), hi = max(a, b); float t = max(max(lo.x, lo.y), lo.z); if (min(min(hi.x, hi.y), hi.z) < t || t <= 0.0) return false;
    vec3 p = q + v * t; bool innen = lo.x == t; if (innen && w > 1.1) { c = rasen(d.xz * t); return true; } c = texelFetch(StoffSampler, ivec2(0, 16) + ivec2(clamp(innen ? vec2(fract(p.z / BL), -p.y / BL) : vec2(fract(p.z / BL), 0.55), 0.0, 0.999) * 16.0), 0).rgb * (innen ? 0.95 : 0.55); return true;
}
// vor = der Strahl endet an Holz oder Wand des Schachts, also vor allem, was oben am Rand steht
vec3 altewelt(vec3 d, float h, out bool vor) {
    float t; vec3 c; vor = false; if (h > 0.0) {
        if (d.y > -1e-4) return umwelt(d); t = -h / d.y; vec2 p = d.xz * t; if (max(abs(p.x), abs(p.y)) > BL) return rasen(p); }
    if (fluegel(d, h, c)) { vor = h < 0.0; return c * Grund.a; }
    vec2 w = BL / max(abs(d.xz), vec2(1e-5)); t = min(w.x, w.y); float y = d.y * t; if (y > -h) return umwelt(d); vor = h < 0.0; return wand(d.xz * t / BL, w.x < w.y, (-h - y) / BL, false) * Grund.a;
}
// Unscharf nach Entfernung: Spokes Loch und der Rasen darum bleiben scharf
vec3 vorort(vec2 K) {
    vec3 d = um(vec3((K - 0.5) * Asp, -F), -Hoehe.z); float weit = d.y < -0.01 ? -G / d.y * length(d.xz) : 1e4, r = Zeit.x * 0.0125 * smoothstep(0.12, 0.95, abs(1.0 - 37.0 / weit)); if (r < 0.0007) return texture(AltSampler, spiegel(K)).rgb;
    vec3 c = vec3(0.0); for (int i = 0; i < 20; i++) { float a = float(i) * 2.39996, e = sqrt((float(i) + 0.5) / 20.0) * r; c += texture(AltSampler, spiegel(K + vec2(cos(a), sin(a)) * e / Asp)).rgb; } return c * 0.05;
}
// Blick auf den Spawn. Im Schacht steht er wie ein Bild in der Oeffnung und waechst mit ihr, m = so weit verkleinert
float klein(float d) { float x = max(d - 1.43, 0.0); return 1.0 + 0.7 * x * x / (x + 2.0); }
vec3 spawn(vec2 P, float k) { float m = klein(mix(Fahrt.x, Fahrt.y, k)); vec2 f = vec2(P.x * P.y / F, F + P.y * P.y / F) * (Fahrt.w - Fahrt.z) * k; return texture(InSampler, spiegel((P * m + f) / Asp + 0.5)).rgb; }
// Schacht voll Wasser, die Achse geht in die Bildmitte
vec3 schacht(vec2 P, float k) {
    vec3 d = vec3(P, F); vec2 w = 1.0 / max(abs(d.xy), vec2(1e-5)); float t = min(w.x, w.y), z = t * F, r = mix(Fahrt.x, Fahrt.y, k); if (z > r) return spawn(P, k);
    vec3 c = wand(d.xy * t, w.x < w.y, r - z, true); float nass = smoothstep(0.0, 1.6, r), nebel = (1.0 - exp(-z * 0.16)) * nass; c = mix(c, c * vec3(0.66, 1.22, 1.70) + vec3(0.0, 0.05, 0.10), nass); return mix(c, vec3(0.12, 0.47, 0.72), nebel);
}
void main() {
    float asp = OutSize.x / OutSize.y, t = Zeit.z, s = Zeit.w, ab = Zeit.y, bleibt = ab >= 0.0 ? 1.0 - weich(ab / 0.45) : 1.0; Asp = vec2(asp, 1.0); vec2 P = (texCoord - 0.5) * Asp; if (t < 0.0) { fragColor = vec4(texture(InSampler, texCoord).rgb, 1.0); return; }
    float korn = fract(52.9829189 * fract(dot(gl_FragCoord.xy, vec2(0.06711056, 0.00583715)))); vec3 c = vec3(0.0); vec4 f = vec4(0.0);
    // Platscher: Das Wasser schlaegt von allen Seiten ueber dir zusammen, in Kloetzchen
    float rand = 9.0, schaum = 0.0; if (s >= 0.0 && s < 0.30) { vec2 q = (floor(P * 27.0) + 0.5) / 27.0; float n = zufall(q), e = length(q * vec2(0.80, 1.0)) + (n - 0.5) * 0.13, R = 1.12 * (1.0 - smoothstep(PLATSCH - 0.035, PLATSCH + 0.075, s)) - 0.12; rand = R - e; schaum = (1.0 - smoothstep(0.0, 0.12 + 0.10 * n, abs(rand + 0.03))) * step(0.10, zufall(q + 7.0)) * (1.0 - smoothstep(PLATSCH + 0.10, PLATSCH + 0.17, s)); if (s < PLATSCH - 0.035) { rand = 9.0; schaum = 0.0; } }
    bool alt = s < 0.0 || s < PLATSCH + 0.10 && rand > 0.0;
    if (alt && t < FALLE) {
        vec2 K = kamera(P, Kamera) / Asp + 0.5; c = vorort(K); if (ab >= 0.0) c = mix(texture(InSampler, texCoord).rgb, c, bleibt); f = texture(FigurSampler, texCoord);
        if (ab >= 0.0) f *= step(zufall(floor(P * 90.0)), 1.0 - ab / 0.28);
    } else if (alt) {
        vec2 K = kamera(P, Kamera); vec3 h = vec3(0.0); float a = 0.0; int n = abs(Hoehe.x - Hoehe.y) + abs(Blick.x - Blick.y) * 40.0 < 0.02 ? 1 : 10; for (int i = 0; i < n; i++) { float k = (float(i) + korn) / float(n); vec2 v = n > 1 ? (fract(0.5 + float(i) * vec2(0.7548777, 0.5698403)) - 0.5) / OutSize.y : vec2(0.0); bool vor; vec3 x = altewelt(um(roll(normalize(vec3(K + v, -F)), mix(Blick.z, Blick.w, k)), mix(Blick.x, Blick.y, k)), mix(Hoehe.x, Hoehe.y, k), vor); if (vor) { c += x; a += 1.0; } else h += x; } c /= float(n); h /= float(n); a /= float(n); f = texture(FigurSampler, texCoord);
        // An der Kante des Schachts deckt eine Figur zuerst den Himmel zu, sonst schiene er zwischen ihr und dem Holz durch
        float r = 1.0 - f.a, u = r > 0.001 ? min(a, r) / r : a; c = a > 0.0 && a < 1.0 ? c / a * u + h / (1.0 - a) * (1.0 - u) : c + h;
    } else {
        bool frei = Fahrt.x < 0.0 && Fahrt.y < 0.02; int n = frei && abs(Fahrt.z - Fahrt.w) < 0.0006 ? 1 : 12; for (int i = 0; i < n; i++) { float k = n > 1 ? (float(i) + korn) / float(n) : 0.0; vec2 v = n > 1 && !frei ? (fract(0.5 + float(i) * vec2(0.7548777, 0.5698403)) - 0.5) / OutSize.y : vec2(0.0); c += frei ? spawn(P, k) : schacht(P + v, k); } c /= float(n);
        // Licht aus der Oeffnung
        if (!frei) { float a = F / max(Fahrt.x, 0.3), e = max(max(abs(P.x), abs(P.y)) - a, 0.0); c += vec3(0.30, 0.52, 0.60) * exp(-e / (0.05 + a * 0.55)) * step(0.0001, e) * smoothstep(0.8, 4.5, Fahrt.x) * 0.50; }
        f = texture(FigurSampler, texCoord);
        // Aus dem Boden heraus reisst der Schaum in Kloetzchen auf, so wie er beim Platscher zugeschlagen ist
        if (Fahrt.x > 0.0 && Fahrt.x < 3.4) { vec2 q = (floor(P * 27.0) + 0.5) / 27.0; float n = zufall(q + 11.0), e = max(abs(q.x), abs(q.y)) - F / max(Fahrt.x, 0.2) + (n - 0.5) * 0.11, w = 0.20 * smoothstep(3.4, 1.3, Fahrt.x); schaum = step(-0.03, e) * step(e, w) * step(0.12, zufall(q + 7.0)) * step(0.02, w); }
    }
    c = c * (1.0 - f.a) + f.rgb; if (schaum > 0.0) { vec2 q = floor(P * 27.0), e = fract(P * 27.0); float h = zufall(q + 3.0), l = (step(0.88, e.y) - step(e.y, 0.12)) * 0.10; c = mix(c, (h > 0.62 ? vec3(0.95, 0.985, 1.0) : h > 0.3 ? vec3(0.62, 0.84, 0.98) : vec3(0.28, 0.62, 0.93)) + l, step(0.35, schaum)); }
    // Dein Arm sinkt aus dem Bild, bevor die Kamera naeher faehrt
    if (Arm > 0.5 && ab < 0.0) { vec2 u = texCoord + vec2(0.0, 1.1 * t * t / 0.09); if (u.y < 1.0 && texture(TiefeSampler, u).r > grenze(TiefeSampler, u.y)) c = texture(InSampler, u).rgb; }
    fragColor = vec4(c, 1.0);
}
