shader_type spatial;
// A tire woven from wire, with bands of metal riveted across in chevrons. The axle is Y.
render_mode cull_disabled;

uniform vec3 wire : source_color = vec3(0.52, 0.53, 0.52);
uniform vec3 band : source_color = vec3(0.42, 0.41, 0.39);

varying vec3 at;

void vertex() {
	at = VERTEX;
}

void fragment() {
	float turn = atan(at.x, at.z) / TAU;
	vec2 weave = vec2(turn * 110.0 + at.y * 42.0, turn * 110.0 - at.y * 42.0);
	vec2 off = abs(fract(weave) - 0.5);
	float blur = max(fwidth(weave.y + at.y * 84.0), fwidth(at.y) * 42.0);
	float line = max(off.x, off.y);
	float bands = abs(fract(turn * 26.0 + abs(at.y) * 3.2) - 0.5);
	bool on_band = bands < 0.23 && length(at.xz) > 0.372;
	if (!on_band && line < 0.36 && blur < 0.55) discard;
	if (!FRONT_FACING) NORMAL = -NORMAL;
	ALBEDO = on_band ? band : wire * (FRONT_FACING ? 0.75 : 0.3) * (blur < 0.55 ? 1.0 : 0.6);
	METALLIC = 0.25;
	ROUGHNESS = on_band ? 0.45 : 0.55;
}
