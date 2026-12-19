shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;
#include "res://shaders/look.gdshaderinc"
varying vec3 wpos; varying vec3 col;
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 n = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float r = fract(sin(float(INSTANCE_ID) * 12.99) * 43758.5);
	col = sunlit(mix(vec3(0.09, 0.15, 0.07), vec3(0.17, 0.19, 0.08), r), n) * (0.65 + 0.5 * UV.y * -1.0 + 0.5);
}
void fragment() { ALBEDO = to_screen(haze(col, wpos, CAMERA_POSITION_WORLD, 0.0002)); }
