#version 330
#extension GL_ARB_separate_shader_objects : require
#include <unstable:uhr.glsl>
layout(std140) uniform SamplerInfo { vec2 OutSize; vec2 InSize; };
layout(location = 0) in vec2 texCoord;
layout(location = 0) out vec4 fragColor;
uniform sampler2D InSampler;
layout(std140) uniform Ruf { vec3 Farbe; };
void main() { fragColor = vec4(gl_FragCoord.x < 1.0 && gl_FragCoord.y < 1.0 ? Farbe : texelFetch(InSampler, ivec2(gl_FragCoord.xy), 0).rgb, 1.0); }
