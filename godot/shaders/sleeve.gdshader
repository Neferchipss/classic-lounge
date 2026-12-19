shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
#include "res://shaders/close_up.gdshaderinc"
// The sleeve of someone who holds a glass: a tube bent here from the hand over the elbow to the shoulder (scripts/arm.gd gives the three places, in the world).
uniform vec3 from; uniform vec3 from_dir; uniform vec3 elbow; uniform vec3 shoulder; uniform vec3 side = vec3(1.0, 0.0, 0.0);
uniform vec3 wide = vec3(0.049, 0.056, 0.070);		// half width at the hand, elbow and shoulder
uniform vec3 cloth = vec3(0.018, 0.021, 0.034);
uniform float cuff = 0.0;		// 1 = jacket with a white shirt cuff, 0 = satin
uniform float there = 1.0;
varying vec3 wpos; varying vec3 nrm; varying float shirt; varying vec2 at;

vec3 cubic(vec3 a, vec3 b, vec3 c, vec3 d, float t) { float u = 1.0 - t; return u * u * u * a + 3.0 * u * u * t * b + 3.0 * u * t * t * c + t * t * t * d; }
vec3 line(float t) {
	vec3 f = elbow - from; vec3 u = shoulder - elbow; vec3 k = normalize(normalize(f) + normalize(u) + vec3(1e-4));
	if (t < 0.5) return cubic(from, from + from_dir * length(f) * 0.35, elbow - k * length(f) * 0.28, elbow, t * 2.0);
	return cubic(elbow, elbow + k * length(u) * 0.28, shoulder - u * 0.3, shoulder, t * 2.0 - 1.0);
}
vec3 skin_of(float t, float a) {
	vec3 p = line(t); vec3 d = normalize(line(min(t + 0.01, 1.0)) - line(max(t - 0.01, 0.0)));
	vec3 x = normalize(side - d * dot(side, d)); vec3 y = cross(d, x);
	float r = t < 0.5 ? mix(wide.x, wide.y, smoothstep(0.0, 0.5, t)) : mix(wide.y, wide.z, smoothstep(0.5, 1.0, t));
	float jacket = step(0.0455, t); r *= mix(1.0, mix(0.90, 1.0, jacket), cuff);
	// folds: many where the arm bends and just above the cuff, few in between
	float bend = 1.0 - clamp(dot(normalize(elbow - from), normalize(shoulder - elbow)), 0.0, 1.0);
	float much = (0.0012 + 0.0042 * (0.35 + bend) * exp(-pow((t - 0.5) / 0.11, 2.0)) + 0.0022 * exp(-pow((t - 0.12) / 0.07, 2.0))) * mix(1.0, jacket, cuff);
	much *= mix(smoothstep(0.0, 0.10, t), 1.0, cuff); r += (1.0 - cuff) * 0.004 * (1.0 - smoothstep(0.0, 0.05, t));		// her hem stands off a little and is smooth
	r += much * (sin(t * 118.0 + 2.2 * sin(a * 2.0 + t * 9.0)) + 0.6 * sin(t * 67.0 - 1.7 * sin(a + 1.3) + 2.0) + 0.5 * sin(a * 3.0 + t * 31.0));
	return p + (x * cos(a) + y * sin(a) * 0.88) * r;
}
void vertex() {
	float t = UV.y; float a = UV.x * TAU;
	wpos = skin_of(t, a); at = vec2(UV.x, t);
	float e = t > 0.99 || (cuff > 0.5 && t > 0.03 && t < 0.0455) ? -0.004 : 0.004;
	nrm = normalize(cross(skin_of(t, a + 0.06) - skin_of(t, a - 0.06), (skin_of(t + e, a) - wpos) * sign(e)));
	shirt = cuff * (1.0 - step(0.0455, t));
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(wpos, 1.0);
}
void fragment() {
	vec3 n = normalize(nrm); vec3 v = normalize(CAMERA_POSITION_WORLD - wpos);
	bool inside = !FRONT_FACING;
	float grain = patches(vec3(at.x * 260.0, at.y * 900.0, 1.0));
	vec3 base = mix(cloth, vec3(0.66, 0.65, 0.63), step(0.5, shirt)) * (0.80 + 0.40 * grain * (1.0 - 0.6 * (1.0 - cuff)));
	vec3 dif = probe(n, 1.0) * 1.15; vec3 spec = vec3(0.0); float rough = calm(cuff > 0.5 ? 0.85 : 0.36, n);
	for (int i = 0; i < 4; i++) {
		vec3 to; vec3 c; lamp(i, wpos, to, c); float nl = dot(n, to);
		dif += c * clamp((nl + 0.15) / 1.32, 0.0, 1.0); spec += c * max(nl, 0.0) * glint(n, v, to, rough);
	}
	float lum = dot(dif, vec3(0.3, 0.5, 0.2)); float out_ = smoothstep(5.0, 9.0, distance(wpos, cabin_pos));
	dif = mix(dif, lum * mix(vec3(1.16, 0.97, 0.82), vec3(0.62, 0.66, 0.78), out_), mix(0.5, 0.95, out_));
	float nv = max(dot(n, v), 0.001); float edge = pow(1.0 - nv, 3.0);
	vec3 c = base * dif * 0.62;
	if (cuff > 0.5) c += dif * edge * 0.030 * (1.0 - shirt);		// wool catches light at its edge
	else c += (spec * 0.05 + probe(reflect(-v, n), rough) * mirrored(vec3(0.05), rough, nv)) * mix(vec3(1.0), cloth / max(max(cloth.r, cloth.g), max(cloth.b, 0.001)), 0.55);
	if (inside) c = base * lum * 0.10;
	ALBEDO = to_screen(c);
	float a = there * (1.0 - smoothstep(0.95, 1.0, at.y));
	if (a < 0.999 && a <= fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715))))) discard;
}
