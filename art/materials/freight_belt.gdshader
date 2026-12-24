shader_type spatial;
render_mode cull_disabled;
// A rubber belt that runs along UV.y (meters). `moved` is set by FreightBelts.

uniform float moved = 0.0;

float grain(vec2 at) {
	return fract(sin(dot(floor(at), vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	float along = UV.y - moved;
	float rib = smoothstep(0.42, 0.5, abs(fract(along * 12.0) - 0.5));
	float seam = 1.0 - smoothstep(0.0, 0.025, abs(fract(along / 6.0) - 0.5) * 6.0);
	float dust = grain(vec2(UV.x * 40.0, along * 60.0)) * 0.012 + grain(vec2(UV.x * 5.0, along * 3.0)) * 0.012;
	float worn = smoothstep(0.5, 0.1, abs(UV.x - 0.5)) * 0.018;
	ALBEDO = vec3(0.035 + worn + dust) + vec3(0.02, 0.018, 0.015) * rib + vec3(0.12, 0.11, 0.09) * seam;
	ROUGHNESS = 0.75;
	SPECULAR = 0.3;
}
