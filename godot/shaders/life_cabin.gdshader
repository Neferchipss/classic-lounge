shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
// The other lift going down the west leg: painted iron in the dusk, glass lit warm from inside. person = 1: the dark shapes of the people in it.
#include "res://shaders/look.gdshaderinc"
uniform float glass = 0.0;
uniform float person = 0.0;
uniform vec3 paint : source_color = vec3(0.30, 0.20, 0.14);
varying vec3 wpos;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1)).xyz; }
void fragment() {
	vec3 n = mat3(INV_VIEW_MATRIX) * normalize(NORMAL);
	vec3 c = sunlit(as_light(paint) * 0.6, n) + as_light(paint) * vec3(1.0, 0.6, 0.3) * 0.18;     // lamps on the tower
	if (glass > 0.5) c = mix(vec3(1.0, 0.74, 0.46) * 0.6, sky_colour(reflect(normalize(wpos - CAMERA_POSITION_WORLD), n)) * 0.6, 0.35);
	if (person > 0.5) c = vec3(0.025, 0.02, 0.02);
	ALBEDO = to_screen(haze(c, wpos, CAMERA_POSITION_WORLD, 0.0011));
}
