shader_type spatial;
// The bottom of the pool's basin, painted as if there were none.
render_mode unshaded;

#include "bower_water.gdshaderinc"

varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 look = normalize(at - CAMERA_POSITION_WORLD);
	vec3 on = crossing(at, CAMERA_POSITION_WORLD);
	look.xz += lean(on.xz, TIME) * 0.5;
	float down = clamp(-look.y, 0.02, 1.0);
	vec3 color = mix(SHALLOW * 0.55, DEEP * 0.45, smoothstep(0.05, 0.85, down));
	// Rays that lean away from the middle, where the light goes down
	vec2 far = on.xz - middle + look.xz / down * 5.0;
	float ray = pow(0.5 + 0.5 * sin(atan(far.y, far.x) * 9.0 + sin(TIME * 0.11) * 2.0 + 0.6 * sin(atan(far.y, far.x) * 23.0 - TIME * 0.17)), 3.0);
	color += vec3(0.018, 0.060, 0.056) * ray * exp(-length(far) * 0.16) * smoothstep(0.8, 6.0, length(far)) * 0.8;
	ALBEDO = color;
}
