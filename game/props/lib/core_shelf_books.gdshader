shader_type spatial;
// Shelves seen from afar: one flat picture for each row of books, in the same cloths
// as the real ones. UV is in meters, along the shelf and up from it.

uniform float seed = 1.0;
uniform float bay = 1.2;
uniform vec3 dark : source_color = vec3(0.09, 0.055, 0.035);
uniform vec3 gilt : source_color = vec3(0.78, 0.6, 0.28);
uniform vec3 cloths[14] : source_color;

float dice(float n) { return fract(sin(n * 91.345 + seed * 7.13) * 43758.5453); }

void fragment() {
	float row = floor(UV.y / 4.0); // Rows are 4 apart in UV.
	float up = UV.y - row * 4.0;
	float x = UV.x / 0.05;
	float number = floor(x + 0.35 * sin(x * 0.7 + row));
	float across = fract(x + 0.35 * sin(x * 0.7 + row));
	float set = floor(number / 5.0); // Volumes that belong together
	float many = step(dice(set + row * 61.0), 0.55);
	float who = mix(number, set * 5.0, many) + row * 137.0;
	float tall = 0.2 + 0.1 * dice(who + 3.0);
	vec3 color = cloths[int(dice(who) * 13.99)] * (0.62 + 0.5 * dice(who + 9.0));
	color *= 1.0 - 0.6 * pow(abs(across - 0.5) * 2.0, 6.0);
	float band = step(abs(up / tall - 0.8), 0.05) + step(abs(up / tall - 0.12), 0.015);
	float fine = clamp(1.0 - fwidth(x) * 1.2, 0.0, 1.0); // Too far to see each one
	color = mix(color, gilt, band * 0.45 * step(0.4, dice(who + 5.0)));
	color = mix(dark, color, 1.0 - smoothstep(tall - 0.004, tall + 0.004, up));
	float post = abs(fract(UV.x / bay) - 0.5) * bay;
	color = mix(color, dark, step(bay / 2.0 - 0.03, post) * 0.7);
	ALBEDO = mix(color, vec3(0.17, 0.125, 0.09), (1.0 - fine) * 0.5);
	ROUGHNESS = 0.75;
}
