shader_type spatial;
// A white screen that shows what a projector throws at it.
uniform sampler2D slide : source_color, filter_linear, repeat_disable;
uniform float light = 0.0; // The lamp.
uniform float shutter = 1.0; // 0 while a slide is changing.
uniform bool loaded = false;
uniform float blur = 0.0;
uniform vec2 throw = vec2(1.0); // Size of the picture as a part of the screen.
uniform vec2 shift = vec2(0.0);
uniform float strength = 1.25;
varying vec2 at;

float hash(vec2 p) {
	p = round(p * 64.0) / 64.0; // Or some cards round one corner two ways, and edges show.
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float window(vec2 uv, float soft) {
	vec2 d = abs(uv - 0.5) - (0.5 - 0.022);
	float away = length(max(d, 0.0)) - 0.022;
	return 1.0 - smoothstep(-soft, soft, away);
}

void vertex() {
	at = UV;
}

void fragment() {
	float weave = 0.985 + 0.03 * (hash(floor(at * vec2(720.0, 480.0))) - 0.5);
	ALBEDO = vec3(0.86, 0.85, 0.82) * weave;
	ROUGHNESS = 0.92;
	SPECULAR = 0.15;
	if (light > 0.001) {
		vec2 uv = (at - 0.5 - shift) / throw + 0.5;
		vec3 sum = vec3(0.0);
		float turn = hash(at * 717.0) * 6.2832;
		for (int i = 0; i < 12; i++) {
			float a = float(i) * 2.39996 + turn;
			vec2 off = vec2(cos(a), sin(a) * 1.5) * sqrt((float(i) + 0.5) / 12.0) * blur;
			// The colors do not all come into focus together.
			vec2 p = uv + off;
			float inside = window(p, 0.004 + blur * 0.5);
			vec3 tint = vec3(1.0, 0.96, 0.88);
			if (loaded) {
				tint = vec3(textureLod(slide, p + off * 0.12, 0.0).r, textureLod(slide, p, 0.0).g, textureLod(slide, p - off * 0.12, 0.0).b);
				tint = (tint * 0.96 + 0.018) * vec3(1.05, 0.99, 0.9);
			}
			sum += tint * inside;
		}
		sum /= 12.0;
		vec2 c = uv - 0.5;
		float fall = 1.1 - 0.75 * dot(c, c);
		// Lint on the slide, a little different each time the shutter closes.
		vec2 cell = floor(uv * vec2(18.0, 12.0));
		float lint = step(0.985, hash(cell + 3.0)) * smoothstep(0.12, 0.03, length(fract(uv * vec2(18.0, 12.0)) - 0.5));
		EMISSION = sum * fall * light * shutter * strength * weave * (1.0 - 0.4 * lint * float(loaded));
		ALBEDO *= mix(1.0, 0.18, light); // Its own glow in the room would wash the picture out.
	}
}
