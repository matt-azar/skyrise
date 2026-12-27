shader_type spatial;
// One of the seven marks: a cut in the air that is filled with light. It is a little darker around it, so that it
// is also seen before a bright sky.
render_mode unshaded, cull_disabled, blend_premul_alpha, shadows_disabled, fog_disabled, depth_draw_never;

uniform vec3 color : source_color = vec3(1.0, 0.86, 0.56);
uniform float strength = 1.0;
uniform float cut : hint_range(0.0, 1.0) = 1.0; // How much of it has been drawn, from the top.
uniform float bend = 0.0; // No cut is quite straight.

void fragment() {
	float along = (UV.y - 0.12) / 0.76; // 0 at its upper end, 1 at its lower.
	float t = clamp(along, 0.0, 1.0);
	float across = (UV.x - 0.5) * 2.0 - bend * sin(t * PI);
	float past = max(abs(along - 0.5) - 0.5, 0.0) * 3.0;
	float wide = 0.11 * sqrt(sin(PI * clamp(t * 0.94 + 0.03, 0.0, 1.0))) * mix(1.15, 0.8, t);
	float line = smoothstep(wide, wide * 0.25, abs(across)) * step(past, 0.0001);
	float core = smoothstep(wide * 0.5, 0.0, abs(across)) * step(past, 0.0001);
	float away = length(vec2(max(abs(across) - wide, 0.0), past));
	float inside = smoothstep(1.0, 0.7, abs(UV.x * 2.0 - 1.0)) * smoothstep(0.0, 0.1, UV.y) * smoothstep(1.0, 0.9, UV.y);
	float halo = exp(-away * 3.6) * inside;
	float drawn = 1.0 - smoothstep(cut - 0.03, cut + 0.03, along);
	drawn = cut > 0.999 ? 1.0 : cut < 0.001 ? 0.0 : drawn;
	float tip = exp(-pow(abs((along - cut) / 0.09), 2.0)) * step(0.001, cut) * step(cut, 0.999);
	ALBEDO = (color * (line * 1.9 + halo * vec3(0.26, 0.19, 0.12)) + vec3(1.0, 0.95, 0.85) * core * 1.0) * (drawn + tip * 2.0) * strength;
	ALPHA = clamp(sqrt(max(halo, 0.0)) * drawn * 0.8 * min(strength, 1.0), 0.0, 1.0);
}
