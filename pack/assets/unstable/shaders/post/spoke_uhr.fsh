#version 330
#extension GL_ARB_separate_shader_objects : require
#include <unstable:uhr.glsl>
layout(std140) uniform SamplerInfo { vec2 OutSize; vec2 InSize; };
layout(location = 0) in vec2 texCoord;
layout(location = 0) out vec4 fragColor;
uniform sampler2D AltSampler; uniform sampler2D InSampler; uniform sampler2D WegSampler;
#include <unstable:spoke.glsl>
// Wie Wemmbus Uhr in uhr.fsh, dazu 6 und 13 = Platz der Kamera (x, z) bei "da", 11 = so weit schaut der Spieler am Anfang nach unten (steckt im Blau des Startsignals), plus eine Haelfte bei freiem Taghimmel (Gruen 0.9), 12 = der Server meldet, dass der Weg der Kamera versperrt ist, 14 = Landung
vec4 alt(int i) { return texelFetch(AltSampler, ivec2(i, 0), 0); }
void main() {
    int i = int(gl_FragCoord.x); vec3 hier = mod(vec3(CameraBlockPos), vec3(512.0, 64.0, 512.0)); float o = floor(lies(alt(3).rgb) * 16777216.0 + 0.5); vec3 dort = vec3(floor(o / 32768.0), mod(o, 64.0), mod(floor(o / 64.0), 512.0)), weit = abs(mod(hier - dort + vec3(256.0, 32.0, 256.0), vec3(512.0, 64.0, 512.0)) - vec3(256.0, 32.0, 256.0));
    vec3 ruf = texelFetch(InSampler, ivec2(0), 0).rgb; bool mitte = distance(ruf, vec3(1.0, 1.0, 0.2)) < 0.01, los = ruf.r < 0.01 && (ruf.g > 0.99 || abs(ruf.g - 0.9) < 0.01) && ruf.b > 0.15, signal = mitte || los, neu = signal && alt(10).a < 0.5, wach = alt(0).a > 0.5 && !neu, da = ruf.r > 0.99 && ruf.g < 0.01 && ruf.b > 0.15;
    float d = mod(jetzt() - lies(alt(2).rgb) * 24000.0 + 36000.0, 24000.0) - 12000.0, ueblich = alt(9).a > 0.5 ? lies(alt(9).rgb) * 4.0 : 0.33, aus = ausgleich(AltSampler); bool folgt = alt(2).a > 0.5 && abs(d) < 100.0 && !neu, sprung = folgt && abs(d - ueblich) > 0.6;
    if (sprung) aus -= d - ueblich; if (aus < 0.0) aus = min(aus + clamp(aus * -0.10, 0.05, 0.25) * (sprung ? ueblich : d), 0.0); aus = folgt ? clamp(aus, -127.0, 127.0) : 0.0;
    vec4 nun = vec4(packe(mod(jetzt() + aus + 24000.0, 24000.0) / 24000.0), 1.0);
    // Weg der Kamera seit "da", nur waagerecht: Ihre Hoehe aendert sich noch, denn sie schrumpft erst, wenn der Chunk um sie herum geladen ist
    vec2 ort = mod(vec2(CameraBlockPos.xz) - CameraOffset.xz, 512.0); float gefahren = alt(4).a < 0.5 ? 0.0 : length(abs(mod(ort - vec2(lies(alt(6).rgb), lies(alt(13).rgb)) * 512.0 + 256.0, 512.0) - 256.0)), b = bahn(AltSampler), seitda = vorher(AltSampler, 4); if (b > 600.0) b = 0.0; bool versperrt = alt(12).a > 0.5;
    bool ereignis = !wach ? false : i == 1 ? mitte || max(weit.x, max(weit.y, weit.z)) > 1.5 : i == 4 ? da : i == 5 ? distance(ruf, vec3(0.2, 0.0, 1.0)) < 0.01 : i == 12 ? da && ruf.b > 0.5 : i == 14 ? versperrt ? seitda >= AUFPRALL : gefahren > WEIT - 0.05 && b >= AUFPRALL - 0.02 || seitda > AUFPRALL + 1.2 : false;
    // Nach einem Weltwechsel ist das Gedaechtnis leer. Dort geht es mitten im Fall weiter
    if (i == 0) fragColor = neu ? vec4(packe(mod(jetzt() + aus - (mitte ? WURF + 10.0 : 0.0) + 24000.0, 24000.0) / 24000.0), 1.0) : alt(0); else if (i == 2) fragColor = vec4(packe(jetzt() / 24000.0), 1.0); else if (i == 3) fragColor = vec4(packe(((hier.x * 512.0 + hier.z) * 64.0 + hier.y) / 16777216.0), 1.0);
    else if (i == 6 || i == 13) fragColor = neu ? vec4(0.0) : alt(4).a > 0.5 ? alt(i) : vec4(packe((i == 6 ? ort.x : ort.y) / 512.0), 1.0);
    else if (i == 8) fragColor = vec4(packe((aus + 128.0) / 256.0), 1.0);
    else if (i == 9) fragColor = vec4(packe((folgt ? mix(ueblich, clamp(d, 0.0, sprung ? 1.5 : 3.9), sprung ? 0.25 : 0.1) : ueblich) / 4.0), 1.0);
    else if (i == 10) fragColor = vec4(signal ? 1.0 : 0.0);
    else if (i == 11) fragColor = neu && los ? vec4(packe(clamp((ruf.b - 0.2) * 1.3963, 0.0, 1.0) / 3.2 + (ruf.g < 0.95 ? 0.5 : 0.0)), 1.0) : neu ? vec4(0.0) : alt(11); // 0.2 = geradeaus, je 0.05 vier Grad
    else if (i == 7) {
        // Der Weg verraet, wo auf der Bahn der Client gerade ist: zwischen zwei Ticks laeuft er gerade von einem Platz zum naechsten
        float a = 0.0, e = AUFPRALL; fragColor = neu ? vec4(0.0) : alt(7);
        if (!neu && !versperrt && alt(14).a < 0.5 && gefahren > 0.004 && gefahren < WEIT - 0.01) { for (int k = 0; k < 18; k++) { float m = (a + e) * 0.5; if (weg(m) < gefahren) a = m; else e = m; } fragColor = vec4(packe(mod(jetzt() + aus - a * 20.0 + 48000.0, 24000.0) / 24000.0), 1.0); }
        // Stand die Leitung still, ist die Kamera schon gelandet, waehrend hier noch der Schacht laeuft: den Rest dreimal so schnell
        else if (!neu && !versperrt && alt(14).a < 0.5 && gefahren >= WEIT - 0.01 && alt(7).a > 0.5) fragColor = vec4(packe(mod(lies(alt(7).rgb) * 24000.0 - 2.0 * clamp(d, 0.0, 4.0) + 24000.0, 24000.0) / 24000.0), 1.0);
    }
    else fragColor = neu ? vec4(0.0) : alt(i).a < 0.5 && ereignis ? nun : alt(i);
}
