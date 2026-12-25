shader_type spatial;
render_mode unshaded, shadows_disabled;
// The reels and counters of a whole island of slot machines, drawn as flat windows in one mesh.
// Each window looks at a drum: UV2.x says which entry of `spots` turns it, and UV2.y which strip is on it.

uniform sampler2D symbols : source_color, filter_linear_mipmap, repeat_disable; // 8 by 8 cells.
uniform int cells[70]; // Three strips of 20 cells, then the ten digits.
uniform float spots[64]; // The stop on the line, counted in symbols.
uniform float smear[64]; // Symbols that pass while the eye blinks.
uniform float reach = 1.18; // Symbols above and below the line that show.
uniform float glow = 0.95;
uniform vec3 paper : source_color = vec3(1.0);

varying flat int drum;
varying flat int strip;

void vertex() {
	drum = int(UV2.x + 0.5);
	strip = int(UV2.y + 0.5);
}

vec3 stop_at(float along, float across, float lod) {
	bool digit = strip > 2;
	float size = digit ? 10.0 : 20.0;
	float turned = mod(along + 0.5, size);
	int cell = cells[strip * 20 + int(turned)];
	// Digits are narrow, so only the middle of their cell shows.
	vec2 inside = vec2(digit ? mix(0.2, 0.8, across) : across, 1.0 - fract(turned));
	return textureLod(symbols, (vec2(float(cell % 8), float(cell / 8)) + clamp(inside, 0.01, 0.99)) / 8.0, lod).rgb;
}

void fragment() {
	bool digit = strip > 2;
	float high = 1.0 - UV.y * 2.0; // 1 at the top of the window, -1 at the bottom.
	float bend = 0.42; // How far round the drum the window's edge is.
	float along = asin(high * bend) / asin(bend) * (digit ? 0.52 : reach);
	float lod = clamp(log2(max(fwidth(along), fwidth(UV.x)) * 256.0), 0.0, 5.0);
	float blur = smear[drum];
	vec3 color = vec3(0.0);
	int taps = blur > 0.05 ? 7 : 1;
	for (int i = 0; i < taps; i++) {
		color += stop_at(spots[drum] + along + (taps > 1 ? (float(i) / 6.0 - 0.5) * blur : 0.0), UV.x, lod);
	}
	color /= float(taps);
	if (!digit) {
		color *= paper;
		color = mix(color, vec3(0.62, 0.03, 0.03), smoothstep(0.014, 0.008, abs(high)) * 0.75); // The pay line.
	}
	float shade = mix(0.32, 1.0, smoothstep(1.04, 0.45, abs(high))) * mix(0.75, 1.0, smoothstep(0.0, 0.06, min(UV.x, 1.0 - UV.x)));
	ALBEDO = color * shade * glow;
}
