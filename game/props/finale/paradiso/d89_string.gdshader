shader_type spatial;
// The strings, and the light that a touched one sends up to the turning rings. UV.x is across,
// UV.y the height from the sounding ring (0) by the upper ring (1) to the souls (2). UV2.x is which.
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform vec4 hues[13]; // And seconds since it was touched.
uniform float aimed = -1.0;
uniform float call_ = 1.0; // Before the first note a glint runs from string to string.

varying vec4 hue;
varying float along;
varying float mine;
varying float pick;

void vertex() {
	int which = int(UV2.x + 0.5);
	hue = hues[which];
	along = UV.y;
	mine = UV2.x;
	pick = 1.0 - clamp(abs(aimed - UV2.x) * 4.0, 0.0, 1.0);
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 way = normalize(mat3(MODEL_MATRIX) * NORMAL); // Along the string.
	vec3 view = CAMERA_POSITION_WORLD - at;
	float far = length(view);
	vec3 aside = normalize(cross(way, view) + vec3(1e-12));
	// It swings, in halves and thirds, less and less.
	float swing = 0.0;
	if (hue.w >= 0.0) swing = exp(-hue.w * 1.7) * 0.055 * (sin(along * 3.14159) * sin(TIME * 91.0) + 0.5 * sin(along * 6.28318) * sin(TIME * 143.0) + 0.35 * sin(along * 9.42478) * sin(TIME * 207.0));
	if (along > 1.0) swing = 0.0;
	float thick = along > 1.0 ? 0.05 : mix(0.010, 0.0045, UV2.x / 12.0) * 3.0;
	thick = max(thick, far * 0.0026);
	at += aside * (swing + (UV.x * 2.0 - 1.0) * thick);
	VERTEX = at;
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(at, 1.0));
}

void fragment() {
	float across = abs(UV.x * 2.0 - 1.0);
	float body = smoothstep(0.42, 0.24, across) * step(along, 1.0);
	vec3 color = mix(vec3(1.0, 0.62, 0.26), hue.rgb, 0.45) * (0.70 + 0.45 * pick) * body; // Gilded, each with a little of its own color.
	float halo = smoothstep(1.0, 0.0, across);
	float glow = 0.0;
	if (hue.w >= 0.0) {
		float front = hue.w * 3.4;
		glow = exp(-pow(abs((along - front) * 4.5), 2.0)) * 2.6; // The wave that runs up.
		glow += step(along, 1.0) * step(along, front) * exp(-hue.w * 0.9) * 1.1;
		glow += step(1.0, along) * step(along, front) * exp(-max(hue.w - 0.55, 0.0) * 2.6) * 0.45;
		glow *= smoothstep(2.0, 1.7, along);
	}
	float glint = call_ * exp(-pow(abs((along - fract(TIME * 0.42 - mine * 0.075) * 2.4) * 6.0), 2.0)) * step(along, 1.0) * 0.9;
	color += hue.rgb * (glow * (halo * halo + body) + (glint + pick * 0.55) * (halo * 0.5 + body));
	ALBEDO = color;
	ALPHA = body * 0.9;
}
