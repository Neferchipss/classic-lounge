shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
// Headset browser and phones: the colour is worked out per corner
#define LIGHT
#include "res://shaders/centre_tree.gdshaderinc"
