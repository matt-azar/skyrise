shader_type spatial;
// The black water of B14, which stands ten centimeters deep and looks as if it had no bottom. It mirrors what is on the
// screen, found by following the mirrored ray to the walls (and to things that stand in the water, where the depth
// picture can be read). The red lamps are worked out besides, so that their long lights are there from every side.
render_mode unshaded, cull_back, depth_draw_always, shadows_disabled, fog_disabled;
#include "b14_lamps.gdshaderinc"

uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform sampler2D depths : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec4 rings[8]; // x, z, seconds since, strength.
uniform vec4 stir = vec4(0.0, 0.0, 0.0, 0.0); // What goes about under the surface: x, z, how strong.
uniform vec2 stir_way = vec2(0.0, 1.0);

varying vec3 at;

float height(vec2 p, float fine) {
	float h = (grain2(p * 0.42 + vec2(TIME * 0.045, TIME * 0.03)) - 0.5) * 0.050;
	h += (grain2(p * vec2(1.5, 1.1) - vec2(TIME * 0.07, -TIME * 0.05) + 9.0) - 0.5) * 0.016;
	h += (grain2(p * vec2(4.3, 3.1) + vec2(TIME * 0.12, TIME * 0.15) + 31.0) - 0.5) * 0.0036 * fine;
	for (int i = 0; i < 8; i++) {
		if (rings[i].w > 0.001) {
			float r = distance(p, rings[i].xy);
			float from = r - rings[i].z * 0.62;
			h += rings[i].w * sin(from * 13.0) * exp(-abs(from) * 2.4) * 0.011;
		}
	}
	if (stir.z > 0.001) {
		vec2 q = p - stir.xy;
		vec2 s = vec2(q.x * stir_way.y - q.y * stir_way.x, dot(q, stir_way));
		h += stir.z * 0.05 * exp(-s.x * s.x * 5.0 - s.y * s.y * 0.7);
		float behind = max(0.9 - s.y, 0.0);
		float arm = abs(s.x) - behind * 0.42;
		h += stir.z * 0.012 * sin(arm * 9.0) * exp(-arm * arm * 5.0) * exp(-behind * 0.35) * step(s.y, 0.9);
	}
	return h;
}

vec2 on_screen(mat4 lens, vec3 place) {
	vec4 clip = lens * vec4(place.x, place.y + base, place.z, 1.0);
	return clip.w < 0.05 ? vec2(-9.0) : clip.xy / clip.w * 0.5 + 0.5;
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - vec3(0.0, base, 0.0);
}

void fragment() {
	vec3 eye = CAMERA_POSITION_WORLD - vec3(0.0, base, 0.0);
	float far = distance(eye, at);
	vec3 view = (eye - at) / far;
	float fine = exp(-far * 0.11);
	float e = 0.03 + far * 0.006;
	float h = height(at.xz, fine);
	vec2 slope = vec2(height(at.xz + vec2(e, 0.0), fine) - h, height(at.xz + vec2(0.0, e), fine) - h) / e;
	vec3 n = normalize(vec3(-slope.x, 1.0, -slope.y));
	float facing_ = clamp(dot(n, view), 0.0, 1.0);
	float mirrors = 0.035 + 0.965 * pow(1.0 - facing_, 4.2);
	vec3 way = reflect(-view, n);
	way.y = max(way.y, 0.015);
	// The first wall, column line or vault that the mirrored ray comes to.
	bool aside = abs(at.x) > 11.25 && at.z > -5.0;
	vec2 low = aside ? vec2(at.x > 0.0 ? 11.25 : -17.9, -4.9) : at.z > 26.0 ? vec2(-17.9, 26.25) : vec2(-17.9, 1.3);
	vec2 top = aside ? vec2(at.x > 0.0 ? 17.9 : -11.25, 28.9) : vec2(17.9, 28.9);
	vec2 reach = max((low - at.xz) / (abs(way.xz) + 0.0001) * -step(way.xz, vec2(0.0)), (top - at.xz) / (abs(way.xz) + 0.0001) * step(vec2(0.0), way.xz));
	float t = min(min(reach.x, reach.y), (4.3 - at.y) / way.y);
	vec3 hit = at + way * t;
	mat4 lens = PROJECTION_MATRIX * VIEW_MATRIX;
	vec3 image = vec3(0.0);
	float whole = 0.0;
	int taps = finale_detail < 0.25 ? 1 : 2;
	// Something that stands in the water, on High and Medium. Where no depth can be read nothing is ever hit.
	float stands = -1.0;
	if (finale_detail > 0.25 && t > 0.2) {
		for (int i = 1; i <= 9; i++) {
			float s = t * pow(float(i) / 9.5, 1.6);
			vec3 p = at + way * s;
			vec2 uv = on_screen(lens, p);
			if (uv.x < 0.0 || uv.y < 0.0 || uv.x > 1.0 || uv.y > 1.0) {
				break;
			}
			float d = textureLod(depths, uv, 0.0).r;
			if (d <= 0.0) {
				break;
			}
			vec4 seen = INV_PROJECTION_MATRIX * vec4(uv * 2.0 - 1.0, d, 1.0);
			float behind = seen.z / seen.w - (VIEW_MATRIX * vec4(p.x, p.y + base, p.z, 1.0)).z;
			if (behind > 0.02 && behind < 0.25 + s * 0.22) {
				stands = s;
				break;
			}
		}
	}
	if (stands > 0.0) {
		hit = at + way * stands;
	}
	for (int i = -taps; i <= taps; i++) { // Drawn out up and down, as light on water is.
		float k = float(i) / float(taps);
		vec2 uv = on_screen(lens, hit + vec3(0.0, k * (0.05 + 0.018 * far), 0.0));
		vec2 edge = smoothstep(vec2(0.0), vec2(0.06), uv) * smoothstep(vec2(1.0), vec2(0.94), uv);
		float share = edge.x * edge.y * exp(-k * k);
		image += min(textureLod(screen, clamp(uv, vec2(0.002), vec2(0.998)), 1.0).rgb, vec3(1.6)) * share;
		whole += exp(-k * k);
	}
	image /= whole;
	// What isn't on the screen: dark tile with the red of the lamps on it.
	float shown = clamp(max(image.r, max(image.g, image.b)) * 60.0, 0.0, 1.0);
	float near_lamp = exp(-abs(hit.y - LAMP_UP) * 0.9) * smoothstep(6.0, 0.0, min(17.9 - abs(hit.x), 28.9 - hit.z));
	vec3 wall = vec3(0.006, 0.011, 0.008) + vec3(0.11, 0.008, 0.004) * near_lamp;
	image = mix(wall, image, shown);
	vec3 color = image * mirrors * vec3(0.93, 1.0, 0.95);
	color += lamps_mirrored(at, way, 0.13, 0.62) * mirrors * 2.3;
	// Under it: green glass by the walk, and a tiled floor that goes down into the dark.
	vec3 into = refract(-view, n, 0.75);
	float deep = 1.5;
	float down = deep / max(-into.y, 0.2);
	vec2 bed = at.xz + into.xz * down;
	vec2 tile = abs(fract(bed / 0.3083) - 0.5);
	float joint = smoothstep(0.44, 0.5, max(tile.x, tile.y)) * exp(-far * 0.12);
	float lane = smoothstep(0.17, 0.15, abs(abs(bed.x) - 14.6));
	float sunk = aside ? pow(clamp(sin((bed.y - 5.0) * 0.6369 + 1.5708), 0.0, 1.0), 6.0) * exp(-abs(abs(bed.x) - 11.4) * 0.75) : 0.12 * exp(-abs(bed.y - 26.2) * 1.2);
	vec3 bottom = vec3(0.013, 0.082, 0.050) * mix(1.0, 0.45, joint) * mix(1.0, 0.25, lane) * (sunk * exp(-down * 0.3) * 6.5 + 0.03);
	bottom *= 0.86 + 0.5 * grain2(bed * 2.2 + TIME * 0.2);
	bottom *= 1.0 - stir.z * 0.9 * exp(-dot(bed - stir.xy, bed - stir.xy) * 0.8);
	color += bottom * (1.0 - mirrors);
	ALBEDO = color;
}
