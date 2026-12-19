shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
// Headset browser and phones: the light is worked out per corner, one picture per pixel
#define LIGHT
#include "res://shaders/tower_pbr.gdshaderinc"
