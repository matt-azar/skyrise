// The basin's slow swell, shared by the water and what floats in it. Heights in meters.
float swell(vec2 p, float now) {
	return sin(p.x * 0.55 + now * 0.7 + sin(p.y * 0.4)) * 0.014 + sin(p.y * 0.9 - now * 0.5 + p.x * 0.21) * 0.010;
}
