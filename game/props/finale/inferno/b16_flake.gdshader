shader_type spatial;
// "Dilated flakes of fire, as of the snow on Alp without a wind." Each instance is one of the flakes over one cell of
// b16_fire.gdshaderinc. It turns slowly on its way down, and where it lands the sand takes over.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, world_vertex_coords;
#include "b16_fire.gdshaderinc"

uniform float haze = 0.011;

varying float strength;
varying float seed;
varying float turn;

void vertex() {
	vec2 cell = INSTANCE_CUSTOM.xy;
	float t = TIME / PERIOD + f_hash(cell * 1.7 + 3.0);
	float n = floor((t - INSTANCE_CUSTOM.z) / FLAKES) + 1.0;
	n = INSTANCE_CUSTOM.z + FLAKES * n; // The landing this one is on its way to.
	float left = (n - t) * PERIOD;
	vec3 spot = landing(cell, n);
	seed = f_hash(cell + n * 3.3);
	float r = distance(spot.xy, vec2(0.0, MIDDLE));
	float whole = FLAKES * PERIOD;
	float up = left * 1.15;
	float y = ground_at(spot.xy) + up;
	strength = smoothstep(whole, whole * (0.45 + 0.4 * seed), left) * smoothstep(99.0, 96.0, r);
	if (r < ABYSS) { // Into the abyss, and out on the way.
		y = base - 34.0 + left * 2.4;
		strength = smoothstep(whole, whole * 0.86, left) * smoothstep(0.0, 6.0, left);
	} else {
		strength *= mix(1.0, smoothstep(2.6, 4.2, up), over_dike(spot.xy));
	}
	float sway = min(left * 0.28, 0.7);
	vec3 middle = vec3(spot.x + sin(left * 0.55 + seed * 40.0) * sway, y + 0.1, spot.y + cos(left * 0.43 + seed * 70.0) * sway);
	float far = distance(CAMERA_POSITION_WORLD, middle);
	float size = 0.30 * spot.z * max(1.0, far * 0.010);
	strength *= smoothstep(0.5, 1.8, far) * exp(-far * haze) * (0.85 + 0.3 * sin(TIME * 3.0 + seed * 50.0));
	turn = seed * 6.283 + left * (seed - 0.5) * 1.6;
	vec2 q = (UV - 0.5) * 2.0 * size * 3.4;
	VERTEX = middle + INV_VIEW_MATRIX[0].xyz * q.x - INV_VIEW_MATRIX[1].xyz * q.y;
	if (strength < 0.004) {
		VERTEX = vec3(0.0, -9999.0, 0.0);
	}
}

void fragment() {
	vec2 p = (UV - 0.5) * 6.8;
	float far = length(p);
	float halo = exp(-far * far * 0.85) * 0.16 * smoothstep(3.4, 2.4, far);
	// Blown thin at the edges, curled, brightest at one side.
	float c = cos(turn);
	float s = sin(turn);
	vec2 q = mat2(vec2(c, s), vec2(-s, c)) * p;
	q.x *= 1.25 + 0.75 * sin(turn * 1.7 + 1.0); // Seen edge on, and flat again.
	q.y += 0.28 * q.x * q.x - 0.1;
	float ragged = (f_cloud(q * 2.3 + seed * 91.0 + TIME * 0.35) - 0.5) * 0.75 + (f_cloud(q * 6.0 - TIME * 0.8 + seed * 37.0) - 0.5) * 0.36;
	float body = 1.0 - length(q * vec2(1.0, 0.85)) + ragged;
	float leaf = smoothstep(0.0, 0.28, body);
	float hot = smoothstep(0.25, 1.0, body + 0.25 * q.y);
	// A thread of flame above it.
	float wisp = exp(-p.x * p.x * 26.0) * smoothstep(0.1, -0.7, p.y + 0.4) * smoothstep(-2.2, -0.7, p.y) * f_cloud(vec2(p.x * 3.0 + seed * 9.0, p.y * 2.2 + TIME * 1.6));
	vec3 color = mix(vec3(1.0, 0.20, 0.02), vec3(1.0, 0.66, 0.24), hot) * leaf * mix(1.3, 4.6, hot);
	color += FIRE * (halo * 2.2 + wisp * 0.55);
	ALBEDO = color * strength;
}
