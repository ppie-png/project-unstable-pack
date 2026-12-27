#version 330
#extension GL_ARB_separate_shader_objects : require
#include <minecraft:fullscreen_triangle.glsl>
#include <unstable:uhr.glsl>
layout(std140) uniform SamplerInfo { vec2 OutSize; vec2 InSize; };
uniform sampler2D StandSampler; uniform sampler2D WegSampler; uniform sampler2D SanftSampler; uniform sampler2D TiefeSampler;
#include <unstable:hand.glsl>
#include <unstable:spoke.glsl>
layout(location = 0) out vec2 texCoord;
layout(location = 1) flat out vec4 Zeit;
layout(location = 2) flat out vec4 Kamera;
layout(location = 3) flat out vec4 Blick;
layout(location = 4) flat out vec4 Hoehe;
layout(location = 5) flat out vec4 Himmel;
layout(location = 6) flat out vec4 Grund;
layout(location = 7) flat out vec4 Fahrt;
layout(location = 8) flat out float Arm;
void main() {
    vec2 p = fullscreen_triangle_position(); gl_Position = vec4(p, 0.0, 1.0); texCoord = p * 0.5 + 0.5;
    float t = vorher(StandSampler, 0), s = zeige(StandSampler), w = phi(StandSampler), vor = 0.014, t0 = max(t - vor, 0.0); vec3 k = spalte(t, -1.0); bool wach = t >= 0.0;
    Arm = t < 0.3 ? armfrei(TiefeSampler) : 0.0; Zeit = vec4(wach ? lesen(WegSampler, k, 48) : 0.0, vorher(StandSampler, 5), t, s); Kamera = kamerabild(t, s, w, Zeit.y >= 0.0 ? 1.0 - weich(Zeit.y / 0.45) : 1.0);
    Blick = vec4(neigung(t, w), neigung(t0, w), rollen(t), rollen(t0)); Hoehe = vec4(G - tiefe(t) * BL, G - tiefe(t0) * BL, w, 0.0);
    // Farbe ueber dir: das Hellste vom oberen Bildrand, damit es unter freiem Himmel der Himmel ist und nicht der Baum davor
    vec3 h = vec3(0.0); float beste = -1.0; for (int i = 0; i < 9; i++) { vec3 c = texture(SanftSampler, vec2(0.06 + 0.11 * float(i), 0.95)).rgb; float l = dot(c, vec3(0.25, 0.45, 0.30)); if (l > beste) { beste = l; h = c; } }
    // Schaut der Spieler nach unten, ist der Himmel nicht im Bild. In einer Hoehle bleibt es ueber dir hell genug, dass Spoke sich abhebt
    if (tag(StandSampler)) h = mix(vec3(0.40, 0.61, 1.0), h, smoothstep(0.12, 0.30, h.b - h.r) * smoothstep(0.35, 0.5, beste)); h += vec3(0.30, 0.33, 0.38) * smoothstep(0.36, 0.05, beste); Himmel = vec4(h, beste);
    vec3 g = vec3(0.0); for (int i = 0; i < 5; i++) g += texture(SanftSampler, vec2(0.18 + 0.12 * float(i), 0.16)).rgb * 0.2; Grund = vec4(g, clamp(dot(h + g, vec3(0.3, 0.59, 0.11)) * 0.95, 0.62, 1.0));
    // Fahrt am Spawn: Bloecke bis zum Rand jetzt und davor, Neigung der echten Kamera jetzt und davor
    float s0 = max(s - vor, PLATSCH); Fahrt = s < 0.0 ? vec4(9.0, 9.0, 0.0, 0.0) : vec4(fahrtwert(s, 77) * 50.0, fahrtwert(s0, 77) * 50.0, fahrtwert(s, 80) * 1.6, fahrtwert(s0, 80) * 1.6);
}
