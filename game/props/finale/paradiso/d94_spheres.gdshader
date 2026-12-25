shader_type spatial;
// The seven spheres passed below, one inside the other like glass, each with its planet, and the
// earth in the middle of them. One ball is drawn, and what is in it is worked out for each dot.
render_mode unshaded, blend_mix, depth_draw_never, cull_back, shadows_disabled, fog_disabled;

uniform sampler2D earth : source_color, repeat_enable, filter_linear_mipmap;
uniform vec3 color[7] : source_color;
uniform float radius[7];
uniform vec4 planet[7]; // Where each is on its sphere, and how large.
uniform mat3 turn[7]; // How each sphere has turned.
uniform float strength = 1.0;
uniform float swell = 0.0; // At the end of the act.
uniform float globe = 2.6; // The earth.

varying vec3 at;

float grain(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

// The engraving of a sphere at a place on it: meridians, parallels, a graduated band and small stars.
float drawn(vec3 n, float px, float r, int i) {
	float lon = atan(n.x, n.z) / TAU;
	float lat = asin(clamp(n.y, -1.0, 1.0)) / PI; // -0.5 to 0.5
	float flat_ = max(sqrt(max(1.0 - n.y * n.y, 0.0)), 0.05);
	float w = px / r; // A dot, in radians.
	float m = abs(fract(lon * 24.0) - 0.5) * TAU / 24.0 * flat_;
	float lines = smoothstep(w * 1.2 + 0.0012, w * 0.3, abs(TAU / 48.0 * flat_ - m)) * 0.10 * smoothstep(0.14, 0.32, flat_);
	float p = abs(fract(lat * 12.0) - 0.5) / 12.0 * PI;
	lines += smoothstep(w * 1.2 + 0.0012, w * 0.3, abs(PI / 24.0 - p)) * 0.05;
	// The band along the middle, where the planet goes.
	float band = abs(lat) * PI;
	lines += smoothstep(w * 1.3 + 0.002, w * 0.3, abs(band - 0.050)) * 1.9;
	float ticks = smoothstep(0.32, 0.22, abs(fract(lon * 72.0) - 0.5)) * step(band, 0.042) * step(0.5, fract(lon * 12.0));
	lines += mix(ticks, 0.25, clamp(w * 40.0, 0.0, 1.0)) * step(band, 0.050) * 1.1;
	// Stars strewn on the glass.
	vec2 cell = vec2(lon * 60.0 * float(3 + i % 3) / 3.0, lat * 26.0);
	vec2 one = floor(cell);
	vec2 off = (fract(cell) - 0.5 - (vec2(grain(one), grain(one + 7.1)) - 0.5) * 0.6) * vec2(TAU / 60.0 * flat_, PI / 26.0);
	lines += step(0.80, grain(one + 3.3)) * smoothstep(0.005 + w, 0.001, length(off)) * 0.7;
	return lines;
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 middle = MODEL_MATRIX[3].xyz;
	vec3 eye = CAMERA_POSITION_WORLD - middle;
	vec3 way = normalize(at - CAMERA_POSITION_WORLD);
	float along = -dot(eye, way);
	vec3 nearest = eye + way * along;
	float b = length(nearest);
	float px = along * 2.0 / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y); // A dot there, in meters.
	vec3 light = vec3(0.0);
	float dark = 0.0;
	vec3 sun = planet[3].xyz;
	for (int i = 6; i >= 0; i--) {
		float r = radius[i];
		float inside = smoothstep(r + px, r - px, b);
		if (inside <= 0.0) {
			continue;
		}
		float half_ = sqrt(max(r * r - b * b, 0.0));
		float cosine = half_ / r;
		float edge = pow(abs(1.0 - cosine), 4.6);
		float hair = smoothstep(px * 2.4, 0.0, abs(r - px * 1.6 - b)); // Its outline, as in di Paolo's circles.
		vec3 back = (nearest + way * half_) / r;
		vec3 front = (nearest - way * half_) / r;
		float engraved = drawn(front * turn[i], px / max(cosine, 0.12), r, i) + drawn(back * turn[i], px / max(cosine, 0.12), r, i) * 0.55;
		vec3 gold = mix(color[i], vec3(1.0, 0.70, 0.30), 0.45);
		// Light from its sun, and a highlight of the garden above.
		float glint = pow(max(dot(front, normalize(vec3(0.25, 0.80, 0.35))), 0.0), 26.0);
		// The rim is bright above, where the light of the garden falls, and thins out below.
		vec3 rim = normalize(nearest);
		float up = 0.30 + 0.95 * pow(clamp(rim.y * 0.55 + rim.x * 0.25 + 0.5, 0.0, 1.0), 1.6);
		vec3 deep = color[i] * color[i];
		vec3 here = deep * (0.012 + 0.62 * edge * up + 0.05 * smoothstep(0.75, 0.0, cosine)) + gold * (engraved * 0.40 + hair * 0.8 * up) + color[i] * glint * 0.42;
		light += here * inside * (1.0 + swell * 1.6);
		dark = max(dark, inside * (0.10 + 0.35 * edge));
		// The planet.
		vec3 to = planet[i].xyz - eye;
		float t = dot(to, way);
		float away = length(to - way * t);
		float s = planet[i].w;
		float disc = smoothstep(s + px, s - px, away);
		vec3 n = normalize(planet[i].xyz - eye - way * t + way * 0.0001);
		float ball = sqrt(max(1.0 - away * away / (s * s), 0.0));
		float lit = i == 3 ? 1.0 : 0.35 + 0.65 * ball;
		float halo = exp(-away / (s * (i == 3 ? 2.6 : 1.5))) * (i == 3 ? 1.5 : 0.55);
		light += (color[i] * halo + mix(color[i], vec3(1.0), 0.35) * disc * lit * (i == 3 ? 3.4 : 1.35)) * (1.0 + swell);
		dark = max(dark, disc);
	}
	// The earth: very small, blue, brown and white, lit by its sun.
	float ground = smoothstep(globe + px * 0.5, globe - px * 0.5, b);
	float air = exp(-max(b - globe, 0.0) / (globe * 0.30)) * (1.0 - ground);
	if (ground > 0.0) {
		vec3 n = (nearest - way * sqrt(max(globe * globe - b * b, 0.0))) / globe;
		float day = clamp(dot(n, normalize(sun)) * 0.8 + 0.62, 0.38, 1.0);
		float spin = TIME * 0.02 + 1.4;
		vec3 land = textureLod(earth, vec2(fract(atan(n.x, n.z) / TAU + spin), acos(clamp(n.y, -1.0, 1.0)) / PI), 3.0).rgb;
		light = mix(light, (land * 3.6 + vec3(0.02, 0.09, 0.30)) * day + vec3(0.16, 0.34, 0.80) * pow(abs(b / globe), 4.0), ground);
		dark = max(dark, ground);
	}
	light += vec3(0.22, 0.46, 1.0) * air * 1.1;
	light *= strength;
	dark = clamp(max(dark, max(light.r, max(light.g, light.b)) * 0.8), 0.001, 1.0);
	ALBEDO = light / dark;
	ALPHA = dark;
}
