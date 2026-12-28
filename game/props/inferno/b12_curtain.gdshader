shader_type spatial;
// Water that falls from the edge of the ceiling, past the gallery and down the shaft. UV runs along the edge in
// meters and down in meters.
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
#include "b12_water.gdshaderinc"

uniform vec3 color : source_color = vec3(0.93, 0.74, 0.52);
uniform float long_ = 9.0;

varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.xz += NORMAL.xz * 0.035 * sin(UV.x * 3.1 + UV.y * 0.9 + TIME * 0.7) * smoothstep(0.0, 4.0, UV.y);
}

void fragment() {
	float far = distance(CAMERA_POSITION_WORLD, at);
	float down = UV.y;
	float time = sqrt(max(down, 0.0) / 4.9 + 0.02); // It falls faster and faster, so it stretches.
	float light = 0.0;
	float dot_ = fwidth(UV.x);
	for (int layer = 0; layer < 3; layer++) {
		float size = layer == 0 ? 0.017 : layer == 1 ? 0.05 : 0.010; // Threads near the eye, and broader falls far away.
		float x = UV.x + 0.012 * sin(down * 1.7 + UV.x * 5.0 + float(layer));
		float strip = floor(x / size);
		float own = wet_hash(vec2(strip, float(layer) * 13.0 + 2.0));
		float heavy = smoothstep(0.42, 0.72, wet_cloud(vec2(UV.x * 1.3 + float(layer) * 5.0, TIME * 0.12)));
		float off = abs(fract(x / size) - 0.5) * 2.0;
		// Whole at the top, and in pieces farther down.
		float beads = wet_cloud(vec2(own * 91.0 + strip * 1.7, (time * 7.0 - TIME * (6.2 + own)) * 2.6));
		float piece = mix(1.0, smoothstep(0.38, 0.72, beads), smoothstep(0.15, 1.6, down));
		float blur = clamp(dot_ / size, 0.0, 1.0);
		float body = mix(smoothstep(1.0, 0.25, off) * (0.55 + 0.45 * smoothstep(0.55, 0.1, abs(off - 0.45))), 0.5, blur);
		float part = layer == 1 ? smoothstep(3.0, 11.0, far) * 0.8 : 1.15;
		light += body * piece * part * step(layer == 1 ? 0.38 : 0.55, own) * (0.35 + 0.65 * own) * mix(0.12, 1.0, heavy);
	}
	ALBEDO = color * (0.7 + 0.5 * exp(-pow((down - 2.6) * 0.45, 2.0))); // The lamps of this gallery.
	ALPHA = clamp(light * 0.34, 0.0, 0.7) * smoothstep(0.0, 0.1, down) * smoothstep(long_, long_ * 0.6, down);
}
