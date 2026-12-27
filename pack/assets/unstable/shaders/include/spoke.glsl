// Spokes Auftritt aus der Textur: jede Spalte ein Sechzigstel, jede Zeile ein Wert mit 24 Bit. Die Zahlen schreiben sbew.py und sbahn.py
// Spalten: bis WARTE der Weg in den Schacht, dann LANG Spalten Fallen als Schleife, dann ab dem "da" des Servers bis zur Landung
const float BILDER = 60.0, WARTE = 192.0, LANG = 60.0;
// Welt in Texeln: ein Block ist BL, die Augen des Spielers sind am Anfang im Ursprung, der Boden liegt G darunter. F = Brennweite bei 70 Grad Sichtfeld
const float BL = 17.0667, G = 27.648, F = 0.714;
// Spokes Loch: halbe Breite, fernes und nahes Ende. Der Schacht unter dir ist in jede Richtung einen Block weit
const vec3 LOCH = vec3(10.667, -49.493, -28.16);
// Sekunden: dein Boden klappt weg | ab "da": Wasser, Abschuss, aus dem Boden, Landung. TEMPO = Bloecke je Sekunde beim Warten im Fall
const float FALLE = 2.0, TEMPO = 18.0, PLATSCH = 0.10, SCHUSS = 0.35, AUS = 1.10, AUFPRALL = 1.70, WEIT = 1.9;
float wert(sampler2D s, int x, int y) { vec3 b = floor(texelFetch(s, ivec2(x, y), 0).rgb * 255.0 + 0.5); return (b.r * 65536.0 + b.g * 256.0 + b.b) / 16777215.0 * 2.0 - 1.0; }
vec3 spalte(float t, float da) {
    float ende = float(textureSize(WegSampler, 0).x) - 1.0; if (da >= 0.0) { float b = min(WARTE + LANG + da * BILDER, ende), i = floor(b); return vec3(i, min(i + 1.0, ende), b - i); }
    float b = max(t, 0.0) * BILDER, e = WARTE + LANG; if (b >= e) b = WARTE + mod(b - WARTE, LANG); float i = floor(b); return vec3(i, i + 1.0 >= e ? WARTE : i + 1.0, b - i);
}
float lesen(sampler2D s, vec3 k, int y) { return mix(wert(s, int(k.x), y), wert(s, int(k.y), y), k.z); }
vec4 lesen4(sampler2D s, vec3 k, int y) { return vec4(lesen(s, k, y), lesen(s, k, y + 1), lesen(s, k, y + 2), lesen(s, k, y + 3)); }
// Zeilen ab 77 haben eine eigene Zeitachse ab "da"
vec3 fahrtspalte(float s) { float b = clamp(s * BILDER, 0.0, float(textureSize(WegSampler, 0).x) - 1.001), i = floor(b); return vec3(i, i + 1.0, b - i); }
float fahrtwert(float s, int y) { return lesen(WegSampler, fahrtspalte(s), y); }
// Weg der echten Kamera in Bloecken seit "da"
float weg(float s) { return fahrtwert(s, 78) * 10.0; }
// Bloecke, die das Auge seit dem Oeffnen der Falle gefallen ist. Kommt "da" spaeter, faellt es einfach weiter
float tiefe(float t) { float e = WARTE / BILDER; return t < FALLE ? 0.0 : lesen(WegSampler, spalte(min(t, e), -1.0), 51) * 50.0 + TEMPO * max(t - e, 0.0); }
// Neigung des Blicks nach oben, phi = so weit schaut der Spieler am Anfang nach unten
float neigung(float t, float phi) { float k = t < FALLE - 0.05 ? 0.0 : lesen(WegSampler, spalte(min(t, WARTE / BILDER), -1.0), 49) * 1.6; return mix(-phi, 1.5708, k < 0.0 ? k * clamp((0.72 - phi) / 0.40, 0.0, 1.0) : k); } // schaut er schon steil hinunter, sieht er den Boden aufklappen, ohne dass der Blick erst sinkt
float rollen(float t) { return t < FALLE ? 0.0 : lesen(WegSampler, spalte(min(t, WARTE / BILDER), -1.0), 52); }
float phi(sampler2D s) { vec4 p = texelFetch(s, ivec2(11, 0), 0); return p.a > 0.5 ? fract(lies(p.rgb) * 2.0) * 1.6 : 0.42; }
// Der Server weiss: Ueber dem Spieler ist freier Himmel, und es ist Tag
bool tag(sampler2D s) { vec4 p = texelFetch(s, ivec2(11, 0), 0); return p.a > 0.5 && lies(p.rgb) >= 0.5; }
// Sekunden seit "da", so wie die Kamera beim Client wirklich faehrt: bis SCHUSS nach der Uhr, danach nach ihrem gemessenen Weg (Uhr, 7). Unter Wasser wartet das Bild auf sie. Ist der Weg versperrt (12), nach der Uhr
float zeige(sampler2D s) { float da = vorher(s, 4); if (da < 0.0) return -1.0; if (texelFetch(s, ivec2(12, 0), 0).a > 0.5) return da; float b = bahn(s); b = b > 600.0 ? 0.0 : b; return b > SCHUSS ? b : min(da, SCHUSS); }
// Sekunden seit der Landung, -1 = noch nicht
float schlag(sampler2D s) { return vorher(s, 14); }
vec3 um(vec3 v, float w) { float c = cos(w), s = sin(w); return vec3(v.x, v.y * c - v.z * s, v.y * s + v.z * c); }
vec3 roll(vec3 v, float w) { float c = cos(w), s = sin(w); return vec3(v.x * c - v.y * s, v.x * s + v.y * c, v.z); }
// Kamera im Bild: x, y = Versatz, z = Rollen, w = Vergroesserung. Sie faehrt an Spokes Loch heran; wo es im Bild liegt, haengt vom Blick ab. Schaut der Spieler steil hinunter, hebt sie sich mit Spoke. bleibt = 0 nach einem Abbruch
vec4 kamerabild(float t, float s, float w, float bleibt) { if (t < 0.0 || s >= 0.0 || t > FALLE + 0.5) return vec4(0.0, 0.0, 0.0, 1.0); vec4 k = lesen4(WegSampler, spalte(t, -1.0), 44) * bleibt; float g = 1.0 + k.w, a = max(-0.5, -tan(0.6458 - w) * F - 0.25); return vec4(k.x, k.y + a * (1.0 - 1.0 / g) + 0.17 * smoothstep(0.45, 0.80, w) * smoothstep(0.40, 1.05, t) * (1.0 - smoothstep(FALLE, FALLE + 0.45, t)) * bleibt, k.z, g); }
vec2 kamera(vec2 p, vec4 k) { float c = cos(k.z), s = sin(k.z); return vec2(p.x * c - p.y * s, p.x * s + p.y * c) / k.w + k.xy; }
