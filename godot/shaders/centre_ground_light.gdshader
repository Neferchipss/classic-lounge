shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
// Headset browser and phones: close-up pictures only near the guest
#define LIGHT
#include "res://shaders/centre_ground.gdshaderinc"
