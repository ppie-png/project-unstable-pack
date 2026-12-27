#version 330
#extension GL_ARB_separate_shader_objects : require
#include <unstable:uhr.glsl>
layout(std140) uniform SamplerInfo { vec2 OutSize; vec2 InSize; };
layout(location = 0) in vec2 texCoord;
layout(location = 0) out vec4 fragColor;
uniform sampler2D StandSampler; uniform sampler2D WegSampler; uniform sampler2D InSampler; uniform sampler2D AltSampler;
#include <unstable:parrot.glsl>
// Der alte Ort bleibt stehen, sobald teleportiert wurde. Im Flug laeuft das Bild wieder mit, damit beim Aufprall das letzte auf dem Glas stehen bleibt.
// Meldet der Server im selben Bild schon den eigenen Blick (zweites "da", etwa nach einem Haenger), bleibt das Flugbild davor stehen
void main() {
    float da = vorher(StandSampler, 4); bool selbst = da > 1.05 && distance(texelFetch(InSampler, ivec2(0), 0).rgb, vec3(1.0, 0.0, 0.2)) < 0.01;
    fragColor = vorher(StandSampler, 1) < 0.0 || da > BLICK + 0.05 && schlag(StandSampler) < 0.001 && !selbst ? texture(InSampler, texCoord) : texture(AltSampler, texCoord);
}
