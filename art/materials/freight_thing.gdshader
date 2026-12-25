shader_type spatial;
render_mode cull_disabled;
// Things built by FreightMesh. Vertex color is paint and CUSTOM0 the soft shadow
// in folds. UV.x is metal plus twice the number of a surface in cloths.webp,
// UV.y roughness, and UV2 the place on that surface.

uniform sampler2DArray cloths : source_color, repeat_enable, filter_linear_mipmap_anisotropic;

varying flat float layer;
varying flat float metal;
varying float shade;

void vertex() {
	layer = floor((UV.x + 0.5) / 2.0);
	metal = UV.x - layer * 2.0;
	shade = CUSTOM0.r;
}

void fragment() {
	vec3 cloth = texture(cloths, vec3(UV2, layer)).rgb;
	ALBEDO = COLOR.rgb * cloth * shade;
	METALLIC = metal;
	ROUGHNESS = clamp(UV.y + (0.75 - cloth.g) * 0.25 * step(0.5, layer), 0.05, 1.0);
	SPECULAR = 0.4;
}
