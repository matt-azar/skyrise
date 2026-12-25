shader_type canvas_item;
// The eyepiece of a sextant: a round view, dark around it. The left half is clear.
// The right half is a mirror, and shows a light brought down from higher up.

uniform float down = 1.0; // How far below the middle the light is, in heights of the picture.
uniform vec3 color : source_color = vec3(1.0);
uniform float is_star = 1.0;

void fragment() {
	float wide = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	vec2 at = (UV - 0.5) * vec2(wide, 1.0);
	float r = length(at);
	float shut = smoothstep(0.415, 0.43, r);
	float mirror = step(0.0, at.x) * (1.0 - shut);
	vec2 spot = at - vec2(0.035, down);
	float d = length(spot);
	float shine = exp(-d * d * 60000.0) + 0.35 * exp(-d * 90.0) * is_star * (0.4 + 0.6 * max(exp(-abs(spot.x) * 500.0), exp(-abs(spot.y) * 500.0))) + 0.25 * exp(-d * 60.0) * (1.0 - is_star);
	float level = (1.0 - smoothstep(0.0006, 0.0014, abs(at.y))) * (1.0 - shut) * 0.55;
	float seam = (1.0 - smoothstep(0.0008, 0.0018, abs(at.x))) * (1.0 - shut) * 0.7;
	float dark = max(shut, max(mirror * 0.5, seam));
	vec3 lit = color * clamp(shine, 0.0, 1.0) * mirror + vec3(0.9, 0.75, 0.45) * level * 0.8;
	COLOR = vec4(lit, clamp(max(dark, max(clamp(shine, 0.0, 1.0) * mirror, level)), 0.0, 1.0));
}
