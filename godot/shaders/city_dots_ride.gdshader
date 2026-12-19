shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
#include "res://shaders/look.gdshaderinc"
// city_dots.gdshader for the headset's ride and nothing else: every dot is a window onto the ready pictures, so it needs no colour of its own. Same picture, far less work per dot.
uniform float grow = 1.5;
global uniform samplerCube view; global uniform float view_mix;
uniform samplerCube pic_a : filter_linear_mipmap; uniform samplerCube pic_b : filter_linear_mipmap;
uniform vec3 pic_a_at; uniform vec3 pic_b_at; uniform float pic_k = 0.0;
varying flat vec3 here; varying flat float wide;
const mat3 ODT_INV = mat3(vec3(0.643038, 0.059269, 0.005962), vec3(0.311187, 0.931436, 0.063929), vec3(0.045775, 0.009295, 0.930118));
const mat3 RRT_INV = mat3(vec3(1.764741, -0.147028, -0.036337), vec3(-0.675778, 1.160252, -0.162436), vec3(-0.088963, -0.013224, 1.198773));
float fit(float v) { return (v * (v + 0.0245786) - 0.000090537) / (v * (0.983729 * v + 0.432951) + 0.238081); }
vec3 before_aces(vec3 c) {
	vec3 y = clamp(ODT_INV * (c * fit(1.8)), vec3(0.0), vec3(0.97));
	vec3 a = 1.0 - 0.983729 * y; vec3 b = 0.0245786 - 0.432951 * y;
	return max(RRT_INV * ((-b + sqrt(b * b + 4.0 * a * (0.000090537 + 0.238081 * y))) / (2.0 * a)) / 1.8, vec3(0.0));
}
void vertex() {
	vec4 w = MODEL_MATRIX * vec4(VERTEX, 1.0); here = w.xyz;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * w;
	float px_m = VIEWPORT_SIZE.y * 0.5 * abs(PROJECTION_MATRIX[1][1]) / max(POSITION.w, 0.1); // pixels per metre, at the dot
	POINT_SIZE = clamp(exp2(COLOR.a * 12.0 - 6.0) * grow * px_m, 1.0, 160.0);
	wide = POINT_SIZE / px_m;
}
vec3 finished(vec3 w) { return to_screen(before_aces(mix(w / 12.92, pow((w + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), w)))); }
void fragment() {
	vec3 at = here + (INV_VIEW_MATRIX[0].xyz * (POINT_COORD.x - 0.5) - INV_VIEW_MATRIX[1].xyz * (POINT_COORD.y - 0.5)) * wide;
	vec3 w = mix(textureLod(pic_a, at - pic_a_at, 0.0).rgb, textureLod(pic_b, at - pic_b_at, 0.0).rgb, pic_k);
	if (view_mix > 0.0) w = mix(w, textureLod(view, at - CAMERA_POSITION_WORLD, 0.0).rgb, view_mix);
	ALBEDO = finished(w);
}
