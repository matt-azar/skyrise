shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// The brightest real stars, each a small card laid just in front of the painted sky.
// Only these cards cost anything, not the whole sky. INSTANCE_CUSTOM holds the way to
// the star and how bright it is, below 0 for the one that falls.

uniform float starlight = 1.0;
uniform vec4 falling = vec4(0.0, 1.0, 0.0, 0.0); // Where the falling star is now, and its light.
uniform vec3 fall = vec3(1.0, 0.0, 0.0); // Which way it falls.
varying float shine;
varying float streak;
varying float beat;

void vertex() {
	vec3 low = MODEL_MATRIX[3].xyz + vec3(-19.85, -1.0, -14.85);
	vec3 high = MODEL_MATRIX[3].xyz + vec3(4.82, 7.45, 14.85);
	streak = step(INSTANCE_CUSTOM.w, 0.0);
	vec3 way = normalize(mix(INSTANCE_CUSTOM.xyz, falling.xyz, streak)) + 0.00001;
	shine = mix(INSTANCE_CUSTOM.w, falling.w, streak);
	beat = fract(dot(INSTANCE_CUSTOM.xyz, vec3(37.0, 91.0, 53.0)));
	vec3 one = (low - CAMERA_POSITION_WORLD) / way;
	vec3 two = (high - CAMERA_POSITION_WORLD) / way;
	vec3 enter = min(one, two);
	vec3 leave = max(one, two);
	float far = min(min(leave.x, leave.y), leave.z); // Where the way to it meets the sky.
	float seen = step(max(max(enter.x, enter.y), max(enter.z, 0.0)), far);
	vec3 right = INV_VIEW_MATRIX[0].xyz;
	vec3 up = INV_VIEW_MATRIX[1].xyz;
	vec2 size = vec2(0.0045 + 0.006 * min(shine, 1.4));
	if (streak > 0.5) {
		right = normalize(fall - way * dot(fall, way));
		up = normalize(cross(right, way));
		size = vec2(0.11, 0.006);
	}
	size *= far * seen * step(0.001, shine);
	vec3 place = CAMERA_POSITION_WORLD + way * far + right * VERTEX.x * size.x + up * VERTEX.y * size.y;
	MODELVIEW_MATRIX = VIEW_MATRIX;
	VERTEX = place;
}

void fragment() {
	vec2 at = UV * 2.0 - 1.0;
	float dot_ = exp(-dot(at, at) * 7.0) * 0.8 + exp(-dot(at, at) * 60.0) * 1.6;
	float tail = smoothstep(-1.0, 0.8, at.x) * smoothstep(1.0, 0.85, at.x) * smoothstep(1.0, 0.0, abs(at.y));
	float tremble = 0.88 + 0.12 * sin(TIME * (2.0 + beat * 3.0) + beat * 40.0);
	vec3 tint = mix(vec3(0.72, 0.84, 1.0), vec3(1.0, 0.86, 0.68), smoothstep(0.55, 0.95, beat));
	ALBEDO = streak > 0.5 ? vec3(0.95, 0.97, 1.0) * tail * shine : tint * dot_ * shine * tremble * starlight;
}
