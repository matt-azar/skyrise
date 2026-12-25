shader_type spatial;
// Anything in the pool that isn't tile. Its paint is in the vertex colors: alpha is glow.
render_mode cull_disabled;

#include "pool_water.gdshaderinc"

uniform float scales = 0.0; // Fish scales, for the mermaid's tail

varying vec3 world;
varying vec3 way;
varying vec3 own;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	way = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	own = VERTEX;
}

void fragment() {
	vec3 at = world - vec3(0.0, ground, 0.0);
	vec3 eye = CAMERA_POSITION_WORLD - vec3(0.0, ground, 0.0);
	vec3 normal = normalize(way);
	vec3 color = COLOR.rgb;
	if (scales > 0.0 && COLOR.a < 0.05) {
		vec2 p = vec2(atan(own.x, own.z) * 4.5, own.y * 42.0);
		p.x += step(1.0, mod(p.y, 2.0)) * 0.5;
		vec2 in_scale = vec2(fract(p.x) - 0.5, fract(p.y));
		color *= 0.65 + 0.6 * smoothstep(0.55, 0.40, length(in_scale * vec2(1.0, 0.75)));
	}
	if (at.y > TOP) {
		ALBEDO = color;
		ROUGHNESS = 0.35;
		EMISSION = color * COLOR.a * 2.5;
	} else {
		vec3 look = normalize(eye - at);
		float shine = pow(max(dot(normalize(look + vec3(0.2, 0.9, 0.1)), normal), 0.0), 30.0) * 0.5;
		vec3 lit = color * (light_under(at, normal, 1.0) * 1.35 + COLOR.a * 2.5) + shine * vec3(0.6, 0.8, 0.85);
		ALBEDO = vec3(0.0);
		SPECULAR = 0.0;
		EMISSION = through(lit, water_between(eye, at));
	}
}
