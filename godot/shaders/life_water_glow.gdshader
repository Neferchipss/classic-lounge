shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
// The saloon lights of the boat, broken up by small waves on the water around it.
#include "res://shaders/look.gdshaderinc"
#include "res://shaders/life.gdshaderinc"
varying float keep; varying vec3 wpos;
void vertex() { vec3 o = (MODEL_MATRIX * vec4(0, 0, 0, 1)).xyz; keep = life_on * life_seen(o + vec3(0, 2, 0)); wpos = (MODEL_MATRIX * vec4(VERTEX, 1)).xyz; POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(mix(CAMERA_POSITION_WORLD, wpos, 0.98), 1.0); }
void fragment() {
	if (life_seen_px(wpos + vec3(0, 0.5, 0)) < 0.5) discard;      // from the last stop: behind a bridge or a quay in the picture
	vec2 q = UV * 2.0 - 1.0;
	float body = exp(-pow(q.x * 1.6, 2.0) - pow(q.y * 1.1, 4.0));
	float hull = 1.0 - exp(-pow(q.x * 2.6, 6.0));                     // nothing under the boat itself
	float rip = smoothstep(0.45, 0.85, life_noise(vec2(wpos.x * 0.7, wpos.z * 2.2 + life_t * 0.9)));
	ALBEDO = to_screen(vec3(1.0, 0.62, 0.30) * body * hull * rip * 0.35 * keep);
}
