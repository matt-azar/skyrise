shader_type spatial;
render_mode cull_disabled;
// Gilding that has come away in sheets: gold on its face, gray on its back. It stirs where it hangs. The points' red says
// how freely, blue which side the gold is on.
#include "b17_plan.gdshaderinc"

varying vec3 at;
varying float own;

void vertex() {
	vec3 place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	own = COLOR.g;
	float t = TIME * 0.55 + own * 40.0;
	float free = COLOR.r * COLOR.r;
	VERTEX += vec3(sin(t), 0.0, cos(t * 0.83 + 1.3)) * free * 0.07 + NORMAL * free * 0.02 * sin(t * 2.7 + place.y * 5.0);
	at = place - vec3(0.0, BASE, 0.0);
}

void fragment() {
	bool gold_side = FRONT_FACING;
	vec2 q = UV;
	vec2 rim = abs(fract(q / LEAF) - 0.5);
	float cell = textureLod(finale_grain, (floor(q / LEAF) + own * 60.0 + 0.5) / GRAIN_DOTS, 0.0).r;
	vec3 gold = GOLD * (0.78 + 0.4 * cell) * (1.0 + 0.2 * smoothstep(0.45, 0.49, max(rim.x, rim.y)));
	vec3 paint = gold_side ? gold : vec3(0.30, 0.315, 0.33) * (0.7 + 0.5 * grain2(q * 14.0));
	float wash = textureLod(peel_map, plan_uv(at.xz), 0.0).g;
	wash = wash * wash * 2.4 * smoothstep(1.2, 4.0, at.y);
	float crease = grain2(q * 26.0) - 0.5;
	NORMAL = normalize((gold_side ? NORMAL : NORMAL) + vec3(crease, grain2(q * 26.0 + 40.0) - 0.5, 0.0) * 0.35);
	ALBEDO = paint * (gold_side ? 0.6 : 0.8);
	METALLIC = 0.0;
	ROUGHNESS = gold_side ? 0.32 : 0.6;
	float slant = abs(NORMAL.y) * 0.6 + 0.4;
	EMISSION = paint * (gold_side ? COVE : COLD) * wash * slant * 0.55;
}

void light() {
	float mine = own_lamp(at.y, (INV_VIEW_MATRIX * vec4(LIGHT, 0.0)).xyz, ATTENUATION) * max(dot(NORMAL, LIGHT), 0.0) * ATTENUATION;
	float shine = pow(max(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0), 24.0);
	DIFFUSE_LIGHT += LIGHT_COLOR * mine / PI;
	SPECULAR_LIGHT += LIGHT_COLOR * mine * shine * (ROUGHNESS < 0.5 ? vec3(0.9, 0.72, 0.38) : vec3(0.05));
}
