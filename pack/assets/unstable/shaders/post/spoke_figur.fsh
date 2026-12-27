#version 330
#extension GL_ARB_separate_shader_objects : require
#include <unstable:uhr.glsl>
layout(std140) uniform SamplerInfo { vec2 OutSize; vec2 InSize; };
layout(location = 0) flat in vec4 Kamera;
layout(location = 1) flat in vec4 Blick;
layout(location = 2) flat in vec4 Jetzt[11];
layout(location = 13) flat in vec4 Davor[11];
layout(location = 24) flat in uvec3 Kreis[3];
layout(location = 27) flat in vec4 Miene;
layout(location = 28) flat in vec4 Boden;
layout(location = 0) out vec4 fragColor;
uniform sampler2D StandSampler; uniform sampler2D WegSampler; uniform sampler2D HautSampler; uniform sampler2D StoffSampler; uniform sampler2D SanftSampler; uniform sampler2D AltSampler;
#include <unstable:spoke.glsl>
// Minecraft-Figur aus Quadern, per Strahl getroffen. Einheit: Texel des Skins. Kamera im Ursprung
vec3 dreh(vec4 q, vec3 v) { return v + 2.0 * cross(q.xyz, cross(q.xyz, v) + q.w * v); }
vec4 voll(vec3 v) { return vec4(v, sqrt(max(0.0, 1.0 - dot(v, v)))); }
vec4 misch(vec3 a, vec3 b, float k) { vec4 p = voll(a); if (k == 0.0) return p; vec4 q = voll(b); return normalize(mix(p, dot(p, q) < 0.0 ? -q : q, k)); }
float bT; vec3 bN, bC, bO; vec4 bQ; float bFl, bKante, bGlut; int bI, maske;
// Uhr = Sekunden seit dem Anfang. Liegt der Schacht nach dem "da" vor dir, dreht lage einen Vektor der Welt mit
float Uhr; vec3 lage(vec3 v) { return Boden.z > 0.5 ? vec3(v.x, v.z, -v.y) : v; }
// Teile: 0 Brust, 1 Kopf, 2 Arm R, 3 Arm L, 4 Eimer, 5 Deckel, 6 Perle, 7 Lachs, 8 Beine. Gelenk, Drehung und Laenge zur Zeit k der Belichtung
void teil(int i, float k, out vec3 o, out vec4 q, out float l) {
    l = i == 2 ? Jetzt[3].w * 2.0 : i == 3 ? Jetzt[4].x * 2.0 : 1.0; vec3 a, b, u, v;
    if (i < 4 || i == 8) {
        vec4 r = misch(vec3(Jetzt[0].w, Jetzt[1].xy), vec3(Davor[0].w, Davor[1].xy), k); o = mix(Jetzt[0].xyz, Davor[0].xyz, k) * 400.0; if (i == 0) { q = r; return; } if (i == 8) { vec3 f = dreh(r, vec3(0.0, 0.0, 1.0)) + vec3(0.0, 0.0, 1e-4); float w = atan(f.x, f.z) * 0.5; q = vec4(0.0, sin(w), 0.0, cos(w)); return; }
        if (i == 1) { a = vec3(Jetzt[1].zw, Jetzt[2].x); b = vec3(Davor[1].zw, Davor[2].x); } else if (i == 2) { a = Jetzt[2].yzw; b = Davor[2].yzw; } else { a = Jetzt[3].xyz; b = Davor[3].xyz; }
        q = misch(a, b, k); o += dreh(r, i == 1 ? vec3(0.0, 12.0, 0.0) : vec3(i == 2 ? -5.0 : 5.0, 10.0, 0.0)); return;
    }
    if (i == 4) { a = vec3(Jetzt[4].yzw); b = vec3(Davor[4].yzw); u = Jetzt[5].xyz; v = Davor[5].xyz; } else if (i == 5) { a = Jetzt[6].xyz; b = Davor[6].xyz; u = vec3(Jetzt[6].w, Jetzt[7].xy); v = vec3(Davor[6].w, Davor[7].xy); }
    else if (i == 6) { a = vec3(Jetzt[7].zw, Jetzt[8].x); b = vec3(Davor[7].zw, Davor[8].x); u = Jetzt[8].yzw; v = Davor[8].yzw; } else { a = Jetzt[9].xyz; b = Davor[9].xyz; u = vec3(Jetzt[9].w, Jetzt[10].xy); v = vec3(Davor[9].w, Davor[10].xy); }
    q = misch(a, b, k); o = mix(u, v, k) * 400.0;
}
// schmale Arme, drei Texel breit
void form(int i, out vec3 a, out vec3 g) { a = i == 0 ? vec3(-4.0, 0.0, -2.0) : i == 1 ? vec3(-4.0, 0.0, -4.0) : i == 2 ? vec3(-2.0, -10.0, -2.0) : i == 3 ? vec3(-1.0, -10.0, -2.0) : vec3(-4.0, -12.0, -2.0); g = i == 0 ? vec3(8.0, 12.0, 4.0) : i == 1 ? vec3(8.0) : i < 4 ? vec3(3.0, 12.0, 4.0) : vec3(8.0, 12.0, 4.0); }
// Kasten im Muster des Spiels: Ecke o im Bild, Kanten g, Treffer r ab der kleinsten Ecke, Seite n
ivec2 muster(ivec2 o, ivec3 g, vec3 r, vec3 n) {
    ivec3 i = ivec3(clamp(r, vec3(0.0), max(vec3(g) - 0.001, 0.0))); int y = g.z + g.y - 1 - i.y;
    if (n.z > 0.5) return o + ivec2(g.z + i.x, y); if (n.z < -0.5) return o + ivec2(2 * g.z + 2 * g.x - 1 - i.x, y); if (n.x < -0.5) return o + ivec2(i.z, y); if (n.x > 0.5) return o + ivec2(2 * g.z + g.x - 1 - i.z, y);
    return o + ivec2(g.z + (n.y > 0.5 ? 0 : g.x) + i.x, i.z);
}
// Kante weich brechen, damit sie Licht faengt
vec3 kante(vec3 p, vec3 a, vec3 b, vec3 n, float r) { vec3 u = 1.0 - smoothstep(0.0, r, p - a), v = 1.0 - smoothstep(0.0, r, b - p); return normalize(n + (v - u) * (1.0 - abs(n)) * 0.75); }
// Strahl gegen Quader a bis b, trifft nur von aussen
bool quader(vec3 o, vec3 inv, vec3 a, vec3 b, float tmax, out float t, out vec3 n) { vec3 u = (a - o) * inv, v = (b - o) * inv, lo = min(u, v), hi = max(u, v); t = max(max(lo.x, lo.y), lo.z); if (min(min(hi.x, hi.y), hi.z) < t || t <= 0.0 || t > tmax) return false; n = lo.x == t ? vec3(-sign(inv.x), 0.0, 0.0) : lo.y == t ? vec3(0.0, -sign(inv.y), 0.0) : vec3(0.0, 0.0, -sign(inv.z)); return true; }
// Stirnband und Haare als echte kleine Kloetzchen um den Kopf
bool huelle(vec3 o, vec3 d, vec4 q) {
    d += vec3(equal(d, vec3(0.0))) * 1e-6; vec3 inv = 1.0 / d; const float dick = 0.5; const vec3 a = vec3(-4.0, 0.0, -4.0), g = vec3(8.0); vec3 u = (vec3(-4.0 - dick, 0.0, -4.0 - dick) - o) * inv, v = (a + g + dick - o) * inv, lo = min(u, v), hi = max(u, v); float t = max(max(max(lo.x, lo.y), lo.z), 0.0), t1 = min(min(hi.x, hi.y), hi.z); if (t1 <= t || t > bT) return false; vec3 n = -sign(d) * step(lo.yzx, lo.xyz) * step(lo.zxy, lo.xyz);
    for (int i = 0; i < 18; i++) { vec3 r = o + d * (t + 1e-4) - a, aus = max(-r, r - g); float m = max(aus.x, max(aus.y, aus.z)); if (t >= t1 || t > bT || m <= 0.0) return false;
        vec3 seite = sign(r - g * 0.5) * step(vec3(m), aus); if (abs(seite.x) + abs(seite.y) + abs(seite.z) > 1.5) seite = abs(seite.z) > 0.5 ? vec3(0.0, 0.0, seite.z) : vec3(seite.x, 0.0, 0.0);
        vec4 c = texelFetch(HautSampler, muster(ivec2(32, 0), ivec3(8), r, seite), 0); if (c.a > 0.5) { bT = t; bN = dreh(q, n); bC = c.rgb; bFl = 0.0; bKante = 0.0; return true; }
        vec3 vorn = step(vec3(0.0), d), w = mix(ceil(r - 1e-4) - 1.0, floor(r + 1e-4) + 1.0, vorn); w = mix(w, vec3(0.0), step(r, vec3(0.0)) * vorn); w = mix(w, g, step(g, r) * (1.0 - vorn)); w = clamp(w, vec3(-dick), g + dick);
        vec3 tt = (a + w - o) * inv; tt = mix(tt, vec3(1e9), step(tt, vec3(t + 1e-5))); float tn = min(tt.x, min(tt.y, tt.z)); if (tn > 1e8) return false; n = -sign(d) * step(tt, vec3(tn)); t = tn; }
    return false;
}
// Augen: zwei weisse Flaechen. Miene: Lid oben R, L, unteres Lid (Grinsen), Blick zur Seite
bool auge(vec2 r) { r.x -= Miene.w * 0.8; bool rechts = r.x < 4.0; float x = rechts ? r.x - 1.0 : r.x - 5.0, lid = rechts ? Miene.x : Miene.y; return x > 0.0 && x < 2.0 && r.y > 1.0 + 0.95 * Miene.z && r.y < 1.0 + 0.95 * Miene.z + max((2.0 - 0.95 * Miene.z) * lid, 0.16); }
// flache Textur, einen Texel dick. o, d in Texeln: x nach rechts, y nach unten, z durch die Dicke
bool scheibe(ivec2 ab, vec3 o, vec3 d, float tmax, out float t, out vec3 n, out vec4 c) {
    d += vec3(equal(d, vec3(0.0))) * 1e-6; vec3 inv = 1.0 / d, u = -o * inv, v = (vec3(16.0, 16.0, 1.0) - o) * inv, lo = min(u, v), hi = max(u, v); t = max(max(max(lo.x, lo.y), lo.z), 0.0); float t1 = min(min(hi.x, hi.y), hi.z); if (t1 <= t || t > tmax) return false;
    n = -sign(d) * step(lo.yzx, lo.xyz) * step(lo.zxy, lo.xyz); vec2 st = step(vec2(0.0), d.xy), ds = abs(inv.xy); vec3 p = o + d * (t + 1e-4); vec2 i = floor(p.xy), tn = (i + st - o.xy) * inv.xy;
    for (int k = 0; k < 28; k++) { if (i.x >= 0.0 && i.y >= 0.0 && i.x < 16.0 && i.y < 16.0) { c = texelFetch(StoffSampler, ab + ivec2(i), 0); if (c.a > 0.5) return true; }
        if (tn.x < tn.y) { t = tn.x; tn.x += ds.x; i.x += sign(d.x); n = vec3(-sign(d.x), 0.0, 0.0); } else { t = tn.y; tn.y += ds.y; i.y += sign(d.y); n = vec3(0.0, -sign(d.y), 0.0); } if (t >= t1 || t > tmax) return false; }
    return false;
}
// Raphael: Kaesten und Flossen wie im Spiel, vorn ist +z. Der hintere Teil schlaegt aus
void kiste(vec3 o, vec3 d, vec3 a, vec3 g, ivec2 uv, float w, inout float t, inout vec3 n, inout vec3 c, inout bool da) {
    float ts; vec3 ns, inv = 1.0 / d; vec4 f; if (g.x > 0.5) { if (!quader(o, inv, a, a + g, t, ts, ns)) return; vec3 p = o + d * ts; f = texelFetch(StoffSampler, muster(uv, ivec3(g), p - a, ns), 0); n = roll(vec3(kante(p, a, a + g, ns, 0.22)).xzy, w).xzy; }
    else { ts = -o.x * inv.x; if (ts <= 0.0 || ts > t) return; vec3 p = o + d * ts - a; if (p.y < 0.0 || p.z < 0.0 || p.y >= g.y || p.z >= g.z) return; f = texelFetch(StoffSampler, muster(uv, ivec3(g), p, vec3(1.0, 0.0, 0.0)), 0); if (f.a < 0.5) return; n = roll(vec3(-sign(d.x), 0.0, 0.0), w).xzy; }
    t = ts; c = f.rgb; da = true;
}
bool lachs(vec3 o, vec3 d, float tmax, out float t, out vec3 n, out vec3 c) {
    d += vec3(equal(d, vec3(0.0))) * 1e-6; vec3 inv = 1.0 / d; float ts; vec3 ns; if (!quader(o, inv, vec3(-6.5, -3.0, -15.5), vec3(6.5, 5.0, 10.8), 1e5, ts, ns)) return false; bool da = false; t = tmax; n = vec3(0.0, 1.0, 0.0); c = vec3(0.0); float w = Jetzt[10].z * 1.6; const ivec2 L = ivec2(0, 32);
    kiste(o, d, vec3(-1.5, -2.5, -0.8), vec3(3.0, 5.0, 8.0), L, 0.0, t, n, c, da); kiste(o, d, vec3(-1.0, -2.0, 7.2), vec3(2.0, 4.0, 3.0), L + ivec2(22, 0), 0.0, t, n, c, da); kiste(o, d, vec3(0.0, 2.5, -0.8), vec3(0.0, 2.0, 3.0), L + ivec2(2, 1), 0.0, t, n, c, da);
    vec3 h = o + vec3(0.0, 0.0, 0.8); h = roll(h.xzy, -w).xzy; vec3 e = roll(d.xzy, -w).xzy; e += vec3(equal(e, vec3(0.0))) * 1e-6; kiste(h, e, vec3(-1.5, -2.5, -8.0), vec3(3.0, 5.0, 8.0), L + ivec2(0, 13), w, t, n, c, da); kiste(h, e, vec3(0.0, 2.5, -3.0), vec3(0.0, 2.0, 4.0), L + ivec2(0, 2), w, t, n, c, da);
    h += vec3(0.0, 0.0, 8.0); h = roll(h.xzy, -w * 0.8).xzy; e = roll(e.xzy, -w * 0.8).xzy; e += vec3(equal(e, vec3(0.0))) * 1e-6; kiste(h, e, vec3(0.0, -2.5, -6.0), vec3(0.0, 5.0, 6.0), L + ivec2(20, 10), w * 1.8, t, n, c, da); return da;
}
// Totem of NULL in Spokes linker Faust: Es lehnt sich mit dem Arm und zeigt dir die Vorderseite. m = Mitte, A = rechts, oben, vorn
const float TOTEM = 0.65;
void totem(float k, out vec3 m, out mat3 A) {
    vec3 o; vec4 q; float l; teil(3, k, o, q, l); vec3 arm = dreh(q, vec3(0.0, -1.0, 0.0)), p = o + dreh(q, vec3(0.5, 0.0, 0.0)) + arm * (10.0 * l - 0.6), N = normalize(normalize(-p) + lage(vec3(0.30, 0.0, 0.25))), Y = lage(vec3(0.0, 1.0, 0.35)) + arm * 0.35;
    Y = normalize(Y - N * dot(Y, N)); A = mat3(cross(Y, N), Y, N); m = p + Y * 4.2 + N * 3.0;
}
// Der Glanz verzauberter Sachen, wie ihn das Spiel ueber sie zieht: p = Stelle im Glanz (V, U), sein Ausschnitt liegt ab "ab" und ist g gross, V nach rechts und U nach unten. Sein Quadrat zaehlt zum Bild dazu
vec3 glanz(vec2 p, ivec2 ab, vec2 g0) {
    vec2 q = abs(p + (Uhr - 1.0) * vec2(17.07, -4.654)), f, m = g0 - 2.0; q = vec2(m.x - abs(m.x - mod(q.x, 2.0 * m.x)), min(q.y, m.y)); f = fract(q); /* am Rand des Ausschnitts laeuft er zurueck */ ivec2 i = ab + ivec2(q);
    vec3 g = mix(mix(texelFetch(StoffSampler, i, 0).rgb, texelFetch(StoffSampler, i + ivec2(1, 0), 0).rgb, f.x), mix(texelFetch(StoffSampler, i + ivec2(0, 1), 0).rgb, texelFetch(StoffSampler, i + ivec2(1, 1), 0).rgb, f.x), f.y) * 0.75; return g * g;
}
vec3 lin(vec3 c) { return c * c * (0.3 * c + 0.7); }
// Platz auf deinem Boden -> Stelle im Bild, das du am Anfang siehst
vec2 imbild(vec3 p) { vec3 v = um(p, Boden.w); return v.xy / max(-v.z, 1.0) * F / vec2(OutSize.x / OutSize.y, 1.0) + 0.5; }
// Deckel: oben dein eigener Boden, an der Seite Rasenkante und Erde, unten eine Falltuer
bool deckel(vec3 o, vec3 d, float tmax, out float t, out vec3 n, out vec3 c, out float art) {
    d += vec3(equal(d, vec3(0.0))) * 1e-6; const vec3 g = vec3(LOCH.x, 1.6, LOCH.x); if (!quader(o, 1.0 / d, -g, g, tmax, t, n)) return false; vec3 p = o + d * t; art = 0.0;
    if (n.y > 0.5) { c = texture(AltSampler, imbild(vec3(p.x, -G, p.z + (LOCH.y + LOCH.z) * 0.5))).rgb; art = 5.0; return true; }
    if (n.y < -0.5) { c = texelFetch(StoffSampler, ivec2(0, 16) + ivec2(clamp((p.xz / g.x * 0.5 + 0.5) * 16.0, 0.0, 15.9)), 0).rgb; n = kante(p, -g, g, n, 0.3); return true; }
    float u = (abs(n.x) > 0.5 ? p.z : p.x) / g.x * 0.5 + 0.5; int x = int(clamp(u * 16.0, 0.0, 15.9)); float y = (g.y - p.y) / 1.0667, z = fract(sin(float(x) * 12.9898) * 43758.5453);
    if (y < 0.75 + z * 0.9) { c = texture(SanftSampler, imbild(vec3(p.x, -G, p.z + (LOCH.y + LOCH.z) * 0.5))).rgb; c *= 0.72 + 0.35 * z; } else c = texelFetch(StoffSampler, y > 2.0 ? ivec2(x, 16) : ivec2(x, int(y * 2.0) + 3), 0).rgb; return true;
}
// Spokes Loch von innen: Erde, oben deine eigene Bodenkante. Es wird nach unten hin dunkel
void loch(vec3 d, float h, inout float t, out vec3 n, out vec3 c, out float tief) {
    d += vec3(equal(d, vec3(0.0))) * 1e-6; float a = LOCH.x / abs(d.x), b = (d.z < 0.0 ? LOCH.y : LOCH.z) / d.z; bool x = a < b; t = min(a, b); vec3 p = d * t; tief = (-h - p.y) / BL; n = x ? vec3(-sign(d.x), 0.0, 0.0) : vec3(0.0, 0.0, -sign(d.z)); float u = (x ? p.z - LOCH.y : p.x + LOCH.x) / BL;
    c = texelFetch(StoffSampler, ivec2(fract(vec2(u, tief)) * 15.99), 0).rgb; float z = fract(sin(floor(u * 16.0) * 12.9898) * 43758.5453); if (tief * 16.0 < 1.6 + z * 1.6) c = texture(SanftSampler, imbild(vec3(p.x, -G, p.z))).rgb * (0.75 + 0.3 * z);
}
// So weit kommt ein Strahl, bis Rasen oder die Wand des Schachts im Weg ist; durch Spokes Loch und oben aus dem Schacht heraus geht er weiter. h = Augen ueber dem Boden
bool Offen; float sicht(vec3 d, float h, out bool drin) {
    drin = false; if (Boden.z > 0.5) d = vec3(d.x, -d.z, d.y); if (h > 0.0) { if (d.y >= 0.0) return 1e5; float t = -h / d.y; vec2 p = d.xz * t; drin = Offen && abs(p.x) < LOCH.x && p.y > LOCH.y && p.y < LOCH.z; return drin ? 1e5 : t; }
    vec2 w = BL / max(abs(d.xz), vec2(1e-5)); float t = min(w.x, w.y); return d.y * t > -h ? 1e5 : t;
}
bool Halt; vec3 bGlanz; // haelt er das Totem, und ist es nah an diesem Bildpunkt
// Kommt ein Strahl aus deinem Schacht heraus, ueber die offenen Fluegel der Falltuer (fluegel in s_welt) und ueber den Rand hinweg?
bool offen(vec3 d, float h) { if (Boden.z > 0.5) d = vec3(d.x, -d.z, d.y); return (BL - 3.0) * d.y > (-h - 0.4) * abs(d.x) && BL * d.y > -h * max(abs(d.x), abs(d.z)); }
// NULL: vier Soldaten stehen um dein Loch und schauen dir nach, die Haut ganz schwarz, darueber Netherite. Platz x, z und die halbe Drehung zur Mitte als sin, cos. da = ein Bit je Spieler nah an diesem Bildpunkt
const vec4 PLATZ[4] = vec4[4](vec4(-20.0, 0.5, 0.7071, 0.7071), vec4(20.0, 0.5, -0.7071, 0.7071), vec4(-9.6, 21.8, 0.9738, 0.2275), vec4(9.6, 21.8, -0.9738, 0.2275)); int da;
int leute(vec3 rd, float h) { int r = 0; /* erst die Kugel, dann der Kasten */ if (Boden.z > 0.5) rd = vec3(rd.x, -rd.z, rd.y); for (int j = 0; j < 4; j++) { vec3 m = vec3(PLATZ[j].x, 16.0 - h, PLATZ[j].y); float w = dot(m, rd); if (w < 0.0 || dot(m, m) - w * w > 420.0) continue;
    vec4 z = vec4(0.0, -PLATZ[j].z, 0.0, PLATZ[j].w); vec3 d = dreh(z, rd), n; float t; d += vec3(equal(d, vec3(0.0))) * 1e-6; if (quader(dreh(z, vec3(-PLATZ[j].x, h, -PLATZ[j].y)), 1.0 / d, vec3(-10.1, -2.0, -8.0), vec3(10.1, 35.0, 13.0), 1e5, t, n)) r |= 1 << j; } return r; }
// Ein Kasten der Ruestung: Ecke a, Kanten g, steht um s ab, Muster ab "ab", links gespiegelt. Ist das Blech aussen offen, zaehlt die Innenseite gegenueber
ivec2 bZ; void blech(vec3 o, vec3 d, vec3 inv, vec3 a, vec3 g, float s, ivec2 ab, bool links) {
    vec3 x = (a - s - o) * inv, y = (a + g + s - o) * inv, lo = min(x, y), hi = max(x, y); float t0 = max(max(lo.x, lo.y), lo.z), t1 = min(min(hi.x, hi.y), hi.z); if (t1 < t0 || t1 <= 0.0 || t0 > bT) return;
    for (int k = 0; k < 2; k++) { float t = k == 0 ? t0 : t1; if (t <= 0.0 || t > bT) continue; vec3 n = k == 0 ? -sign(d) * step(vec3(t0), lo) : sign(d) * step(hi, vec3(t1)), r = (o + d * t - a + s) * g / (g + 2.0 * s), m = n; if (links) { r.x = g.x - r.x; m.x = -m.x; }
        ivec2 z = muster(ab, ivec3(g), r, m); vec4 c = texelFetch(StoffSampler, z, 0); if (c.a < 0.5) continue; bT = t; bI = 10; bC = c.rgb; bN = k == 0 ? n : -n; bZ = z; return; }
}
void haut(vec3 o, vec3 inv, vec3 a, vec3 g) { float t; vec3 n; if (quader(o, inv, a, a + g, bT, t, n)) { bT = t; bI = 10; bZ = ivec2(-1); } }
// Ein Soldat in den Massen des Spiels: Stiefel, Hose, Bund, Brust, Aermel, Helm. Beine und Bauch unter der Ruestung sieht man nie ganz, deshalb nur Rumpf, Arme und Kopf als schwarze Haut
void einer(int j, vec3 rd, float h) {
    vec4 q = vec4(0.0, PLATZ[j].z, 0.0, PLATZ[j].w), z = vec4(-q.xyz, q.w); vec3 o = dreh(z, vec3(-PLATZ[j].x, h, -PLATZ[j].y)), d = dreh(z, rd), n; d += vec3(equal(d, vec3(0.0))) * 1e-6; vec3 inv = 1.0 / d; float t, vor = bT, w = atan(26.0 - h, 19.4) * 0.62; const vec3 B = vec3(4.0, 12.0, 4.0), R = vec3(8.0, 12.0, 4.0);
    if (!quader(o, inv, vec3(-9.1, -1.0, -7.0), vec3(9.1, 34.0, 12.0), bT, t, n)) return;
    if (quader(o, inv, vec3(-5.0, -1.0, -3.0), vec3(5.0, 13.0, 3.0), bT, t, n)) { blech(o, d, inv, vec3(-3.9, 0.0, -2.0), B, 0.9, ivec2(0, 80), false); blech(o, d, inv, vec3(-0.1, 0.0, -2.0), B, 0.9, ivec2(0, 80), true); blech(o, d, inv, vec3(-3.9, 0.0, -2.0), B, 0.4, ivec2(64, 80), false); blech(o, d, inv, vec3(-0.1, 0.0, -2.0), B, 0.4, ivec2(64, 80), true); }
    if (quader(o, inv, vec3(-9.1, 10.9, -3.1), vec3(9.1, 25.1, 3.1), bT, t, n)) { vec3 a = vec3(-4.0, 12.0, -2.0), r = vec3(-8.0, 12.0, -2.0), l = vec3(4.0, 12.0, -2.0); haut(o, inv, a, R); haut(o, inv, r, B); haut(o, inv, l, B); blech(o, d, inv, a, R, 1.0, ivec2(16, 80), false); blech(o, d, inv, a, R, 0.5, ivec2(80, 80), false); blech(o, d, inv, r, B, 1.0, ivec2(40, 80), false); blech(o, d, inv, l, B, 1.0, ivec2(40, 80), true); }
    vec3 u = um(o - vec3(0.0, 24.0, 0.0), -w), v = um(d, -w); v += vec3(equal(v, vec3(0.0))) * 1e-6; inv = 1.0 / v; float rumpf = bT; if (quader(u, inv, vec3(-5.1, -1.1, -5.1), vec3(5.1, 9.1, 5.1), bT, t, n)) { haut(u, inv, vec3(-4.0, 0.0, -4.0), vec3(8.0)); blech(u, v, inv, vec3(-4.0, 0.0, -4.0), vec3(8.0), 1.0, ivec2(0, 64), false); }
    if (bT == vor) return; bFl = 0.0; if (bZ.x < 0) { bC = bGlanz = vec3(0.0); return; }
    if (bT < rumpf) bN = um(bN, w); bC *= min(0.4 + 0.6 * (max(dot(bN, vec3(0.16, 0.81, -0.565)), 0.0) + max(dot(bN, vec3(-0.16, 0.81, 0.565)), 0.0)), 1.0); // so hell wie jede Figur im Spiel
    vec2 f = vec2(bZ & ivec2(63, 31)) + 0.5; bGlanz = glanz(vec2(dot(f, vec2(0.0556, 0.6303)), dot(f, vec2(0.3151, -0.1111)) + 15.0), ivec2(0, 96), vec2(128.0, 32.0));
}
void triff(vec3 rd, float k, float weit) {
    bT = weit; bKante = 0.0; bFl = 0.0; bI = -1; bGlut = 0.0;
    for (int i = 0; i < 9; i++) { if ((maske >> i & 1) == 0) continue; vec3 ort; vec4 q; float l; teil(i, k, ort, q, l); vec4 z = vec4(-q.xyz, q.w); vec3 o = dreh(z, -ort), d = dreh(z, rd), n, c; float t;
        if (i < 4 || i == 8) { vec3 a, g; o.y /= l; d.y /= l; d += vec3(equal(d, vec3(0.0))) * 1e-6; vec3 inv = 1.0 / d; form(i, a, g);
            if (i == 1 && huelle(o, d, q)) { bI = 1; bO = ort; bQ = q; bGlut = max(bC.r, max(bC.g, bC.b)) - min(bC.r, min(bC.g, bC.b)) > 0.4 ? 0.5 : 0.0; }
            if (!quader(o, inv, a, a + g, bT, t, n)) continue;
            vec3 p = o + d * t, kn = kante(p, a, a + g, n, 0.42); ivec2 uv = i == 0 ? ivec2(16, 16) : i == 1 ? ivec2(0) : i == 2 ? ivec2(40, 16) : i == 3 ? ivec2(32, 48) : p.x < 0.0 ? ivec2(0, 16) : ivec2(16, 48); vec3 u = p - a; if (i == 8) { u.x = mod(u.x, 4.0); g.x = 4.0; }
            bT = t; bC = texelFetch(HautSampler, muster(uv, ivec3(g), u, n), 0).rgb; bGlut = max(bC.r, max(bC.g, bC.b)) - min(bC.r, min(bC.g, bC.b)) > 0.4 ? 0.5 : 0.0; if (i == 1 && n.z > 0.5) { bool e = auge((p - a).xy); bC = e ? vec3(1.0) : vec3(0.145); bGlut = e ? 1.0 : 0.0; } bKante = 1.0 - smoothstep(0.90, 0.995, dot(kn, n)); bN = dreh(q, kn); bFl = 0.0; bI = i; bO = ort; bQ = q;
        } else if (i == 5) { float art; if (deckel(o, d, bT, t, n, c, art)) { bT = t; bN = dreh(q, n); bC = c; bFl = art; bKante = 0.0; bGlut = 0.0; bI = i; bO = ort; bQ = q; } }
        else if (i == 7) { if (lachs(o / 1.0667, d / 1.0667, bT, t, n, c)) { bT = t; bN = dreh(q, normalize(n)); bC = c; bFl = 1.0; bKante = 0.4; bGlut = 0.0; bI = i; bO = ort; bQ = q; } }
        else { float g = (i == 6 ? 6.6 : abs(Jetzt[5].w) * 20.0) / 16.0; vec3 m = vec3(1.0, -1.0, 1.0) / g; vec4 e; if (scheibe(i == 6 ? ivec2(48, 16) : ivec2(Jetzt[5].w > 0.0 ? 16 : 32, 16), o * m + vec3(8.0, 8.0, 0.5), d * m, bT, t, n, e)) { bT = t; bC = e.rgb; bN = dreh(q, n * sign(m)); bFl = 2.0; bKante = 0.0; bGlut = 0.0; bI = i; bO = ort; bQ = q; } }
    }
    if (Halt) { vec3 m, n; mat3 A; vec4 e; float t; totem(k, m, A); const vec3 g = vec3(1.0, -1.0, 1.0) / TOTEM; vec3 o = (-m * A) * g + vec3(8.0, 8.0, 0.5), d = (rd * A) * g; if (scheibe(ivec2(64, 48), o, d, bT, t, n, e)) { bT = t; bC = e.rgb * e.rgb * 0.66; bN = A * (n * sign(g)); bFl = 2.0; bKante = 0.0; bGlut = 1.2; /* satt und mit etwas eigenem Licht, damit es auch im Schatten Gold bleibt */ bI = 9; vec2 p = o.xy + d.xy * t; bGlanz = glanz(vec2(dot(p, vec2(0.1736, 1.9696)), dot(p, vec2(0.9848, -0.3473)) + 10.0), ivec2(64, 0), vec2(64.0, 48.0)); } }
}
// Sie stehen fest in der Welt und verwischen deshalb so lange wie sie: 0,014 s in s_welt, bei Spoke sind es 0,0085 s
const float BLENDE = 1.647;
void soldaten(vec3 rd, float h) {
    if (!offen(rd, h)) return; bool drin; if (bI < 0) bT = sicht(rd, h, drin); if (Boden.z > 0.5) rd = vec3(rd.x, -rd.z, rd.y); for (int j = 0; j < 4; j++) if ((da >> j & 1) == 1) einer(j, rd, h);
}
// Mitten der Teile und Kugeln fuer die Abschattung, einmal je Bildpunkt und nur wenn getroffen
vec3 M0, M1, M2, M3, M5, A0, A2, A3; bool bereit;
void mitten() {
    bereit = true; vec3 o; vec4 q; float l; teil(0, 0.0, o, q, l); A0 = dreh(q, vec3(0.0, 1.0, 0.0)); M0 = o + A0 * 6.0; teil(1, 0.0, o, q, l); M1 = o + dreh(q, vec3(0.0, 4.0, 0.0)); teil(2, 0.0, o, q, l); A2 = dreh(q, vec3(0.0, 2.5 * l, 0.0)); M2 = o + dreh(q, vec3(-0.5, -4.0 * l, 0.0)); teil(3, 0.0, o, q, l); A3 = dreh(q, vec3(0.0, 2.5 * l, 0.0)); M3 = o + dreh(q, vec3(0.5, -4.0 * l, 0.0)); teil(5, 0.0, M5, q, l);
}
int nah(vec3 c, float r2, vec3 p, vec3 l, int bit) { vec3 m = c - p; float w = dot(m, l), d = dot(m, m); return d - w * w > r2 || w < 0.0 && d > r2 ? 0 : bit; }
float schatten(vec3 p, vec3 l, float h) {
    if (Boden.z < 0.5 && h > 0.0 && p.y < -h - 0.05) { float t = (-h - p.y) / l.y; vec2 e = p.xz + l.xz * t; if (abs(e.x) > LOCH.x || e.y < LOCH.y || e.y > LOCH.z) return 0.0; } // im Loch faellt Licht nur von oben ein
    int m = nah(M0, 58.0, p, l, 1) | nah(M1, 72.0, p, l, 2) | nah(M2, 60.0, p, l, 4) | nah(M3, 60.0, p, l, 8) | nah(M5, 232.0, p, l, 32);
    for (int i = 0; i < 6; i++) { if ((m >> i & 1) == 0) continue; vec3 ort; vec4 q; float la; teil(i, 0.0, ort, q, la); vec4 z = vec4(-q.xyz, q.w); vec3 o = dreh(z, p - ort), d = dreh(z, l), a, g; d += vec3(equal(d, vec3(0.0))) * 1e-6;
        if (i < 4) { form(i, a, g); g += a; } else { a = -vec3(LOCH.x, 1.6, LOCH.x); g = -a; } o.y /= la; d.y /= la; vec3 inv = 1.0 / d, u = (a - o) * inv, v = (g - o) * inv, lo = min(u, v), hi = max(u, v); if (min(min(hi.x, hi.y), hi.z) > max(max(max(lo.x, lo.y), lo.z), 0.02)) return 0.0; }
    return 1.0;
}
float kugel(vec3 p, vec3 n, vec3 c, float r2) { vec3 d = c - p; float l2 = dot(d, d), w = dot(n, d); return w > 0.0 ? w * inversesqrt(l2) * min(r2 / l2, 1.0) : 0.0; }
float ecken(vec3 p, vec3 n) { return exp(-1.15 * (kugel(p, n, M0 + A0 * 2.5, 19.4) + kugel(p, n, M0 - A0 * 3.5, 16.0) + kugel(p, n, M1, 23.0) + kugel(p, n, M2 + A2, 5.6) + kugel(p, n, M2 - A2, 5.6) + kugel(p, n, M3 + A3, 5.6) + kugel(p, n, M3 - A3, 5.6))); }
bool im(uint k, vec2 b) { vec3 z = vec3(k & 1023u, k >> 10u & 1023u, k >> 20u) / 1023.0 * 3.2 - vec3(1.6, 1.6, 0.0); vec2 d = b - z.xy; return z.z > 3.1 || z.z > 0.001 && dot(d, d) < z.z * z.z; }
vec3 strahl(vec2 b, float k) { return um(roll(normalize(vec3(b, -F)), mix(Blick.z, Blick.w, k)), mix(Blick.x, Blick.y, k)); }
void main() {
    fragColor = vec4(0.0); vec2 b = (gl_FragCoord.xy - 0.5 * OutSize) / OutSize.y; maske = 0; Offen = Jetzt[10].w > 0.5; b = kamera(b, Kamera); for (int i = 0; i < 3; i++) maske |= (im(Kreis[i].x, b) ? 1 : 0) << i * 3 | (im(Kreis[i].y, b) ? 2 : 0) << i * 3 | (im(Kreis[i].z, b) ? 4 : 0) << i * 3;
    // Umgebung des Lochs: das Loch selbst und die Schatten auf deinem Boden
    vec3 mitte = strahl(b, 0.0); bool grund = false; if (Offen && Boden.x > 0.0 && mitte.y < -0.05) { vec2 p = mitte.xz * (-Boden.x / mitte.y); grund = p.x > -20.0 && p.x < 40.0 && p.y > -78.0 && p.y < -24.0; }
    Uhr = vorher(StandSampler, 0); bool hier = Boden.z < 0.5 || zeige(StandSampler) <= PLATSCH + 0.02; Halt = hier && Uhr > 0.99; if (Halt) { vec3 m; mat3 A; totem(0.0, m, A); float w = dot(m, mitte); Halt = w > 0.0 && dot(m, m) - w * w < 81.0; }
    vec3 frueh = strahl(b, BLENDE); float hoch = mix(Boden.x, Boden.y, BLENDE); da = Boden.x > G - 0.5 || !hier ? 0 : leute(mitte, Boden.x) | leute(frueh, hoch); if (maske == 0 && !grund && !Halt && da == 0) return;
    vec3 himmel = lin(texture(SanftSampler, vec2(0.5, 0.86)).rgb), boden = lin(texture(SanftSampler, vec2(0.5, 0.12)).rgb), links = lin(texture(SanftSampler, vec2(0.12, 0.5)).rgb), rechts = lin(texture(SanftSampler, vec2(0.88, 0.5)).rgb);
    float hell = dot(himmel + boden + links + rechts, vec3(0.3, 0.59, 0.11)) * 0.25, licht = clamp(hell * 2.6, 0.30, 1.0); vec3 ton = mix(vec3(1.0), himmel / max(dot(himmel, vec3(0.3, 0.59, 0.11)), 0.02), 0.22);
    bool spoke = maske != 0 || grund || Halt, saum = da != 0 && offen(mitte, Boden.x) != offen(frueh, hoch); // an der Kante des Schachts zaehlt jeder Strahl
    bereit = false; int vI = -1; vec3 vN = vec3(0.0); float vE = 1.0;
    // Schafft der Rechner keine 50 Bilder je Sekunde, genuegen weniger Strahlen
    int n = int(mix(8.0, 3.0, smoothstep(0.4, 0.65, texelFetch(StandSampler, ivec2(9, 0), 0).r * 4.0)) + 0.5), z = 0; vec4 s = vec4(0.0), mi = vec4(2.0), ma = vec4(-1.0); float korn = fract(52.9829189 * fract(dot(gl_FragCoord.xy, vec2(0.06711056, 0.00583715))));
    for (int i = 0; i < n; i++) {
        vec2 v = fract(0.5 + float(i) * vec2(0.7548777, 0.5698403)) - 0.5; float k = fract(korn + float(i) * 0.6180340), h = mix(Boden.x, Boden.y, k); vec4 e = vec4(0.0); vec3 rd = strahl(b + v / OutSize.y / Kamera.w, k), L = normalize(vec3(-0.42, 0.78, 0.58) + vec3(v.y, 0.0, v.x) * 0.22); if (Boden.z > 0.5) L = normalize(vec3(-0.5, 0.75, 0.6));
        bool drin = false; float weit = 1e5; bI = -1; if (spoke) { if (!bereit) mitten(); weit = sicht(rd, h, drin); if (Boden.z > 0.5 && texelFetch(StandSampler, ivec2(4, 0), 0).a > 0.5 && zeige(StandSampler) > PLATSCH) weit = 1e5; triff(rd, k, weit); } if (da != 0) soldaten(strahl(b + v / OutSize.y / Kamera.w, k * BLENDE), mix(Boden.x, Boden.y, k * BLENDE));
        if (bI < 0 && drin) { vec3 N, c; float t, tief; loch(rd, h, t, N, c, tief); vec3 p = rd * t; float sch = schatten(p + N * 0.05, L, h), ao = exp(-max(tief, 0.0) * 0.9); e = vec4(sqrt(1.0 - exp(-lin(c) * (mix(boden, himmel, 0.4) * 1.2 * ao + 0.05 * licht * ao + ton * licht * 2.7 * max(dot(N, L), 0.0) * sch) * 1.6)), 1.0); }
        else if (bI < 0) { if (grund && weit < 9e4) { vec3 p = rd * weit; e.a = (1.0 - schatten(p + vec3(0.0, 0.02, 0.0), L, h)) * 0.45 * (1.0 - smoothstep(20.0, 40.0, abs(p.x))) * smoothstep(-78.0, -66.0, p.z); } }
        else if (bI > 9) e = vec4(min(bC * clamp(sqrt(hell) * 3.0, 0.3, 1.0) + bGlanz, 1.0), 1.0); // am Tag voll, nachts dunkel wie im Spiel
        else if (bFl > 4.5) e = vec4(bC * clamp(0.45 + 0.55 * max(dot(bN, L), 0.0) / L.y, 0.4, 1.25), 1.0); // dein eigener Boden ist schon beleuchtet
        else {
            vec3 p = rd * bT, N = dot(bN, rd) > 0.0 && bFl > 0.5 ? -bN : bN, c = lin(bC); vec3 fest = p; if (bI < 9) { vec3 eO; vec4 eQ; float eL; teil(bI, 0.0, eO, eQ, eL); fest = eO + dreh(eQ, dreh(vec4(-bQ.xyz, bQ.w), p - bO)); } // Licht und Schatten in der Haltung bei Belichtungsbeginn
            float nl = max(dot(N, L), 0.0), sch = nl > 0.0 && bI != 7 ? schatten(fest + bN * 0.06, L, Boden.x) : 1.0, eck; if (bI != vI || dot(N, vN) < 0.995) { vE = bI == 7 ? 1.0 : ecken(fest + N * 0.05, N); vI = bI; vN = N; } eck = vE; if (bFl > 0.5) eck = mix(1.0, eck, 0.4);
            float im_loch = Boden.z < 0.5 && Boden.x > 0.0 ? exp(min(fest.y + Boden.x, 0.0) * 0.075) : 1.0; vec3 umg = mix(boden, himmel, N.y * 0.5 + 0.5) * 0.65 + mix(links, rechts, N.x * 0.5 + 0.5) * 0.35; umg = (mix(vec3(dot(umg, vec3(0.3, 0.59, 0.11))), umg, 0.65) + 0.10 * licht) * im_loch;
            vec3 f = c * (umg * 1.45 * eck + ton * licht * (2.7 * nl * sch + 0.70 * eck * im_loch * max(dot(N, -rd), 0.0)) + bGlut * mix(0.8, 1.5, licht));
            float rand = 1.0 - max(dot(N, -rd), 0.0); rand *= rand * rand; f += (himmel * 0.62 + 0.10 * licht) * rand * ((vI == 5 ? 0.08 : 0.45) + 0.55 * max(N.y, 0.0)) * mix(1.0, eck, 0.7) * im_loch + ton * licht * mix(0.05, 0.34, bKante) * pow(max(dot(N, normalize(L - rd)), 0.0), 30.0) * sch;
            e = vec4(sqrt(1.0 - exp(-f * 1.6)), 1.0); if (bI == 9) e.rgb = min(e.rgb + bGlanz, 1.0);
        }
        s += e; mi = min(mi, e); ma = max(ma, e); z++; if (i == 2 && !saum && all(lessThan(ma - mi, vec4(ma.a < 0.5 ? 0.010 : 0.035)))) break;
    }
    fragColor = s / float(z);
}
