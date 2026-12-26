shader_type spatial;
// The target kite's sail: a dyed roundel on worn cloth, shivering in the wind.
// UV runs from -1 to 1 across the sail.
render_mode cull_disabled;

uniform float shiver = 0.0;
uniform float bank = 0.0;

varying vec2 spot;

void vertex() {
	spot = UV;
	float loose = smoothstep(0.1, 0.9, abs(UV.x)) * smoothstep(1.0, 0.4, abs(UV.y - 0.25));
	VERTEX.z += shiver * loose * (0.02 * sin(TIME * 31.0 + UV.y * 9.0) + 0.014 * sin(TIME * 47.0 + UV.x * 7.0));
	VERTEX.z -= bank * UV.x * 0.05;
}

void fragment() {
	vec3 cream = vec3(0.72, 0.62, 0.43);
	vec3 coral = vec3(0.47, 0.11, 0.07);
	vec3 navy = vec3(0.035, 0.07, 0.15);
	float edge = fwidth(spot.y) + 0.004;
	float bars = smoothstep(-edge, edge, spot.y - 0.22 - abs(spot.x) * 0.18);
	vec3 cloth = mix(cream, coral, bars);
	float away = length((spot - vec2(0.0, 0.16)) * vec2(0.9, 1.0));
	cloth = mix(cloth, cream, smoothstep(0.36 + edge, 0.36, away));
	cloth = mix(cloth, navy, smoothstep(0.32 + edge, 0.32, away));
	cloth = mix(cloth, cream, smoothstep(0.21 + edge, 0.21, away));
	cloth = mix(cloth, coral, smoothstep(0.1 + edge, 0.1, away));
	// Seams, a patch and sixty years of folds.
	float seam = smoothstep(0.012, 0.004, abs(spot.x)) + smoothstep(0.012, 0.004, abs(spot.y - 0.3));
	float patch_ = step(abs(spot.x + 0.36), 0.12) * step(abs(spot.y + 0.02), 0.1);
	cloth = mix(cloth, vec3(0.16, 0.27, 0.25), patch_ * 0.85);
	float wear = 0.5 + 0.5 * sin(spot.x * 23.0 + 3.0 * sin(spot.y * 11.0)) * sin(spot.y * 17.0 + 2.0 * sin(spot.x * 9.0));
	cloth *= mix(0.82, 1.05, wear) * (1.0 - 0.35 * clamp(seam, 0.0, 1.0));
	ALBEDO = cloth;
	ROUGHNESS = 0.95;
	SPECULAR = 0.1;
	BACKLIGHT = cloth * 0.5;
}
