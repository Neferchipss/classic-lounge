shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;
#include "res://shaders/look.gdshaderinc"
// The filmed liquid on black: black lets the room through, the liquid covers it.
uniform sampler2DArray film : filter_linear, repeat_disable;
uniform float frame = 0.0;		// between two pictures: both, mixed, so 24 pictures a second look smooth at 72
uniform float rising = 1.0;		// 1 = still coming out of the glasses: the lower edge is hidden behind the rims, so it stays hard
uniform float open = 0.0;		// 1 = burst: soft all round
uniform float fade = 0.0;		// 1 = the last drops are gone
void fragment() {
	vec3 c = mix(texture(film, vec3(UV, floor(frame))).rgb, texture(film, vec3(UV, floor(frame) + 1.0)).rgb, fract(frame));
	float m = max(c.r, max(c.g, c.b)); m = max(m, (c.r - max(c.g, c.b) - 0.03) * 3.8);		// the dark heart of the ruby drop is liquid too
	vec2 e = min(UV, 1.0 - UV), q = (UV - 0.5) * 2.0;
	// No straight fades at the edges of the film (the client saw a gradient band): towards the edge the liquid has to be thicker and thicker to show,
	// so it thins out by its own shape, sheets first, then drops, broken up a little, and nothing reaches the frame.
	float bottom = mix(0.22, 0.04, rising);                       // while rising, the lower edge is behind the rims anyway
	float edge = min(min(e.x / 0.24, UV.y / 0.34), (1.0 - UV.y) / bottom);
	edge = min(edge, mix(9.0, (1.0 - length(q * vec2(0.88, 1.0))) / 0.34, open));
	float near = 1.0 - smoothstep(0.0, 1.0, edge);                // 1 at the frame, 0 well inside
	float grain = fract(sin(dot(floor(UV * 180.0), vec2(12.9898, 78.233))) * 43758.5453) * 0.08;
	float lo = 0.03 + fade * 0.5 + near * (1.05 + grain), hi = 0.09 + fade * 0.6 + near * (1.12 + grain);
	float there = smoothstep(lo, hi, m) * step(0.004, min(e.x, min(UV.y, 1.0 - UV.y)));
	float cover = 0.96 * (1.0 - exp(-m * 4.5));
	vec3 l = mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c));
	l = max(mix(vec3(dot(l, vec3(0.3, 0.6, 0.1))), l, 1.0 + 0.35 * open), vec3(0.0));		// the thin sheets of the burst keep the colour of the drinks
	ALBEDO = to_screen(l * 1.1) * there;
	ALPHA = there * cover;
}
