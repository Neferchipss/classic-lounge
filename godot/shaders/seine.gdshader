shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled, depth_draw_never;
#include "res://shaders/look.gdshaderinc"
#include "res://shaders/photo.gdshaderinc"
#include "res://shaders/life.gdshaderinc"
// The Seine as a moving water surface (data/river.json, scripts/life.gd). Not shaders/water.gdshader, which is the stand-in city water. What it mirrors is the river of the 360 picture itself (quays, lamps, sunset where Paris
// really puts them), broken up by moving waves; on top: the glow of the sunset caught by the wave faces, and the faces turned to and from the eye.
global uniform float new_look;
global uniform samplerCube view : filter_linear_mipmap; global uniform float view_mix;
uniform samplerCube pic_a : filter_linear_mipmap; uniform samplerCube pic_b : filter_linear_mipmap;
uniform vec3 pic_a_at; uniform vec3 pic_b_at; uniform float pic_k = 0.0;
uniform sampler2D far_a : filter_nearest, repeat_disable;
varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(mix(CAMERA_POSITION_WORLD, wpos, 0.985), 1.0);      // a little nearer: the rough city surface along the river never cuts it
}

// log2 of the distance the picture taken at `eye` shows in this direction
float far_of(sampler2D far, vec3 eye, vec3 dir) {
	float el = degrees(asin(clamp(dir.y, -1.0, 1.0)));
	int c = int(round((atan(dir.x, -dir.z) / TAU + 0.5) * float(LIFE_COLS))) % LIFE_COLS; int r = clamp(int(round(life_row(el))), 0, LIFE_ROWS - 1);
	return texelFetch(far, ivec2(c, r), 0).r;
}
// 1 = the picture shows water here, 0 = a bridge, a quay, a boat in the picture is in front of it
float open_water(sampler2D far, vec3 eye, vec3 p) {
	vec3 v = p - eye; float d = length(v); vec3 dir = v / d;
	float f = far_of(far, eye, dir); vec3 q = eye + dir * exp2(f);
	return (q.y > -4.5 && log2(d) > f + 0.01) ? 0.0 : 1.0;
}
vec3 picture(vec3 q) {
	if (view_mix > 0.5) return texture(view, q - life_eye).rgb;
	return mix(texture(pic_a, q - pic_a_at).rgb, texture(pic_b, q - pic_b_at).rgb, pic_k);
}
// wave height field: long slow swell, wind ripples, small chop; the fine ones fade with distance so they never shimmer
float wave(vec2 p, float t, float fine, float mid) {
	float h = 0.0;
	h += sin(dot(p, vec2(0.21, 0.07)) + t * 0.9) * 0.45;
	h += sin(dot(p, vec2(-0.11, 0.26)) + t * 1.1) * 0.35;
	h += (life_noise(p * 0.35 + vec2(t * 0.25, t * 0.08)) - 0.5) * 1.1 * mid;
	h += (life_noise(p * 0.9 + vec2(-t * 0.45, t * 0.3)) - 0.5) * 0.55 * fine;
	h += (life_noise(p * 2.2 + vec2(t * 0.8, -t * 0.6)) - 0.5) * 0.25 * fine * fine;
	return h;
}

void fragment() {
	if (new_look < 0.5 || life_on < 0.5) discard;
	bool top = view_mix > 0.5;
	if (top ? life_seen_px(wpos) < 0.5 : open_water(far_a, pic_a_at, wpos) < 0.5) discard;
	vec3 eye = CAMERA_POSITION_WORLD; vec3 v = wpos - eye; float d = length(v); v /= d;
	float t = life_t;
	float foot = d * 0.0013 / max(-v.y, 0.06);                          // metres of water one pixel covers (more at a glancing angle)
	float fine = 1.0 - smoothstep(0.06, 0.25, foot); float mid = 1.0 - smoothstep(0.5, 1.6, foot);
	float e = 0.35; vec2 p = wpos.xz;
	float h0 = wave(p, t, fine, mid);
	vec2 g = vec2(wave(p + vec2(e, 0.0), t, fine, mid) - h0, wave(p + vec2(0.0, e), t, fine, mid) - h0) / e;
	vec3 n = normalize(vec3(-g.x * 0.16, 1.0, -g.y * 0.16));
	// the mirrored picture, moved by the tilt of the waves: far along the line of sight, little across it (that is why lamps on water are long streaks)
	vec2 away = normalize(v.xz + vec2(1e-4)); vec2 side = vec2(-away.y, away.x);
	float graze = 1.0 / max(-v.y, 0.12);
	vec2 off = away * dot(n.xz, away) * (5.0 + d * 0.012) * graze + side * dot(n.xz, side) * (1.5 + d * 0.004);
	vec3 q = wpos; q.xz += off;
	if (!top && open_water(far_a, pic_a_at, q) < 0.5) q = wpos;      // never pull a quay into the water
	if (top && life_seen_px(q) < 0.5) q = wpos;
	vec3 c = photo_back(picture(q));
	// faces turned towards the eye show more of the dark depth, faces turned away more of the bright sky
	float tilt = dot(n.xz, away);
	c *= 1.0 + tilt * 1.6 * (0.6 + 0.4 * fine);
	// the sunset glow caught on the wave faces
	vec3 r = reflect(v, n);
	// the sunset glow on the water: a soft shimmering path towards the glow, made of many small, smeared highlights (never single hard pixels)
	float toward = max(dot(r, SUN), 0.0); float flat_t = max(dot(reflect(v, vec3(0.0, 1.0, 0.0)), SUN), 0.0);
	float path = pow(flat_t, 6.0);                                        // where the glow's reflection lies on calm water
	float sparkle = smoothstep(0.55, 1.0, life_noise(vec2(dot(p, away) * 0.08, dot(p, side) * 0.9) + vec2(t * 0.35, -t * 0.2)));      // long along the line of sight, thin across it
	float glint = path * (0.10 + 0.35 * sparkle * fine) + pow(toward, 24.0) * 0.12 * fine;
	c += to_screen(SUN_COL * 1.4) * glint;
	ALBEDO = c;
}
