shader_type spatial;
render_mode unshaded, cull_back, fog_disabled, shadows_disabled, depth_draw_never;
// Headset browser and phones: clear glass, one layer per pane, the mirrored sky worked out per corner.
#include "res://shaders/look.gdshaderinc"
varying vec3 to; varying vec3 wn; varying vec3 sky;
void vertex() {
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; to = CAMERA_POSITION_WORLD - p; wn = MODEL_NORMAL_MATRIX * NORMAL;
	float shaft = smoothstep(49.0, 51.5, p.y) * (1.0 - smoothstep(59.5, 61.5, p.y)) + smoothstep(110.0, 112.0, p.y) * (1.0 - smoothstep(113.0, 115.0, p.y)); // inside the two closed shafts there is no sky to mirror
	sky = to_screen(mix(sky_colour(reflect(-normalize(to), normalize(wn))) * 0.5, vec3(0.030, 0.013, 0.005), 0.85 * shaft));
}
void fragment() {
	float g = 1.0 - clamp(abs(dot(normalize(to), normalize(wn))), 0.0, 1.0); float g2 = g * g;
	ALBEDO = sky; ALPHA = clamp(0.046 + 1.1 * g2 * g2 * g, 0.03, 0.85);
}
