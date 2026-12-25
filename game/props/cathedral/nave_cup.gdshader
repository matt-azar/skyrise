shader_type spatial;
// Little glasses that hold candles. COLOR is the glass, and INSTANCE_CUSTOM.x how brightly
// the flame inside lights it.

varying float lit;
varying float high;

void vertex() {
	lit = INSTANCE_CUSTOM.x;
	high = VERTEX.y / 0.075;
}

void fragment() {
	ALBEDO = COLOR.rgb * 0.5;
	ROUGHNESS = 0.12;
	SPECULAR = 0.6;
	float rim = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	EMISSION = COLOR.rgb * lit * (0.5 + 1.8 * high * high + 0.5 * rim);
}
