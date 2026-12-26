shader_type spatial;
// Rain and dust that the wind drives up along a stretch of the ledge: thin streaks, and soft puffs.
// `front` is how far a gust has come from the far end of its stretch, and `strength` how hard it blows.
// The custom data of each has where it began, how far from the middle of the shaft, how high, and a number of its own.
render_mode unshaded, cull_disabled, depth_draw_never, skip_vertex_transform, shadows_disabled, fog_disabled;
#include "res://game/finale/finale_clouds.gdshaderinc"

uniform sampler2D depth_picture : hint_depth_texture, filter_nearest;
uniform float strength : hint_range(0.0, 1.0) = 0.0;
uniform float front : hint_range(0.0, 1.0) = 0.0;
uniform vec2 stretch = vec2(100.0, 165.0); // Degrees along the ledge.
uniform bool puffs = false;
uniform vec3 color : source_color = vec3(0.72, 0.7, 0.78);

const float START = 3.490659;
const float SLOPE = 0.0144033;

varying float here;
varying float own;
varying float near;
varying float thin; // How much of a dot on the screen a streak covers. Far off it would else break into dashes.

void vertex() {
	vec4 way = INSTANCE_CUSTOM;
	own = way.w;
	float fast = (puffs ? 0.34 : 0.72) * (0.8 + 0.5 * way.w);
	float t = fract(way.x - TIME * fast);
	float degrees = mix(stretch.x - 6.0, stretch.y + 5.0, t);
	float a = START + radians(degrees);
	float wave = sin(t * 14.0 + way.w * 30.0);
	vec3 middle = MODEL_MATRIX[3].xyz + vec3(cos(a) * way.y, way.z - degrees * SLOPE + wave * 0.18, sin(a) * way.y);
	vec3 goes = vec3(sin(a), 0.05 + 0.12 * wave, -cos(a)); // Toward the start of the ledge.
	vec3 view = CAMERA_POSITION_WORLD - middle;
	near = smoothstep(puffs ? 1.0 : 0.35, puffs ? 3.0 : 1.2, length(view));
	float dot_ = length(view) * 2.0 / max(abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y, 1.0);
	float wide = max(0.011, dot_ * 1.6);
	thin = 0.011 / wide;
	view = normalize(view);
	float reached = smoothstep(1.0 - front * 1.15, 1.0 - front * 1.15 + 0.12, t) * step(front, 0.999) * 0.5;
	here = max(strength, reached) * smoothstep(0.0, 0.1, t) * (1.0 - smoothstep(0.93, 1.0, t));
	vec3 side = normalize(cross(goes, view) + vec3(1e-12));
	vec3 p;
	if (puffs) {
		vec3 up = cross(view, side);
		p = (side * VERTEX.y + up * VERTEX.x) * (1.1 + 1.3 * way.w);
	} else {
		p = goes * VERTEX.x * (0.35 + 0.75 * way.w) * (0.4 + 0.6 * here) + side * VERTEX.y * wide;
	}
	if (here < 0.004) {
		p = vec3(0.0);
	}
	VERTEX = (VIEW_MATRIX * vec4(middle + p, 1.0)).xyz;
}

void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	if (puffs) {
		// It thins out where it meets the rock.
		vec4 behind = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, textureLod(depth_picture, SCREEN_UV, 0.0).r, 1.0);
		float room = clamp((VERTEX.z - behind.z / behind.w) * 1.4, 0.0, 1.0);
		float cloudy = clouds(vec3(UV * 2.6 + own * 20.0, TIME * 0.5 + own * 9.0)).x * 0.6 + clouds(vec3(UV * 7.0 + own * 11.0, TIME * 0.9)).y * 0.4;
		ALPHA = room * here * near * (1.0 - smoothstep(0.1, 1.0, length(q))) * smoothstep(0.3, 0.75, cloudy) * 0.3;
		ALBEDO = color * 0.62;
	} else {
		ALPHA = here * near * (1.0 - q.x * q.x) * (1.0 - q.y * q.y) * 0.6 * thin;
		ALBEDO = color;
	}
}
