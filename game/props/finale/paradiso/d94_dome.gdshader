shader_type spatial;
// The inside of the sphere of the fixed stars: the Milky Way behind it, and on the crystal the
// figures that Dürer drew in 1515, engraved in gold.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "d94_heaven.gdshaderinc"
#include "res://game/finale/finale_grain.gdshaderinc"

uniform sampler2D names : repeat_disable, filter_nearest; // Which figure a place belongs to.
uniform float figure = 0.15; // How bright the engraving is.
uniform float glow = 0.03;
uniform float rule = 0.10; // The ecliptic and the lines between the signs.
uniform float gemini = 1.0; // How much more of it the Twins have.
uniform int looked = 0; // The figure somebody looks at, and how far it has come up.
uniform float looked_far = 0.0;
uniform int before = 0;
uniform float before_far = 0.0;
uniform float wave = -1.0; // A wave of light over all of them, from 0 to 1 round the sky.
uniform vec3 blush : source_color = vec3(0.0); // Canto 27.

const float TWINS = 12.0; // Its number in names.png.

varying vec3 at;

float grain(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

float soft(vec3 p) {
	if (grain_is_read()) {
		return grain_read_3(p);
	}
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	vec2 o = i.xy + i.z * 37.0;
	vec2 u = o + 37.0;
	return mix(mix(mix(grain(o), grain(floor(o + vec2(1, 0) + 0.5)), f.x), mix(grain(floor(o + vec2(0, 1) + 0.5)), grain(floor(o + vec2(1, 1) + 0.5)), f.x), f.y),
			mix(mix(grain(u), grain(floor(u + vec2(1, 0) + 0.5)), f.x), mix(grain(floor(u + vec2(0, 1) + 0.5)), grain(floor(u + vec2(1, 1) + 0.5)), f.x), f.y), f.z);
}

void vertex() {
	at = VERTEX;
}

void fragment() {
	// The crystal is near enough to move a little against the stars.
	vec3 way = normalize((MODEL_MATRIX * vec4(at, 1.0)).xyz - CAMERA_POSITION_WORLD);
	vec3 far = way * sky;
	vec3 own = normalize(at) * sky;
	vec2 uv = heaven_uv(own);
	// Sharpness worked out from the direction, since the picture's seam would confuse it.
	float px = max(length(dFdx(own)), length(dFdy(own)));
	float lod = max(log2(max(px * 6144.0 / TAU, 1e-6)), 0.0);
	vec3 ink = textureLod(figures, uv, lod).rgb;
	// The burin's groove: one side of each line catches the light.
	float shade = textureLod(figures, uv + vec2(0.9 / 6144.0, 0.9 / 3072.0), lod).r - textureLod(figures, uv - vec2(0.9 / 6144.0, 0.9 / 3072.0), lod).r;

	vec3 milk = textureLod(milky_way, heaven_uv(far), 0.0).rgb;
	float cloud = soft(far * 5.0) * 0.6 + soft(far * 13.0) * 0.4;
	vec3 color = heaven_air(way) * (0.72 + 0.56 * cloud);
	milk = milk * 1.15 / (1.0 + 1.5 * dot(milk, vec3(0.34))); // Or its heart would look like a cloud by day.
	color += pow(abs(milk), vec3(1.5)) * vec3(0.84, 0.93, 1.14) * 0.80 * (0.42 + 0.50 * soft(far * 45.0) + 0.75 * pow(abs(soft(far * 190.0)), 2.0) + 0.35 * soft(far * 420.0));

	// Whose place this is. Softened by the glow, which fades between the figures.
	float mine = floor(texture(names, uv).r * 255.0 + 0.5);
	float up = 1.0 + gemini * 3.4 * step(abs(mine - TWINS), 0.5);
	up += 4.5 * looked_far * step(abs(mine - float(looked)), 0.5) * step(0.5, mine);
	up += 4.5 * before_far * step(abs(mine - float(before)), 0.5) * step(0.5, mine);
	// Light wanders over the crystal, so the leaf glints here and there.
	float sheen = pow(0.5 + 0.5 * sin(dot(normalize(at), vec3(2.1, 1.3, -1.7)) * 3.0 + TIME * 0.09), 6.0);
	float pass_ = wave < 0.0 ? 0.0 : exp(-pow(abs((acos(clamp(dot(normalize(at), vec3(0.0, 0.18, -0.98)), -1.0, 1.0)) / PI - wave) * 9.0), 2.0)) * 5.0;
	float worn = 0.62 + 0.55 * soft(own * 31.0);
	// Below, where the spheres are, the crystal is almost bare.
	float bare = mix(0.10, 1.0, smoothstep(-0.42, -0.06, normalize(at).y));
	ink *= bare;
	float line = ink.r * worn * (1.0 + shade * 0.9);
	float strength = up + sheen * 1.1 + pass_;
	color = mix(color, color * 0.5, clamp(ink.g * 0.35 * min(up - 0.6, 1.5), 0.0, 0.5)); // Smoked behind the figures, so the gold reads.
	color *= 1.0 - 0.75 * clamp(ink.r, 0.0, 1.0); // Gold covers the blue. Added to it, it would be pink.
	color += leaf * line * figure * strength;
	color += leaf * vec3(1.0, 0.70, 0.42) * ink.g * ink.g * glow * strength * step(0.5, mine);
	color += leaf * ink.b * rule * (0.8 + sheen + pass_) * worn;
	color += blush * (0.35 + 0.65 * cloud) * (0.6 + 0.4 * smoothstep(0.8, -0.2, way.y));
	ALBEDO = color + (grain(FRAGCOORD.xy) - 0.5) / 340.0; // So that the deep blue has no steps.
}
