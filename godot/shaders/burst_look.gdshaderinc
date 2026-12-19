// How both drinks look in the air: a drop bends the room, keeps its own colour and catches the sunset and the ceiling lamp.
#include "res://shaders/close_up.gdshaderinc"
uniform vec3 stain_l : source_color; uniform vec3 stain_r : source_color;
uniform float clear = 0.0;		// 1 = thin sheet, lets more of the room through
vec3 drink(vec3 eye, vec3 wpos, vec3 wn, float right) {
	vec3 stain = mix(as_light(stain_l), as_light(stain_r), right);
	vec3 v = normalize(eye - wpos), n = normalize(wn);
	float nv = max(dot(n, v), 0.001);
	vec3 thr = refract(-v, n, 0.75);
	vec3 keep = pow(max(stain, vec3(0.0008)), vec3(mix(0.25 + 0.95 * nv, 0.12 + 0.42 * nv, clear)));		// deep colour in the middle, clear at the edge
	vec3 c = probe(thr, 0.04) * keep * mix(1.15, 1.35, clear);
	c += stain * (0.05 + 0.05 * toast_glow) * (0.4 + 0.6 * nv);			// light scattered inside
	c += mix(stain, vec3(1.0), 0.15) * smoothstep(0.55, 1.0, dot(thr, normalize(vec3(-0.25, -0.30, -1.0)))) * smoothstep(0.15, -0.75, n.y) * 0.55;		// a drop collects the sunset in its lower half
	float f = 0.03 + 0.97 * pow(1.0 - nv, 4.0);
	c = c * (1.0 - f) + probe(reflect(-v, n), 0.03) * f * 1.3;
	c += vec3(1.0, 0.86, 0.66) * pow(max(dot(reflect(-v, n), normalize(vec3(0.1, 0.9, 0.35))), 0.0), 60.0) * 2.2;		// the ceiling lamp
	c += vec3(1.0, 0.62, 0.5) * pow(max(dot(reflect(-v, n), normalize(vec3(-0.6, 0.25, 0.75))), 0.0), 30.0) * 0.25;
	return to_screen(c);
}
