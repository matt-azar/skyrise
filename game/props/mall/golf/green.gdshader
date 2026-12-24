shader_type spatial;
render_mode cull_back, specular_disabled;
// The putting greens: dark felt with painted edges, and a line for every two
// centimeters of height, so slopes can be read in the dark. Alpha on the
// vertices is the distance from the edge.
uniform float power = 1.0;
uniform vec3 whirl = vec3(-15.9, -11.9, 1.9); // Hole nine: x, z and radius.
varying vec3 here;

void vertex() {
	here = VERTEX;
}

float speck(vec2 p) {
	vec2 cell = floor(p);
	float pick = fract(sin(dot(cell, vec2(12.99, 78.23))) * 43758.5);
	vec2 off = vec2(fract(pick * 17.3), fract(pick * 91.7)) * 0.7 + 0.15;
	return pick > 0.72 ? smoothstep(0.09, 0.03, length(fract(p) - off)) : 0.0;
}

void fragment() {
	vec3 tint = COLOR.rgb;
	float edge = COLOR.a;
	float height = (here.y - 0.08) / 0.02;
	float line = smoothstep(1.4, 0.3, abs(fract(height) - 0.5) / max(fwidth(height), 0.0001)) * step(0.12, abs(height - 0.5));
	line *= smoothstep(1.6, 0.4, fwidth(height));
	vec3 glow = tint * (0.055 + 0.55 * exp(-edge * 16.0) + 0.3 * line);
	glow += mix(tint, vec3(1.0), 0.4) * speck(here.xz * 7.0) * 0.35;
	vec2 to = here.xz - whirl.xy;
	float r = length(to) / whirl.z;
	if (r < 1.0) {
		float turn = atan(to.y, to.x);
		float arm = 0.5 + 0.5 * sin(turn * 3.0 + 7.0 * log(r + 0.02) + TIME * 1.6);
		vec3 hot = mix(vec3(1.0, 0.25, 0.03), vec3(0.35, 0.06, 0.9), smoothstep(0.2, 0.9, r));
		glow = hot * (0.06 + 0.75 * pow(arm, 3.0)) * smoothstep(0.08, 0.3, r) + vec3(1.0, 0.6, 0.25) * smoothstep(0.05, 0.0, abs(r - 0.13)) * 0.9;
	}
	ALBEDO = tint * 0.05;
	ROUGHNESS = 1.0;
	EMISSION = glow * (0.02 + 0.98 * power);
}
