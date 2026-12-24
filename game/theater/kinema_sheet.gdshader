shader_type spatial;
render_mode cull_disabled, shadows_disabled;
// A cotton sheet with a lantern slide thrown on it. It shows through from behind.

uniform sampler2D slide_a : source_color, repeat_disable, filter_linear_mipmap;
uniform sampler2D slide_b : source_color, repeat_disable, filter_linear_mipmap;
uniform int kind_a = 0; // 0 a picture, 1 four panes that slip, 2 a chromatrope.
uniform int kind_b = 0;
uniform float push = 0.0; // How far the carrier has gone from slide a to slide b.
uniform float handle = 0.0; // Turns of the little handle on moving slides.
uniform float blur = 0.0;
uniform float lamp = 0.0;
uniform vec2 cloth = vec2(2.6, 2.0);
uniform vec2 picture = vec2(2.2, 1.65);

float petals(vec2 p, float turns, float ways, float twist) {
	float far = length(p);
	return cos((atan(p.y, p.x) + turns * TAU) * ways + far * twist);
}

// Two painted glasses turning against each other.
vec3 chromatrope(vec2 at, float soft) {
	vec2 p = (at - 0.5) * vec2(4.0 / 3.0, 1.0) * 2.0;
	float far = length(p);
	float edge = 0.08 + soft * 26.0;
	float one = smoothstep(-edge, edge, petals(p, handle * 0.09, 12.0, 15.0));
	float two = smoothstep(-edge, edge, petals(p, -handle * 0.09, 12.0, -15.0));
	float rings = smoothstep(-edge, edge, sin(far * 21.0 - 0.8));
	vec3 left = mix(vec3(0.95, 0.76, 0.22), vec3(0.72, 0.07, 0.10), one);
	vec3 right = mix(vec3(1.0, 0.95, 0.82), vec3(0.08, 0.24, 0.62), two);
	vec3 color = left * right * mix(1.0, 1.7, rings * one);
	color = mix(color, vec3(1.0, 0.9, 0.6), smoothstep(0.14 + soft, 0.12 - soft, far));
	return color * smoothstep(0.93 + soft * 2.0 + 0.004, 0.93 - soft * 2.0 - 0.004, far);
}

vec3 sharp(sampler2D glass, int kind, vec2 at, float lod) {
	if (kind == 2) {
		return chromatrope(at, blur);
	}
	if (kind == 1) {
		vec2 pane = (at - vec2(0.5)) * vec2(4.0 / 3.0, 1.0) + 0.5;
		if (abs(pane.x - 0.5) > 0.5 || abs(pane.y - 0.5) > 0.5) {
			return vec3(0.0);
		}
		int which = int(floor(handle * 4.0)) % 6; // There and back again.
		which = which > 3 ? 6 - which : which;
		return textureLod(glass, (vec2(float(which % 2), float(which / 2)) + clamp(pane, 0.004, 0.996)) * 0.5, lod).rgb;
	}
	return textureLod(glass, at, lod).rgb;
}

vec3 glass_at(vec2 at, float lod) {
	float slid = at.x + push * 1.12;
	vec3 color = vec3(0.0);
	if (at.y < 0.0 || at.y > 1.0 || at.x < 0.0 || at.x > 1.0) {
		return color;
	}
	if (slid < 1.0) {
		color = sharp(slide_a, kind_a, vec2(slid, at.y), lod);
	} else if (slid > 1.12) {
		color = sharp(slide_b, kind_b, vec2(slid - 1.12, at.y), lod);
	}
	return color;
}

void fragment() {
	vec2 at = (UV - 0.5) * cloth / picture + 0.5;
	vec3 thrown = vec3(0.0);
	if (lamp > 0.001) {
		float lod = log2(1.0 + blur * 420.0);
		for (int i = 0; i < 14; i++) {
			float far = sqrt(float(i) / 14.0) * blur;
			float way = float(i) * 2.39996;
			thrown += glass_at(at + vec2(cos(way) * 0.75, sin(way)) * far, lod);
		}
		thrown /= 14.0;
		vec2 out_by = at - 0.5;
		thrown *= 1.18 - dot(out_by, out_by) * 1.1; // Brighter in the middle, as they all were.
	}
	float folds = sin(UV.x * 23.0 + sin(UV.y * 3.0) * 0.7) * 0.5 + sin(UV.x * 61.0 + UV.y * 2.0) * 0.2;
	folds *= 0.35 + 0.65 * smoothstep(0.55, 0.0, UV.y); // Held by the rod, straightened by its own weight.
	float weave = 0.97 + 0.03 * sin(UV.x * 1900.0) * sin(UV.y * 1500.0);
	float hem = max(step(UV.y, 0.022), max(step(0.975, UV.y), step(0.49, abs(UV.x - 0.5))));
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * MODEL_MATRIX * vec4(cos(UV.x * 23.0) * 0.10 * (1.0 - UV.y), 0.0, 0.0, 0.0)).xyz);
	ALBEDO = vec3(0.72, 0.67, 0.57) * (0.93 + folds * 0.07) * weave * (1.0 - hem * 0.18);
	ALBEDO *= 1.0 - 0.97 * lamp; // The picture lights the room, and the room must not wash it out.
	ROUGHNESS = 0.95;
	SPECULAR = 0.1 * (1.0 - lamp);
	EMISSION = pow(thrown, vec3(1.12)) * 1.35 * lamp * vec3(1.0, 0.92, 0.76) * (0.97 + folds * 0.05) * weave * (FRONT_FACING ? 1.0 : 0.6);
}
