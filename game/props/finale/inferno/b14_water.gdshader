shader_type spatial;
// The Styx. Under it everything that stands there hangs upside down, and the water shows that through slow ripples.
// So it mirrors the walls, their fire and the souls without a second camera. Scum floats on it and is lit.
render_mode unshaded, cull_back, depth_draw_never, fog_disabled, shadows_disabled;
#include "b14_air.gdshaderinc"

uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform sampler2D known : filter_linear, repeat_disable; // How far the land is (8 m) and whatever stands in it (4 m), and where scum gathers.
uniform vec4 field; // West, north, how wide and how deep that reaches.
uniform sampler2D scum_color : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec4 boat; // x, z, how fast it goes, and how strong its wake is.
uniform vec2 heading = vec2(1.0, 0.0);
uniform vec4 rings[8]; // x, z, seconds since, strength.
uniform float calm = 0.0; // Somebody stands still.
uniform vec3 murk : source_color = vec3(0.10, 0.118, 0.072);

varying vec3 at;

vec2 turned(vec2 p) { // Into the boat's own space: x across, y ahead.
	vec2 q = p - boat.xy;
	return vec2(q.x * heading.y - q.y * heading.x, dot(q, heading));
}

float height(vec2 p, vec4 about, float fine) {
	float move = mix(1.0, 0.22, calm);
	float h = (b14_cloud(p * 0.31 + vec2(TIME * 0.05, TIME * 0.035)) * 1.5 + b14_cloud(p * 0.9 + vec2(-TIME * 0.09, TIME * 0.06)) * 0.55) * move;
	h += (b14_cloud(p * vec2(3.1, 2.3) + vec2(TIME * 0.16, TIME * 0.21)) * 0.16 + (finale_detail > 0.0 ? b14_cloud(p * 7.3 - TIME * 0.2) : 0.5) * 0.05) * move * fine;
	// Slow rings round whatever stands there, and along the land.
	float near = about.g * 4.0;
	h += sin(near * 9.0 - TIME * 1.5) * exp(-near * 1.15) * step(near, 3.9) * 0.16 * fine * mix(1.0, 0.6, calm);
	float land = about.r * 8.0;
	h += sin(land * 7.0 + TIME * 0.9) * exp(-land * 1.6) * 0.05 * fine * move;
	for (int i = 0; i < 8; i++) {
		if (rings[i].w < 0.001) {
			continue;
		}
		float r = distance(p, rings[i].xy);
		float t = rings[i].z;
		h += rings[i].w * sin((r - t * 0.8) * 10.0) * exp(-abs(r - t * 0.8) * 2.2) * exp(-t * 0.55) * 0.5;
	}
	if (boat.w > 0.001) {
		vec2 q = turned(p);
		float behind = max(1.8 - q.y, 0.0);
		float arm = abs(q.x) - 0.35 - behind * 0.36;
		h += boat.w * exp(-arm * arm * 5.0) * exp(-behind * 0.13) * step(q.y, 3.3) * sin(arm * 5.0 + 1.2) * 0.75;
		h += boat.w * sin(q.y * 4.2 + TIME * 0.7) * exp(-q.x * q.x * 1.6) * exp(-max(-q.y - 2.0, 0.0) * 0.3) * step(q.y, -2.4) * 0.25;
	}
	return h;
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec4 about = texture(known, (at.xz - field.xy) / field.zw);
	vec2 hull = turned(at.xz);
	if (boat.z > -0.5 && abs(hull.x) < 0.72 * sqrt(max(1.0 - pow(abs(hull.y / 2.9), 2.4), 0.0))) {
		discard;
	}
	vec2 along_x = dFdx(at.xz); // Taken here, because not every pixel comes to where they are used.
	vec2 along_y = dFdy(at.xz);
	float far = distance(CAMERA_POSITION_WORLD, at);
	vec3 view = (CAMERA_POSITION_WORLD - at) / far;
	float fine = exp(-far * 0.045);
	float e = 0.05 + far * 0.006;
	float h = height(at.xz, about, fine);
	vec2 slope = vec2(height(at.xz + vec2(e, 0.0), texture(known, (at.xz + vec2(e, 0.0) - field.xy) / field.zw), fine) - h,
			height(at.xz + vec2(0.0, e), texture(known, (at.xz + vec2(0.0, e) - field.xy) / field.zw), fine) - h) / e;
	slope *= 0.16;
	vec3 n = normalize(vec3(-slope.x, 1.0, -slope.y));
	float facing_ = clamp(dot(n, view), 0.0, 1.0);
	float edge = 0.07 + 0.93 * pow(abs(1.0 - facing_), 3.4);
	// The likeness, pulled about by the ripples and drawn out downward, as light on water is.
	vec3 across = normalize((VIEW_MATRIX * vec4(slope.x, 0.0, slope.y, 0.0)).xyz + vec3(0.00001));
	float pull = length(slope);
	vec2 off = vec2(across.x * 0.5, abs(across.y) + abs(across.z) * 0.6) * pull * mix(0.16, 0.5, smoothstep(2.0, 40.0, far)) * vec2(1.0, sign(slope.y + slope.x));
	vec3 image = vec3(0.0);
	float whole = 0.0;
	int taps = finale_detail < 0.25 ? 1 : 2; // To each side of the middle.
	for (int i = -taps; i <= taps; i++) {
		float t = float(i) * 2.0 / float(taps);
		vec2 uv = SCREEN_UV + off + vec2(0.0, t * (0.0022 + 0.02 * pull));
		uv = clamp(uv, vec2(0.002), vec2(0.998));
		float share = exp(-t * t * 0.35);
		image += min(textureLod(screen, uv, 0.6 + 1.2 * smoothstep(5.0, 60.0, far)).rgb, vec3(4.0)) * share;
		whole += share;
	}
	image /= whole;
	float silt = b14_cloud(at.xz * 0.55 + b14_cloud(at.xz * 1.3 - TIME * 0.03) * 1.3 + TIME * 0.02);
	vec3 color = murk * (0.35 + 1.1 * silt) * (finale_sky.rgb * 0.9 + finale_key(finale_key_a, finale_key_a_color.rgb, at, n, 0.2) * 0.35 + b14_flames(at, n, 0.8, 0.2) * 0.5) * (1.0 - edge);
	color += image * edge * vec3(0.86, 0.92, 0.84);
	// Long lights of the fires, broken by the ripples.
	vec3 back = reflect(-view, normalize(vec3(-slope.x * 0.8, 1.0, -slope.y * 0.8)));
	for (int i = 0; i < 3; i++) {
		if (flames[i].w < 0.001) {
			continue;
		}
		vec3 way = flames[i].xyz - at;
		float reach = length(way);
		way /= reach;
		float side = length(back.xz / max(length(back.xz), 0.001) - way.xz / max(length(way.xz), 0.001));
		float tall = abs(atan(back.y, length(back.xz)) - atan(way.y, length(way.xz)));
		float wide = i == 0 ? 0.045 : i == 1 ? 0.011 : 0.03 + 0.12 / (reach + 0.5);
		float streak = exp(-side * side / (wide * wide)) * exp(-tall * (i == 1 ? 16.0 : 5.5)) ;
		color += FLAME * (i == 2 ? vec3(1.0, 2.0, 2.2) : vec3(1.0, 1.3, 1.0)) * flames[i].w * streak * edge * (i == 0 ? 2.6 : i == 1 ? 1.8 : 2.2) * smoothstep(0.0, 0.12, edge);
	}
	// Scum, in skins that tear where something moved.
	float near = about.g * 4.0;
	float skin = about.b * 0.9 + 0.16 * exp(-near * 2.0) - 0.4 * boat.w * exp(-dot(hull, hull) * 0.06);
	float land = about.r * 8.0;
	bool shore = land < 0.55;
	if (skin > 0.04 || shore) { // Elsewhere there is none.
		float grit = b14_cloud(at.xz * 23.0);
		float torn = b14_cloud(at.xz * 0.6 + slope * 0.4) * 0.3 + b14_cloud(at.xz * 2.3 + 5.0) * 0.32 + b14_cloud(at.xz * 8.1) * 0.22 + grit * 0.16;
		float scum = smoothstep(0.0, 0.10, skin + torn - 1.0);
		vec3 up = normalize(vec3(-slope.x + (grit - 0.5) * 0.7, 1.0, -slope.y + (b14_cloud(at.zx * 23.0) - 0.5) * 0.7));
		if (scum > 0.0) {
			float rim = smoothstep(0.0, 0.03, skin + torn - 1.0) * (1.0 - smoothstep(0.03, 0.12, skin + torn - 1.0));
			vec3 moss = textureGrad(scum_color, at.xz / 1.7, along_x / 1.7, along_y / 1.7).rgb;
			vec3 skin_color = (moss * vec3(0.115, 0.105, 0.07) + 0.004) * (0.35 + 0.9 * torn) + rim * vec3(0.012, 0.014, 0.008);
			vec3 lit = skin_color * (finale_sky.rgb * 1.2 + finale_key(finale_key_a, finale_key_a_color.rgb, at, up, 0.1) + finale_key(finale_key_b, finale_key_b_color.rgb, at, up, 0.15) + b14_flames(at, up, 0.85, 0.15));
			lit = mix(lit, image * vec3(0.8, 0.9, 0.7), edge * 0.55); // It is wet, too.
			color = mix(color, lit, scum * 0.94);
		}
		if (shore) { // Near the land it is only a film over the mud, and bubbles cling to the edge.
			float froth = smoothstep(0.55, 0.0, land) * smoothstep(0.5, 0.75, b14_cloud(at.xz * 9.0 + TIME * 0.05) * 0.6 + b14_cloud(at.xz * 21.0) * 0.4);
			color += froth * vec3(0.05, 0.062, 0.038) * (finale_sky.rgb * 2.0 + finale_key(finale_key_a, finale_key_a_color.rgb, at, up, 0.3) + b14_flames(at, up, 0.8, 0.3));
		}
	}
	ALBEDO = b14_veil(color, CAMERA_POSITION_WORLD, at);
}
