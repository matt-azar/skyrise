shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
// Every screen on the security floor in one draw. INSTANCE_CUSTOM holds the
// still's layer or -1, a random number, the time it was switched, and 1 for on.

#include "lens.gdshaderinc"

uniform sampler2DArray stills : source_color, filter_linear_mipmap, repeat_disable;
uniform float now = 0.0;
uniform float glow = 1.0;

varying flat vec4 about;
varying float away;

void vertex() {
	about = INSTANCE_CUSTOM;
	away = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
}

void fragment() {
	vec2 uv = UV;
	vec2 middle = uv - 0.5;
	uv += middle * dot(middle, middle) * 0.10; // The bulge of the tube.
	float seed = about.y;
	float since = now - about.z;
	float beat = floor(TIME * 10.0);
	float snow = hash(floor(uv * vec2(150.0, 94.0)) + beat + seed * 37.0);
	vec3 color;
	if (about.w < 0.5) {
		// Off: the picture shrinks to a line, then a dot.
		float open = clamp(1.0 - since * 5.0, 0.0, 1.0);
		float line = step(abs(middle.y), open * 0.5 + 0.004) * step(since, 0.45) * step(abs(middle.x), max(0.5 - max(since - 0.2, 0.0) * 2.0, 0.0));
		color = vec3(0.012, 0.016, 0.016) + vec3(0.6, 0.8, 0.75) * line;
	} else if (about.x < 0.0) {
		// Nothing plugged in.
		color = vec3(0.035, 0.05, 0.05) + snow * vec3(0.05, 0.06, 0.06);
		color += vec3(0.03, 0.045, 0.045) * smoothstep(0.06, 0.0, abs(fract(uv.y - TIME * 0.11 - seed) - 0.5));
	} else {
		// Swing slowly from side to side, each in its own time, with a stop at each end.
		float swing = clamp(sin(TIME * (0.10 + seed * 0.08) + seed * 40.0) * 1.5, -1.0, 1.0);
		float jolt = step(0.997, hash(vec2(beat, seed))) + smoothstep(0.7, 0.0, since);
		uv.x += (hash(vec2(floor(uv.y * 48.0), beat)) - 0.5) * 0.10 * jolt;
		vec2 at = lens(uv, vec2(swing * 0.26, 0.03), 0.33 + 0.09 * fract(seed * 7.0));
		vec3 seen = texture(stills, vec3(at, about.x), -0.8).rgb;
		float grey = dot(seen, vec3(0.3, 0.59, 0.11));
		color = mix(vec3(grey) * vec3(0.84, 1.03, 0.98), seen, 0.55);
		color = pow(color, vec3(1.05)) * 0.95;
		color += (snow - 0.5) * (0.035 + jolt * 0.4);
		color *= 1.0 + 0.10 * smoothstep(0.10, 0.0, abs(fract(uv.y + TIME * 0.07 + seed) - 0.5));
	}
	// Lines only up close, where they don't shimmer.
	float near = smoothstep(4.5, 1.5, away);
	color *= 1.0 - near * 0.22 * (0.5 + 0.5 * sin(uv.y * 188.0 * 3.14159));
	vec2 rim = smoothstep(vec2(0.5), vec2(0.455), abs(uv - 0.5));
	color *= rim.x * rim.y * (1.0 - dot(middle, middle) * 0.7);
	ALBEDO = color * glow;
}
