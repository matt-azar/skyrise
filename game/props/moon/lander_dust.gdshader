shader_type spatial;
// Dust driven off by the engine. With no air it can't billow: it leaves in flat, straight, fast
// sheets, and is gone the moment the engine stops.
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, cull_disabled;

uniform sampler2D heights : filter_linear, repeat_disable;
uniform sampler2D streaks : filter_linear_mipmap, repeat_enable;
uniform float size = 615.0;
uniform vec3 middle;
uniform float strength = 0.0;
uniform float sunlit = 1.0;
uniform float clock = 0.0;
uniform float reach = 30.0;

varying vec2 out_from;
instance uniform float layer = 0.0;

void vertex() {
	vec3 at = (MODEL_MATRIX * vec4(VERTEX * vec3(reach, 1.0, reach), 1.0)).xyz;
	out_from = VERTEX.xz;
	float far = length(out_from);
	at.y = middle.y + textureLod(heights, (at.xz - middle.xz) / size + 0.5, 0.0).r + 0.06 + (0.05 + layer * 0.35) * (0.3 + far * 2.2);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(at, 1.0)).xyz;
}

void fragment() {
	float far = length(out_from);
	float turn = atan(out_from.x, out_from.y) / TAU;
	float run = far * 0.5 - clock * (1.1 + layer * 0.35);
	float thick = texture(streaks, vec2(turn * 5.0 + layer * 0.37, run * 0.35)).r * 0.6 + texture(streaks, vec2(turn * 13.0 + layer * 0.61, run)).g * 0.4;
	thick = smoothstep(0.34, 0.66, thick + strength * 0.18);
	float fade = smoothstep(0.03, 0.12, far) * pow(1.0 - far, 1.5);
	ALBEDO = vec3(0.70, 0.665, 0.605) * (0.72 + 0.28 * thick) * (0.10 + 0.90 * sunlit);
	ALPHA = clamp(thick * fade * sqrt(strength) * 0.95, 0.0, 0.92);
}
