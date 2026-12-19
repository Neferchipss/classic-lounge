shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled, depth_draw_never;
#include "res://shaders/look.gdshaderinc"
#include "res://shaders/surface.gdshaderinc"
// Clear lift and hall glass: nearly nothing straight on, a little sky at a slant.
varying vec3 wpos;
varying vec3 wn;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = MODEL_NORMAL_MATRIX * NORMAL; }
void fragment() {
	vec3 v = normalize(CAMERA_POSITION_WORLD - wpos);
	vec3 n = normalize(wn);
	n *= dot(n, v) < 0.0 ? -1.0 : 1.0;
	float f = 0.04 + 0.96 * pow(1.0 - max(dot(n, v), 0.0), 5.0);
	float y = wpos.y;		// inside the two closed shafts there is no sky to mirror
	float shaft = smoothstep(49.0, 51.5, y) * (1.0 - smoothstep(59.5, 61.5, y)) + smoothstep(110.0, 112.0, y) * (1.0 - smoothstep(113.0, 115.0, y));
	ALBEDO = to_screen(mix(probe(reflect(-v, n), 0.03), vec3(0.030, 0.013, 0.005), 0.85 * shaft));
	ALPHA = clamp(f * 1.15, 0.03, 0.85);
}
