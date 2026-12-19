shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
#include "res://shaders/look.gdshaderinc"
varying vec3 wpos;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 v = normalize(CAMERA_POSITION_WORLD - wpos);
	vec2 f = fract(UV);
	vec2 w = fwidth(UV);
	float blur = clamp(max(w.x, w.y) * 1.4, 0.0, 1.0); // windows melt into a flat tone before they can shimmer
	float win = (1.0 - smoothstep(0.23 - w.x, 0.23 + w.x, abs(f.x - 0.5))) * (1.0 - smoothstep(0.34 - w.y, 0.34 + w.y, abs(f.y - 0.5)));
	win = mix(win, 0.31, blur) * step(0.0, UV.y) * step(0.001, UV.x);
	float r = fract(sin(dot(vec3(floor(UV), floor(COLOR.r * 255.0)), vec3(12.99, 78.23, 37.7))) * 43758.5453);
	float lit = mix(step(0.68, r), 0.32, blur) * win;
	vec3 a = mix(vec3(0.50, 0.42, 0.32), vec3(0.70, 0.62, 0.50), COLOR.r);
	vec3 c = sunlit(mix(a, vec3(0.05, 0.05, 0.07), win * 0.85), face_normal(wpos, v)) + vec3(1.0, 0.52, 0.18) * lit * 0.8 + a * vec3(0.30, 0.14, 0.04) * exp(-max(wpos.y, 0.0) * 0.12); // street lamps warm the lower floors
	c *= 0.42; // sits between the darker city dots
	ALBEDO = to_screen(haze(c, wpos, CAMERA_POSITION_WORLD, 0.0002));
}
