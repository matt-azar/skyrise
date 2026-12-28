shader_type spatial;
// A round window in a kitchen's door: steamed glass, a light behind it, and water that has run through the steam.
render_mode unshaded, cull_disabled;
#include "b12_water.gdshaderinc"

uniform vec3 color : source_color = vec3(1.0, 0.66, 0.32);
uniform float light = 1.0;

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float steam = 0.6 + 0.4 * wet_cloud(p * 2.3 + 4.0);
	float strip = floor(UV.x * 17.0);
	float run = smoothstep(0.5, 0.1, abs(fract(UV.x * 17.0 + 0.2 * sin(UV.y * 9.0 + strip)) - 0.5)) * step(0.62, wet_hash(vec2(strip, 3.0))) * step(0.2 + 0.5 * wet_hash(vec2(strip, 8.0)), UV.y);
	float lamp = exp(-dot(p - vec2(0.2, -0.45), p - vec2(0.2, -0.45)) * 1.6);
	ALBEDO = color * (0.18 + 0.95 * lamp) * steam * mix(1.0, 0.62, run) * mix(0.03, 1.0, light) * 1.2;
	if (length(p) > 0.95) {
		discard;
	}
}
