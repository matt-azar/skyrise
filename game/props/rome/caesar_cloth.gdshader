shader_type spatial;
render_mode cull_disabled;
// Cloth with nobody in it. The models' points carry the shade of their folds.
uniform vec3 dye : source_color = vec3(0.86, 0.82, 0.74);
uniform vec3 stain_color : source_color = vec3(0.42, 0.01, 0.02);
instance uniform float clock = 0.0;
instance uniform float sway = 0.0; // Meters, at the hem.
instance uniform float lift = 0.0; // How far the wind has it, 0 to 1. For curtains.
instance uniform float stain = 0.0; // How high the wet has climbed, in meters.
instance uniform float hang = 0.0; // Where the cloth is held. Below this it is loose.
varying vec3 at;
varying float fold;

void vertex() {
	at = VERTEX;
	fold = COLOR.r;
	float loose = max(hang - VERTEX.y, 0.0);
	VERTEX.x += sway * loose * sin(clock * 1.3 + VERTEX.y * 2.6 + VERTEX.z * 3.0);
	VERTEX.z += sway * loose * cos(clock * 1.0 + VERTEX.y * 2.1 + VERTEX.x * 4.0);
	float wind = lift * loose;
	VERTEX.z += wind * (0.42 + 0.2 * sin(clock * 1.1 - loose * 2.4 + VERTEX.x * 1.5));
	VERTEX.y += wind * 0.16 * loose;
}

void fragment() {
	vec3 color = dye * clamp(fold * 1.25, 0.25, 1.1);
	float edge = stain + 0.07 * sin(at.x * 17.0 + at.z * 9.0) + 0.05 * sin(at.x * 41.0 - at.z * 33.0);
	color = mix(color, stain_color * (0.5 + fold * 0.6), step(0.001, stain) * smoothstep(edge + 0.06, edge - 0.1, at.y));
	ALBEDO = color;
	ROUGHNESS = 0.85;
	SPECULAR = 0.25;
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
}
