shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
// Plants with leaves cut into fronds, lobes and teeth. See plant_shared.gdshaderinc.
#define CUT
#include "res://game/props/greenhouse/plant_shared.gdshaderinc"
