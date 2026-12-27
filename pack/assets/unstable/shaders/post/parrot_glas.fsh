#version 330
#extension GL_ARB_separate_shader_objects : require
layout(std140) uniform SamplerInfo { vec2 OutSize; vec2 InSize; };
layout(location = 0) in vec2 texCoord;
layout(location = 1) flat in vec4 Stoss;
layout(location = 2) flat in vec4 StossTempo;
layout(location = 3) flat in uvec4 Kreis[16];
layout(location = 0) out vec4 fragColor;
uniform sampler2D InSampler; uniform sampler2D AltSampler; uniform sampler2D ScherbenSampler;
#include <unstable:glas.glsl>
vec3 dreh(vec4 q, vec3 v) { return v + 2.0 * cross(q.xyz, cross(q.xyz, v) + q.w * v); }
vec2 spiegel(vec2 u) { return 1.0 - abs(mod(u, 2.0) - 1.0); }
vec2 asp;
// Feld des Bruchmusters an dieser Stelle der Scheibe
vec3 feld(vec2 g) { vec2 u = g / asp + 0.5, n = vec2(textureSize(ScherbenSampler, 0)); if (any(lessThan(u, vec2(0.0))) || any(greaterThanEqual(u, vec2(1.0)))) return vec3(-1.0, 9.0, 0.0); vec3 t = texelFetch(ScherbenSampler, ivec2(u.x * n.x, (1.0 - u.y) * (n.y - 1.0)), 0).rgb * 255.0; return vec3(floor(t.x + 0.5), t.y / 220.0, t.z); }
// Das letzte Bild des Flugs, auf dem Glas festgehalten; jede Scherbe bricht es ein wenig anders
vec3 druck(vec2 g, int i, float k) { vec4 z = frei(i); return texture(AltSampler, spiegel((g * (1.0 + (z.x - 0.5) * 0.05 * k) + (z.yz - 0.5) * 0.030 * k) / asp + 0.5)).rgb * (1.0 + (z.w - 0.45) * 0.24 * k); }
const vec3 RAND = vec3(0.86, 0.97, 1.0);
void main() {
    asp = vec2(OutSize.x / OutSize.y, 1.0); vec2 P = (texCoord - 0.5) * asp; float s = Stoss.w, p = StossTempo.w; if (s < 0.0 || p > 0.6) { fragColor = vec4(texture(InSampler, texCoord).rgb, 1.0); return; }
    if (p < 0.0) { // Spruenge laufen vom Einschlag nach aussen
        vec2 g = P / (1.0 + 0.05 * exp(-s / 0.05)) - Stoss.yx * vec2(0.7, 0.7); g += vec2(g.y, -g.x) * Stoss.z; vec3 f = feld(g); float weit = 1.12 * (1.0 - exp(-s / 0.032)), k = smoothstep(0.0, 0.05, weit - f.y); if (f.x < 0.0) { fragColor = vec4(texture(AltSampler, spiegel(g / asp + 0.5)).rgb, 1.0); return; }
        // erst reissen die Strahlen, dann springen die Querspruenge
        vec3 c = druck(g, int(f.x), k); if (f.z > 200.0 && f.y < (f.z > 240.0 ? weit : weit * 1.25 - 0.30)) c = mix(c, RAND, 0.86 - 0.30 * f.y); else if (f.z > 100.0) c = mix(c, RAND, 0.20 * k); if (f.y < 0.030 && f.y < weit) c = mix(c, RAND, 0.8); fragColor = vec4(c, 1.0); return; }
    vec4 sum = vec4(0.0); float korn = fract(52.9829189 * fract(dot(gl_FragCoord.xy, vec2(0.06711056, 0.00583715)))); int wer[12]; int n = 0;
    for (int i = 0; i < 64 && n < 12; i++) { uint k = Kreis[i >> 2][i & 3]; if (k == 0u) continue; vec3 z = vec3(k & 1023u, k >> 10u & 1023u, k >> 20u) / 1023.0; vec2 d = P - (z.xy - 0.5) * 6.0; if (dot(d, d) < z.z * z.z * 9.0) wer[n++] = i; }
    if (n > 0) for (int j = 0; j < 4; j++) {
        vec3 rd = normalize(vec3(P + (fract(0.5 + float(j) * vec2(0.7548777, 0.5698403)) - 0.5) / OutSize.y, -GF)); float t = max(p - fract(korn + float(j) * 0.6180340) * 0.010, 0.0), best = 1e5, deckt = 0.0; vec3 c = vec3(0.0);
        for (int a = 0; a < n; a++) { int i = wer[a]; vec2 m0; float r; platz(i, asp, m0, r); vec3 m; vec4 q; scherbe(i, m0, t, m, q); vec4 qi = vec4(-q.xyz, q.w); vec3 o = dreh(qi, -m), d = dreh(qi, rd); if (abs(d.z) < 1e-4) continue;
            for (int e = 0; e < 2; e++) { float h = ((e == 0 ? 0.0 : 0.012) * sign(-o.z) * -1.0 - o.z) / d.z; if (h <= 0.0 || h >= best) continue; vec2 g = o.xy + d.xy * h; if (dot(g, g) > r * r) continue; vec3 f = feld(g + m0); if (int(f.x) != i) continue;
                vec3 N = dreh(q, vec3(0.0, 0.0, 1.0)); if (dot(N, rd) > 0.0) N = -N; float hell = 1.0 + 0.60 * (dot(N, vec3(-0.396, 0.736, 0.547)) - 0.547), glanz = pow(max(dot(reflect(rd, N), normalize(vec3(-0.30, 0.70, 0.60))), 0.0), 18.0), schraeg = pow(1.0 - abs(dot(N, rd)), 3.0);
                // Das festgehaltene Bild verblasst schnell, uebrig bleibt klares Glas mit hellen Kanten
                float klar = smoothstep(0.08, 0.34, p), licht = clamp(0.75 * glanz + 0.35 * schraeg, 0.0, 0.85); deckt = 0.15; vec3 b = mix(druck(g + m0, i, 1.0), vec3(0.80, 0.94, 0.98), klar) * hell;
                if (e == 1) { b = mix(b, vec3(0.52, 0.76, 0.82) * hell, 0.85); deckt = 0.65; } else if (f.z > 200.0) { b = mix(b, RAND * hell, 0.72); deckt = 0.90; } else if (f.z > 100.0) { b = mix(b, RAND, 0.30 + 0.4 * glanz); deckt = 0.50; }
                c = mix(b, RAND, licht); deckt = mix(1.0, max(deckt, licht), klar); best = h; break; } }
        if (best < 9e4) sum += vec4(c * deckt, deckt);
    }
    sum *= 0.25 * (1.0 - smoothstep(0.42, 0.60, p)); fragColor = vec4(texture(InSampler, texCoord).rgb * (1.0 - sum.a) + sum.rgb, 1.0);
}
