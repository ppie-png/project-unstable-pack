#version 330
#extension GL_ARB_separate_shader_objects : require
#include <unstable:uhr.glsl>
layout(std140) uniform SamplerInfo { vec2 OutSize; vec2 InSize; };
layout(location = 0) in vec2 texCoord;
layout(location = 0) out vec4 fragColor;
uniform sampler2D StandSampler; uniform sampler2D KleinSampler; uniform sampler2D AltSampler;
// Farben des alten Ortes festhalten, sobald teleportiert wurde
void main() { fragColor = vorher(StandSampler, 1) < 0.0 ? texture(KleinSampler, texCoord) : texture(AltSampler, texCoord); }
