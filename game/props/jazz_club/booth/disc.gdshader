shader_type spatial;
// Black lacquer. It is smooth as glass until the cutter has been over it, and then it
// has a groove, which shines in two wedges as grooves do.
render_mode cull_disabled;

uniform float edge = 0.15;
// The radii where the cutting began and where it has come to.
uniform float cut_from = 0.0;
uniform float cut_to = 0.0;
uniform vec3 tint : source_color = vec3(0.012, 0.012, 0.015);
varying vec3 at;
varying vec3 world;
varying vec3 middle;
varying vec3 up;

void vertex() {
	at = VERTEX;
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	middle = MODEL_MATRIX[3].xyz;
	up = normalize(MODEL_MATRIX[1].xyz);
}

void fragment() {
	float r = length(at.xz);
	float shown = 1.0 - smoothstep(0.0004, 0.002, fwidth(r));
	float groove = sin(r * 5200.0) * shown;
	float cut = step(cut_to, r) * step(r, cut_from) * step(0.001, cut_from);
	vec3 eye = CAMERA_POSITION_WORLD - world;
	vec3 out_way = normalize(world - middle + vec3(0.00001));
	vec3 flat_eye = normalize(eye - up * dot(eye, up) + vec3(0.00001));
	float along = abs(dot(out_way, flat_eye));
	float wedge = pow(along, 26.0) + 0.25 * pow(along, 4.0);
	ALBEDO = tint + cut * (tint * groove * 0.6 + vec3(0.13, 0.135, 0.15) * wedge * (0.75 + 0.25 * groove));
	ROUGHNESS = mix(0.05, 0.32, cut);
	SPECULAR = 0.65;
}
