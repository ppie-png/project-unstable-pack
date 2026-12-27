// Ein harter Schlag nach unten, dann klingt das Zittern aus (Neigung, Gier, Rollen in Bogenmass)
vec3 beben(float s) {
    if (s <= 0.0) return vec3(0.0);
    return vec3(0.036 * exp(-s / 0.12) * cos(s * 53.0) + 0.012 * exp(-s / 0.15) * sin(s * 118.0 + 0.7), 0.028 * exp(-s / 0.15) * sin(s * 66.0 + 0.9) + 0.008 * exp(-s / 0.17) * sin(s * 139.0 + 2.1), 0.044 * exp(-s / 0.16) * sin(s * 41.0 + 0.5));
}
// Zittern beim Platscher und bei der Landung; hinten: Sekunden seit beiden
void stoss(sampler2D st, out vec4 ort, out vec4 tempo) {
    float s = schlag(st), z = zeige(st), p = z < 0.0 ? -1.0 : z - PLATSCH; ort = vec4(beben(s) * 1.0 + beben(p) * 0.62, s); tempo = vec4(((s < 0.004 ? vec3(0.0) : beben(s + 0.004) - beben(s - 0.004)) + (p < 0.004 ? vec3(0.0) : (beben(p + 0.004) - beben(p - 0.004)) * 0.62)) / 0.008, p);
}
