shader_type spatial;
// The needles of the pines, in tufts. INSTANCE_CUSTOM.x is how open the tuft is, w a number of its own.
render_mode cull_disabled, shadows_disabled;
#include "res://game/finale/finale_light.gdshaderinc"
#include "p83_light.gdshaderinc"
#include "p83_wind.gdshaderinc"

uniform vec3 dark : source_color = vec3(0.035, 0.075, 0.045);
uniform vec3 bright : source_color = vec3(0.30, 0.40, 0.17);

varying vec3 at;
varying float out_;
varying flat vec4 given;

void vertex() {
	given = INSTANCE_CUSTOM;
	out_ = UV.y;
	vec3 body = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 base = MODEL_MATRIX[3].xyz;
	float gust = p83_gust(base);
	body += p83_wind_way(base) * (gust * 0.05 + out_ * gust * 0.035) + vec3(0.0, sin(TIME * 3.1 + base.x * 2.0) * 0.012, 0.0);
	at = body;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(body, 1.0)).xyz;
}

void fragment() {
	vec3 color = mix(dark, bright * mix(0.8, 1.2, given.w), out_ * 0.7 + given.x * 0.3);
	vec3 view = normalize(CAMERA_POSITION_WORLD - at);
	vec2 seen = vec2(smoothstep(0.15, 0.75, given.x), smoothstep(0.15, 0.75, given.x));
	vec3 light = finale_light(at, normalize(vec3(0.0, 1.0, 0.0) + view * 0.4), mix(0.45, 1.0, given.x), seen, 0.45);
	float through = pow(max(dot(-view, finale_key_a.xyz), 0.0), 5.0) * out_;
	ALBEDO = color;
	EMISSION = color * (light + finale_key_a_color.rgb * through * 1.4);
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	ROUGHNESS = 0.8;
	SPECULAR = 0.15;
}
