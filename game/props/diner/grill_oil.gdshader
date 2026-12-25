shader_type spatial;
// Hot fat. `busy` is how hard it boils, from 0 to 1.
instance uniform float busy = 0.0;
varying vec3 spot;

float chance(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }

void vertex() { spot = VERTEX; }

void fragment() {
	float foam = 0.0;
	for (int layer = 0; layer < 2; layer++) {
		float size = layer == 0 ? 95.0 : 180.0;
		vec2 p = spot.xz * size + float(layer) * 7.3;
		vec2 cell = floor(p);
		float beat = TIME * (2.2 + chance(cell) * 2.0) + chance(cell + 3.0) * 9.0;
		float born = step(chance(cell + floor(beat)), busy * 0.75);
		float r = length(fract(p) - 0.5);
		float wide = 0.48 * sqrt(fract(beat));
		foam += born * (smoothstep(wide, wide - 0.06, r) * 0.35 + smoothstep(0.07, 0.0, abs(r - wide)) * 0.8);
	}
	ALBEDO = mix(vec3(0.3, 0.13, 0.015), vec3(0.95, 0.76, 0.4), clamp(foam, 0.0, 1.0) * 0.8);
	ROUGHNESS = 0.06;
	SPECULAR = 0.6;
}
