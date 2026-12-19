shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
#include "res://shaders/cabin.gdshaderinc"
void fragment() {
	float s;
	ALBEDO = to_screen(cabin_light(CAMERA_POSITION_WORLD, s));
	ALPHA = clamp(colour.a + s, 0.0, 1.0);
}
