shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;
#include "res://shaders/cabin.gdshaderinc"
void fragment() {
	float s;
	ALBEDO = to_screen(cabin_light(CAMERA_POSITION_WORLD, s));
}
