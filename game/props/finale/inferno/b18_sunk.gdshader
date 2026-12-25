shader_type spatial;
// Those "wholly covered up", who "glimmered through like unto straws in glass". The deeper, the bluer and fainter.
render_mode unshaded, cull_back, shadows_disabled;
#include "res://game/finale/finale_light.gdshaderinc"
#include "res://game/finale/figure_carving.gdshaderinc"

uniform vec3 color : source_color = vec3(0.62, 0.66, 0.66);
uniform vec3 deep : source_color = vec3(0.012, 0.05, 0.085);
uniform float ice = 0.0; // How high the ice stands, in the world.
uniform float thick = 0.40; // How much is lost in each meter.

varying vec3 at;
varying vec3 facing;
varying float gone;
varying vec3 carved_at;
varying vec3 carved_normal;
varying float shape;
varying flat mat3 turn;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
	carved_at = VERTEX;
	carved_normal = NORMAL;
	shape = figure_open(NORMAL, UV2, CUSTOM0.xy).w;
	turn = mat3(MODEL_MATRIX);
	// Ice lifts what is under it.
	vec3 view = normalize(CAMERA_POSITION_WORLD - vec3(at.x, ice, at.z));
	float lift = mix(0.55, 0.76, clamp(view.y, 0.0, 1.0));
	vec3 seen = at;
	seen.y = min(ice - (ice - at.y) * lift, ice - 0.02);
	gone = max(ice - at.y, 0.0) * (1.0 + 0.55 * (1.0 / max(view.y, 0.28) - 1.0));
	VERTEX = (inverse(MODEL_MATRIX) * vec4(seen, 1.0)).xyz;
}

void fragment() {
	vec3 normal = normalize(facing);
	vec3 view = normalize(CAMERA_POSITION_WORLD - at);
	float down = max(ice - at.y, 0.0);
	float worn;
	vec3 body_ = figure_worked(color, carved_at, normalize(FRONT_FACING ? carved_normal : -carved_normal), turn, COLOR.r, shape, distance(CAMERA_POSITION_WORLD, at) * 2.5, 0.0, normal, worn); // The ice blurs it from ten meters.
	vec3 light = finale_sky.rgb * 2.6 * (normal.y * 0.5 + 0.5) + finale_key(finale_key_b, finale_key_b_color.rgb, at, normal, 0.35) * 1.5 + finale_key(finale_key_a, finale_key_a_color.rgb, at, normal, 0.35) * 0.25;
	light *= exp(-down * vec3(0.55, 0.22, 0.14));
	float edge = pow(1.0 - clamp(dot(normal, view), 0.0, 1.0), 2.5);
	vec3 body = body_ * light * COLOR.r * COLOR.r + vec3(0.25, 0.55, 0.7) * finale_sky.rgb * edge * 0.6 * COLOR.r;
	float lost = 1.0 - exp(-gone * thick);
	lost = max(lost, smoothstep(9.0, 34.0, distance(CAMERA_POSITION_WORLD, at)));
	ALBEDO = mix(body, deep, clamp(lost, 0.0, 1.0));
}
