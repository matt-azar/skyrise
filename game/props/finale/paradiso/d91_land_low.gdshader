shader_type spatial;
// The same stone for Low. All its light is worked out in the shader, so the card need not look for lamps as well.
render_mode unshaded;
#define LOW
#include "d91_land.gdshaderinc"
