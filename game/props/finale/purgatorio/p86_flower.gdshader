shader_type spatial;
// A flower: stem, leaves and head in one mesh. Its own numbers are kind, height, size and tone.
// The points' red is 1 in the head, and UV2 is where a point of the head lies in its picture.
render_mode unshaded, cull_disabled, world_vertex_coords, shadows_disabled;
#include "p86_day.gdshaderinc"

uniform sampler2D heads : source_color, repeat_disable, filter_linear_mipmap;
uniform float larger = 1.0;

varying vec3 light;
varying float head;

void vertex() {
	vec4 own = INSTANCE_CUSTOM;
	vec3 root = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float far = distance(root.xz, bloom.xy);
	float wave = bloom.w * smoothstep(bloom.z + 1.0, bloom.z - 1.5, far) * smoothstep(bloom.z - 14.0, bloom.z - 6.0, far);
	float size = own.b * (1.0 + 0.9 * wave) * larger;
	head = COLOR.r;
	vec3 local = VERTEX - root;
	float up = UV2.y;
	VERTEX = root + local * mix(vec3(1.0, own.g, 1.0), vec3(size), head) + vec3(0.0, own.g * head, 0.0);
	VERTEX += windy(VERTEX, 0.10, TIME) * mix(UV.y * UV.y, 1.0, head) * own.g * 2.0;
	vec4 ground = ground_at(root.xz);
	float sunny = ground.r;
	vec3 view = normalize(root - CAMERA_POSITION_WORLD);
	float through = pow(max(dot(view, finale_key_b.xyz), 0.0), 2.0);
	light = finale_sky.rgb * ground.b * ground.b * 1.15 + finale_key_b_color.rgb * sunny * (0.42 + 0.35 * through) + finale_key(finale_key_a, finale_key_a_color.rgb, VERTEX, vec3(0.0, 1.0, 0.0), 0.5) * 0.7;
	light *= mix(mix(0.35, 0.9, UV.y), 1.0 + 0.8 * wave, head) * mix(0.85, 1.12, own.a);
	if (head > 0.5) {
		UV = (UV * 0.96 + 0.02 + vec2(mod(own.r, 4.0), floor(own.r / 4.0 + 0.01))) / vec2(4.0, 2.0);
	}
}

void fragment() {
	vec4 petal = texture(heads, UV);
	vec3 color = mix(vec3(0.05, 0.11, 0.02), petal.rgb * 1.1, step(0.5, head));
	ALBEDO = color * light;
	ALPHA = mix(1.0, petal.a * 1.3, step(0.5, head));
	ALPHA_SCISSOR_THRESHOLD = 0.4;
}
