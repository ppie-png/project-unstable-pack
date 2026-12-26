#version 330
#extension GL_ARB_separate_shader_objects : require
#include <unstable:uhr.glsl>
layout(std140) uniform SamplerInfo { vec2 OutSize; vec2 InSize; };
layout(location = 0) in vec2 texCoord;
layout(location = 0) out vec4 fragColor;
uniform sampler2D InSampler;
layout(std140) uniform Weich { vec2 Richtung; float Weite; };
void main() { vec4 s = vec4(0.0); float g = 0.0; for (int i = -12; i <= 12; i++) { float w = exp(-float(i * i) / 60.0); s += texture(InSampler, texCoord + Richtung * Weite * float(i) / 12.0 / vec2(1.7778, 1.0)) * w; g += w; } fragColor = s / g; }
