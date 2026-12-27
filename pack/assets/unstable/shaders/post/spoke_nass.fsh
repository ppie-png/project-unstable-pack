#version 330
#extension GL_ARB_separate_shader_objects : require
#include <unstable:uhr.glsl>
uniform sampler2D StandSampler; uniform sampler2D WegSampler;
#include <unstable:spoke.glsl>
#include <unstable:nass.glsl>
layout(std140) uniform SamplerInfo { vec2 OutSize; vec2 InSize; };
layout(location = 0) in vec2 texCoord;
layout(location = 1) flat in vec4 Stoss;
layout(location = 2) flat in vec4 StossTempo;
layout(location = 3) flat in vec4 Zeit;
layout(location = 4) flat in vec4 Mund;
layout(location = 5) flat in uvec4 Kreis[16];
layout(location = 21) flat in vec4 Kamera;
layout(location = 0) out vec4 fragColor;
uniform sampler2D InSampler;
vec3 dreh(vec4 q, vec3 v) { return v + 2.0 * cross(q.xyz, cross(q.xyz, v) + q.w * v); }
vec2 spiegel(vec2 u) { return 1.0 - abs(mod(u, 2.0) - 1.0); }
void main() {
    float asp = OutSize.x / OutSize.y, korn = fract(52.9829189 * fract(dot(gl_FragCoord.xy, vec2(0.06711056, 0.00583715)))); vec2 P = (texCoord - 0.5) * vec2(asp, 1.0); vec3 c;
    // vom Schlag durchgeschuettelt
    vec2 nick = vec2(P.x * P.y / F, F + P.y * P.y / F), gier = vec2(F + P.x * P.x / F, P.x * P.y / F), dreht = vec2(-P.y, P.x), v = (nick * StossTempo.x + gier * StossTempo.y + dreht * StossTempo.z) / 72.0; float f = Stoss.w; v += P * (f >= 0.0 ? 0.20 * exp(-f / 0.045) : 0.0); P -= nick * Stoss.x + gier * Stoss.y + dreht * Stoss.z; float l = length(v);
    if (l < 0.0012) c = texture(InSampler, spiegel(P / vec2(asp, 1.0) + 0.5)).rgb; else { v *= min(1.0, 0.26 / l); c = vec3(0.0); for (int i = 0; i < 14; i++) c += texture(InSampler, spiegel((P + v * ((float(i) + korn) / 14.0 - 0.5)) / vec2(asp, 1.0) + 0.5)).rgb; c /= 14.0; }
    // Tropfen: der naechste gewinnt, vier Strahlen ueber die Belichtung
    float t = Zeit.x, s = Zeit.y; P = kamera(P, Kamera); int L[10], z = 0; for (int i = 0; i < 16; i++) { uvec4 k = Kreis[i]; if ((k.x | k.y | k.z | k.w) == 0u) continue; for (int j = 0; j < 4; j++) { uint u = k[j]; if (u == 0u) continue; vec3 e = vec3(u & 1023u, u >> 10u & 1023u, u >> 20u) / 1023.0; vec2 d = P - (e.xy - 0.5) * 6.0; if (dot(d, d) < e.z * e.z * 9.0 && z < 10) L[z++] = i * 4 + j; } }
    if (z > 0) { vec4 sum = vec4(0.0); for (int n = 0; n < 5; n++) { float k = (float(n) + korn) / 5.0 * 0.012; vec3 rd = normalize(vec3(P + (fract(0.5 + float(n) * vec2(0.7548777, 0.5698403)) - 0.5) / OutSize.y / Kamera.w, -F)); float tb = 1e5; vec4 e = vec4(0.0);
        for (int i = 0; i < z; i++) { vec3 m; float r; vec4 q; tropfen(L[i], t - k, s < 0.0 ? s : max(s - k, 0.0), Mund.xyz, Zeit.w, m, r, q); if (r < 0.02) continue; vec4 iq = vec4(-q.xyz, q.w); vec3 o = dreh(iq, -m), d = dreh(iq, rd); d += vec3(equal(d, vec3(0.0))) * 1e-6; vec3 a = (-vec3(r) - o) / d, b = (vec3(r) - o) / d, lo = min(a, b), hi = max(a, b); float tn = max(max(lo.x, lo.y), lo.z); if (tn <= 0.5 || tn > min(min(hi.x, hi.y), hi.z) || tn > tb) continue; tb = tn;
            vec3 N = dreh(q, lo.x == tn ? vec3(-sign(d.x), 0.0, 0.0) : lo.y == tn ? vec3(0.0, -sign(d.y), 0.0) : vec3(0.0, 0.0, -sign(d.z))), p = abs(o + d * tn) / r; float nl = max(dot(N, normalize(vec3(-0.42, 0.78, 0.58))), 0.0), kante = smoothstep(0.80, 0.97, min(max(p.x, p.y), max(max(min(p.x, p.y), min(p.y, p.z)), min(p.x, p.z))));
            if (t < 1.7) e = vec4(mix(vec3(0.36, 0.25, 0.17), vec3(0.60, 0.44, 0.31), hz(L[i], 6.0)) * (0.55 + 0.65 * nl) * Zeit.z, 1.0);
            else if (L[i] > 47) { float h = hz(L[i], 6.0); vec3 f = h > 0.66 ? vec3(0.62, 0.98, 0.86) : h > 0.33 ? vec3(0.17, 0.72, 0.62) : vec3(0.05, 0.34, 0.31); e = vec4(f * (0.62 + 0.62 * nl), 1.0); }
            else if (hz(L[i], 7.0) > 0.74) e = vec4(vec3(0.86, 0.95, 1.0) * (0.66 + 0.42 * nl), 1.0);
            else { vec3 h = texture(InSampler, spiegel((P + N.xy * 0.045) / vec2(asp, 1.0) + 0.5)).rgb; e = vec4(mix(h, vec3(0.16, 0.52, 0.93), 0.52) * (0.72 + 0.50 * nl) + vec3(0.55, 0.75, 0.85) * (0.16 * kante + 0.5 * pow(max(dot(N, normalize(vec3(-0.42, 0.78, 0.58) - rd)), 0.0), 20.0)), 1.0); } }
        sum += e; } sum /= 5.0; c = c * (1.0 - sum.a) + sum.rgb; }
    fragColor = vec4(c, 1.0);
}
