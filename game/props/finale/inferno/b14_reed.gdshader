shader_type spatial;
// Dead reeds. They lean from the wind a little, and from whoever walks through them.
render_mode cull_disabled, fog_disabled;
#include "b14_air.gdshaderinc"

uniform vec3 walker; // In the world.
uniform float calm = 0.0;

varying vec3 at;
varying vec3 facing;
varying flat vec4 one;
varying vec3 lit; // On Low, worked out for each point.

// Light also comes through them from behind.
vec3 light_on(vec3 there, vec3 n, vec4 mine) {
	return finale_light(there, n, 1.0, mine.rg, 0.6) + finale_light(there, -n, 0.0, mine.rg, 0.2) * 0.5 + b14_flames(there, n, mine.b, 0.7);
}

void vertex() {
	one = INSTANCE_CUSTOM;
	float over = sign(determinant(mat3(MODEL_MATRIX)));
	vec3 foot = MODEL_MATRIX[3].xyz;
	float high = max(VERTEX.y, 0.0);
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
	vec2 lean = vec2(sin(TIME * 0.9 + foot.x * 0.6 + foot.z * 0.4), cos(TIME * 0.7 + foot.x * 0.5)) * 0.035 * mix(1.0, 0.3, calm);
	vec2 off = foot.xz - walker.xz;
	lean += normalize(off + vec2(0.001)) * 0.5 * smoothstep(1.1, 0.25, length(off));
	at.xz += lean * high * high * 0.7;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(at, 1.0)).xyz;
	if (over < 0.0) {
		at.y = 2.0 * base - at.y;
		facing.y = -facing.y;
	}
	lit = vec3(0.0);
	if (finale_detail < 0.25) {
		lit = light_on(at, dot(facing, CAMERA_POSITION_WORLD - at) < 0.0 ? -facing : facing, one);
	}
}

void fragment() {
	if (at.y - base < -0.01) {
		discard;
	}
	vec3 view = normalize(CAMERA_POSITION_WORLD - at);
	vec3 n = normalize(facing);
	n = dot(n, view) < 0.0 ? -n : n;
	vec3 straw = mix(vec3(0.056, 0.066, 0.038), vec3(0.030, 0.022, 0.014), COLOR.g) * mix(0.5, 1.3, COLOR.r) * mix(0.7, 1.25, one.a);
	float open = COLOR.r * smoothstep(-0.2, 0.7, at.y - base);
	vec3 light = finale_detail < 0.25 ? lit : light_on(at, n, one);
	ALBEDO = straw;
	ROUGHNESS = 0.8;
	SPECULAR = 0.1;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	EMISSION = b14_veil(straw * light * open, CAMERA_POSITION_WORLD, at);
}
