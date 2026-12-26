#version 330
#extension GL_ARB_separate_shader_objects : require
#include <unstable:uhr.glsl>
layout(std140) uniform SamplerInfo { vec2 OutSize; vec2 InSize; };
layout(location = 0) in vec2 texCoord;
layout(location = 0) out vec4 fragColor;
uniform sampler2D InSampler;
// Mittel ueber ein Feld, helle Stellen zaehlen mehr, damit Lichter Lichter bleiben
void main() { vec4 s = vec4(0.0); for (int x = 0; x < 6; x++) for (int y = 0; y < 6; y++) { vec3 c = texture(InSampler, texCoord + (vec2(x, y) - 2.5) / 6.0 / OutSize).rgb; float w = 0.25 + pow(dot(c, vec3(0.3, 0.59, 0.11)), 3.0) * 3.0; s += vec4(c * w, w); } fragColor = vec4(s.rgb / s.a, 1.0); }
