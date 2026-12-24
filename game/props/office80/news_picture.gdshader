shader_type canvas_item;
// Turns flat greys into ink: halftone dots, engraved lines, or plain.
uniform vec3 ink : source_color = vec3(0.09, 0.08, 0.075);
uniform vec3 paper : source_color = vec3(0.937, 0.914, 0.863);
uniform int mode = 0;
uniform float pitch = 7.0;
varying vec2 spot;

void vertex() {
	spot = VERTEX;
}

void fragment() {
	float light = dot(COLOR.rgb, vec3(0.3333));
	float cover;
	if (mode == 0) {
		vec2 p = mat2(vec2(0.7071, 0.7071), vec2(-0.7071, 0.7071)) * spot / pitch;
		vec2 c = fract(p) - 0.5;
		float d = (cos(c.x * 6.2832) + cos(c.y * 6.2832)) * 0.25 + 0.5;
		cover = smoothstep(-0.13, 0.13, d - light);
	} else if (mode == 1) {
		float wave = spot.y + sin(spot.x * 0.021) * 4.0 + spot.x * 0.22;
		float line = abs(fract(wave / pitch) - 0.5) * 2.0;
		float across = abs(fract((spot.x - spot.y * 0.7) / pitch) - 0.5) * 2.0;
		cover = smoothstep(-0.16, 0.16, (1.0 - light) - line);
		cover = max(cover, smoothstep(-0.16, 0.16, 0.45 - light - across * 0.45));
	} else {
		cover = 1.0 - light;
	}
	COLOR = vec4(mix(paper, ink, cover), COLOR.a);
}
