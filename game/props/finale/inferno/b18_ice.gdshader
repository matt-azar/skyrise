shader_type spatial;
// Cocytus: "the semblance had of glass, and not of water". What lies below is really there and is seen through it.
// The cracks go down as white walls, bubbles hang at several depths, and frost and driven snow lie on top.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
#include "res://game/finale/finale_light.gdshaderinc"
#include "res://game/finale/finale_detail.gdshaderinc"

uniform sampler2D cracks : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D frost : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D bumps : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec4 mouth; // x, z, and the sine and cosine of the way out from Lucifer. No ice lies there.
uniform vec2 heart; // Lucifer's x and z. The wind comes from there.
uniform vec4 wiped[4]; // x, z, radius and how clean: places rubbed clear by hand.
uniform float snowy = 1.0;
uniform vec3 deep : source_color = vec3(0.02, 0.07, 0.11);

varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

vec2 turned(vec2 p) {
	return vec2(p.x * 0.81 - p.y * 0.59, p.x * 0.59 + p.y * 0.81);
}

void fragment() {
	vec2 off = at.xz - mouth.xy;
	vec2 hide = vec2(-off.x * mouth.w + off.y * mouth.z, -(off.x * mouth.z + off.y * mouth.w));
	if (length(vec2(hide.x / 1.85, (hide.y + 0.42) / 1.62)) < 1.0) {
		discard;
	}
	vec3 view = normalize(CAMERA_POSITION_WORLD - at);
	float far = distance(CAMERA_POSITION_WORLD, at);
	vec2 p = at.xz;
	vec2 uv = p / 10.0;
	vec3 bump = texture(bumps, uv).xyz * 2.0 - 1.0 + (texture(bumps, turned(uv) * 3.1).xyz * 2.0 - 1.0) * 0.5;
	vec3 normal = normalize(vec3(bump.x, 2.2, bump.y));
	vec3 inside = refract(-view, normalize(vec3(bump.x * 0.5, 2.2, bump.y * 0.5)), 1.0 / 1.31);
	vec2 slide = inside.xz / max(-inside.y, 0.2); // Meters sideways for each meter down.
	float wide = smoothstep(0.25, 0.75, texture(frost, turned(uv) * 0.13).b); // Which parts of the lake are clear.

	// The walls of the cracks, followed down.
	float wall = 0.0;
	float thin = 0.0;
	int walls = finale_detail < 0.25 ? 3 : 6;
	float deeper = 6.0 / float(walls); // Fewer steps go as far down, and each counts for more.
	for (int i = 0; i < walls; i++) {
		float down = float(i) * 0.17 * deeper;
		vec3 c = texture(cracks, (p + slide * down) / 10.0).rgb;
		float fades = exp(-down * 2.3);
		wall += c.r * fades * (i == 0 ? 0.9 : 0.42 * deeper);
		thin += c.b * fades * 0.16 * (i == 0 ? 1.0 : deeper);
	}
	vec3 second = texture(cracks, turned(p + slide * 0.9) / 17.0 + 0.4).rgb;
	vec3 third = texture(cracks, turned(turned(p + slide * 2.4)) / 26.0 + 0.7).rgb;
	thin += texture(cracks, uv).g * 0.55 + texture(cracks, turned(p + slide * 0.35) / 7.0).g * 0.22;
	float below = second.r * 0.35 + second.b * 0.16 + third.r * 0.20 + third.b * 0.12;
	float air = 0.0;
	int bubbles = finale_detail < 0.25 ? 2 : 4;
	for (int i = 0; i < bubbles; i++) {
		air += texture(frost, (p + slide * (0.15 + 0.32 * float(i))) / 10.0 + float(i) * vec2(0.37, 0.61)).g * exp(-float(i) * 0.55) * (bubbles == 2 ? 1.35 : 1.0);
	}

	// Frost, and snow in long streaks away from him.
	vec2 way = normalize(p - heart);
	vec2 along = vec2(dot(p, way), dot(p, vec2(-way.y, way.x)));
	vec4 rime = texture(frost, uv * 1.3);
	float streak = texture(frost, vec2(along.x / 34.0, along.y / 7.0)).b * 0.6 + texture(frost, vec2(along.x / 90.0, along.y / 23.0)).b * 0.7;
	float snow = smoothstep(0.90, 1.12, streak + rime.b * 0.12) * snowy;
	float hoar = rime.r * smoothstep(0.45, 0.9, wide + rime.b * 0.3) * 0.5;
	hoar = max(hoar, texture(cracks, uv).r * 0.25);
	float clean = 0.0;
	for (int i = 0; i < 4; i++) {
		if (wiped[i].z > 0.01) {
			float r = distance(p, wiped[i].xy) + (rime.r - 0.5) * 0.12 + (texture(frost, uv * 5.0).r - 0.5) * 0.10;
			float here = smoothstep(wiped[i].z, wiped[i].z * 0.8, r);
			float bank = smoothstep(wiped[i].z * 1.9, wiped[i].z * 1.1, r);
			snow = mix(snow, 1.0, bank * 0.92 * (1.0 - clean));
			clean = max(clean, here * wiped[i].w);
		}
	}
	snow *= 1.0 - clean;
	hoar *= 1.0 - clean;

	float mirror = 0.02 + 0.98 * pow(1.0 - clamp(dot(normal, view), 0.0, 1.0), 5.0);
	vec3 key_way = finale_key_a.xyz - at;
	float reach = pow(clamp(1.0 - pow(abs(length(key_way) / max(finale_key_a.w, 0.01)), 2.0), 0.0, 1.0), 2.0);
	vec3 a = finale_key_a_color.rgb * reach;
	vec3 b = finale_key(finale_key_b, finale_key_b_color.rgb, at, normal, 0.2);
	vec3 halfway = normalize(view + normalize(key_way));
	vec3 rough_ = normalize(vec3(bump.x + (rime.r - 0.5) * 0.35, 1.5, bump.y + (rime.b - 0.5) * 0.35));
	float glint = pow(max(dot(rough_, halfway), 0.0), 240.0) * 1.7 + pow(max(dot(normal, halfway), 0.0), 36.0) * 0.10;
	vec3 lit = finale_sky.rgb + b + a * (0.12 + 0.25 * max(normalize(key_way).y, 0.0));

	float white = clamp(wall * 0.75 + thin * 0.8, 0.0, 1.0);
	float cover = snow * 0.96;
	float body = 1.0 - (1.0 - clamp(white * 0.75, 0.0, 0.9)) * (1.0 - clamp(below * 0.55, 0.0, 0.6)) * (1.0 - clamp(air * 0.5, 0.0, 0.7)) * (1.0 - hoar * 0.7) * (1.0 - 0.16);
	vec3 blue = lit * (vec3(0.45, 0.72, 0.9) * white * 0.9 + vec3(0.16, 0.42, 0.62) * below + vec3(0.5, 0.75, 0.9) * air * 0.6 + vec3(0.62, 0.78, 0.9) * hoar * 0.75) + deep * 0.16;
	vec3 powder = lit * vec3(0.56, 0.68, 0.80) * (0.72 + 0.28 * dot(rough_, normalize(vec3(0.3, 1.0, -0.6))));
	float grain = texture(frost, uv * 14.0).r;
	powder *= 0.85 + 0.3 * grain;
	vec3 sum = blue * (1.0 - cover) + powder * cover;
	float alpha = 1.0 - (1.0 - body) * (1.0 - cover);
	sum += a * glint * (1.0 - cover * 0.8) + (finale_sky.rgb * 0.9 + a * 0.05) * mirror * (1.0 - cover);
	alpha = clamp(1.0 - (1.0 - alpha) * (1.0 - mirror * 0.35), 0.03, 1.0);
	ALBEDO = sum / alpha;
	ALPHA = alpha;
}
