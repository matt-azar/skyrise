shader_type spatial;
render_mode cull_disabled, unshaded, shadows_disabled;
// Stained glass with the dusk behind it. It lights nothing by itself: the floor's data has the light.
// From the roof walk outside, the same glass shows the candles within, much more dimly.

uniform sampler2D painting : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform bool painted = false;
uniform vec2 size = vec2(1.9, 3.0); // Meters
uniform float glow = 1.0;

varying vec3 place;

vec3 lozenges(vec2 at) {
	vec2 p = at * vec2(6.0, 4.0);
	vec2 q = vec2(p.x + p.y, p.x - p.y);
	vec2 cell = floor(q);
	float pick = fract(sin(dot(cell, vec2(12.9898, 78.233))) * 43758.5453);
	vec3 color = pick < 0.5 ? vec3(0.03, 0.09, 0.42) : pick < 0.72 ? vec3(0.08, 0.2, 0.55) : pick < 0.86 ? vec3(0.45, 0.03, 0.06) : vec3(0.55, 0.33, 0.06);
	vec2 edge = min(fract(q), 1.0 - fract(q));
	return color * smoothstep(0.02, 0.07, min(edge.x, edge.y));
}

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 color = painted ? texture(painting, UV).rgb : lozenges(UV * size);
	// Slow clouds go by outside, and the sky is brighter up high.
	float cloud = 0.93 + 0.07 * sin(place.x * 0.35 + place.z * 0.35 + TIME * 0.06) * sin(place.x * 0.13 - TIME * 0.041 + place.y * 0.2);
	float sky = glow * (0.85 + 0.35 * (1.0 - UV.y)) * cloud;
	ALBEDO = color * (FRONT_FACING ? vec3(sky * 1.15) : vec3(0.42, 0.33, 0.22));
}
