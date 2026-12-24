shader_type spatial;
render_mode cull_back;

// One split flap for each instance: the letter shown, the next one, how far the
// flap has fallen, and which color its letters are.

uniform sampler2D letters : filter_linear_mipmap_anisotropic;
uniform vec3 tints[4] : source_color;

varying flat vec4 state;

void vertex() {
	state = INSTANCE_CUSTOM;
}

float ink(float letter, vec2 at, vec2 dx, vec2 dy) {
	if (letter < 0.5) {
		return 0.0;
	}
	vec2 cell = vec2(mod(letter, 8.0), floor(letter / 8.0));
	vec2 scale = vec2(1.0 / 8.0, 1.0 / 6.0);
	// From afar, smaller copies of the sheet would run its letters together.
	dx *= scale;
	dy *= scale;
	dx *= min(1.0, 0.014 / max(length(dx), 0.0001));
	dy *= min(1.0, 0.014 / max(length(dy), 0.0001));
	return textureGrad(letters, (cell + clamp(at, 0.08, 0.92)) * scale, dx, dy).r;
}

void fragment() {
	vec2 at = UV;
	vec2 dx = dFdx(UV);
	vec2 dy = dFdy(UV);
	float now = floor(state.x + 0.5);
	float next = floor(state.y + 0.5);
	float fall = state.z;
	bool top = at.y < 0.5;
	float away = abs(at.y - 0.5) * 2.0; // From the hinge.
	float edge = abs(cos(fall * PI));
	float shown = top ? next : now;
	float shade = 1.0;
	if (top == (fall < 0.5) && away < edge) {
		shown = fall < 0.5 ? now : next;
		at.y = 0.5 + (top ? -0.5 : 0.5) * away / max(edge, 0.001);
		shade = mix(0.55, 1.0, edge);
	}
	float letter = ink(shown, at, dx, dy);
	vec2 side = min(UV, 1.0 - UV);
	float gap = smoothstep(0.012, 0.03, side.x) * smoothstep(0.012, 0.025, side.y);
	float hinge = smoothstep(0.006, 0.014, abs(UV.y - 0.5));
	vec3 paint = tints[int(state.w + 0.5)];
	vec3 flap = mix(vec3(0.022, 0.026, 0.036), vec3(0.03, 0.034, 0.046), UV.y);
	vec3 color = mix(flap, paint, letter) * shade * mix(0.25, 1.0, gap) * mix(0.35, 1.0, hinge);
	ALBEDO = color;
	ROUGHNESS = 0.55;
	EMISSION = color * letter * 0.35; // Readable across the lobby at night.
}
