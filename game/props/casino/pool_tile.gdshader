shader_type spatial;
// Small glass tiles of the pool, with the comet laid on its bottom. A place in the world
// decides what each tile shows.

#include "pool_water.gdshaderinc"

uniform sampler2D comet_picture : source_color, filter_linear_mipmap;

varying vec3 world;
varying vec3 way;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	way = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	vec3 at = world - vec3(0.0, ground, 0.0);
	vec3 eye = CAMERA_POSITION_WORLD - vec3(0.0, ground, 0.0);
	vec3 normal = normalize(way);
	float width = length(fwidth(at)) * 0.7;
	vec3 seen = at;
	if (eye.y > TOP && at.y < TOP) { // The surface bends what lies under it.
		vec3 cross_at = eye + (at - eye) * ((TOP - eye.y) / (at.y - eye.y));
		seen.xz += lean(cross_at.xz) * (TOP - at.y) * 0.85;
	}
	bool flat_down = normal.y > 0.5;
	vec2 plan = flat_down ? seen.xz : vec2((abs(normal.x) > abs(normal.z) ? seen.z : seen.x) * 1.0, seen.y);
	float cell = 0.032;
	vec2 id = floor(plan / cell);
	vec2 edge = abs(fract(plan / cell) - 0.5);
	float far = smoothstep(0.35, 1.1, width / cell);
	float grout = smoothstep(0.42, 0.47, max(edge.x, edge.y)) * (1.0 - far);
	float shade = fract(sin(dot(id, vec2(12.9898, 78.233))) * 43758.5453);
	vec3 color = vec3(0.02, 0.34, 0.36);
	if (flat_down) {
		vec2 uv = ((id + 0.5) * cell - vec2(12.3, 0.2)) / vec2(5.6, 9.6);
		color = textureLod(comet_picture, uv, log2(max(width * 71.0, 1.0))).rgb;
	} else {
		float up = (id.y + 0.5) * cell;
		color = mix(vec3(0.012, 0.16, 0.24), vec3(0.03, 0.42, 0.42), smoothstep(1.3, 3.5, up));
		float wave = up - 3.62 - 0.05 * sin((id.x + 0.5) * cell * 5.0);
		color = mix(color, vec3(0.80, 0.70, 0.46), step(abs(wave), 0.034));
		color = mix(color, vec3(0.03, 0.05, 0.14), step(0.034, wave));
	}
	color *= mix(0.72 + 0.56 * shade, 1.0, far);
	color = mix(color, vec3(0.30, 0.42, 0.42), grout * 0.55);
	ALBEDO = color;
	ROUGHNESS = 0.2;
	if (at.y < TOP) {
		float water = water_between(eye, at);
		vec3 lit = color * light_under(seen, normal, log2(max(width * 120.0, 1.0))) * 1.5;
		ALBEDO = vec3(0.0);
		SPECULAR = 0.0;
		ROUGHNESS = 1.0;
		EMISSION = through(lit, water);
	}
}
