// Soft noise read from a picture instead of worked out from chance at every corner, which is much of the time a small
// card takes for these levels. Used where finale_detail is below 1: Medium and Low.
// tools/finale/grain.py draws the picture.
#ifndef FINALE_GRAIN
#define FINALE_GRAIN
#include "finale_detail.gdshaderinc"

global uniform sampler2D finale_grain : filter_linear, repeat_enable;

const float GRAIN_DOTS = 256.0;

bool grain_is_read() {
	return finale_detail < 0.75;
}

float grain_read(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p - i;
	f = f * f * (3.0 - 2.0 * f);
	return textureLod(finale_grain, (i + f + 0.5) / GRAIN_DOTS, 0.0).r;
}

float grain_read_3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = p - i;
	f = f * f * (3.0 - 2.0 * f);
	vec2 grain_two = textureLod(finale_grain, (i.xy + vec2(37.0, 17.0) * i.z + f.xy + 0.5) / GRAIN_DOTS, 0.0).rg;
	return mix(grain_two.r, grain_two.g, f.z);
}
#endif
