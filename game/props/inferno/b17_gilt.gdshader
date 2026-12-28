shader_type spatial;
// Gold leaf on lead. Where the leaf has come off, on ceilings by the plan and elsewhere by chance, the lead shows.
#include "b17_plan.gdshaderinc"

uniform float whole = 0.0; // 1 leaves all of the leaf, -1 none.

varying vec3 at;
varying vec3 face;
varying float leaf_here;
varying float above;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - vec3(0.0, BASE, 0.0);
	face = mat3(MODEL_MATRIX) * NORMAL;
}

void fragment() {
	vec3 n = normalize(face);
	vec3 a = abs(n);
	vec2 q = a.y > max(a.x, a.z) ? at.xz : a.x > a.z ? at.zy : at.xy;
	vec3 plan = textureLod(peel_map, plan_uv(at.xz), 0.0).rgb;
	vec2 side = textureLod(way_map, plan_uv(at.xz), 0.0).rg * 2.0 - 1.0;
	float wash = plan.g * plan.g * 2.4;
	float ragged = grain2(q * 9.0) * 0.6 + grain2(q * 27.0) * 0.4 - 0.5;
	float gone; // How far inside a bare patch, in meters.
	float high = smoothstep(4.05, 4.2, at.y);
	if (at.y > 4.12) {
		gone = (plan.r - 0.5) * 2.0;
		gone -= at.y < SOFFIT + 0.04 && n.y < -0.5 ? 0.42 : 0.0;
		gone += a.y < 0.5 ? (n.x > 0.5 && at.x > 0.0 ? 0.25 : -0.30) : 0.0;
	} else {
		float cloud = grain_read_3(at * vec3(1.3, 0.9, 1.3) + 5.0) * 0.55 + grain_read_3(at * vec3(3.7, 2.2, 3.7)) * 0.30 + grain_read_3(at * 9.0) * 0.15;
		gone = (cloud - mix(0.70, 0.55, smoothstep(-9.0, 13.0, at.x))) * 0.5;
	}
	gone += ragged * 0.10;
	gone = whole > 0.5 ? -1.0 : whole < -0.5 ? 1.0 : gone;
	float soft = max(fwidth(gone), 0.003);
	float bare = smoothstep(-soft, soft, gone);
	// Squares of leaf, each a little different, lapped at their edges.
	vec2 cell = q / LEAF + vec2(grain2(floor(q.yy / LEAF) * 3.7) * 0.7, 0.0);
	float own = textureLod(finale_grain, (floor(cell) + 0.5) / GRAIN_DOTS, 0.0).r;
	vec2 rim = abs(fract(cell) - 0.5);
	float near_ = 1.0 - smoothstep(0.10, 0.45, max(fwidth(cell.x), fwidth(cell.y)));
	float lap = smoothstep(0.455, 0.49, max(rim.x, rim.y)) * near_;
	vec3 gold = GOLD * (0.84 + 0.30 * mix(0.5, own, near_)) * (1.0 + 0.16 * lap);
	gold = mix(gold, vec3(0.42, 0.20, 0.13), 0.55 * smoothstep(0.80, 0.97, grain2(q * 21.0)) * near_); // Red clay through worn leaf.
	float stain = grain2(q * vec2(5.0, 1.1)) * 0.5 + grain2(q * 2.3 + 9.0) * 0.5;
	vec3 lead = LEAD * (0.62 + 0.75 * stain);
	lead *= 1.0 - 0.6 * smoothstep(0.045, 0.0, gone); // The leaf still throws a shadow.
	gold *= 1.0 + 0.55 * smoothstep(-0.022, -0.004, gone);
	vec3 paint = mix(gold, lead, bare);
	// Light of the coves, from below and from the side.
	vec3 from = vec3(side.x, -sqrt(max(1.0 - dot(side, side), 0.05)), side.y);
	vec3 way = normalize((INV_VIEW_MATRIX * vec4(-VIEW, 0.0)).xyz);
	float lit = max(dot(n, from), 0.0) * 0.88 + 0.12;
	float gleam = pow(max(dot(reflect(way, n), from), 0.0), 9.0) * (0.55 + 0.9 * own);
	wash *= high * (at.y > 4.6 && n.y < -0.5 ? 0.62 : 1.0); // The beams shade what is deep between them.
	if (whole > 0.5) { // The edge of the shaft is lit from under it.
		wash = 0.85 - 0.35 * smoothstep(3.9, 4.7, at.y);
		from = normalize(vec3(n.x * 0.5, -0.8, n.z * 0.5));
		lit = max(dot(n, from), 0.0) * 0.88 + 0.12;
		gleam = pow(max(dot(reflect(way, n), from), 0.0), 6.0);
	}
	// Gold is dark where it mirrors the dark and bright where it mirrors the coves and what they light.
	vec3 seen = reflect(way, n);
	vec2 aim = at.xz + seen.xz * (seen.y > 0.05 ? min((4.4 - min(at.y, 4.3)) / seen.y, 9.0) : 3.0);
	aim.y = abs(aim.x) < 8.0 ? max(aim.y, 1.7) : aim.y;
	float over = textureLod(peel_map, plan_uv(aim), 2.0).g;
	float room = over * over * 1.5 * smoothstep(-0.15, 0.75, seen.y) + 0.10 * smoothstep(0.0, -0.8, seen.y);
	room *= 0.45 + 1.1 * grain_read_3(vec3(q * vec2(2.2, 0.8), own * 0.6));
	vec3 rich = mix(gold * (DEEP / GOLD) * 1.6, gold, clamp(lit * 0.55 + gleam, 0.0, 1.0));
	ALBEDO = mix(gold * vec3(0.52, 0.47, 0.38), lead, bare);
	METALLIC = 0.0;
	ROUGHNESS = mix(0.34 + 0.16 * own, 0.66, bare);
	SPECULAR = 0.5;
	EMISSION = wash * mix(rich * COVE * (lit * 0.27 + gleam * 0.75), lead * COLD * (lit * 0.42 + gleam * 0.10), bare) + gold * COVE * room * 0.30 * (1.0 - bare);
	leaf_here = 1.0 - bare;
	above = at.y;
	vec2 bump = vec2(grain2(q * 60.0) - 0.5, grain2(q * 60.0 + 31.0) - 0.5) * 0.10 * near_;
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(vec3(bump.x, bump.y, bump.x) * (1.0 - a), 0.0)).xyz);
}

void light() {
	float mine = own_lamp(above, (INV_VIEW_MATRIX * vec4(LIGHT, 0.0)).xyz, ATTENUATION) * max(dot(NORMAL, LIGHT), 0.0) * ATTENUATION;
	float shine = pow(max(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0), mix(60.0, 12.0, ROUGHNESS));
	DIFFUSE_LIGHT += LIGHT_COLOR * mine / PI;
	SPECULAR_LIGHT += LIGHT_COLOR * mine * shine * mix(vec3(0.03), vec3(0.95, 0.78, 0.42) * 0.8, leaf_here);
}
