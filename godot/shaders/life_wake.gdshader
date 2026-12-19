shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
// The white V the boat leaves behind it, fading out; UV.y = 0 at the stern.
#include "res://shaders/look.gdshaderinc"
#include "res://shaders/life.gdshaderinc"
varying float keep; varying vec3 wpos;
void vertex() { vec3 o = (MODEL_MATRIX * vec4(0, 0, -55, 1)).xyz; keep = life_on * life_seen(o + vec3(0, 2, 0)); wpos = (MODEL_MATRIX * vec4(VERTEX, 1)).xyz; POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(mix(CAMERA_POSITION_WORLD, wpos, 0.98), 1.0); }
void fragment() {
	if (life_seen_px(wpos + vec3(0, 0.5, 0)) < 0.5) discard;      // from the last stop: behind a bridge or a quay in the picture
	vec2 q = vec2(UV.x * 2.0 - 1.0, UV.y);
	float spread = 0.12 + q.y * 0.85;
	float arms = exp(-pow((abs(q.x) - spread * 0.9) / (0.05 + q.y * 0.1), 2.0));
	float centre = exp(-pow(q.x / (0.08 + q.y * 0.15), 2.0)) * (1.0 - q.y);
	float n = life_noise(vec2(q.x * 14.0, q.y * 30.0 - life_t * 1.4)) * 0.6 + 0.4;
	float a = (arms * 0.55 + centre * 0.7) * n * (1.0 - smoothstep(0.2, 1.0, q.y)) * smoothstep(0.0, 0.03, q.y) * keep;
	ALBEDO = to_screen(haze(vec3(0.42, 0.40, 0.48), wpos, CAMERA_POSITION_WORLD, 0.0011));
	ALPHA = clamp(a * 0.55, 0.0, 1.0);
}
