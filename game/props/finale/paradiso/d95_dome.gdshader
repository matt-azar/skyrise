shader_type spatial;
// What is round everything: first lapis dark with few gold stars, then the light above the rose,
// drawn in fine rays with rows of wings in it, as an engraver would.
render_mode unshaded, cull_front, shadows_disabled, fog_disabled, depth_draw_opaque;
#include "d95.gdshaderinc"

uniform float day = 0.0; // How much light has come.
uniform float stars = 1.0;

varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - vec3(0.0, ground, 0.0);
}

void fragment() {
	vec3 eye = CAMERA_POSITION_WORLD - vec3(0.0, ground, 0.0);
	if (is_through(at, eye)) {
		discard;
	}
	vec3 way = normalize(at - eye);
	vec3 d = normalize(at - MIDDLE);
	// Painted stars, eight-pointed, in rows that are not quite even.
	float ring = acos(clamp(d.y, -1.0, 1.0)) * 13.0;
	float row = floor(ring);
	float many = max(floor(sin((row + 0.5) / 13.0) * 46.0), 1.0);
	float place = (atan(d.x, d.z) / 6.28318 + 0.5) * many + dice(vec2(row, 3.0)) * 5.0;
	vec2 id = vec2(floor(place), row);
	vec2 off = vec2((fract(place) - 0.5) * sin((row + 0.5) / 13.0) * 6.28318 / many * 13.0, fract(ring) - 0.5) - (vec2(dice(id), dice(id + 7.0)) - 0.5) * 0.7;
	float r = length(off);
	float a = atan(off.y, off.x);
	float big = dice(id + 21.0);
	float star = smoothstep(0.012, 0.0, r - (0.012 + 0.045 * big * big) * (0.42 + 0.58 * pow(abs(cos(a * 4.0)), 5.0)));
	float twinkle = 0.65 + 0.35 * sin(TIME * (0.4 + big) + big * 50.0);
	float drift = cloud(d.xz * 5.0 + d.y * 3.0) * 0.6 + cloud(d.zy * 11.0 + d.x * 4.0) * 0.4;
	vec3 dark = LAPIS * mix(0.05, 0.3, drift) * mix(0.55, 1.1, clamp(d.y * 0.5 + 0.5, 0.0, 1.0));
	dark += vec3(0.95, 0.62, 0.22) * star * twinkle * stars * (0.12 + 0.5 * big * big);
	dark += LAPIS * 0.55 * smoothstep(0.0, 0.05, opened) * glory * (0.6 + 0.6 * drift); // The rose makes the night less deep.
	// The light.
	vec3 toward = normalize(HEART + vec3(0.0, 90.0, 0.0) - eye);
	float near = acos(clamp(dot(way, toward), -1.0, 1.0));
	vec3 side = normalize(cross(toward, vec3(0.0, 0.0, 1.0)) + vec3(1e-12));
	vec3 up = cross(side, toward);
	float around = atan(dot(way, up), dot(way, side));
	float rays = cloud(vec2(around * 38.0, near * 0.7)) * 0.5 + cloud(vec2(around * 110.0, near * 1.5 + 4.0)) * 0.5;
	// Rows of wings, each a small scallop, thinning out toward the middle.
	float bank = near * 15.0 + TIME * 0.015;
	float tier = floor(bank);
	float cells = floor(12.0 + tier * 9.0);
	float x = around / 6.28318 * cells + 0.5 * mod(tier, 2.0) + dice(vec2(tier, 1.0));
	float bow = fract(bank) - 0.5 * pow(abs(abs(fract(x) - 0.5) * 2.0), 2.0);
	float quill = abs(fract((fract(x) - 0.5) * (5.0 + 3.0 * fract(bank))) - 0.5) * 2.0;
	float wings = smoothstep(0.0, 0.5, bow) * (0.78 + 0.22 * quill) * (0.8 + 0.2 * dice(vec2(floor(x), tier)));
	float l = 1.15 - near * 1.05 + (rays - 0.5) * 0.22;
	l = mix(l, l * (0.6 + 0.55 * wings), smoothstep(0.16, 0.45, near));
	vec3 bright = heaven(clamp(l, 0.26, 1.2));
	// Where the last petals end there is only light.
	bright = mix(bright, BEYOND * (0.92 + 0.5 * (rays - 0.5) * smoothstep(1.3, 0.4, near)) * mix(vec3(1.0), vec3(1.15, 1.1, 1.05), smoothstep(0.9, 0.3, near)), 1.0 - 0.8 * smoothstep(0.60, 0.92, d.y));
	// It comes out from behind the rings and spreads, first blue as before sunrise.
	float mine = smoothstep(0.0, 0.62, day * 1.62 - near * 0.42) * smoothstep(-0.12, 0.02, d.y);
	vec3 dawn = mix(vec3(0.02, 0.055, 0.27), vec3(0.10, 0.17, 0.52), clamp(rays * 1.2 - 0.1, 0.0, 1.0));
	ALBEDO = mix(mix(dark, dawn, smoothstep(0.0, 0.5, mine)), bright, smoothstep(0.35, 1.0, mine));
}
