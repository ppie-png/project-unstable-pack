#version 330
#extension GL_ARB_separate_shader_objects : require
#include <minecraft:fullscreen_triangle.glsl>
uniform sampler2D TiefeSampler;
#include <unstable:hand.glsl>
layout(location = 0) out vec2 texCoord;
layout(location = 1) flat out float Arm;
void main() { vec2 p = fullscreen_triangle_position(); gl_Position = vec4(p, 0.0, 1.0); texCoord = p * 0.5 + 0.5; Arm = armfrei(TiefeSampler); }
