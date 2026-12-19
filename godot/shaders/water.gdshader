shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
#include "res://shaders/look.gdshaderinc"
varying vec3 wpos;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 v = normalize(CAMERA_POSITION_WORLD - wpos);
	float l = length(CAMERA_POSITION_WORLD - wpos);
	vec2 p = wpos.xz; float t = TIME * 0.6;
	float fade = 1.0 / (1.0 + l * 0.004);
	vec3 n = normalize(vec3((sin(p.x * 0.31 + p.y * 0.17 + t) + sin(p.x * 0.83 - p.y * 0.61 - t * 1.4)) * 0.05 * fade, 1.0, (sin(p.y * 0.37 - p.x * 0.11 + t * 1.1) + sin(p.y * 0.91 + p.x * 0.47 + t * 1.7)) * 0.05 * fade));
	vec3 r = reflect(-v, n); r.y = abs(r.y) + 0.02;
	float f = 0.06 + 0.94 * pow(1.0 - max(dot(v, n), 0.0), 4.0);
	ALBEDO = to_screen(haze(mix(vec3(0.07, 0.07, 0.09), sky_colour(normalize(r)), f) * vec3(0.30, 0.36, 0.34), wpos, CAMERA_POSITION_WORLD, 0.0002));
}
