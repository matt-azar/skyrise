shader_type spatial;
// Single carved things: the ladder, the figures, the font, the bell, the edge of the crown.
// Red in the points' colors is how open a place is.
render_mode ambient_light_disabled, cull_disabled;
#include "d93_light.gdshaderinc"

uniform vec3 stone : source_color = vec3(0.92, 0.86, 0.75);
uniform float leaf = 1.0; // How much of it is gilded: 1 all, 0.5 only what stands out, 0 nothing.
uniform float worn = 0.5;
uniform float leaf_size = 0.09;
uniform float glow = 0.0;
uniform float under = 0.0; // It stands beneath the vault.
uniform sampler2DArray strips : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float frieze = -1.0; // For the uprights high up: which of the friezes climbs them.
uniform vec3 round_frieze = vec3(0.0); // From and to, in meters from the middle, and which: set into what faces up.
uniform bool book = false;
uniform bool by_alpha = false; // Lapis, with gold where the points' alpha is 1.
uniform bool halo = false; // Rings of gold on lapis with stars, round 1.7 m up.
uniform vec3 worn_at = vec3(0.0); // Half of how far along X hands have rubbed it, or 0.

varying vec3 at;
varying vec3 own;
varying vec3 facing;
varying vec3 own_facing;
varying vec3 turned; // Where own X points. MODEL_MATRIX is another one in fragment().
varying float gilt;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	own = VERTEX;
	own_facing = NORMAL;
	turned = normalize(mat3(MODEL_MATRIX) * vec3(1.0, 0.0, 0.0));
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec3 n = normalize(FRONT_FACING ? facing : -facing);
	float open = COLOR.r;
	vec3 w = abs(n);
	vec2 flat_ = w.x > w.y && w.x > w.z ? at.zy : w.y > w.z ? at.xz : at.xy;
	float cloud = d93_cloud(at * 2.3) * 0.5 + d93_cloud(at * 9.0) * 0.3 + d93_cloud(at * 31.0) * 0.2;
	vec2 tilt;
	float rub = cloud * 0.75 + (open - 0.7) * 0.5;
	vec3 gold_ = d93_leaf(flat_, leaf_size, worn, rub, tilt);
	float gold = smoothstep(0.0, 0.10, leaf * 1.3 - 0.15 - (1.0 - open) * 0.9 * (1.0 - leaf) - cloud * (1.0 - leaf) * 0.9);
	vec3 color = mix(stone * mix(0.80, 1.08, cloud), gold_, gold);
	if (by_alpha) {
		gold = smoothstep(0.4, 0.6, COLOR.a);
		color = mix(mix(vec3(0.016, 0.040, 0.20), vec3(0.045, 0.12, 0.46), smoothstep(0.3, 0.75, cloud)), gold_, gold);
	}
	vec4 inlay = vec4(0.5, 0.5, 0.85, 0.0);
	if (round_frieze.y > 0.0 && n.y > 0.55) {
		vec2 from = at.xz - NODE_POSITION_WORLD.xz;
		float far = (length(from) - round_frieze.x) / (round_frieze.y - round_frieze.x);
		float a = atan(from.x, from.y) / 6.2831853;
		vec2 along = vec2(dFdx(a), dFdy(a));
		along -= round(along);
		inlay = textureGrad(strips, vec3(a * 18.0, far, round_frieze.z), vec2(along.x * 18.0, dFdx(far)), vec2(along.y * 18.0, dFdy(far)));
		float set_in = step(0.02, far) * step(far, 0.98) * smoothstep(0.55, 0.75, n.y);
		gold = mix(gold, inlay.a, set_in);
		color = mix(color, mix(vec3(0.030, 0.075, 0.33), gold_, inlay.a), set_in);
		open *= mix(1.0, inlay.b * 1.15, set_in);
	}
	if (round_frieze.y > 0.0 && n.y < 0.4 && own.y > -0.64 && own.y < -0.06) { // The inner side of the same edge: a vine on lapis.
		vec2 from = at.xz - NODE_POSITION_WORLD.xz;
		if (length(from) < round_frieze.x + 0.07) {
			float a = atan(from.x, from.y) / 6.2831853;
			vec2 along = vec2(dFdx(a), dFdy(a));
			along -= round(along);
			float high = (own.y + 0.64) / 0.58;
			vec4 vine = textureGrad(strips, vec3(a * 13.0, high, 2.0), vec2(along.x * 13.0, dFdx(high)), vec2(along.y * 13.0, dFdy(high)));
			gold = vine.a;
			color = mix(vec3(0.030, 0.075, 0.33), gold_, gold);
			open = max(open, 0.6) * vine.b * 1.15;
			vec2 lean = (vine.rg - 0.5) / 0.30;
			n = normalize(n + normalize(vec3(from.y, 0.0, -from.x)) * lean.x * 0.8 + vec3(0.0, lean.y * 0.8, 0.0));
		}
	}
	if (book && own_facing.y > 0.2) { // The Rule: two columns of writing, red headings and one great letter.
		vec2 leaf_ = vec2(own.x, own.z * 0.8776 - (own.y - 1.07) * 0.4794); // Across the desk and down it.
		if (abs(leaf_.x) < 0.272 && abs(leaf_.y) < 0.190) {
			gold = 0.0;
			color = vec3(0.90, 0.83, 0.67) * mix(0.86, 1.05, cloud);
			vec2 in_ = vec2(abs(leaf_.x) - 0.145, leaf_.y);
			float row = (in_.y + 0.150) / 0.0145;
			float line_ = floor(row);
			float word = d93_grain(vec3(floor((leaf_.x + line_ * 0.013) / 0.011), line_, 3.0));
			float stroke = 0.55 + 0.45 * d93_grain(vec3(floor(leaf_.x / 0.0028), line_, 9.0));
			float ink = step(abs(in_.x), 0.092) * step(0.0, row) * step(row, 20.0) * smoothstep(0.30, 0.22, abs(fract(row) - 0.5)) * step(0.16, word) * stroke;
			vec3 tone = d93_grain(vec3(line_, sign(leaf_.x), 5.0)) > 0.86 ? vec3(0.42, 0.045, 0.02) : vec3(0.075, 0.045, 0.035);
			vec2 first = leaf_ - vec2(-0.209, -0.118);
			if (max(abs(first.x), abs(first.y)) < 0.034) {
				float letter = min(abs(length(first * vec2(1.0, 0.9)) - 0.019), max(abs(first.x + 0.017) - 0.001, abs(first.y) - 0.024));
				gold = max(smoothstep(0.0055, 0.0040, letter), step(0.030, max(abs(first.x), abs(first.y))));
				color = mix(vec3(0.030, 0.075, 0.33), gold_, gold);
				ink = 0.0;
			}
			color = mix(color, tone, ink * 0.85);
			open = max(open, 0.75);
		}
	}
	if (halo) {
		vec2 from = own.xy - vec2(0.0, 1.7);
		float far = length(from);
		inlay = texture(strips, vec3(atan(from.x, from.y) / 6.2831853 * (far < 2.3 ? 3.0 : 7.0), (far - 1.4) / 0.85, far < 2.3 ? 10.0 : 11.0));
		gold = max(smoothstep(0.094, 0.104, abs(own.z)), step(3.24, far));
		gold = max(gold, inlay.a * smoothstep(0.86, 0.66, cloud));
		color = mix(mix(vec3(0.016, 0.040, 0.20), vec3(0.045, 0.12, 0.46), smoothstep(0.3, 0.75, cloud)), gold_, gold);
	}
	float bright = 0.0;
	if (worn_at.x > 0.0) { // Rubbed bright by hands.
		bright = smoothstep(worn_at.x, worn_at.x * 0.55, abs(own.x));
		color = mix(color, vec3(1.0, 0.80, 0.46), bright * 0.7);
	}
	vec3 bent = normalize(n + (vec3(tilt.x, tilt.y, -tilt.x) * 0.12 + (d93_cloud(at * 60.0) - 0.5) * 0.08) * gold * (1.0 - bright * 0.8));
	if (halo) {
		vec2 out_ = normalize(own.xy - vec2(0.0, 1.7));
		vec2 slope = (inlay.rg - 0.5) / 0.30 * (abs(own.z) < 0.104 ? 0.8 : 0.0);
		bent = normalize(bent + d93_turned(vec3(vec2(out_.y, -out_.x) * slope.x + out_ * slope.y, 0.0), turned));
	}
	if (frieze >= 0.0) {
		vec4 cut = d93_climbing(strips, frieze, own, own_facing, 2.52);
		bent = normalize(bent + d93_turned(d93_leaning(own_facing, cut.xy), turned));
		open *= cut.z;
		color *= mix(vec3(0.62, 0.55, 0.48), vec3(1.04), cut.w); // The ground of the vine is darker.
	}
	vec3 view = normalize(CAMERA_POSITION_WORLD - at);
	float rim = pow(1.0 - clamp(dot(bent, view), 0.0, 1.0), 3.0);
	vec3 seen = d93_mirror(reflect(-view, bent), 0.22 - bright * 0.15) * mix(1.0, 0.55, under);
	ALBEDO = color * mix(1.0, 0.55, gold);
	NORMAL = normalize((VIEW_MATRIX * vec4(bent, 0.0)).xyz);
	gilt = gold;
	EMISSION = color * (d93_around(bent, open * mix(1.0, 0.8, under)) + vec3(0.30, 0.22, 0.10) * under * open * clamp(0.6 - n.y * 0.5, 0.0, 1.0)) * mix(1.0, 0.5, gold)
			+ seen * mix(vec3(0.02 + 0.10 * rim), color * 0.66, gold) * open * open + glow * color * open;
	ROUGHNESS = 0.5;
}

#include "d93_sun.gdshaderinc"
