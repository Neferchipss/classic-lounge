shader_type spatial;
render_mode unshaded, cull_back, fog_disabled, shadows_disabled, depth_draw_never, blend_premul_alpha;
// The cabin's windows from inside: the lit cabin mirrored in the glass, a few per cent straight on and much more at a slant, put back where its walls,
// lamps and frames really are (probe_box). Before (tower_glass_light) the glass mirrored the sky outside, which only the outer face can.
#include "res://shaders/look.gdshaderinc"
#include "res://shaders/surface.gdshaderinc"
global uniform vec3 cabin_pos;
varying vec3 wpos; varying vec3 wn;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = MODEL_NORMAL_MATRIX * NORMAL; }
void fragment() {
	vec3 v = normalize(CAMERA_POSITION_WORLD - wpos); vec3 n = normalize(wn); n = dot(n, v) < 0.0 ? -n : n;
	float nv = clamp(dot(n, v), 0.0, 1.0);
	float f = 0.04 + 0.96 * pow(1.0 - nv, 5.0);
	vec3 inside = probe_box(wpos, reflect(-v, n), cabin_pos, 0.09);
	inside = inside / (1.0 + 0.6 * inside);      // the ceiling lamps soft and dimmer in the glass, not hard white lines across the sky
	float a = clamp(0.03 + f, 0.0, 0.85);
	ALBEDO = to_screen(inside * f);
	ALPHA = a;
	if (new_look < 0.5) {      // before 18 Dec (tower_glass_light): the sky mirrored, which only the outer face can show
		float g = 1.0 - nv; float g2 = g * g; float old_a = clamp(0.046 + 1.1 * g2 * g2 * g, 0.03, 0.85);
		ALBEDO = to_screen(sky_colour(reflect(-v, n)) * 0.5) * old_a; ALPHA = old_a;
	}
}
