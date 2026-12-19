shader_type spatial;
render_mode unshaded, world_vertex_coords, cull_disabled, fog_disabled, shadows_disabled;
// Birds as dark shapes against the sky. INSTANCE_CUSTOM = place in the flock (x, y, z) and a random number; instance colour red = one of the two swifts (Godot multiplies it into COLOR).
// Mesh: body (vertex alpha 0) and wings (alpha 1, beating). Gliding now and then, as gulls and pigeons do.
#include "res://shaders/look.gdshaderinc"
#include "res://shaders/life.gdshaderinc"
uniform vec3 centre; uniform vec3 heading = vec3(0, 0, -1);
uniform float swift_u = -1.0; uniform vec3 swift_from; uniform vec3 swift_to;
varying vec3 wpos;
void vertex() {
	float r = INSTANCE_CUSTOM.w; bool swift = COLOR.r > 0.5 && COLOR.g < 0.5;
	vec3 f = swift ? normalize(swift_to - swift_from) : heading; vec3 side = normalize(cross(f, vec3(0, 1, 0))); vec3 up = cross(side, f);
	vec3 at;
	float scale = 1.0;
	if (swift) {
		at = mix(swift_from, swift_to, swift_u) + INSTANCE_CUSTOM.xyz + up * sin(swift_u * 9.0 + r * 6.0) * 0.6;
		scale = (swift_u < 0.0 || swift_u > 1.0) ? 0.0 : 0.55;
	} else {
		vec3 o = INSTANCE_CUSTOM.xyz + vec3(sin(life_t * 0.4 + r * 20.0), sin(life_t * 0.33 + r * 9.0) * 0.6, cos(life_t * 0.37 + r * 13.0)) * 1.5;
		at = centre + side * o.x + up * o.y + f * o.z;
		scale = life_on > 0.5 ? 1.0 : 0.0;
	}
	float flap = sin(life_t * (swift ? 18.0 : 8.5) + r * 40.0);
	float glide = smoothstep(0.55, 0.75, sin(life_t * 0.5 + r * 3.0));                 // wings held out
	vec3 v = VERTEX;
	if (COLOR.a > 0.5) v.y += mix(flap * 0.28, 0.03, glide) * abs(v.x) / 0.38;
	v *= scale;
	wpos = at + side * v.x + up * v.y - f * v.z;
	VERTEX = wpos;
}
void fragment() { ALBEDO = to_screen(haze(vec3(0.012, 0.010, 0.014), wpos, CAMERA_POSITION_WORLD, 0.0011)); }
