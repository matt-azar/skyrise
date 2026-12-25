shader_type canvas_item;
// Color floating on a tray, after Aubrey Jaffer's mathematical marbling: every drop and
// every stroke moves what was there before in a way that can be undone. So a point of the
// picture is followed back through all of them, from the last to the first, until it turns
// out to lie in a drop. bindery_marbling.gd does the same sums to keep a sheet.

const int MOST = 120;
uniform int count = 0;
uniform vec4 where[120]; // Drop: center, radius. Stroke: place, way. Comb: phase, back and forth
uniform vec4 how[120]; // Drop: color. Stroke: reach. Comb: angle, spacing, length. The last is the kind.
uniform vec3 colors[7] : source_color;

void fragment() {
	vec2 p = UV * vec2(1.33333, 1.0);
	vec3 found = colors[6];
	for (int i = min(count, MOST) - 1; i >= 0; i--) {
		vec4 w = where[i];
		vec4 h = how[i];
		if (h.w < 0.5) {
			vec2 d = p - w.xy;
			float far = dot(d, d);
			if (far < w.z * w.z) {
				found = colors[int(h.x + 0.5)];
				break;
			}
			p = w.xy + d * sqrt(1.0 - w.z * w.z / far);
		} else if (h.w < 1.5) {
			vec2 d = p - w.xy;
			p -= w.zw * exp(-dot(d, d) / (h.x * h.x));
		} else {
			vec2 along = vec2(cos(h.x), sin(h.x));
			float across = dot(p, vec2(-along.y, along.x)) / h.y - w.x;
			if (h.w < 2.5) {
				float side = w.y > 0.5 ? mod(floor(across), 2.0) * 2.0 - 1.0 : 1.0;
				p -= along * h.z * side * pow(0.5, abs(fract(across) - 0.5) * 7.0);
			} else {
				p -= along * h.z * sin(across * 6.28318);
			}
		}
	}
	COLOR = vec4(found, 1.0);
}
