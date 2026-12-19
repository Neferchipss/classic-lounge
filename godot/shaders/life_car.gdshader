shader_type spatial;
render_mode unshaded, world_vertex_coords, cull_back, fog_disabled, shadows_disabled;
// Cars on the real roads (scripts/life.gd). INSTANCE_CUSTOM = path row, start (0..1 along), speed (m/s), path length. COLOR (instance) = paint, mesh alpha 1 = cabin glass.
#include "res://shaders/look.gdshaderinc"
#include "res://shaders/life.gdshaderinc"
uniform sampler2D paths : filter_nearest, repeat_disable;
varying vec3 wpos; varying vec3 paint; varying float glass; varying float keep;
void vertex() {
	float L = INSTANCE_CUSTOM.w; float u = fract(INSTANCE_CUSTOM.y + life_t * INSTANCE_CUSTOM.z / L);
	vec3 p = life_at(paths, INSTANCE_CUSTOM.x, u); vec3 q = life_at(paths, INSTANCE_CUSTOM.x, u + 3.0 / L);
	vec3 f = q - p; f.y *= 0.3; f = length(f) > 0.001 ? normalize(f) : vec3(0, 0, -1);
	vec3 r = normalize(cross(f, vec3(0, 1, 0))); vec3 up = cross(r, f);
	keep = smoothstep(0.0, 6.0 / L, u) * smoothstep(1.0, 1.0 - 6.0 / L, u) * life_on * life_seen(p + vec3(0, 1, 0));
	vec3 v = VERTEX * keep;                      // gone = folded into one point
	wpos = p + r * v.x + up * v.y - f * v.z;
	VERTEX = life_closer(wpos, CAMERA_POSITION_WORLD);
	NORMAL = normalize(r * NORMAL.x + up * NORMAL.y - f * NORMAL.z);
	paint = COLOR.rgb; glass = COLOR.a;
}
void fragment() {
	vec3 n = normalize(NORMAL); vec3 v = normalize(CAMERA_POSITION_WORLD - wpos);
	vec3 col = mix(paint * 0.55, vec3(0.03, 0.035, 0.045), glass);
	vec3 c = sunlit(col, mat3(INV_VIEW_MATRIX) * n);
	c += vec3(0.9, 0.55, 0.25) * 0.10 * col;                                       // street lamps
	float f = pow(1.0 - max(dot(mat3(INV_VIEW_MATRIX) * n, v), 0.0), 4.0);
	c += sky_colour(reflect(-v, mat3(INV_VIEW_MATRIX) * n)) * f * mix(0.25, 0.6, glass);  // the sky on the paint and the windows
	ALBEDO = to_screen(haze(c, wpos, CAMERA_POSITION_WORLD, 0.0011));
}
