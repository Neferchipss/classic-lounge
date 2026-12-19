shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
// Headset browser and phones: no bump picture, no haze
#define LIGHT
#include "res://shaders/tower_baked.gdshaderinc"
