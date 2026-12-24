shader_type spatial;
// Paper with a candle behind it, and hands between.

uniform sampler2D hands : filter_linear_mipmap, repeat_disable;
uniform int shape = 0;
uniform int guest = 0;
uniform vec2 at = vec2(0.0);
uniform vec2 guest_at = vec2(0.8, 0.0);
uniform float flip = 1.0;
uniform float wag = 0.0;
uniform float guest_wag = 0.0;
uniform float shown = 0.0;
uniform float lamp = 0.0;

const vec2 SIZE = vec2(1.0, 0.62);

float hand(int which, vec2 point, vec2 place, float way, float move) {
	vec2 local = (point - place) / 0.44;
	local.x *= way;
	// The upper half leans, as ears, wings and jaws do.
	float high = smoothstep(0.0, 0.45, local.y);
	local.x += move * high * 0.16;
	local.y *= 1.0 + move * high * 0.22;
	vec2 uv = vec2(local.x + 0.5, 0.5 - local.y);
	if (uv.x < 0.01 || uv.y < 0.01 || uv.x > 0.99 || uv.y > 0.99) {
		return 0.0;
	}
	vec2 cell = vec2(float(which % 4) / 4.0, float(which / 4) / 2.0);
	return textureLod(hands, cell + uv * vec2(0.25, 0.5), 1.6).r;
}

void fragment() {
	vec2 point = (UV - 0.5) * vec2(1.0, -1.0) * SIZE;
	float dark = hand(shape, point, at, flip, wag) * shown;
	dark = max(dark, hand(guest, point, guest_at, -sign(guest_at.x), guest_wag) * shown * 0.8);
	float glow = exp(-dot(point - vec2(0.0, -0.05), point - vec2(0.0, -0.05)) * 5.5);
	float flicker = 0.95 + 0.05 * sin(TIME * 11.0) * sin(TIME * 7.3);
	vec3 paper = vec3(1.0, 0.76, 0.42) * (0.25 + 0.95 * glow) * flicker * lamp;
	ALBEDO = vec3(0.6, 0.55, 0.45) * (1.0 - lamp * 0.8);
	EMISSION = paper * (1.0 - 0.93 * smoothstep(0.25, 0.75, dark));
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
