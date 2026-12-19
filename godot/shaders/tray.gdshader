shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, depth_draw_always;
#include "res://shaders/close_up.gdshaderinc"
// The toast tray: polished dark wood, thin brass edge, soft contact shadows under the glasses.
uniform float there = 1.0;				// 0 = gone, 1 = solid
uniform float shade = 1.0;				// contact shadows, only while the glasses stand on it
varying vec3 p;
varying vec3 wpos;
varying vec3 wn;
void vertex() {
	p = VERTEX;
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}
float rnd(vec2 q) { return fract(sin(dot(q, vec2(127.1, 311.7))) * 43758.5453); }
float soft(vec2 q) { vec2 i = floor(q), f = fract(q); f = f * f * (3.0 - 2.0 * f); return mix(mix(rnd(i), rnd(i + vec2(1, 0)), f.x), mix(rnd(i + vec2(0, 1)), rnd(i + vec2(1, 1)), f.x), f.y); }
void fragment() {
	vec3 n = normalize(wn), v = normalize(CAMERA_POSITION_WORLD - wpos);
	float nv = max(dot(n, v), 0.001), r = length(p.xz);
	float bend = soft(p.xz * vec2(3.0, 9.0)) * 0.05;
	float rings = 0.5 + 0.5 * sin((p.z + bend) * 190.0 + soft(p.xz * vec2(6.0, 40.0)) * 5.0);
	float pores = soft(p.xz * vec2(30.0, 620.0));
	vec3 wood = mix(vec3(0.050, 0.020, 0.009), vec3(0.135, 0.058, 0.024), rings * 0.65 + pores * 0.35);
	float metal = max(smoothstep(0.2465, 0.2475, r), 1.0 - step(0.5, n.y));
	float k = 1.0;
	for (int i = 0; i < 2; i++) { float d = length(p.xz - vec2(i == 0 ? -0.15 : 0.15, 0.0)); k *= 1.0 - 0.55 * shade * smoothstep(0.075, 0.030, d); }
	vec3 room = probe(n, 1.0) + vec3(1.0, 0.45, 0.12) * toast_glow * 0.10;
	float f = 0.04 + 0.96 * pow(1.0 - nv, 5.0);
	vec3 c = wood * room * 1.5 * k + min(probe(reflect(-v, n), 0.45), vec3(1.2)) * f * 0.45 * mix(k, 1.0, 0.4);
	c = mix(c, min(probe(reflect(-v, n), 0.5), vec3(0.9)) * vec3(0.46, 0.29, 0.12), metal);
	ALBEDO = to_screen(c);
	ALPHA = there;
}
