shader_type canvas_item;
// The view down a microscope: a bright disc in the dark, soft when out of focus.

uniform sampler2D picture : filter_linear, repeat_disable;
// Width over height of the screen.
uniform float aspect = 1.7778;
// How far out of focus, as a part of the picture.
uniform float blur = 0.0;
uniform float brightness = 1.0;
uniform vec3 lamp : source_color = vec3(1.0);
uniform float shown = 1.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 at = (UV - 0.5) * vec2(aspect, 1.0) / 0.92; // From the middle, and 0.5 at the rim.
	float far = length(at) * 2.0;
	vec3 color = vec3(0.0);
	if (far < 1.02) {
		vec2 uv = at * (0.98 + 0.05 * blur * far) + 0.5;
		float turn = 3.0 * fract(52.9829 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711, 0.00584))));
		float total = 0.0;
		for (int i = 0; i < 48; i++) {
			turn += 2.39996;
			float reach = sqrt((float(i) + 0.5) / 48.0);
			vec2 tap = vec2(cos(turn), sin(turn)) * reach * blur;
			// Glass this old bends the colors a little apart near the rim.
			vec2 fringe = at * far * far * 0.006;
			float weight = 0.6 + 0.5 * reach;
			color += weight * vec3(texture(picture, uv + tap - fringe).r, texture(picture, uv + tap).g, texture(picture, uv + tap + fringe).b);
			total += weight;
			if (blur < 0.0004 && i == 3) {
				break;
			}
		}
		color /= total;
		// Dust on the lens never moves or blurs away.
		for (int i = 0; i < 5; i++) {
			vec2 speck = vec2(hash(vec2(float(i), 3.0)), hash(vec2(float(i), 8.0))) - 0.5;
			float d = length((at - speck * 0.75) * vec2(1.0, 1.3));
			color *= 1.0 - 0.18 * smoothstep(0.012, 0.004, abs(d - 0.004 * float(i)));
		}
		color *= lamp * brightness * (1.08 - 0.42 * pow(far, 2.6));
		color *= smoothstep(1.0, 0.985, far);
	}
	// The inside of the tube catches a little of the light.
	float ring = smoothstep(1.075, 1.0, far) * smoothstep(0.985, 1.005, far);
	color += vec3(0.075, 0.055, 0.03) * ring * brightness * (0.7 + 0.5 * at.y);
	COLOR = vec4(color, shown);
}
