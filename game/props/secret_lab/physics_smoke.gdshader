shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, blend_mix;
// Smoke streaming along ribbons. UV.x runs along a stream in meters and UV.y across it.
// COLOR.r is how much the wake throws it about, COLOR.g which stream it is.

uniform float clock = 0.0;
uniform float amount = 1.0;
uniform vec4 tint : source_color = vec4(0.86, 0.88, 0.86, 1.0);

varying float loose;

void vertex() {
	loose = COLOR.r;
	float x = UV.x;
	// Eddies shed from each side in turn, carried along by the air
	VERTEX.y += loose * (0.034 * sin(x * 38.0 - clock * 34.0) + 0.018 * sin(x * 71.0 - clock * 57.0 + COLOR.g * 19.0));
	VERTEX.z += loose * 0.02 * sin(x * 53.0 - clock * 45.0 + COLOR.g * 31.0);
}

void fragment() {
	float across = 1.0 - abs(UV.y - 0.5) * 2.0;
	float puff = 0.72 + 0.28 * sin(UV.x * 60.0 - clock * 60.0 + COLOR.g * 40.0) * sin(UV.x * 23.0 - clock * 23.0 + COLOR.g * 11.0);
	float torn = mix(1.0, 0.35 + 0.65 * step(0.45, fract(sin(floor(UV.x * 90.0 - clock * 60.0) * 12.9 + COLOR.g * 78.0) * 437.5)), loose);
	ALBEDO = tint.rgb;
	ALPHA = smoothstep(0.0, 0.8, across) * puff * torn * amount * mix(0.9, 0.45, loose);
}
