shader_type spatial;
render_mode cull_back, specular_disabled, fog_disabled, shadows_disabled;
// The painted sky and land of Evening Acres. The paint is a picture seen from EYE,
// made by tools/suburb/sky.py. The colors of the hour come from sky.gd.

uniform sampler2D land : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D clouds : filter_linear_mipmap_anisotropic, repeat_enable;

uniform vec3 high : source_color;
uniform vec3 middle : source_color;
uniform vec3 low : source_color;
uniform vec3 cloud_lit : source_color;
uniform vec3 cloud_dark : source_color;
uniform vec3 on_land : source_color;
uniform vec3 sun : source_color;
uniform float power = 1.0;
/** How many of the painted windows are lit, from 0 to 1. */
uniform float windows = 0.0;
/** 1 when the paint shows as paint, under plain work light. */
uniform float bare = 0.0;

const vec3 EYE = vec3(0.0, 1.67, 1.6);
const float LOW = -20.0;
const float LAND_HIGH = 14.0;

varying vec3 at;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(floor(i + vec2(1, 0) + 0.5)), f.x), mix(hash(floor(i + vec2(0, 1) + 0.5)), hash(floor(i + vec2(1, 1) + 0.5)), f.x), f.y);
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - vec3(0.0, MODEL_MATRIX[3].y, 0.0);
}

void fragment() {
	// One window looks at something else, and the houses stand in the paint.
	if (at.x < -19.0 && at.z > 4.2 && at.z < 6.8 && at.y > 3.2 && at.y < 5.4 || at.z > 13.2 && at.x < -18.3 && at.y < 5.2) {
		discard;
	}
	vec2 deep = vec2(abs(at.x), at.z); // The paint bends round behind these corners.
	if (deep.x > 18.0 && deep.x < 19.38 && deep.y > 3.62 && deep.y < 13.38 && at.y < 5.5) {
		discard;
	}
	vec3 way = at - EYE;
	float turn = atan(way.x, way.z) / TAU;
	float rise = degrees(atan(way.y, length(way.xz)));
	// Read twice, so the seam at the back does not blur.
	float u = turn + 0.5;
	float fold = fract(turn) ;
	vec2 dx = vec2(dFdx(fold), dFdx(rise));
	vec2 dy = vec2(dFdy(fold), dFdy(rise));
	if (abs(dx.x) > 0.5 || abs(dy.x) > 0.5) {
		dx.x = dFdx(u);
		dy.x = dFdy(u);
	}
	vec2 cloud_at = vec2(u, (90.0 - rise) / (90.0 - LOW));
	vec4 cloud = textureGrad(clouds, cloud_at, vec2(dx.x, -dx.y / (90.0 - LOW)), vec2(dy.x, -dy.y / (90.0 - LOW)));
	vec2 land_at = vec2(u, clamp((LAND_HIGH - rise) / (LAND_HIGH - LOW), 0.002, 0.998));
	vec4 ground = textureGrad(land, land_at, vec2(dx.x, -dx.y / (LAND_HIGH - LOW)), vec2(dy.x, -dy.y / (LAND_HIGH - LOW)));
	ground.a *= step(rise, LAND_HIGH);

	float up = clamp(rise / 62.0, 0.0, 1.0);
	vec3 sky = mix(mix(low, middle, smoothstep(0.0, 0.3, up)), high, smoothstep(0.2, 1.0, up));
	// The glow is behind the house on the right.
	float near_sun = exp(-pow((turn + 0.2) * 5.2, 2.0)) * exp(-max(rise, 0.0) / 13.0);
	sky += sun * near_sun;
	vec3 puff = mix(cloud_dark, cloud_lit, clamp(cloud.g + near_sun * 0.3, 0.0, 1.0));
	sky = mix(sky, puff, cloud.r * 0.86);
	vec3 painted = mix(sky, ground.rgb * on_land, ground.a);
	float lights_on = step(0.12, cloud.a) * step(1.0 - windows * 0.86, cloud.a) * ground.a;

	// Boards, each filled in on a slightly different day.
	vec2 board = abs(at.x) > 19.0 ? vec2(at.z, at.y) : (at.y > 7.0 ? at.xz : vec2(at.x, at.y));
	board /= vec2(2.44, at.y > 7.0 ? 2.44 : 1.95);
	vec2 cell = floor(board);
	vec2 edge = abs(fract(board) - 0.5) * vec2(2.44, 1.95);
	vec2 gap = vec2(1.22, 0.975) - edge;
	float seam = 1.0 - smoothstep(0.003, 0.006 + fwidth(board.x) * 1.1, min(gap.x, gap.y));
	painted *= 0.975 + 0.05 * hash(cell + 3.0);
	painted *= 1.0 - 0.17 * seam;
	painted *= 0.965 + 0.07 * noise(at.xz * vec2(3.1, 2.3) + at.y * vec2(5.0, 7.0));
	// Shoes have touched the land.
	float scuffs = smoothstep(0.42, 0.0, at.y) * smoothstep(0.35, 0.8, noise(vec2((at.x + at.z) * 6.0, at.y * 9.0)));
	painted = mix(painted, painted * 0.72, scuffs * 0.7);

	// Behind the houses nobody finished it.
	float ragged = noise(vec2(at.x * 0.8 + at.z, at.y * 0.9)) * 3.0 + noise(at.xy * vec2(4.0, 9.0) + at.z) * 0.7;
	float undone = max(smoothstep(1.4, 1.7, at.x * 0.55 - ragged) * step(at.z, -4.0),
			smoothstep(0.0, 0.25, -7.0 - at.z - ragged + (at.x - 7.0) * 0.6) * step(6.0, at.y) * step(4.0, at.x));
	undone *= step(at.z, 1.0);
	vec3 primer = vec3(0.83, 0.81, 0.76) * (0.94 + 0.08 * noise(vec2(at.x + at.z, at.y) * vec2(2.0, 14.0)));
	primer = mix(primer, vec3(0.33, 0.36, 0.43), cloud.b * 0.8);
	vec2 ruled = abs(fract(vec2(at.x + at.z, at.y) / 0.61) - 0.5) * 0.61;
	primer = mix(primer, vec3(0.45, 0.55, 0.7), 0.35 * (1.0 - smoothstep(0.0, 0.004 + fwidth(at.y), 0.305 - max(ruled.x, ruled.y))));
	primer *= 1.0 - 0.35 * seam;
	vec3 plain = primer * (0.25 + 0.75 * dot(middle, vec3(0.4))) * mix(vec3(1.0), middle / max(max(middle.r, middle.g), middle.b), 0.35);
	painted = mix(painted, plain, undone * 0.92);
	lights_on *= 1.0 - undone;

	ALBEDO = painted * mix(0.35, 0.8, bare);
	EMISSION = painted * power * mix(1.0, 0.25, bare) + vec3(1.0, 0.66, 0.28) * lights_on * 1.5;
	ROUGHNESS = 1.0;
}
