varying flat vec3 gas;
varying flat float lit;

void vertex() {
	gas = pow(COLOR.rgb, vec3(2.2));
	lit = neon_lit(UV.x, UV.y);
}
