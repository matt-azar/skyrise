shader_type spatial;
// An eye that looks along -z. An octopus keeps its pupil level whatever it does.
render_mode unshaded, shadows_disabled, fog_disabled;

#include "water.gdshaderinc"

uniform float lid = 0.0; // 1 is shut.
uniform float wide = 0.5; // How open the pupil is.
uniform vec3 lid_color : source_color = vec3(0.4, 0.15, 0.1);
uniform vec3 iris_color : source_color = vec3(0.95, 0.66, 0.2);
uniform float is_round = 0.0; // Deep-sea eyes have round pupils and shine.
uniform vec3 eye_shine : source_color = vec3(0.0);

varying vec3 world;
varying vec3 local;
varying vec3 normal_out;

void vertex() {
	local = normalize(VERTEX);
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	normal_out = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec3 normal = normalize(normal_out);
	vec2 at = local.xy;
	float out_far = length(at) + (local.z > 0.0 ? 2.0 : 0.0);
	float streaks = 0.75 + 0.25 * sin(atan(at.y, at.x) * 34.0 + sin(out_far * 20.0) * 1.5);
	vec3 color = mix(iris_color * streaks, iris_color * vec3(0.35, 0.2, 0.1), smoothstep(0.35, 0.8, out_far));
	float high = mix(0.07, 0.3, wide);
	vec2 bar = max(abs(at) - vec2(0.42, high * 0.45), 0.0);
	float pupil = is_round > 0.5 ? smoothstep(0.5, 0.44, out_far) : smoothstep(high * 0.62 + 0.04, high * 0.62, length(bar)) * step(out_far, 1.5);
	color = mix(color, vec3(0.006, 0.006, 0.01), pupil);
	color = mix(color, vec3(0.05, 0.02, 0.02), smoothstep(0.82, 0.92, out_far));
	float open = mix(1.0, -0.05, lid);
	float shut = smoothstep(open - 0.03, open + 0.03, abs(at.y + 0.1 * lid) * (local.z > 0.0 ? 5.0 : 1.0));
	color = mix(color, lid_color * 0.8, shut);
	vec3 to_camera = normalize(CAMERA_POSITION_WORLD - world);
	float spark = pow(max(dot(normal, normalize(to_camera + vec3(0.35, 0.8, 0.2))), 0.0), 180.0) * (1.0 - shut);
	vec3 shine = (vec3(0.9) * spark + color * 0.3) * light_color * light_power;
	shine += eye_shine * (1.0 - shut) * (is_round > 0.5 ? smoothstep(1.0, 0.2, out_far) * 0.8 + 0.2 : 0.0);
	ALBEDO = underwater(color, normal, world, CAMERA_POSITION_WORLD, shine);
}
