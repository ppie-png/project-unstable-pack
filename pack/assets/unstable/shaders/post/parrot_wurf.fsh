#version 330
#extension GL_ARB_separate_shader_objects : require
#include <unstable:uhr.glsl>
uniform sampler2D StandSampler; uniform sampler2D WegSampler;
#include <unstable:parrot.glsl>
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
layout(location = 24) flat in vec4 Stoss;
layout(location = 25) flat in vec4 StossTempo;
layout(location = 0) out vec4 fragColor;
uniform sampler2D InSampler; uniform sampler2D AltSampler; uniform sampler2D SanftSampler; uniform sampler2D FigurSampler; uniform sampler2D PerleSampler; uniform sampler2D NeuSampler;
const float F = 0.8;
vec3 dreh(vec4 q, vec3 v) { return v + 2.0 * cross(q.xyz, cross(q.xyz, v) + q.w * v); }
vec3 lin(vec3 c) { return c * c * (0.3 * c + 0.7); }
float zufall(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
vec2 spiegel(vec2 u) { return 1.0 - abs(mod(u, 2.0) - 1.0); }
// Licht wie auf der Figur
vec3 licht(vec3 c, vec3 n, vec3 rd, vec3 oben, vec3 unten, float hell) { vec3 L = normalize(vec3(-0.42, 0.78, 0.58)); vec3 f = lin(c) * (mix(unten, oben, n.y * 0.5 + 0.5) * 1.1 + hell * (0.55 + 2.6 * max(dot(n, L), 0.0))); f += hell * 0.22 * pow(max(dot(n, normalize(L - rd)), 0.0), 24.0) + oben * 0.35 * pow(1.0 - max(dot(n, -rd), 0.0), 3.0); return sqrt(1.0 - exp(-f * 1.6)); }
// Perle als 16 x 16 x 1 Kloetzchen
bool scheibe(vec3 o, vec3 d, out vec3 n, out vec3 c) {
    d += vec3(equal(d, vec3(0.0))) * 1e-6; vec3 inv = 1.0 / d, u = -o * inv, v = (vec3(16.0, 16.0, 1.0) - o) * inv, lo = min(u, v), hi = max(u, v); float t = max(max(lo.x, lo.y), lo.z), t1 = min(min(hi.x, hi.y), hi.z); if (t1 <= max(t, 0.0)) return false;
    n = -sign(d) * step(lo.yzx, lo.xyz) * step(lo.zxy, lo.xyz); vec2 st = step(vec2(0.0), d.xy), ds = abs(inv.xy), i = floor((o + d * (t + 1e-4)).xy), tn = (i + st - o.xy) * inv.xy;
    for (int k = 0; k < 24; k++) { if (i.x >= 0.0 && i.y >= 0.0 && i.x < 16.0 && i.y < 16.0) { vec4 f = texelFetch(PerleSampler, ivec2(i), 0); if (f.a > 0.5) { c = f.rgb; return true; } } if (tn.x < tn.y) { t = tn.x; tn.x += ds.x; i.x += sign(d.x); n = vec3(-sign(d.x), 0.0, 0.0); } else { t = tn.y; tn.y += ds.y; i.y += sign(d.y); n = vec3(0.0, -sign(d.y), 0.0); } if (t >= t1) return false; }
    return false;
}
// Der Blick aus dem eigenen Koerper, vom Aufschlag durchgeschuettelt
vec3 ankunft(vec2 P, float asp) {
    const float f = 0.714; vec2 nick = vec2(P.x * P.y / f, f + P.y * P.y / f), gier = vec2(f + P.x * P.x / f, P.x * P.y / f), roll = vec2(-P.y, P.x); float s = StossTempo.w;
    vec2 v = (nick * StossTempo.x + gier * StossTempo.y + roll * StossTempo.z) / 72.0 + P * (s >= 0.0 ? 0.24 * exp(-s / 0.045) : 0.0); P -= nick * Stoss.x + gier * Stoss.y + roll * Stoss.z; float l = length(v); if (l < 0.0012) return texture(InSampler, spiegel(P / vec2(asp, 1.0) + 0.5)).rgb;
    v *= min(1.0, 0.26 / l); vec3 c = vec3(0.0); float korn = fract(52.9829189 * fract(dot(gl_FragCoord.xy, vec2(0.06711056, 0.00583715)))); for (int i = 0; i < 16; i++) c += texture(InSampler, spiegel((P + v * ((float(i) + korn) / 16.0 - 0.5)) / vec2(asp, 1.0) + 0.5)).rgb; return c / 16.0;
}
void main() {
    float t = Zeit.z, da = Zeit.w, ab = vorher(StandSampler, 5), bleibt = ab >= 0.0 ? 1.0 - weich(ab / 0.45) : 1.0, asp = OutSize.x / OutSize.y;
    if (da > BLICK) { fragColor = vec4(Stoss.w < 0.0 ? texture(NeuSampler, texCoord).rgb : ankunft((texCoord - 0.5) * vec2(asp, 1.0), asp), 1.0); return; }
    vec2 P = (texCoord - 0.5) * vec2(asp, 1.0); float sn = sin(Kamera.z * bleibt), cs = cos(Kamera.z * bleibt); vec2 K = (mat2(cs, -sn, sn, cs) * P / (1.0 + Kamera.w * bleibt) - Kamera.xy * bleibt) / vec2(asp, 1.0) + 0.5;
    vec3 oben = lin(texture(SanftSampler, vec2(0.5, 0.86)).rgb), unten = lin(texture(SanftSampler, vec2(0.5, 0.12)).rgb); float hell = clamp(dot(oben + unten, vec3(0.3, 0.59, 0.11)) * 1.3, 0.30, 1.0);
    vec3 welt = mix(texture(AltSampler, spiegel(K)).rgb, texture(SanftSampler, spiegel(K)).rgb, Zeit.x * bleibt);
    // Perle im Flug, hinter der Figur
    if (Perle.w > 0.0 && ab < 0.28) {
        vec4 hq = vec4(-Dreh.xyz, Dreh.w); vec2 pm = Perle.xy * (-F / Perle.z), pv = PerleVor.xy * (-F / PerleVor.z); float nah = max(-Perle.w / Perle.z, -PerleVor.w / PerleVor.z) * F * 0.56 + length(pm - pv) + 0.01; vec4 sum = vec4(0.0), mi = vec4(2.0), ma = vec4(-1.0); int z = 0; float korn = fract(52.9829189 * fract(dot(gl_FragCoord.xy, vec2(0.06711056, 0.00583715))));
        if (length(P - pm) < nah) { for (int i = 0; i < 8; i++) { float k = fract(korn + float(i) * 0.6180340); vec3 rd = normalize(vec3(P + (fract(0.5 + float(i) * vec2(0.7548777, 0.5698403)) - 0.5) / OutSize.y, -F)), N, c, m = mix(Perle.xyz, PerleVor.xyz, k), sk = vec3(1.0, -1.0, 1.0) / (Perle.w / 16.0); bool hit = scheibe(dreh(hq, -m) * sk + vec3(8.0, 8.0, 0.5), dreh(hq, rd) * sk, N, c); N = dreh(Dreh, N * vec3(1.0, -1.0, 1.0));
            vec4 e = hit ? vec4(licht(c, N, rd, oben, unten, hell), 1.0) : vec4(0.0); sum += e; mi = min(mi, e); ma = max(ma, e); z++; if (i == 2 && all(lessThan(ma - mi, vec4(0.035)))) break; }
        sum /= float(max(z, 1)); if (ab >= 0.0) sum *= step(zufall(floor(P * 90.0)), 1.0 - ab / 0.28); welt = welt * (1.0 - sum.a) + sum.rgb; }
    }
    if (P.x > StaubFeld.x && P.y > StaubFeld.y && P.x < StaubFeld.z && P.y < StaubFeld.w) for (int i = 0; i < 16; i++) { vec4 s = Staub[i]; vec2 q = (P - s.xy) / max(s.z, 1e-4); if (s.z <= 0.0 || max(abs(q.x), abs(q.y)) >= 0.5) continue; bool funke = s.w > 99.0; if (funke && abs(q.x) > 0.17 && abs(q.y) > 0.17) continue;
        vec3 c = funke ? mix(vec3(0.60, 0.95, 0.86), vec3(0.17, 0.48, 0.42), step(0.5, zufall(vec2(s.w, 2.0)))) : texture(AltSampler, vec2(0.18 + 0.64 * zufall(vec2(s.w, 3.0)), 0.05 + 0.12 * zufall(vec2(s.w, 9.0))) + floor(q * 4.0) / 4.0 * 0.014).rgb * (1.10 + 0.75 * zufall(vec2(s.w, 5.0))); welt = mix(welt, c, bleibt * (funke ? 0.55 + 0.45 * sin(t * 70.0 + s.w * 2.4) : 1.0)); }
    vec4 f = vec4(0.0); vec2 kp = (K - 0.5) * vec2(asp, 1.0); if (kp.x > Feld.x && kp.y > Feld.y - 0.1 && kp.x < Feld.z + 0.1 && kp.y < Feld.w) f = texture(FigurSampler, K);
    if (ab >= 0.0) f *= step(zufall(floor(P * 90.0)), 1.0 - ab / 0.28);
    fragColor = vec4(welt * (1.0 - f.a) + f.rgb, 1.0);
}
