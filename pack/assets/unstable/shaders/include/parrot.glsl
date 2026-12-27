// Parrots Auftritt aus der Textur: jede Spalte ein Sechzigstel, jede Zeile ein Wert mit 24 Bit. Die Zahlen schreibt pbew.py
// Spalten: bis WARTE der Weg bis zum gefangenen Fernrohr, dann LANG Spalten Warten als Schleife, dann ab dem Blick ins Glas
const float BILDER = 60.0, WARTE = 180.0, LANG = 60.0;
// Flug, aus pbahn.py: Bloecke vor dem Spawnpunkt am Anfang und am Ende, Neigung (sin, cos), Sekunden ab dem Blick ins Glas bis zum Aufprall
const float WEITAB = 96.0, NAH = 4.0, SN = 0.23175, CS = 0.97278, AUFPRALL = 1.4000;
// ab wann das Okular an der Kamera vorbei ist; so lange waechst nach dem Aufprall der Sprung, bevor das Glas zerplatzt
const float AUGE = 0.200;
const float BLICK = 0.50, SPRUNG = 0.10, SPAET = 0.125;
float wert(sampler2D s, int x, int y) { vec3 b = floor(texelFetch(s, ivec2(x, y), 0).rgb * 255.0 + 0.5); return (b.r * 65536.0 + b.g * 256.0 + b.b) / 16777215.0 * 2.0 - 1.0; }
vec3 spalte(float t, float da) {
    float ende = float(textureSize(WegSampler, 0).x) - 1.0; if (da >= 0.0) { float b = min(WARTE + LANG + da * BILDER, ende), i = floor(b); return vec3(i, min(i + 1.0, ende), b - i); }
    float b = max(t, 0.0) * BILDER, e = WARTE + LANG; if (b >= e) b = WARTE + mod(b - WARTE, LANG); float i = floor(b); return vec3(i, i + 1.0 >= e ? WARTE : i + 1.0, b - i);
}
float lesen(sampler2D s, vec3 k, int y) { return mix(wert(s, int(k.x), y), wert(s, int(k.y), y), k.z); }
vec4 lesen4(sampler2D s, vec3 k, int y) { return vec4(lesen(s, k, y), lesen(s, k, y + 1), lesen(s, k, y + 2), lesen(s, k, y + 3)); }
// Auf breiten Bildschirmen beginnt sein Weg weiter aussen, damit er nicht mitten im Bild auftaucht
float aussen(vec2 bild, float t) { return max(bild.x / bild.y * 0.5 - 0.8889, 0.0) * (1.0 - smoothstep(0.0, 0.95, t)); }
// Flug: eigene Zeitachse ab dem Blick ins Glas
vec3 flugspalte(float s) { float b = clamp(s * BILDER, 0.0, float(textureSize(WegSampler, 0).x) - 1.001), i = floor(b); return vec3(i, i + 1.0, b - i); }
// Hoehe der Fuesse der Kamera und Abstand vor dem Spawnpunkt
vec2 fahrt(float s) { vec3 k = flugspalte(s); return vec2(lesen(WegSampler, k, 77) * 100.0, lesen(WegSampler, k, 78) * 200.0); }
// Perle im Flug, gesehen von der Kamera: rechts, oben, nach hinten
vec3 voraus(vec2 kam, float s) { vec3 k = flugspalte(s); float d = lesen(WegSampler, k, 79) * 200.0, h = lesen(WegSampler, k, 80) * 100.0, r = lesen(WegSampler, k, 81) * 100.0, v = kam.y - d, o = h - kam.x - AUGE; return vec3(r, o * CS + v * SN, o * SN - v * CS); }
// Sekunden im Flug. Liegt der Beginn durch Rundung ein Hundertstel in der Zukunft, meldet bahn() einen ganzen Spieltag
float flug(sampler2D s) { float b = bahn(s); return b > 600.0 ? 0.0 : b; }
// Sekunden seit dem Aufprall, -1 = noch im Flug. Er kommt, wenn die Kamera beim Client wirklich da ist, ohne Kameraflug SPAET nach dem Plan (p_uhr.fsh, 14)
float schlag(sampler2D s) { return vorher(s, 14); }
