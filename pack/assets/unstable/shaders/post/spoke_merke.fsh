#version 330
#extension GL_ARB_separate_shader_objects : require
#include <unstable:uhr.glsl>
layout(std140) uniform SamplerInfo { vec2 OutSize; vec2 InSize; };
layout(location = 0) in vec2 texCoord;
layout(location = 1) flat in float Arm;
layout(location = 0) out vec4 fragColor;
uniform sampler2D StandSampler; uniform sampler2D InSampler; uniform sampler2D AltSampler; uniform sampler2D TiefeSampler;
#include <unstable:hand.glsl>
// Ohne den Arm: Wo er ist, geht das Bild neben ihm gespiegelt weiter, von links und rechts weich ineinander
float Grenze;
bool arm(vec2 u) { vec2 p = 4.0 / OutSize; for (int i = 0; i < 9; i++) if (texture(TiefeSampler, u + vec2(i % 3 - 1, i / 3 - 1) * p).r > Grenze) return true; return false; }
vec4 neben(vec2 u, float s) { for (int i = 1; i < 96; i++) { vec2 e = u + vec2(float(i) * s / 160.0, 0.0); if (e.x < 0.0 || e.x > 1.0) break; if (!arm(e)) { vec2 g = vec2(2.0 * e.x - u.x, u.y); return vec4(texture(InSampler, g.x < 0.0 || g.x > 1.0 || arm(g) ? e : g).rgb, float(i)); } } return vec4(0.0, 0.0, 0.0, 1e4); }
vec3 ohne(vec2 u) {
    Grenze = grenze(TiefeSampler, u.y); if (Arm < 0.5 || !arm(u)) return texture(InSampler, u).rgb;
    vec4 l = neben(u, -1.0), r = neben(u, 1.0); return min(l.a, r.a) > 1e3 ? texture(InSampler, u).rgb : mix(l.rgb, r.rgb, l.a / (l.a + r.a));
}
// Sobald sich der Deckel hebt, bleibt der alte Ort stehen: Das Loch gehoert zu genau diesem Bild. Unter Wasser ist er vergessen, dann kommt das Licht vom Spawn.
// Nach einem Weltwechsel (Platz 11 leer) gibt es kein altes Bild, dort gilt das erste neue
void main() { bool frisch = vorher(StandSampler, 1) < 0.0 && (vorher(StandSampler, 0) < 0.0 || texelFetch(StandSampler, ivec2(11, 0), 0).a < 0.5) || vorher(StandSampler, 4) > 0.35; fragColor = !frisch ? texture(AltSampler, texCoord) : vec4(texelFetch(StandSampler, ivec2(0), 0).a > 0.5 && vorher(StandSampler, 4) < 0.0 ? ohne(texCoord) : texture(InSampler, texCoord).rgb, 1.0); }
