#include <minecraft:globals.glsl>
// Gedaechtnis: 0 = Beginn, 1 = Teleport, 2 = letzte Zeit, 3 = letzter Ort, 4 = angekommen, 5 = abgebrochen (a = schon passiert), 6 = hoechster Platz der Kamera seit dem Teleport, 7 = Beginn der Kamerafahrt,
// 8 = Ausgleich der Spieluhr, 9 = uebliche Dauer eines Bildes, 10 = Startsignal war im letzten Bild da. Ohne Startsignal schlaeft der Effekt und zeigt das Bild unveraendert
vec3 packe(float v) { v = clamp(v, 0.0, 0.99999994) * 16777216.0; return vec3(floor(v / 65536.0), floor(mod(v, 65536.0) / 256.0), floor(mod(v, 256.0))) / 255.0; }
float lies(vec3 c) { vec3 b = floor(c * 255.0 + 0.5); return (b.r * 65536.0 + b.g * 256.0 + b.b) / 16777216.0; }
float jetzt() { return fract(GameTime) * 24000.0; }
// Der Server stellt die Spieluhr jede Sekunde nach, nach einem Haenger um viele Ticks. Der Ausgleich faengt den Sprung ab: zurueckgestellt laeuft die eigene Zeit einfach weiter, vorgestellt holt sie weich auf
float ausgleich(sampler2D s) { vec4 p = texelFetch(s, ivec2(8, 0), 0); return p.a > 0.5 ? lies(p.rgb) * 256.0 - 128.0 : 0.0; }
float seit(float nun, vec4 p) { return mod(nun - lies(p.rgb) * 24000.0 + 48000.0, 24000.0); }
// Wie viele Bloecke die Kamera unter ihrem hoechsten Platz ist, -1 = unbekannt; und der Bruchteil des Ticks
float tief(sampler2D s) { vec4 p = texelFetch(s, ivec2(6, 0), 0); return p.a > 0.5 ? (lies(p.rgb) - 0.25) * 2048.0 - float(CameraBlockPos.y) + CameraOffset.y : -1.0; }
float anteil() { return fract(jetzt()); }
// Sekunden seit Spalte 0 der Kamerafahrt, so wie der Client sie gerade zeigt, -1 = unbekannt
float bahn(sampler2D s) { vec4 p = texelFetch(s, ivec2(7, 0), 0); return p.a > 0.5 ? seit(jetzt() + ausgleich(s), p) / 20.0 : -1.0; }
float weich(float x) { x = clamp(x, 0.0, 1.0); return x * x * x * (x * (x * 6.0 - 15.0) + 10.0); }
// Der Ton beginnt mit dem Startsignal, Wemmbu kommt VORLAUF Ticks spaeter
const float VORLAUF = 6.0, WURF = VORLAUF + 44.0;
float vorher(sampler2D s, int i) { vec4 p = texelFetch(s, ivec2(i, 0), 0); float a = seit(jetzt() + ausgleich(s) - (i == 0 ? VORLAUF : 0.0), p); return p.a < 0.5 ? -1.0 : a > 23000.0 ? (i == 0 ? -1.0 : 0.0) : a / 20.0; }
const float VOR = 1.7, ZU = 1.25, HALT = 0.75, AUF = 2.0;
float zu(float t) { return 0.14 * weich(t / VOR) + 0.86 * weich((t - VOR) / ZU); }
// 0 = scharf, 1 = ganz unscharf
float grad(sampler2D s) { float t = vorher(s, 0), da = vorher(s, 4), ab = vorher(s, 5); if (da >= 0.0) return 1.0 - weich((da - HALT) / AUF); return ab >= 0.0 ? zu(t - ab) * (1.0 - weich(ab / 0.6)) : zu(t); }
