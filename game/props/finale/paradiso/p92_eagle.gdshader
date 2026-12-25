shader_type spatial;
// The eagle's feathers, drawn in light. A picture holds every pose. UV is across and along a feather,
// UV2 when it shows and what it is, and the color its layer, its luck, how near the tip of a wing it is, and how slender.
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform sampler2D poses : filter_nearest, repeat_disable;
uniform int deep = 36;
uniform float pose = 0.0;
uniform float reveal = 0.0;
uniform float dusk = 1.0;
uniform float breath = 1.0;

varying vec4 kind; // When, what, layer, luck.
varying float slender;
varying float tip;
varying float hide;

void vertex() {
	int one = int(floor(pose));
	ivec2 cell = ivec2(VERTEX_ID % 512, VERTEX_ID / 512);
	vec3 a = texelFetch(poses, ivec2(cell.x, cell.y + one * deep), 0).xyz;
	vec3 b = texelFetch(poses, ivec2(cell.x, cell.y + min(one + 1, 17) * deep), 0).xyz;
	vec3 at = mix(a, b, fract(pose));
	tip = COLOR.b * 2.0 - 1.0;
	float laid = clamp((pose - 9.0) / 8.0, 0.0, 1.0);
	float free = tip > 0.0 ? 1.0 - laid : 1.0;
	at.y += sin(TIME * 0.75 - abs(tip) * 1.1) * tip * tip * 1.5 * breath * free;
	at.z += cos(TIME * 0.75 - abs(tip) * 1.1) * tip * tip * 1.2 * breath * free;
	kind = vec4(UV2, COLOR.r, COLOR.g);
	slender = COLOR.a * 40.0;
	hide = smoothstep(15.6, 17.0, pose) * smoothstep(-54.0, -47.0, at.z) * smoothstep(30.0, 20.0, at.y); // There the wing one walks on takes its place.
	VERTEX = at;
}

void fragment() {
	float v = UV.x;
	float u = UV.y;
	float edge = abs(v);
	float grown = clamp((reveal * 1.25 - kind.x) / 0.25, 0.0, 1.0);
	float there = smoothstep(u - 0.02, u + 0.18, grown * 1.2) * (1.0 - hide);
	// Barbs run out from the shaft and up toward the tip.
	float barb = (u * slender - edge * 0.85) * 2.6;
	float wide = fwidth(barb);
	float lines = smoothstep(0.42, 0.12, abs(fract(barb) - 0.5)) * clamp(1.4 - wide * 1.5, 0.0, 1.0) + 0.38 * clamp(wide * 1.5 - 0.4, 0.0, 1.0);
	float shaft = smoothstep(0.10 + fwidth(v), 0.02, edge) * (1.0 - u * 0.6);
	float rim = smoothstep(0.82, 0.97, edge) + smoothstep(0.955, 0.985, u) * 0.6;
	float bands = 0.75 + 0.25 * sin(u * 34.0 + kind.w * 6.0); // Barred, as an eagle is.
	float glow = 0.24 + 0.55 * u * u;
	bool horn = kind.y > 1.5;
	bool down = kind.y > 0.5 && !horn;
	vec3 gold = mix(vec3(1.0, 0.50, 0.11), vec3(1.0, 0.72, 0.34), kind.z * 0.6 + 0.25 * kind.w);
	vec3 white = vec3(1.0, 0.95, 0.84);
	vec3 color = mix(gold, white, clamp(rim * 0.75 + shaft + u * 0.25, 0.0, 1.0));
	float light = lines * glow * bands * 0.62 + rim * 0.62 + shaft * 0.95;
	float body = 0.55 + 0.22 * kind.z; // How much of the sky it hides.
	if (down) {
		light = lines * (0.16 + 0.5 * u) + rim * (0.35 + 0.35 * u) + shaft * 0.4;
		body = 0.72;
	}
	if (horn) {
		light = 0.85 + rim * 0.5;
		body = 0.95;
		color = vec3(1.0, 0.72, 0.26);
	}
	light *= 0.85 + 0.25 * sin(TIME * 0.9 + kind.w * 40.0 + u * 5.0);
	light *= mix(1.7, 2.9, dusk);
	vec3 shade = mix(vec3(0.24, 0.17, 0.10), vec3(0.030, 0.034, 0.085), dusk);
	float fresh = smoothstep(0.25, 0.0, abs(grown * 1.2 - u - 0.08)) * step(0.01, grown) * step(grown, 0.99);
	ALBEDO = (shade * body + color * light + white * fresh * 1.3) * there;
	ALPHA = clamp(body + light * 0.25, 0.0, 0.97) * there;
}
