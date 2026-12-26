// Bewegung aus der Textur: jede Spalte ein Sechzigstel, jede Zeile ein Wert mit 24 Bit
const float BILDER = 60.0;
const float SCHLEIFE_AB = 168.0, SCHLEIFE_LANG = 60.0;
float wert(sampler2D s, int x, int y) { vec3 b = floor(texelFetch(s, ivec2(x, y), 0).rgb * 255.0 + 0.5); return (b.r * 65536.0 + b.g * 256.0 + b.b) / 16777215.0 * 2.0 - 1.0; }
// Spalte und Bruchteil zu einer Zeit; nach dem Ende laeuft eine ruhige Schleife weiter, bis der Teleport da ist
vec3 spalte(float t) { float b = max(t, 0.0) * BILDER, e = SCHLEIFE_AB + SCHLEIFE_LANG; if (b >= e) b = SCHLEIFE_AB + mod(b - SCHLEIFE_AB, SCHLEIFE_LANG); float i = floor(b); return vec3(i, i + 1.0 >= e ? SCHLEIFE_AB : i + 1.0, b - i); }
float lesen(sampler2D s, vec3 k, int y) { return mix(wert(s, int(k.x), y), wert(s, int(k.y), y), k.z); }
vec4 lesen4(sampler2D s, vec3 k, int y) { return vec4(lesen(s, k, y), lesen(s, k, y + 1), lesen(s, k, y + 2), lesen(s, k, y + 3)); }
// Kamerafahrt in den Spawn: Hoehe der Fuesse, Neigung, Abstand vor dem Spawnpunkt; s = Sekunden seit Spalte 0. Die beiden Werte schreibt bewegung.py
const float STARTHOEHE = 94.1447, STEHT = 1.10;
// Sekunden von Spalte 0 bis zum Aufprall
const float AUFPRALL = STEHT;
vec3 fahrt(sampler2D w, float s) { vec3 k = spalte(clamp(s, 0.0, 2.7)); return vec3(lesen(w, k, 74) * 200.0, lesen(w, k, 75) * 1.570796, lesen(w, k, 76) * 100.0); }
