// Der Arm und was er haelt sind naeher als anderthalb Bloecke (die Tiefe im Bild ist 0.05 / Abstand). Schaut der Spieler auf seine Fuesse, ist es der Boden auch;
// in einer Bildzeile ist der aber ueberall gleich weit weg, und der Arm ist deutlich naeher. Dicht vor einer Wand laesst sich beides nicht trennen, dann bleibt alles, wie es ist
const float NAHE = 0.034;
float grenze(sampler2D s, float y) {
    vec3 k = vec3(9.0); for (int i = 0; i < 12; i++) { float d = texture(s, vec2((float(i) + 0.5) / 12.0, y)).r; k = d < k.x ? vec3(d, k.xy) : d < k.y ? vec3(k.x, d, k.y) : d < k.z ? vec3(k.xy, d) : k; }
    return k.z > 0.05 ? 9.0 : max(NAHE, k.z * 1.15);
}
float armfrei(sampler2D s) { int n = 0; for (int j = 0; j < 8; j++) { float y = (float(j) + 0.5) / 8.0, g = grenze(s, y); for (int i = 0; i < 8; i++) n += texture(s, vec2((float(i) + 0.5) / 8.0, y)).r > g ? 1 : 0; } return n > 0 && n < 26 ? 1.0 : 0.0; }
