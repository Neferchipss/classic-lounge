shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
#include "res://shaders/look.gdshaderinc"
varying vec3 wpos;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
uniform vec3 iron : source_color = vec3(0.50, 0.33, 0.22);
uniform float lamps = 1.0; // the tower's own gold lighting, 0 = off
uniform float keep_colour = 0.35; // how much of the model's own colour survives
void fragment() {
	vec3 v = normalize(CAMERA_POSITION_WORLD - wpos);
	float lum = dot(COLOR.rgb, vec3(0.3, 0.6, 0.1));
	vec3 a = mix(iron * (0.45 + 0.9 * lum), COLOR.rgb, keep_colour);
	vec3 n = face_normal(wpos, v);
	float up = max(dot(n, normalize(vec3(-wpos.x * 0.02, -0.8, -wpos.z * 0.02))), 0.0); // lamps sit inside, shining up and out
	float pool = 0.65 + 0.35 * sin(wpos.y * 0.42) * sin(wpos.x * 0.21 + wpos.z * 0.17);
	vec3 gold = vec3(1.0, 0.40, 0.045) * (0.16 + 0.75 * up) * pool * (0.5 + 0.8 * lum) * lamps;
	ALBEDO = to_screen(haze(sunlit(a, n) * 0.6 + gold, wpos, CAMERA_POSITION_WORLD, 0.00012));
}
