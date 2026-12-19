shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
#include "res://shaders/look.gdshaderinc"
#include "res://shaders/photo.gdshaderinc"
#include "res://shaders/life.gdshaderinc"
global uniform float new_look;
// Paris in the headset's ride: one fine net, bent to the measured distances (scripts/ride_depth.py) and covered with the two 360 pictures nearest to the lift's height. Replaces the dots.
global uniform samplerCube view : filter_linear_mipmap; global uniform float view_mix;
uniform samplerCube pic_a : filter_linear_mipmap; uniform samplerCube pic_b : filter_linear_mipmap;
uniform vec3 pic_a_at; uniform vec3 pic_b_at; uniform float pic_k = 0.0;
uniform sampler2D far_a : filter_nearest, repeat_disable; uniform sampler2D far_b : filter_nearest, repeat_disable;
// Sharp far city (19 Dec, scripts/far_band.py): past BAND_NEAR the detail comes from the four 4K pictures themselves, looked up where each of them saw this place; the bake keeps its colours.
uniform sampler2DArray far_band : filter_linear_mipmap, repeat_disable; uniform sampler2D band_depth : filter_nearest, repeat_disable;
uniform float band_on = 0.0; uniform float band_near = 380.0; uniform float band_full = 700.0; uniform float band_split = 3.0; uniform float band_haze = 1.0; uniform float band_debug = 0.0;
varying vec3 here; varying float k;
const int COLS = 1200; const int ROWS = 205;

float elev(float r) { return r <= 36.0 ? 30.0 - r * 0.75 : r <= 146.0 ? 3.0 - (r - 36.0) * 0.3 : -30.0 - (r - 146.0); }
float row_of(float e) { return e >= 3.0 ? (30.0 - e) / 0.75 : e >= -30.0 ? 36.0 + (3.0 - e) / 0.3 : 146.0 - 30.0 - e; }
float seen(sampler2D far, vec3 v) {		// 1 = the picture taken from there shows this place, 0 = something stood in front of it
	float d = length(v); int c = int(round((atan(v.x, -v.z) / TAU + 0.5) * float(COLS))) % COLS; int r = int(round(row_of(degrees(asin(clamp(v.y / d, -1.0, 1.0))))));
	float l = log2(d) - texelFetch(far, ivec2(c, clamp(r, 0, ROWS - 1)), 0).r;
	return 1.0 - smoothstep(0.08, 0.20, l);
}
void vertex() {
	ivec2 c = ivec2(int(VERTEX.x + 0.5) % COLS, int(VERTEX.y + 0.5));
	float az = (VERTEX.x / float(COLS) - 0.5) * TAU; float el = radians(elev(VERTEX.y)); vec3 dir = vec3(sin(az) * cos(el), sin(el), -cos(az) * cos(el));
	if (pic_k < 0.5) { here = pic_a_at + dir * exp2(texelFetch(far_a, c, 0).r); k = pic_k <= 0.0 ? 0.0 : pic_k * seen(far_b, here - pic_b_at); }
	else { here = pic_b_at + dir * exp2(texelFetch(far_b, c, 0).r); k = pic_k >= 1.0 ? 1.0 : 1.0 - (1.0 - pic_k) * seen(far_a, here - pic_a_at); }
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(here, 1.0);
}
void fragment() {
	vec3 at = here;
	float water = (1.0 - smoothstep(-6.0, -5.2, here.y)) * new_look;         // the Seine (level -6.89 m): its picture moves a little, as a river does
	if (water > 0.0) {
		vec2 away = normalize(here.xz - CAMERA_POSITION_WORLD.xz + vec2(0.001)); vec2 side = vec2(-away.y, away.x);
		float t = life_t; vec2 p = here.xz;
		float a = life_noise(p * vec2(0.9, 0.9) + vec2(t * 0.55, t * 0.2)) + 0.5 * life_noise(p * 2.3 - vec2(t * 0.9, -t * 0.4)) - 0.75;
		float b = life_noise(p * 0.6 + vec2(-t * 0.3, t * 0.45) + 9.0) - 0.5;
		at.xz += (away * a * 4.0 + side * b * 0.6) * water;          // stretched along the line of sight, like lights on water
	}
	vec3 w = mix(texture(pic_a, at - pic_a_at).rgb, texture(pic_b, at - pic_b_at).rgb, k);
	if (band_on > 0.0) {
		// which picture: the one facing this place (front 0, right 90, back 180, left 270 degrees); cameras 45 m out from the tower at 116 m, 8 degrees down, 90 degrees wide
		float yaw = degrees(atan(here.x, -here.z)); int s = int(round(yaw / 90.0)) & 3; float y = radians(-90.0 * float(s));
		vec3 cam = vec3(45.0 * sin(-y), 116.0, -45.0 * cos(-y)); vec3 d = here - cam;
		float c = cos(y), sn = sin(y); vec3 e = vec3(c * d.x - sn * d.z, d.y, sn * d.x + c * d.z);
		float cp = cos(radians(-8.0)), sp = sin(radians(-8.0)); vec3 q = vec3(e.x, cp * e.y + sp * e.z, -sp * e.y + cp * e.z);
		float z = max(-q.z, 1.0); vec2 px = vec2(q.x / z * 1920.0 + 1920.0, -q.y / z * 1920.0 + 1080.0);      // pixel in the 4K picture
		vec2 uv = vec2(px.x / 3840.0, (px.y - 740.0) / 360.0);
		float edge = smoothstep(0.0, 0.03, uv.x) * smoothstep(1.0, 0.97, uv.x) * smoothstep(0.0, 0.06, uv.y) * smoothstep(1.0, 0.94, uv.y) * step(0.0, -q.z);
		ivec2 dc = ivec2(clamp(int(px.x * 0.5), 0, 1919), clamp(int((px.y - 740.0) * 0.5), 0, 179) + s * 180);
		float agree = 1.0 - smoothstep(0.05, 0.12, abs(log2(z) - texelFetch(band_depth, dc, 0).r));      // the picture saw this very place, not something in front of it
		float m = band_on * smoothstep(band_near, band_full, length(here - CAMERA_POSITION_WORLD)) * edge * agree;
		vec3 ph = texture(far_band, vec3(uv, float(s))).rgb; vec3 pl = texture(far_band, vec3(uv, float(s)), band_split).rgb;
		vec3 wl = mix(texture(pic_a, at - pic_a_at, band_split).rgb, texture(pic_b, at - pic_b_at, band_split).rgb, k);
		w = mix(w, wl * pow((ph + 0.02) / (pl + 0.02), vec3(band_haze)), m);
		if (band_debug > 0.5) w = band_debug > 1.5 ? vec3(m) : mix(vec3(0.0, 0.0, 1.0), ph, edge * step(band_near, length(here - CAMERA_POSITION_WORLD)));
	}
	if (water > 0.0) w *= 1.0 + (life_noise(here.xz * 1.6 + life_t * vec2(0.7, -0.4)) - 0.5) * 0.35 * water;
	if (view_mix > 0.0) w = mix(w, texture(view, at - CAMERA_POSITION_WORLD).rgb, view_mix);
	ALBEDO = photo_back(w);
}
