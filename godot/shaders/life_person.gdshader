shader_type spatial;
render_mode unshaded, world_vertex_coords, cull_back, fog_disabled, shadows_disabled;
// People walking along footpaths, back and forth. INSTANCE_CUSTOM = path row, start, speed (sign = direction), sideways offset. Mesh alpha: 0.25/0.5 legs, 0.75 body, 1 head.
#include "res://shaders/look.gdshaderinc"
#include "res://shaders/life.gdshaderinc"
uniform sampler2D paths : filter_nearest, repeat_disable;
varying vec3 wpos; varying vec3 cloth; varying float part;
void vertex() {
	float L = max(texelFetch(paths, ivec2(0, int(INSTANCE_CUSTOM.x + 0.5)), 0).w, 1.0);
	float go = INSTANCE_CUSTOM.y + life_t * INSTANCE_CUSTOM.z / L;          // there and back: a triangle wave
	float u = abs(fract(go * 0.5) * 2.0 - 1.0); float dir = sign(INSTANCE_CUSTOM.z) * (fract(go * 0.5) < 0.5 ? 1.0 : -1.0);
	u = mix(0.02, 0.98, u);
	vec3 p = life_at(paths, INSTANCE_CUSTOM.x, u); vec3 n = life_at(paths, INSTANCE_CUSTOM.x, u + dir * 1.5 / L);
	vec3 f = n - p; f.y = 0.0; f = length(f) > 0.001 ? normalize(f) : vec3(0, 0, -1);
	vec3 r = normalize(cross(f, vec3(0, 1, 0)));
	p += r * INSTANCE_CUSTOM.w;
	part = COLOR.a; vec3 v = VERTEX;
	float step_ = life_t * abs(INSTANCE_CUSTOM.z) * 2.6 + INSTANCE_CUSTOM.y * 50.0;
	if (part < 0.6) { float a = sin(step_) * 0.42 * (part < 0.3 ? 1.0 : -1.0); float h = 0.86 - v.y; v.y = 0.86 - h * cos(a); v.z += h * sin(a); }
	v.y += abs(sin(step_)) * 0.03;
	float keep = life_on * life_seen(p + vec3(0, 1, 0));
	v *= keep;
	wpos = p + r * v.x + vec3(0, v.y, 0) - f * v.z;
	VERTEX = life_closer(wpos, CAMERA_POSITION_WORLD);
	NORMAL = normalize(r * NORMAL.x + vec3(0, NORMAL.y, 0) - f * NORMAL.z);
	cloth = part > 0.9 ? vec3(0.42, 0.3, 0.24) : part < 0.6 ? COLOR.rgb * 0.6 : COLOR.rgb;
}
void fragment() {
	vec3 n = mat3(INV_VIEW_MATRIX) * normalize(NORMAL);
	vec3 c = sunlit(cloth, n) + cloth * vec3(1.0, 0.6, 0.3) * 0.22;          // lamps along the paths
	ALBEDO = to_screen(haze(c, wpos, CAMERA_POSITION_WORLD, 0.0011));
}
