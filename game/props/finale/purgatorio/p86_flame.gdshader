shader_type spatial;
// One sheet of the wall of fire. The moving pictures are burned by tools/finale/p86_fire.py.
// Several stand behind one another, each with its own place, size and moment.
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform sampler2D flames : repeat_disable, filter_linear_mipmap;
uniform float moment = 0.0; // Where in the pictures it starts.
uniform float pace = 13.0; // Pictures in a second.
uniform float wide = 8.0; // Meters that one picture covers.
uniform float across = 15.0; // The sheet's own width and height.
uniform float tall = 12.0;
uniform float shift = 0.0;
uniform float lean = 2.2; // How far the wind from the edge bends it back.
uniform float heat = 1.0;
uniform float cover = 0.85; // How much it hides.
uniform vec3 low : source_color = vec3(1.0, 0.24, 0.02);
uniform vec3 mid : source_color = vec3(1.0, 0.60, 0.10);
uniform vec3 high : source_color = vec3(1.0, 0.86, 0.52);
uniform float bright = 1.0;
uniform vec3 shade = vec3(0.0, 0.0, 0.0); // Whoever stands before it: along it, how high, how strong. The fire is redder there, and over 1 it draws back.

varying vec2 at;

void vertex() {
	float up = 1.0 - UV.y;
	at = vec2(UV.x * across, up * tall);
	float gust = 0.75 + 0.25 * sin(TIME * 0.9 + moment) + 0.15 * sin(TIME * 2.3 + moment * 2.0);
	VERTEX.x += (sin(at.x * 0.9 + TIME * 1.1 + moment) * 0.22 + sin(at.x * 2.1 - TIME * 1.7 + moment * 3.0) * 0.1) * (0.3 + up * 1.6);
	VERTEX.z -= lean * gust * pow(abs(up), 1.6);
	VERTEX.y -= (1.0 - up) * 4.0 * smoothstep(6.0, 3.0, at.x); // Past the edge it comes up from below.
	at.x += 0.35 * sin(at.y * 0.5 - TIME * 2.0 + moment) * up;
}

float picture(float n, vec2 uv, vec2 dx, vec2 dy) {
	n = mod(n, 36.0);
	vec2 cell = vec2(mod(n, 6.0), floor(n / 6.0));
	// The pictures have five dots of 330 more on each side.
	vec2 inside = vec2((clamp(uv.x, 0.0, 1.0) * 320.0 + 5.0) / 330.0, clamp(uv.y, 0.002, 0.998));
	return textureGrad(flames, (cell + inside) / 6.0, dx, dy).r;
}

void fragment() {
	vec2 uv = vec2((at.x + shift) / wide, 1.0 - at.y / (wide * 2.0 * 0.9));
	vec2 dx = dFdx(uv) / 6.0;
	vec2 dy = dFdy(uv) / 6.0;
	float n = TIME * pace + moment * 7.3;
	uv.x = fract(uv.x);
	uv.y = max(uv.y, 0.002);
	float hot = mix(picture(floor(n), uv, dx, dy), picture(floor(n) + 1.0, uv, dx, dy), fract(n));
	float close_ = 1.0 - smoothstep(1.0, 7.0, -VERTEX.z);
	if (close_ > 0.0) { // Smaller tongues within the large ones, which the picture is too coarse for.
		vec2 small = vec2(fract(uv.x * 3.0 + 0.37), fract(uv.y * 2.6 - TIME * 0.35));
		float inner = picture(floor(n) + 17.0, small, dx * 3.0, dy * 2.6);
		hot += (inner - 0.5) * 0.38 * close_ * smoothstep(0.08, 0.5, hot) * smoothstep(0.0, 0.12, small.x) * smoothstep(1.0, 0.88, small.x) * smoothstep(0.0, 0.15, small.y) * smoothstep(1.0, 0.85, small.y);
	}
	hot *= heat;
	float before = shade.z * exp(-pow(abs((at.x - shade.x) / 0.55), 2.0) - pow(abs(max(at.y - shade.y, 0.0) / 0.4), 2.0));
	hot *= max(1.0 - 0.35 * before, 0.0);
	before = min(before, 1.0);
	float edges = smoothstep(0.0, 1.5, at.x) * smoothstep(0.0, 2.5, across - at.x) * smoothstep(tall, tall * 0.8, at.y);
	hot *= edges;
	// Close to the eye the sheets lie over one another and would burn out, so there each is thinner in the
	// middle, and the tongues show by what is darker between them.
	float edge_of = clamp(length(vec2(dFdx(hot), dFdy(hot))) * 22.0, 0.0, 1.0);
	hot *= 1.0 - close_ * 0.16 * (1.0 - edge_of);
	vec3 color = low * smoothstep(0.03, 0.42, hot) * 0.75 + mid * smoothstep(0.30, 0.72, hot) * 0.85 * (1.0 - 0.6 * before) + high * smoothstep(0.66, 1.05, hot) * mix(1.45, 0.8, close_) * (1.0 - 0.9 * before);
	color *= mix(1.0, 0.25 + 0.7 * smoothstep(0.12, 0.85, hot), close_);
	float near = smoothstep(0.15, 0.9, -VERTEX.z); // Nobody sees where a sheet is cut by the eye.
	ALBEDO = color * bright * near;
	ALPHA = smoothstep(0.03, 0.4, hot) * cover * near;
}
