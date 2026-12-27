// Aufprall: ein harter Schlag nach unten, dann klingt das Zittern aus (Neigung, Gier, Rollen in Bogenmass)
vec3 beben(float s) {
    if (s <= 0.0) return vec3(0.0);
    return vec3(0.036 * exp(-s / 0.12) * cos(s * 53.0) + 0.012 * exp(-s / 0.15) * sin(s * 118.0 + 0.7), 0.028 * exp(-s / 0.15) * sin(s * 66.0 + 0.9) + 0.008 * exp(-s / 0.17) * sin(s * 139.0 + 2.1), 0.044 * exp(-s / 0.16) * sin(s * 41.0 + 0.5));
}
// Zittern nach dem Aufschlag der Perle und noch einmal, wenn das Glas zerplatzt; hinten: Sekunden seit dem Aufschlag und seit dem Zerplatzen
void stoss(sampler2D st, out vec4 ort, out vec4 tempo) {
    float s = schlag(st), p = vorher(st, 11); ort = vec4(beben(s) * 0.45 + beben(p) * 0.90, s); tempo = vec4(s < 0.004 ? vec3(0.0) : ((beben(s + 0.004) - beben(s - 0.004)) * 0.45 + (p < 0.004 ? vec3(0.0) : (beben(p + 0.004) - beben(p - 0.004)) * 0.90)) / 0.008, p);
}
