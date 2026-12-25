shader_type spatial;
// Between his hide and the ice. It is drawn in two places, once upside down, and looks the same in both, so its
// light belongs to the shaft and not to the place: cold from the mouth at the lake, clear from the one in the cave.
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
#include "res://game/props/finale/inferno/b18_hair.gdshaderinc"

uniform sampler2D cracks : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D frost : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float deep = 18.0;
uniform vec3 eye; // Of whoever climbs, in the shaft's own space.
uniform vec3 cold = vec3(0.30, 0.52, 0.78); // Not a source_color: brighter than 1 is fine.
uniform vec3 clear_ = vec3(1.0, 0.86, 0.66);
uniform vec2 open_ = vec2(1.0); // How bright each mouth is.
uniform vec3 near_ = vec3(0.24, 0.17, 0.10); // The lamp in the hand.

varying vec3 own;
varying vec3 facing;

void vertex() {
	own = VERTEX;
	facing = NORMAL;
}

void fragment() {
	vec3 n = normalize(facing);
	// Beyond the mouths the hide narrows and is lost in his own.
	float past = max(own.y, -deep - own.y);
	if (COLOR.a > 0.3 && past > 0.0) {
		float ragged = texture(frost, own.xy / vec2(1.6, 4.0)).b * 0.9 + texture(frost, own.xy / vec2(0.5, 2.0)).r * 0.4;
		if (past / 2.3 + pow(abs(abs(own.x) / 1.75), 2.0) > 0.75 + ragged * 0.55) {
			discard;
		}
	}
	float hair = COLOR.a;
	float open = COLOR.r;
	vec3 view = normalize(eye - own);
	float far = distance(eye, own);
	vec3 w = pow(abs(n), vec3(4.0));
	w /= w.x + w.y + w.z;
	vec3 c = texture(cracks, own.zy / 5.0).rgb * w.x + texture(cracks, own.xz / 5.0).rgb * w.y + texture(cracks, own.xy / 5.0).rgb * w.z;
	vec2 skew = (view - n * dot(view, n)).xy;
	vec3 inner = texture(cracks, own.zy / 3.1 - skew * 0.12 + 0.3).rgb * w.x + texture(cracks, own.xy / 3.1 - skew * 0.12 + 0.3).rgb * w.z;
	float rime = texture(frost, own.zy / 2.3).r * w.x + texture(frost, own.xz / 2.3).r * w.y + texture(frost, own.xy / 2.3).r * w.z;
	float bubble = texture(frost, own.zy / 4.0 - skew * 0.1).g * w.x + texture(frost, own.xy / 4.0 - skew * 0.1).g * w.z;
	// How much comes in from each end.
	float top = clamp(-own.y, 0.0, deep);
	float bottom = clamp(own.y + deep, 0.0, deep);
	vec3 a = cold * open_.x * exp(-top * 0.30) * (0.45 + 0.75 * max(n.y, 0.0) + 0.25);
	vec3 b = clear_ * open_.y * exp(-bottom * 0.27) * (0.45 + 0.75 * max(-n.y, 0.0) + 0.25);
	float lamp = max(dot(n, view), 0.0) * exp(-far * 0.75);
	vec3 light = (a + b) * open * open + near_ * lamp * (0.4 + 0.6 * open);
	float warm = smoothstep(-deep * 0.62, -deep, own.y); // The ice gives way to rock.
	vec3 body = mix(vec3(0.16, 0.38, 0.56), vec3(0.30, 0.29, 0.30), warm);
	vec3 glassy = body * (0.55 + 0.6 * inner.b) + vec3(0.55, 0.75, 0.88) * (c.r * 0.5 + c.g * 0.25 + inner.r * 0.25 + bubble * 0.3 + rime * 0.35) * (1.0 - 0.75 * warm);
	// Light that soaks through the ice from its end.
	vec3 soaked = (cold * open_.x * exp(-top * 0.20) * 0.10 * (1.0 - warm) + clear_ * open_.y * exp(-bottom * 0.35) * 0.03) * (0.6 + inner.b);
	vec3 color = glassy * light + soaked;
	float edge = pow(abs(1.0 - max(dot(n, view), 0.0)), 3.0);
	color += (a + b) * edge * 0.20 * open;
	color *= mix(vec3(1.0), vec3(0.16, 0.13, 0.10), smoothstep(-1.1, 0.1, -deep - own.y));
	float fine = smoothstep(7.0, 1.2, far);
	vec2 comb = vec2(own.x + own.z * 0.45, own.y);
	float strand = hair_strands(comb, fine);
	float beside = hair_strands(comb + vec2(0.006, 0.0), fine);
	float lean = clamp((strand - beside) * 5.0, -1.0, 1.0);
	vec3 fur = mix(mix(vec3(0.020, 0.022, 0.028), vec3(0.030, 0.022, 0.020), warm), mix(vec3(0.20, 0.205, 0.225), vec3(0.235, 0.18, 0.15), warm), pow(abs(strand), 1.7)) * (0.75 + 0.5 * lean);
	light += near_ * exp(-far * 0.9) * pow(abs(strand), 5.0) * 3.0;
	vec3 mantle = fur * light * 2.3 + (a + b + near_ * exp(-far * 0.9)) * edge * 0.22 * open;
	mantle = mix(mantle, vec3(0.5, 0.65, 0.78) * light, smoothstep(0.62, 0.8, strand) * smoothstep(0.35, 0.8, bubble + rime) * 0.5 * (1.0 - smoothstep(-9.0, -13.0, own.y) * 0.9));
	mantle = mix(mantle, dot(mantle, vec3(0.33)) * (own.y > -deep * 0.5 ? vec3(1.3, 1.5, 1.8) : vec3(0.50, 0.34, 0.23)), smoothstep(-1.0, 0.8, past));
	ALBEDO = mix(color, mantle, hair);
}
