shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// A sheet of X-ray film, from how dense the thing in front of it was. Exposure and
// developing are worked out here, so that any mistake shows as it would on real film.

uniform sampler2D tau : filter_linear_mipmap_anisotropic, repeat_disable;
uniform float stops = 0.0; // Too much light or too little, in doublings.
uniform float contrast = 1.0;
uniform float developed = 1.0;
uniform float fog = 0.0; // From a light switched on too soon.
uniform float milk = 0.0; // Before the fixer has cleared it.
uniform float lit = 1.0; // What shines through it.
uniform vec3 tint = vec3(0.92, 0.97, 1.06);
uniform vec2 aim = vec2(0.0); // Where the tube pointed, in sheets.
uniform vec4 part = vec4(0.0, 0.0, 1.0, 1.0); // Which part of the texture.
uniform vec4 part_next = vec4(0.0, 0.0, 1.0, 1.0);
uniform float blend = 0.0;
uniform vec3 window = vec3(0.0); // A lit window: where, and how big.

float depth(vec2 uv) {
	float a = texture(tau, part.xy + uv * part.zw).r;
	if (blend > 0.0) {
		a = mix(a, texture(tau, part_next.xy + uv * part_next.zw).r, blend);
	}
	return a * a * 6.0;
}

void fragment() {
	vec2 uv = UV - aim;
	vec2 inside = step(vec2(0.0), uv) * step(uv, vec2(1.0));
	float field = inside.x * inside.y;
	vec2 beam = smoothstep(vec2(0.0), vec2(0.012), uv - vec2(0.0)) * smoothstep(vec2(0.0), vec2(0.012), vec2(1.0) - uv);
	field *= dot(aim, aim) > 0.00001 ? beam.x * beam.y : 1.0;
	float thick = depth(uv);
	if (window.z > 0.0) {
		vec2 w = (UV - window.xy) / window.z * vec2(1.0, 1.25);
		vec2 pane = abs(abs(w) - vec2(0.27, 0.36));
		float glass = step(pane.x, 0.2) * step(pane.y, 0.28);
		thick = max(thick, glass * 4.6) + exp(-dot(w, w) * 0.7) * 0.5;
	}
	float x = stops * 0.69 - thick * contrast;
	float density = 2.6 / (1.0 + exp(-1.35 * (x + 1.15))) * field;
	density = density * smoothstep(0.0, 1.0, developed) * (1.0 + max(developed - 1.0, 0.0)) + fog * (1.3 + 0.35 * sin(UV.y * 9.0 + UV.x * 4.0));
	float light = pow(10.0, -min(density, 3.0));
	light = mix(light, 0.32 + light * 0.3, milk);
	// A clear corner where the film was held, and the shine of its face.
	ALBEDO = tint * (light * lit + 0.006);
}
