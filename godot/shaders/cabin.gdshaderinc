// Cabin, glasses and hands: hand-made lighting (sunset + ceiling lamps + toast glow). No engine lights, so it prepares fast in a browser and runs cheaply on Quest.
#include "res://shaders/look.gdshaderinc"
#include "res://shaders/surface.gdshaderinc"
global uniform vec3 cabin_pos;
global uniform float toast_glow;
uniform vec4 colour : source_color = vec4(0.5, 0.5, 0.5, 1.0);
uniform float rough = 0.8;
uniform float metal = 0.0;
uniform vec3 emit : source_color = vec3(0.0);
uniform float energy = 0.0;
varying vec3 wpos;
varying vec3 wnrm;

#ifndef OWN_VERTEX
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
#endif

void add_light(vec3 n, vec3 v, vec3 to, vec3 c, float shine, inout vec3 dif, inout vec3 spec) {
	dif += c * max(dot(n, to), 0.0);
	spec += c * pow(max(dot(n, normalize(to + v)), 0.0), shine);
}

void add_lamp(vec3 n, vec3 v, vec3 at, vec3 c, float range, float shine, inout vec3 dif, inout vec3 spec) {
	vec3 d = cabin_pos + at - wpos;
	float l = length(d);
	float k = clamp(1.0 - l / range, 0.0, 1.0);
	add_light(n, v, d / max(l, 0.01), c * k * k * 2.2, shine, dif, spec);
}

vec3 cabin_light(vec3 cam, out float shine_amount) {
	vec3 v = normalize(cam - wpos);
	vec3 n = normalize(wnrm);
	if (dot(n, v) < 0.0) n = -n;
	float shine = mix(90.0, 6.0, rough);
	vec3 dif = sky_colour(normalize(vec3(n.x, abs(n.y) * 0.6 + 0.12, n.z))) * mix(0.62, 0.78, n.y * 0.5 + 0.5);
	vec3 spec = vec3(0.0);
	add_light(n, v, SUN, vec3(0.55, 0.22, 0.11), shine, dif, spec);
	add_lamp(n, v, vec3(0.0, 2.2, 0.0), vec3(0.66, 0.56, 0.46), 3.2, shine, dif, spec);
	add_lamp(n, v, vec3(-0.85, 1.3, -0.5), vec3(1.0, 0.55, 0.12) * toast_glow, 2.2, shine, dif, spec);
	add_lamp(n, v, vec3(0.85, 1.3, -0.5), vec3(1.0, 0.04, 0.05) * toast_glow, 2.2, shine, dif, spec);
	vec3 r = reflect(-v, n);
	vec3 mirror = probe(r, rough);
	float gloss = 1.0 - rough;
	vec3 f0 = mix(vec3(0.04), as_light(colour.rgb), metal);
	vec3 s = spec * 1.6 * f0 * gloss + mirror * mirrored(f0, rough, max(dot(n, v), 0.001));
	shine_amount = clamp(dot(s, vec3(0.5)), 0.0, 1.0);
	return as_light(colour.rgb) * (1.0 - metal * 0.6) * dif + s + as_light(emit) * energy;
}
