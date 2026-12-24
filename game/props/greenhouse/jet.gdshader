shader_type spatial;
render_mode cull_disabled, blend_mix, depth_draw_never, shadows_disabled, specular_schlick_ggx;
// One arc of water from a nozzle. UV.x runs along the arc and UV.y around it.

uniform float reach = 0.62;
uniform float height = 0.62;
uniform float power = 0.0;

varying float along;

void vertex() {
	along = UV.x;
	vec3 middle = vec3(0.0, 4.0 * height * power * along * (1.0 - along) - 0.12 * along * along, reach * sqrt(power) * along);
	float ragged = 1.0 + 0.5 * along * sin(along * 31.0 - TIME * 17.0 + UV.y * 6.28);
	VERTEX = middle + VERTEX * ragged * (1.0 + 1.6 * along);
}

void fragment() {
	float run = TIME * 2.3;
	float strands = 0.5 + 0.5 * sin(UV.y * 25.13 + along * 9.0);
	float lumps = 0.5 + 0.5 * sin(along * 38.0 - run * 9.0 + strands * 2.0);
	float whole = 1.0 - smoothstep(0.2, 1.0, along) * lumps * 0.85;
	ALBEDO = vec3(0.7, 0.8, 0.82);
	ROUGHNESS = 0.12;
	SPECULAR = 0.7;
	ALPHA = step(0.02, power) * whole * mix(0.34, 0.62, strands) * smoothstep(1.0, 0.93, along);
}
