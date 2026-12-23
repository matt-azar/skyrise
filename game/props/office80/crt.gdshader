shader_type spatial;
// A one-color picture tube. The picture is white on black and only redrawn when
// its words change. Scan lines, glow and the blinking cursor all happen here.
render_mode shadows_disabled;

uniform sampler2D picture : source_color, filter_linear, repeat_disable;
uniform vec3 tint : source_color = vec3(1.0, 0.69, 0.0);
uniform vec4 cursor = vec4(0.0); // Left, top, width and height, as parts of the picture.
uniform float lines = 330.0;
uniform float glow = 1.35;
uniform float power = 1.0;

float beam_at(vec2 at) {
	return texture(picture, at).r;
}

void fragment() {
	vec2 across = UV * 2.0 - 1.0;
	vec2 dots = 1.0 / vec2(textureSize(picture, 0));
	// Seen from afar one pixel covers many dots, so average a few of them.
	vec2 wide = max(fwidth(UV) * 0.3, dots * 0.25);
	float beam = 0.25 * (beam_at(UV + wide) + beam_at(UV - wide) + beam_at(UV + vec2(wide.x, -wide.y)) + beam_at(UV + vec2(-wide.x, wide.y)));
	vec2 inside = step(cursor.xy, UV) * step(UV, cursor.xy + cursor.zw);
	beam = max(beam, inside.x * inside.y * step(fract(TIME * 1.1), 0.55));
	// Light spreading in the glass.
	float halo = 0.0;
	for (int i = 0; i < 6; i++) {
		float angle = float(i) * 1.0472 + 0.4;
		vec2 out_there = vec2(cos(angle), sin(angle)) * dots;
		halo += beam_at(UV + out_there * 5.0) * 0.1 + beam_at(UV + out_there * 14.0) * 0.066;
	}
	float fine = fwidth(UV.y * lines);
	float scan = 0.5 + 0.5 * cos(UV.y * lines * TAU);
	beam *= 1.0 - 0.32 * scan * (1.0 - smoothstep(0.25, 0.6, fine));
	float shade = 1.0 - 0.22 * dot(across, across);
	// Rounded corners of the lit area.
	vec2 corner = max(abs(across) - vec2(0.93, 0.91), 0.0) / vec2(0.07, 0.09);
	float lit = 1.0 - smoothstep(0.8, 1.0, length(corner));
	float flicker = 1.0 + 0.012 * sin(TIME * 377.0);
	ALBEDO = vec3(0.012, 0.014, 0.012);
	ROUGHNESS = 0.16;
	SPECULAR = 0.2;
	EMISSION = (tint * (beam * glow + halo * 0.35) + mix(tint, vec3(1.0), 0.6) * pow(beam, 3.0) * 0.1 + tint * 0.016) * shade * lit * flicker * power;
}
