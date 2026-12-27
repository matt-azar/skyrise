shader_type spatial;
render_mode unshaded;
// The test card as a camera under repair sees it.

uniform sampler2D card : source_color, filter_linear_mipmap, repeat_enable;
uniform float power = 1.0;
uniform float blur = 0.5;
uniform float light = 1.0; // 1 is right.
uniform float dirt = 0.5;
uniform float snow = 0.0;
uniform float roll = 0.0;
uniform float odd = 0.0;

float hash(vec2 p) {
	p = round(p * 64.0) / 64.0; // Or some cards round one corner two ways, and edges show.
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float smooth_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p - i;
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(floor(i + vec2(1, 0) + 0.5)), f.x), mix(hash(floor(i + vec2(0, 1) + 0.5)), hash(floor(i + vec2(1, 1) + 0.5)), f.x), f.y);
}

void fragment() {
	vec2 at = UV;
	at.x += (sin(at.y * 34.0 + TIME * 7.0) * 0.018 + (hash(vec2(floor(at.y * 90.0), floor(TIME * 20.0))) - 0.5) * 0.02) * roll;
	at.y += TIME * 0.31 * roll;
	at.x = mix(at.x, 1.0 - at.x, step(0.5, odd));
	vec3 seen = vec3(0.0);
	for (int i = 0; i < 14; i++) {
		float r = sqrt((float(i) + 0.5) / 14.0) * blur * 0.055;
		float a = float(i) * 2.4;
		seen += textureLod(card, at + vec2(cos(a), sin(a) * 1.6) * r, blur * 4.5).rgb;
	}
	float gray = dot(seen / 14.0, vec3(0.3, 0.6, 0.1));
	gray = clamp(gray * light, 0.0, 1.35);
	float spots = smoothstep(1.0 - dirt * 0.62, 1.1 - dirt * 0.5, smooth_noise(UV * vec2(9.0, 6.0)) * 0.7 + smooth_noise(UV * vec2(23.0, 15.0) + 4.0) * 0.4);
	gray *= 1.0 - spots * 0.75 * step(0.01, dirt);
	gray = mix(gray, mix(gray * 0.8, 0.45, 0.5), dirt * 0.5);
	float grain = hash(floor(UV * vec2(320.0, 200.0)) + fract(TIME) * 91.0);
	gray = mix(gray, grain * 0.7, snow) + (grain - 0.5) * 0.05;
	gray *= 0.9 + 0.1 * sin(UV.y * 1250.0);
	vec2 edge = abs(UV - 0.5) * 2.0;
	gray *= 1.0 - 0.45 * pow(max(edge.x, edge.y), 5.0);
	ALBEDO = mix(vec3(0.012, 0.018, 0.016), gray * vec3(0.78, 1.0, 0.92) + vec3(0.01, 0.02, 0.016), power);
}
