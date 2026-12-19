shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
// The ground close to the guest, fading into the 360 degree picture.
#define LIGHT
#define PATCH
#include "res://shaders/centre_ground.gdshaderinc"
