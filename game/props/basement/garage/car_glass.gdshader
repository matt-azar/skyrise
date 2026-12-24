shader_type spatial;
// Car windows: clear enough to see in, with a film of dust outside.
render_mode cull_disabled, depth_draw_never, shadows_disabled;

instance uniform float dust : hint_range(0.0, 1.0) = 0.6;
instance uniform float wet : hint_range(0.0, 1.0) = 0.0;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;

varying vec3 at;

void vertex() {
	at = VERTEX;
}

void fragment() {
	float speck = texture(grain, at.zy * 0.5 + at.x * 0.23).g;
	float fine = texture(grain, (at.xy + at.zz) * 1.7).r;
	float film = clamp(dust * mix(0.35, 1.1, speck) * mix(0.7, 1.1, fine), 0.0, 1.0);
	if (!FRONT_FACING) {
		film *= 0.35;
	}
	ALBEDO = mix(vec3(0.02, 0.03, 0.03), vec3(0.27, 0.25, 0.215), film);
	// The edge of clean glass is what shows, not the middle.
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	ALPHA = clamp(0.10 + film * 0.62 + edge * 0.35 + wet * step(0.62, fine) * 0.25, 0.0, 0.94);
	ROUGHNESS = mix(0.03, 0.9, film);
	SPECULAR = 0.6;
}
