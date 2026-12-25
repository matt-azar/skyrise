shader_type spatial;
// The carvings under foot. The points' red and green say where in the picture a place is.
#include "res://game/finale/finale_light.gdshaderinc"
#include "res://game/finale/finale_detail.gdshaderinc"

uniform sampler2D marble : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D carved : filter_linear_mipmap_anisotropic, repeat_disable; // Slopes and height.
uniform sampler2D lit : filter_linear_mipmap_anisotropic, repeat_disable; // Openness and the two lights.
uniform vec3 color : source_color = vec3(0.86, 0.80, 0.72);
uniform vec3 hollow : source_color = vec3(0.30, 0.235, 0.19);
uniform vec3 center;
uniform float lead = 0.0; // The light that shows the way to whoever is bent down.
uniform vec3 lead_at; // Where it lies, in the world.

varying vec3 at;
varying vec2 uv;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	uv = vec2(COLOR.r, 1.0 - COLOR.g);
}

void fragment() {
	vec3 out_ = normalize(vec3(at.x - center.x, 0.0, at.z - center.z));
	vec3 along = vec3(out_.z, 0.0, -out_.x);
	vec3 pic = texture(carved, uv).rgb;
	vec3 open = texture(lit, uv).rgb;
	vec2 slope = pic.rg * 2.0 - 1.0;
	float up = sqrt(max(1.0 - dot(slope, slope), 0.02));
	vec3 n = normalize(out_ * slope.x * 1.25 + along * slope.y * 1.25 + vec3(0.0, up, 0.0));
	vec3 grain = texture(marble, at.xz * 0.4).rgb * mix(vec3(0.8), vec3(1.25), texture(marble, at.zx * 0.09).g);
	vec3 skin = grain * color * 1.2;
	// Worn bright where feet have been, dark where nobody could reach.
	float deep = smoothstep(0.85, 0.30, open.r) + smoothstep(0.10, 0.0, pic.b) * 0.18;
	skin = mix(skin, hollow * grain, clamp(deep, 0.0, 0.72));
	skin *= 0.85 + 0.4 * smoothstep(0.35, 0.95, pic.b);
	vec3 light = finale_light(at, n, open.r, open.gb, 0.0);
	vec3 low = normalize(along * -0.75 + out_ * 0.45 + vec3(0.0, 0.34, 0.0));
	light += finale_sky.rgb * max(dot(n, low), 0.0) * open.r * 0.9;
	if (lead > 0.0) {
		float near = exp(-pow(abs(distance(at.xz, lead_at.xz) / 1.9), 2.0));
		light += vec3(1.0, 0.80, 0.52) * lead * near * max(dot(n, normalize(lead_at + vec3(0.0, 0.7, 0.0) - at)), 0.0) * open.r * 0.75;
	}
	vec3 view = normalize(CAMERA_POSITION_WORLD - at);
	float sheen = pow(max(dot(n, normalize(view + normalize(finale_key_a.xyz))), 0.0), 50.0) * open.g;
	ALBEDO = skin;
	ROUGHNESS = 0.6;
	SPECULAR = 0.3;
	AO = open.r;
	AO_LIGHT_AFFECT = 0.7;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	EMISSION = skin * light + finale_key_a_color.rgb * sheen * 0.10;
}
