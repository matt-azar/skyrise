shader_type spatial;
// Black water in a brick vault. Each pixel follows its reflected ray through the
// picture already drawn. Where that leaves the picture, it works out where the
// ray meets the walls or the row of columns, and how the lamps light that place.
render_mode unshaded, cull_disabled, shadows_disabled;

uniform vec3 box_min;
uniform vec3 box_max;
uniform sampler2D bricks : source_color, repeat_enable, filter_linear_mipmap;
uniform vec3 columns; // The first one's x and z, and the step along x.
uniform vec4 lamps[8]; // Place and strength.
uniform int lamp_count = 0;
uniform vec4 beam_at; // Place, and whether it is lit.
uniform vec3 beam_way = vec3(0.0, -1.0, 0.0);
uniform float murk = 0.42; // How fast things vanish below, per meter.
uniform sampler2D depths : hint_depth_texture, filter_nearest;
uniform sampler2D drawn : hint_screen_texture, filter_linear;

const vec3 FLAME = vec3(1.0, 0.66, 0.34);
const vec3 ARC = vec3(1.0, 0.9, 0.74);
const vec3 DEEP = vec3(0.004, 0.008, 0.007);

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

vec2 wave(vec2 at, vec2 way, float often, float quick, float high) {
	return way * cos(dot(at, way) * often + TIME * quick) * high;
}

float in_beam(vec3 at) {
	vec3 to = at - beam_at.xyz;
	float along = max(length(to), 0.05);
	return beam_at.w * smoothstep(0.945, 0.985, dot(to / along, beam_way)) * 9.0 / (3.0 + 0.12 * along * along);
}

vec3 lit(vec3 at, vec3 facing) {
	vec3 sum = vec3(0.03, 0.032, 0.034);
	for (int i = 0; i < lamp_count; i++) {
		vec3 to = lamps[i].xyz - at;
		float d = max(length(to), 0.01);
		sum += FLAME * lamps[i].w * (0.3 + 0.7 * max(dot(facing, to / d), 0.0)) * 3.2 / (1.0 + 0.4 * d * d);
	}
	return sum + ARC * in_beam(at);
}

// How far away the picture is at a place on the screen, straight ahead.
float picture_depth(vec2 uv, mat4 unproject) {
	vec4 view = unproject * vec4(uv * 2.0 - 1.0, texture(depths, uv).r, 1.0);
	return -view.z / view.w;
}

// The picture where a ray lands, and how sure that is.
vec4 traced(vec3 from, vec3 ray, mat4 project, mat4 unproject) {
	float last = 0.0;
	float s = 0.25;
	for (int i = 0; i < 18; i++) {
		vec3 at = from + ray * s;
		vec4 clip = project * vec4(at, 1.0);
		if (clip.w < 0.1) {
			return vec4(0.0);
		}
		vec2 uv = clip.xy / clip.w * 0.5 + 0.5;
		if (min(uv.x, uv.y) < 0.0 || max(uv.x, uv.y) > 1.0) {
			return vec4(0.0);
		}
		float past = -at.z - picture_depth(uv, unproject);
		if (past > 0.0) {
			if (past > (s - last) * 1.5 + 0.2) {
				return vec4(0.0);
			}
			float near = last;
			float far = s;
			for (int k = 0; k < 5; k++) {
				float middle = (near + far) * 0.5;
				at = from + ray * middle;
				clip = project * vec4(at, 1.0);
				uv = clip.xy / clip.w * 0.5 + 0.5;
				if (-at.z > picture_depth(uv, unproject)) {
					far = middle;
				} else {
					near = middle;
				}
			}
			vec2 edge = smoothstep(vec2(0.0), vec2(0.08), uv) * (1.0 - smoothstep(vec2(0.92), vec2(1.0), uv));
			return vec4(textureLod(drawn, uv, 0.0).rgb, edge.x * edge.y);
		}
		last = s;
		s = s * 1.2 + 0.25;
	}
	return vec4(0.0);
}

void fragment() {
	vec3 eye = (INV_VIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec3 way = world - eye;
	float far = max(length(way), 0.01);
	way /= far;
	vec2 at = world.xz + vec2(0.03, 0.015) * TIME;
	vec2 slope = wave(at, vec2(0.8, 0.6), 1.3, 0.5, 0.009) + wave(at, vec2(-0.5, 0.87), 2.9, -0.8, 0.008 / (1.0 + far * 0.03))
		+ wave(at, vec2(0.97, -0.24), 6.1, 1.3, 0.008 / (1.0 + far * 0.15)) + wave(at, vec2(-0.2, -0.98), 11.0, 1.9, 0.008 / (1.0 + far * 0.4));
	vec3 up = normalize(vec3(-slope.x, 1.0, -slope.y));
	vec3 ray = reflect(way, up);
	ray.y = abs(ray.y) + 0.002;
	ray += vec3(0.00001);
	vec3 reach = (mix(box_min, box_max, step(0.0, ray)) - world) / ray;
	float t = max(min(reach.x, min(reach.y, reach.z)), 0.0);
	vec3 facing = t == reach.x ? vec3(-sign(ray.x), 0.0, 0.0) : (t == reach.y ? vec3(0.0, -1.0, 0.0) : vec3(0.0, 0.0, -sign(ray.z)));
	vec3 tint = vec3(0.8);
	// Four square columns of iron.
	for (int i = 0; i < 4; i++) {
		vec2 middle = vec2(columns.x + columns.z * float(i), columns.y);
		vec2 side = (vec2(middle.x, middle.y) - sign(ray.xz) * 0.17 - world.xz) / ray.xz;
		float hit = max(side.x, side.y);
		vec2 off = abs(world.xz + ray.xz * hit - middle);
		if (hit > 0.0 && hit < t && max(off.x, off.y) < 0.1705) {
			t = hit;
			facing = side.x > side.y ? vec3(-sign(ray.x), 0.0, 0.0) : vec3(0.0, 0.0, -sign(ray.z));
			tint = vec3(0.38, 0.5, 0.42);
		}
	}
	vec3 there = world + ray * t;
	vec2 on = abs(facing.y) > 0.5 ? there.xz : (abs(facing.x) > 0.5 ? there.zy : there.xy);
	vec3 seen = textureLod(bricks, on * 0.5, 1.5 + far * 0.06).rgb * tint * lit(there, facing);
	for (int i = 0; i < lamp_count; i++) {
		vec3 to = lamps[i].xyz - world;
		float s = dot(to, ray);
		if (s > 0.0 && s < t + 0.6) {
			vec3 miss = to - ray * s;
			float d = dot(miss, miss);
			seen += FLAME * lamps[i].w * (5.0 * exp(-d * 200.0) + 0.4 * exp(-d * 10.0));
		}
	}
	vec4 real = traced(VERTEX, (VIEW_MATRIX * vec4(ray, 0.0)).xyz, PROJECTION_MATRIX, INV_PROJECTION_MATRIX);
	seen = mix(seen, real.rgb, real.a);
	float mirror = 0.10 + 0.90 * pow(1.0 - clamp(-dot(way, up), 0.0, 1.0), 2.0);
	// How much water lies between here and what is behind it.
	vec4 behind = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depths, SCREEN_UV).r, 1.0);
	float thick = max(length(behind.xyz / behind.w) - length(VERTEX), 0.0);
	float veil = 1.0 - exp(-thick * murk);
	vec3 body = DEEP * (0.5 + lit(world, vec3(0.0, 1.0, 0.0)) * 1.6);
	float solid = 1.0 - (1.0 - veil) * (1.0 - mirror);
	ALBEDO = (body * veil * (1.0 - mirror) + seen * mirror) / max(solid, 0.001);
	ALPHA = solid * smoothstep(0.0, 0.03, thick);
}
