shader_type spatial;
// Puddles in the mud, with rings of rain. The ground's heights say how deep they are.
render_mode depth_draw_never, cull_back;
#include "b12_wet.gdshaderinc"

uniform sampler2D heights : filter_linear, repeat_disable;
uniform vec4 field; // West, north, how wide and how deep the heights reach.
uniform float base = 0.0; // The floor's 0 in the world.
uniform vec3 color : source_color = vec3(0.11, 0.075, 0.045);
uniform vec4 dark[5]; // What stands against the light: a middle and a radius, in the world.

varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float deep = at.y - base - texture(heights, (at.xz - field.xy) / field.zw).r;
	deep += (b12_cloud(at.xz * 7.0) - 0.5) * 0.02;
	if (deep < 0.0) {
		discard;
	}
	vec3 view = normalize(CAMERA_POSITION_WORLD - at);
	float far = distance(CAMERA_POSITION_WORLD, at);
	vec2 slope = b12_rings(at.xz * 3.2, TIME) * 0.32 * exp(-far * 0.07) + b12_rings(at.zx * 6.1 + 7.0, TIME * 1.2) * 0.2 * exp(-far * 0.16);
	slope += (vec2(b12_cloud(at.xz * 2.1 + TIME * 0.5), b12_cloud(at.zx * 2.3 - TIME * 0.4)) - 0.5) * 0.045;
	vec3 n = normalize(vec3(slope.x, 1.0, slope.y));
	vec3 seen_way = reflect(-view, n);
	seen_way.y = abs(seen_way.y);
	vec3 seen_ = b12_air(at, seen_way) * 1.5;
	// The hound stands in it upside down.
	float shade = 1.0;
	for (int i = 0; i < 5; i++) {
		vec3 to = dark[i].xyz - at;
		float off = length(to - seen_way * dot(to, seen_way));
		shade *= mix(0.12, 1.0, smoothstep(dark[i].w * 0.75, dark[i].w * 1.25, off));
	}
	float edge = 0.04 + 0.96 * pow(1.0 - clamp(dot(n, view), 0.0, 1.0), 3.5);
	ALBEDO = color * 0.5;
	ROUGHNESS = 0.12;
	SPECULAR = 0.6;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	EMISSION = color * finale_light(at, n, 0.8, vec2(0.5 * shade, 0.6), 0.3) * 0.5 + seen_ * edge * shade;
	ALPHA = smoothstep(0.0, 0.03, deep) * clamp(0.45 + deep * 4.0 + edge, 0.0, 0.97);
}
