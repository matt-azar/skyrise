shader_type spatial;
// Three ropes along one side of the ring. They bow out where the player leans
// on them, and sink where the player climbs through.

uniform float half_length = 2.1;
instance uniform vec2 lean = vec2(0.0); // Where along the side, and how far out.
instance uniform vec2 way_in = vec2(0.0, 0.0); // Where, and how open.

varying vec3 tint;

void vertex() {
	float along = clamp(lean.x, -half_length + 0.2, half_length - 0.2);
	float pull = VERTEX.x < along ? (VERTEX.x + half_length) / (along + half_length) : (half_length - VERTEX.x) / (half_length - along);
	pull = pull * pull * (1.6 - 0.6 * pull);
	VERTEX.z += lean.y * pull;
	VERTEX.y -= abs(lean.y) * pull * 0.12;
	float gap = (VERTEX.x - way_in.x) / 0.62;
	VERTEX.y *= mix(1.0, 0.16, exp(-gap * gap * gap * gap) * way_in.y);
	tint = COLOR.rgb;
}

void fragment() {
	ALBEDO = tint;
	ROUGHNESS = 0.45;
	SPECULAR = 0.4;
}
