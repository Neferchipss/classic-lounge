shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
// A French flag in the wind: waves run from the pole to the free end and grow along the way. The plane faces X; z runs from the pole.
#include "res://shaders/look.gdshaderinc"
#include "res://shaders/life.gdshaderinc"
uniform float pole_z = -0.75;      // edge of the plane at the pole
uniform float length_m = 1.5;
varying float u; varying vec3 wpos; varying float keep;
void vertex() {
	u = clamp((VERTEX.z - pole_z) / length_m, 0.0, 1.0);
	float w = life_t * 7.0 - u * 9.0;
	VERTEX.x += (sin(w) * 0.12 + sin(w * 1.7 + 1.3) * 0.05) * u * length_m;
	VERTEX.y -= u * u * 0.06;
	vec3 o = (MODEL_MATRIX * vec4(0, 0, 0, 1)).xyz; keep = life_on * life_seen(o);
	VERTEX *= keep;
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1)).xyz;
}
void fragment() {
	vec3 col = u < 0.333 ? vec3(0.0, 0.14, 0.58) : u < 0.667 ? vec3(0.95) : vec3(0.93, 0.16, 0.22);
	float shade = 0.75 + 0.25 * sin(life_t * 7.0 - u * 9.0 + 1.2);
	ALBEDO = to_screen(haze(sunlit(col, vec3(0, 1, 0)) * shade * 1.4 + col * 0.06, wpos, CAMERA_POSITION_WORLD, 0.0011));
}
