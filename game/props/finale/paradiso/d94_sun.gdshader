shader_type spatial;
// The sun of canto 23 over the garden of lights, as a painter in gold leaf would make it: a disc too
// bright to look into, with straight rays and waving ones that turn slowly.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform vec3 color : source_color = vec3(1.0, 0.78, 0.40);
uniform float energy = 1.0;

void vertex() {
	vec3 at = MODEL_MATRIX[3].xyz;
	float size = length(MODEL_MATRIX[0].xyz);
	VERTEX = at + (INV_VIEW_MATRIX[0].xyz * VERTEX.x + INV_VIEW_MATRIX[1].xyz * VERTEX.y) * size;
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(VERTEX, 1.0));
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x) / TAU + TIME * 0.0015;
	float w = fwidth(r) * 1.2;
	float s = a * 32.0;
	float odd = mod(floor(s), 2.0);
	float bend = odd * sin((r - 0.16) * 44.0) * 0.16;
	float off = abs(fract(s) - 0.5 + bend) * TAU / 32.0 * r;
	float reach = odd > 0.5 ? 0.62 : 0.86;
	float thick = 0.020 * smoothstep(reach, 0.17, r);
	float ray = smoothstep(thick + w, thick - w, off) * step(0.185, r) * step(r, reach);
	float core = smoothstep(0.150 + w, 0.150 - w, r);
	float hoop = smoothstep(w * 1.5, 0.0, abs(r - 0.170));
	float halo = exp(-r * 5.0) * 0.6;
	float ends = smoothstep(1.0, 0.35, r);
	ALBEDO = (color * (ray * 0.60 * smoothstep(1.0, 0.2, r) + hoop * 0.7 + halo) + vec3(1.0, 0.86, 0.52) * core * 4.0) * ends * energy;
}
