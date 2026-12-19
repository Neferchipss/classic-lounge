shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
#include "res://shaders/look.gdshaderinc"
varying vec3 wpos;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 v = normalize(CAMERA_POSITION_WORLD - wpos);
	vec3 a = mix(vec3(0.24, 0.26, 0.31), vec3(0.36, 0.35, 0.37), COLOR.r);
	ALBEDO = to_screen(haze(sunlit(a, face_normal(wpos, v)), wpos, CAMERA_POSITION_WORLD, 0.0002));
}
