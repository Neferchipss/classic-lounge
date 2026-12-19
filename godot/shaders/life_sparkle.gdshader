shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
// The sparkle: 20 000 bulbs on the real tower flash at random for five minutes after the hour. Here: thousands of white flashes on the iron, each a few frames long.
// Only lamps the eye can see from the last stop were kept (scripts/sparkle_points.py); each sits 15 cm off its beam.
#include "res://shaders/look.gdshaderinc"
global uniform float sparkle;
global uniform float life_t;
varying vec2 q; varying float on;
void vertex() {
	float seed = COLOR.a;
	float slot = floor(life_t * 9.0 + seed * 37.0);
	float r = fract(sin(slot * 91.7 + seed * 1371.3) * 43758.5);
	on = step(0.78, r) * sparkle;                              // about one bulb in five is lit at any moment
	vec3 to = CAMERA_POSITION_WORLD - VERTEX; float d = length(to); to /= d;
	vec3 side = normalize(cross(to, vec3(0, 1, 0))); vec3 up = cross(side, to);
	float size = max(0.12, d * 0.0030) * on;                    // a few pixels at any distance, with a soft halo
	VERTEX += (side * UV.x + up * UV.y) * size; q = UV;
}
void fragment() {
	float a = max(1.0 - dot(q, q), 0.0);
	ALBEDO = to_screen(vec3(0.95, 0.97, 1.0) * (pow(a, 6.0) * 4.0 + a * a * 0.5) * on);
}
