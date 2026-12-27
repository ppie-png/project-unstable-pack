// Das Glas liegt als Scheibe im Abstand GF genau vor dem Bild und zerspringt vom Einschlag in der Mitte aus. Muster aus scherben.png
const float GF = 0.8;
vec4 frei(int i) { vec4 p = fract(float(i + 1) * vec4(0.7548777, 0.5698403, 0.3819660, 0.8191725)); return fract((p + p.yzwx * 7.31) * 3.17); }
void platz(int i, vec2 asp, out vec2 c, out float r) { vec3 v = texelFetch(ScherbenSampler, ivec2(i, textureSize(ScherbenSampler, 0).y - 1), 0).rgb; c = (v.xy - 0.5) * asp; r = v.b * max(asp.x / 1.7778, 1.0); }
// Ort und Drehung einer Scherbe, s Sekunden nach dem Zerplatzen: es reisst sie auseinander und dir entgegen, so ist der Blick schnell frei
void scherbe(int i, vec2 c, float s, out vec3 m, out vec4 q) {
    vec4 z = frei(i); float r = length(c); vec2 n = c / max(r, 1e-3); s = max(s - 0.045 * r, 0.0); float e = s * 0.56 + 0.090 * (1.0 - exp(-s / 0.055));
    m = vec3(c + n * (1.55 * exp(-r * 1.8) + 0.42) * (0.65 + 0.7 * z.x) * e, -GF + (0.95 * exp(-r * 1.5) + 0.95) * (0.60 + 0.75 * z.y) * e); m.y += (0.30 * z.w) * e - 2.0 * s * s;
    float w = (2.4 + 7.5 * z.z) * (s + 0.050 * (1.0 - exp(-s / 0.05))); vec3 a = normalize(vec3(-n.y, n.x, 0.0) + (z.wxy - 0.5) * vec3(1.3, 1.3, 1.6)); q = vec4(a * sin(w * 0.5), cos(w * 0.5));
}
