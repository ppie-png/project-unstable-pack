#version 330
#extension GL_ARB_separate_shader_objects : require
#include <unstable:uhr.glsl>
layout(std140) uniform SamplerInfo { vec2 OutSize; vec2 InSize; };
layout(location = 0) in vec2 texCoord;
layout(location = 1) flat in vec4 Flug;
layout(location = 2) flat in vec4 Perle;
layout(location = 3) flat in vec4 Dreh;
layout(location = 4) flat in vec4 Funke[16];
layout(location = 20) flat in vec4 Vor[8];
layout(location = 0) out vec4 fragColor;
uniform sampler2D InSampler; uniform sampler2D PerleSampler;
const float F = 0.714;
vec2 spiegel(vec2 u) { return 1.0 - abs(mod(u, 2.0) - 1.0); }
// Der Flug zum Spawn: das echte Bild der neuen Welt, zu den Raendern hin verwischt wie in einem Tunnel, davor die Perle mit ihrer Funkenspur
void main() {
    if (Flug.x < 0.0) { fragColor = vec4(0.0, 0.0, 0.0, 1.0); return; }
    vec2 asp = vec2(OutSize.x / OutSize.y, 1.0), P = (texCoord - 0.5) * asp / Flug.w; float r = length(P), korn = fract(52.9829189 * fract(dot(gl_FragCoord.xy, vec2(0.06711056, 0.00583715))));
    // Eine Wand im Abstand Flug.z zieht im Bild mit P * r * Tempo / (Abstand * F) nach aussen
    vec2 v = P * r * Flug.y / (Flug.z * F) / 72.0; float l = length(v); vec3 c; if (l < 0.0012) c = texture(InSampler, spiegel(P / asp + 0.5)).rgb;
    else { v *= min(1.0 + 0.8 * smoothstep(0.03, 0.12, l), 0.30 / l); c = vec3(0.0); for (int i = 0; i < 20; i++) c += texture(InSampler, spiegel((P + v * ((float(i) + korn) / 20.0 - 0.5)) / asp + 0.5)).rgb; c /= 20.0; }
    for (int i = 15; i >= 0; i--) { vec4 f = Funke[i]; if (f.z <= 0.0) continue; vec2 a = (i & 1) == 0 ? Vor[i >> 1].xy : Vor[i >> 1].zw, d = f.xy - a, q = P - a; float g = length(d); vec2 e = g > 1e-4 ? d / g : vec2(1.0, 0.0), z = vec2(dot(q, e), dot(q, vec2(-e.y, e.x))); if (g < f.z) z = P - f.xy + vec2(g * 0.5, 0.0); if (z.x < -f.z || z.x > g + f.z || abs(z.y) > f.z) continue;
        vec3 h = f.w > 0.55 ? vec3(0.62, 0.98, 0.86) : f.w > 0.25 ? vec3(0.17, 0.80, 0.69) : vec3(0.06, 0.42, 0.38); c = mix(c, h, 0.30 + 0.60 * f.z * 2.0 / (g + f.z * 2.0)); }
    if (Perle.w > 0.0) { vec2 m = Perle.xy * (-F / Perle.z), q = (P - m) * -Perle.z / F / Perle.w; if (dot(q, q) < 0.6) { vec4 s = vec4(0.0); float px = -Perle.z / F / Perle.w / OutSize.y; for (int i = 0; i < 4; i++) { vec2 u = q + (vec2(i & 1, i >> 1) - 0.5) * 0.5 * px; u = vec2(Dreh.w * u.x + Dreh.z * u.y, Dreh.w * u.y - Dreh.z * u.x); vec2 t = floor(vec2(u.x + 0.5, 0.5 - u.y) * 16.0); if (t.x >= 0.0 && t.y >= 0.0 && t.x < 16.0 && t.y < 16.0) { vec4 e = texelFetch(PerleSampler, ivec2(t), 0); if (e.a > 0.5) s += vec4(e.rgb * (1.12 + 0.35 * (0.5 - t.y / 16.0)), 1.0); } } s *= 0.25; c = c * (1.0 - s.a) + s.rgb; } }
    fragColor = vec4(c, 1.0);
}
