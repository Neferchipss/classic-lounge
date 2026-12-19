shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
// Headset and phones: the city from above, soft, under the dots. A gap between dots shows this instead of black (picture: scripts/headset_dots.py).
#include "res://shaders/look.gdshaderinc"
#include "res://shaders/photo.gdshaderinc"
#include "res://shaders/view.gdshaderinc"
uniform sampler2D city : filter_linear, repeat_disable;
uniform samplerCube pic_a : filter_linear_mipmap; uniform samplerCube pic_b : filter_linear_mipmap; uniform vec3 pic_a_at; uniform vec3 pic_b_at; uniform float pic_k = 0.0; uniform float pics = 0.0; // as in city_dots.gdshader
varying vec3 wpos;
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	POSITION = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec4 last = PROJECTION_MATRIX * vec4(0.0, 0.0, -21000.0, 1.0); POSITION.z = last.z / last.w * POSITION.w; // always the last thing before the sky, however far away
}
void fragment() {
	vec3 cam = CAMERA_POSITION_WORLD;
	vec2 p = mix(cam, wpos, clamp(cam.y / max(cam.y - wpos.y, 0.1), 0.0, 1.0)).xz; // where this line of sight meets the streets
	float r = max(length(p), 0.1);
	vec3 o = photo_out(textureLod(city, p / r * sqrt(min(r / 20000.0, 1.0)) * 0.5 + 0.5, 0.0).rgb, vec3(p.x, 0.0, p.y));
	if (pics > 0.5) {
		vec3 at = vec3(p.x, 0.0, p.y);
		o = photo_back(mix(textureLod(pic_a, at - pic_a_at, 1.0).rgb, textureLod(pic_b, at - pic_b_at, 1.0).rgb, pic_k));
	}
	if (view_mix > 0.0) o = mix(o, photo_back(view_at(wpos - cam)), view_mix);
	ALBEDO = o;
}
