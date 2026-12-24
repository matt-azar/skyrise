shader_type spatial;
// A whale in the pool. A point's alpha is how much of the tail's stroke it takes.
render_mode unshaded, skip_vertex_transform;

#include "bower_water.gdshaderinc"

uniform float size = 4.3; // Its length.
uniform float stroke = 0.05; // How far the flukes go, as a part of its length.
uniform float phase = 0.0;
uniform float curl = 0.0; // Bent to one side.
uniform float eye = 0.0;
uniform float wet = 0.0; // Shine on what is out of the water.
uniform float lit = 1.0;

varying vec3 at;
varying vec3 facing;
varying vec3 skin;

void vertex() {
	vec3 v = VERTEX;
	float z = v.z / size;
	v.y += sin(phase - z * 2.6) * stroke * size * COLOR.a;
	v.x += curl * z * z * size;
	at = (MODEL_MATRIX * vec4(v, 1.0)).xyz;
	facing = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	skin = VERTEX / size;
	VERTEX = (VIEW_MATRIX * vec4(lift(at, CAMERA_POSITION_WORLD, TIME), 1.0)).xyz;
	NORMAL = normalize((VIEW_MATRIX * vec4(facing, 0.0)).xyz);
}

void fragment() {
	vec3 look = CAMERA_POSITION_WORLD;
	if (at.y < top && look.y > top && length(crossing(at, look).xz - middle) > RADIUS) {
		discard;
	}
	vec3 up = normalize(facing);
	vec3 back = normalize(look - at);
	float light = 0.34 + 0.66 * clamp(up.y * 0.55 + 0.45, 0.0, 1.0);
	float depth = max(top - at.y, 0.0);
	light += net(at.xz * 1.3 + at.y * 0.3, TIME) * clamp(up.y, 0.0, 1.0) * 1.1 * exp(-depth * 0.22) * step(0.02, depth);
	vec3 color = COLOR.rgb * light * 0.55 * lit;
	float rim = pow(1.0 - clamp(dot(up, back), 0.0, 1.0), 3.0);
	color += vec3(0.05, 0.11, 0.11) * rim * exp(-depth * 0.2);
	vec3 half_way = normalize(back + normalize(vec3(0.25, 1.0, 0.2)));
	float shine = pow(clamp(dot(up, half_way), 0.0, 1.0), mix(38.0, 260.0, eye));
	color += vec3(0.75, 0.9, 0.9) * shine * mix(0.32 * smoothstep(0.03, -0.05, top - at.y), 0.9, eye);
	ALBEDO = at.y < top && look.y > top ? through_water(color, at, look) : color;
}
