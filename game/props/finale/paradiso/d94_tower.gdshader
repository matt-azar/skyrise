shader_type spatial;
// The building as a small model, with a light of its own behind every level's windows.
// The points' colors say what a part is and which level it belongs to: tools/finale/p94_tower.py.
#include "res://game/finale/finale_light.gdshaderinc"

uniform sampler2D lights : filter_nearest, repeat_disable; // For each level its light, and how far it is on.
uniform sampler2D levels : filter_linear, repeat_disable; // Which level lies at which height.
uniform vec2 reach = vec2(-0.35, 1.41); // The lowest and highest point of that.
uniform vec3 stone : source_color = vec3(0.62, 0.55, 0.43);
uniform vec3 gold : source_color = vec3(0.95, 0.66, 0.26);
uniform vec3 dark : source_color = vec3(0.16, 0.13, 0.17);
uniform vec3 street : source_color = vec3(0.10, 0.13, 0.30);
uniform vec3 glass : source_color = vec3(0.012, 0.022, 0.075);
uniform float strength = 1.15; // How bright a lit window is.
uniform float spill = 0.11; // How much of it falls on the stone around it.
uniform float star = 0.6; // The one on the mast.

const float COUNT = 128.0;

varying vec3 at;
varying vec3 own;
varying vec3 facing;

vec4 light_of(float level) {
	return texelFetch(lights, ivec2(int(clamp(level, 0.0, COUNT - 1.0) + 0.5), 0), 0);
}

void vertex() {
	own = VERTEX;
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	int kind = int(COLOR.g * 255.0 / 32.0 + 0.5);
	float level = floor(COLOR.b * 255.0 + 0.5);
	float chance = COLOR.a;
	float open = COLOR.r;
	vec3 normal = normalize(FRONT_FACING ? facing : -facing);
	vec3 view = normalize(CAMERA_POSITION_WORLD - at);
	float edge = pow(1.0 - clamp(dot(normal, view), 0.0, 1.0), 4.0);
	vec3 light = finale_light(at, normal, open, vec2(1.0), 0.15);
	vec3 way = normalize(finale_key_a.w < 0.0 ? finale_key_a.xyz : finale_key_a.xyz - at);
	float glint = pow(max(dot(normal, normalize(view + way)), 0.0), 40.0);
	vec3 mirrored = mix(finale_ground.rgb, finale_sky.rgb, smoothstep(-0.3, 0.5, reflect(-view, normal).y));
	// What comes out of the windows near a place, whatever it belongs to.
	float here = texture(levels, vec2(clamp((own.y - reach.x) / (reach.y - reach.x), 0.0, 1.0), 0.5)).r;
	float low = floor(here);
	vec3 near = mix(light_of(low).rgb, light_of(low + 1.0).rgb, here - low) * 0.5 + (light_of(low - 1.0).rgb + light_of(low + 2.0).rgb) * 0.25;

	vec3 color = stone;
	float metal = 0.0;
	float rough = 0.7;
	vec3 shining = vec3(0.0);
	if (kind == 0) {
		color *= 0.86 + 0.14 * sin(own.y * 490.0) * sin(own.x * 300.0 + own.z * 270.0);
	} else if (kind == 1 || kind == 6) {
		color = gold;
		metal = 1.0;
		rough = 0.32;
		shining = kind == 6 ? vec3(1.0, 0.86, 0.6) * star : vec3(0.0);
	} else if (kind == 2) {
		vec4 lamp = light_of(level);
		// Rooms differ: some have more light, some a blind half down.
		float room = mix(0.22, 1.45, fract(chance * 7.13));
		room *= mix(1.0, 0.45, step(0.82, fract(chance * 31.7)));
		vec3 inside = pow(abs(lamp.rgb), vec3(1.0, 1.55, 2.1)) * room * strength * 1.25; // Lamplight, whatever its color.
		color = glass;
		rough = 0.12;
		shining = inside * mix(0.75, 1.0, open) + finale_sky.rgb * (0.05 + edge) * 0.5;
		near *= 0.0;
	} else if (kind == 3) {
		color = dark;
		rough = 0.85;
	} else if (kind == 4) {
		// Paving in rings, with gold drawn into it.
		float out_ = length(own.xz);
		float round_ = atan(own.x, own.z) / TAU;
		float line = smoothstep(0.0011, 0.0004, abs(out_ - 0.150)) + smoothstep(0.0009, 0.0003, abs(out_ - 0.160));
		float ray = smoothstep(0.10, 0.04, abs(fract(round_ * 48.0) - 0.5)) * step(0.150, out_) * step(out_, 0.160);
		color = mix(street, gold, clamp(line + ray, 0.0, 1.0) * step(0.9, normal.y));
		metal = clamp(line + ray, 0.0, 1.0) * step(0.9, normal.y);
	} else {
		color = mix(vec3(0.24, 0.16, 0.10), gold, 0.35 + 0.65 * smoothstep(-0.02, -0.26, own.y));
		metal = 0.6;
		rough = 0.45;
	}
	ALBEDO = color;
	METALLIC = metal * 0.7;
	ROUGHNESS = rough;
	SPECULAR = 0.3;
	EMISSION = color * light * 1.35 * (1.0 - metal * 0.45) + color * mirrored * metal * 1.1 * open + color * near * spill * mix(0.55, 1.0, 1.0 - open) * strength
			+ finale_key_a_color.rgb * glint * (metal * 0.7 + 0.03) * color + finale_sky.rgb * edge * 0.35 * open + shining;
}
