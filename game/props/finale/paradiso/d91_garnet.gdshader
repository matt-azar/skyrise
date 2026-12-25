shader_type spatial;
// Garnets as they grow, with twelve flat sides. Light goes in, is thrown about and comes out red.
render_mode cull_disabled;
#include "d91_cross.gdshaderinc"

uniform vec3 body : source_color = vec3(0.35, 0.012, 0.03);
uniform vec3 fire : source_color = vec3(1.0, 0.12, 0.06);

varying vec3 place;
varying vec3 own;
varying float chance;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	own = VERTEX;
	chance = fract(sin(dot(MODEL_MATRIX[3].xz, vec2(12.9898, 78.233))) * 43758.5453);
}

float facets(vec3 way) {
	// What another side inside the stone sends back.
	vec3 a = abs(way);
	float d = max(a.x + a.y, max(a.y + a.z, a.x + a.z)) * 0.7071;
	return pow(abs(d), 14.0);
}

void fragment() {
	vec3 n = normalize(cross(dFdy(place), dFdx(place)) + vec3(1e-12));
	vec3 view = normalize(CAMERA_POSITION_WORLD - place);
	n = dot(n, view) < 0.0 ? -n : n;
	vec3 bounced = reflect(-view, n);
	float fresnel = mix(0.08, 1.0, pow(1.0 - clamp(dot(n, view), 0.0, 1.0), 5.0));
	vec3 in_ = refract(-view, n, 0.56);
	float deep = facets(normalize(in_ + own * 0.6)) * 0.8 + facets(normalize(in_.zxy - own.yzx * 0.8)) * 0.7;
	float cross_ = mirrored_cross(place, bounced, 0.03);
	float through = mirrored_cross(place, normalize(in_ + reflect(in_, n) * 0.5), 0.12);
	vec3 way = normalize(cross_at.xyz - place);
	float edge = smoothstep(0.93, 1.0, max(abs(own.x), max(abs(own.y), abs(own.z)))) * 0.2;
	vec3 light = finale_light(place, n, 1.0, vec2(0.8, 0.7), 0.4);
	ALBEDO = body;
	ROUGHNESS = 0.15;
	SPECULAR = 0.4;
	EMISSION = body * light * (0.5 + chance * 0.5) + fire * deep * (0.05 + 0.10 * max(dot(-in_, way) * -0.5 + 0.5, 0.0)) * cross_energy
			+ fire * through * 1.4 * cross_energy + cross_light * cross_ * (fresnel * 3.0 + 0.12) * cross_energy + finale_key_b_color.rgb * fresnel * 0.4 * max(-bounced.z, 0.0)
			+ (fire * 0.5 + cross_light * edge) * passing_wave(place) + fire * edge * 0.3;
}
