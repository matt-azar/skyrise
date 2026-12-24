shader_type spatial;
render_mode unshaded, shadows_disabled;
// The computer's picture tube: one long row of pulses, folded to a width.

uniform sampler2D pulses : filter_nearest, repeat_disable; // 64 to a row
uniform int count = 0;
uniform int wide = 24;
uniform float shown = 0.0; // How many are drawn so far
uniform vec3 beam : source_color = vec3(1.0, 0.72, 0.3);

void fragment() {
	vec3 color = vec3(0.055, 0.045, 0.035);
	vec2 at = UV * 1.08 - 0.04;
	if (count > 0) {
		int tall = (count + wide - 1) / wide;
		float cell = 1.0 / float(max(max(wide, tall), 16));
		vec2 corner = vec2(0.5) - vec2(float(wide), float(tall)) * cell * 0.5;
		vec2 place = (at - corner) / cell;
		ivec2 spot = ivec2(floor(place));
		if (spot.x >= 0 && spot.y >= 0 && spot.x < wide && spot.y < tall) {
			int index = spot.y * wide + spot.x;
			if (float(index) < shown && index < count) {
				float lit = texelFetch(pulses, ivec2(index % 64, index / 64), 0).r;
				float away = length(fract(place) - 0.5);
				float soft = fwidth(place.x);
				float disc = 1.0 - smoothstep(0.36 - soft * 0.5, 0.42 + soft, away);
				color += beam * mix(0.07, 1.15, lit) * disc + beam * lit * 0.1;
				color += beam * 0.8 * exp(-(shown - float(index)) * 0.1) * disc;
			}
		}
		// Where the edge of the paper would be
		float rim = abs(at.x - corner.x);
		color += beam * 0.22 * (1.0 - smoothstep(0.0012, 0.003, rim)) * step(corner.y, at.y) * step(at.y, 1.0 - corner.y);
	}
	vec2 far = abs(UV - 0.5) * 2.0;
	color *= 1.0 - 0.5 * pow(max(far.x, far.y), 6.0);
	ALBEDO = color;
}
