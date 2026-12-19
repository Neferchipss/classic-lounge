shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;
// The lift button: brushed, hand-worn brass with an inlaid arrow that lights up. Picture from scripts/lift_button.py: R crevices, G worn edges, B light.
#define OWN_VERTEX
#include "res://shaders/cabin.gdshaderinc"
uniform sampler2D masks : filter_linear_mipmap;
uniform float face = 1.0;            // 1 = plate and button, 0 = the stand or wall box behind it
varying vec3 at;
void vertex() {
	at = VERTEX;
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	vec3 m = texture(masks, UV).rgb;
	vec3 v = normalize(CAMERA_POSITION_WORLD - wpos);
	float near = smoothstep(2.2, 0.5, length(CAMERA_POSITION_WORLD - wpos));       // fine scratches only where they can be seen, else they sparkle
	float brush = patches(vec3(at.x * 60.0, at.y * 2600.0, at.z * 900.0)) - 0.5;
	float cloud = patches(at * 34.0 + 7.0) * 0.6 + patches(at * 95.0) * 0.4;
	vec3 n = normalize(normalize(wnrm) + vec3(0.0, 1.0, 0.0) * brush * 0.10 * near * face);
	float ao = m.r * m.r;
	float worn = clamp(m.g * (0.5 + cloud), 0.0, 1.0);
	float touched = face * smoothstep(0.030, 0.004, length(at.xy)) * 0.5;           // polished by fingers in the middle
	float old = clamp((1.0 - ao) * 1.1 + smoothstep(0.42, 0.80, cloud) * mix(0.22, 0.45, face) - worn - touched, 0.0, 1.0);
	float r = clamp(0.30 + 0.28 * old + 0.10 * brush * near - 0.10 * worn - 0.08 * touched, 0.12, 0.8);
	vec3 brass = mix(vec3(0.80, 0.53, 0.20), vec3(0.20, 0.105, 0.042), old);         // linear: bright brass, brown tarnish
	brass = mix(brass, vec3(0.95, 0.72, 0.36), worn * 0.6);
	vec3 dif = sky_colour(normalize(vec3(n.x, abs(n.y) * 0.6 + 0.12, n.z))) * 0.55;
	vec3 spec = vec3(0.0);
	float shine = mix(140.0, 10.0, r);
	add_light(n, v, SUN, vec3(0.55, 0.22, 0.11), shine, dif, spec);
	add_lamp(n, v, vec3(0.0, 2.2, 0.0), vec3(0.9, 0.48, 0.20), 3.2, shine, dif, spec);
	add_lamp(n, v, vec3(-0.85, 1.3, -0.5), vec3(1.0, 0.55, 0.12) * toast_glow, 2.2, shine, dif, spec);
	add_lamp(n, v, vec3(0.85, 1.3, -0.5), vec3(1.0, 0.04, 0.05) * toast_glow, 2.2, shine, dif, spec);
	vec3 c = brass * 0.42 * dif * ao + (spec * 1.4 * brass * (1.0 - r) + probe(reflect(-v, n), r) * mirrored(brass, r, max(dot(n, v), 0.001))) * mix(0.35, 1.0, ao);
	// light: the arrow and the thin gap round the button, and what they throw on the brass beside them
	vec2 q = abs(at.xy); float gap = max(q.x, q.y) - 0.0355;
	float spill = face * (exp(-max(gap, 0.0) * 120.0) * step(0.0, gap) * 0.95 + exp(-abs(length(at.xy - vec2(0.0, -0.001)) - 0.006) * 95.0) * step(gap, 0.0) * 0.55);
	float deep = face * smoothstep(0.0035, -0.004, at.z) * step(q.x, 0.0372) * step(q.y, 0.0372);      // the gap round the button is lit from below
	vec3 ember = as_light(emit);
	c = mix(c, vec3(0.30, 0.24, 0.16) * dif * 0.8 + mirrored(vec3(0.04), 0.2, max(dot(n, v), 0.001)) * probe(reflect(-v, n), 0.2), step(0.5, m.b));      // unlit: milky glass
	c += ember * energy * (step(0.5, m.b) * 1.5 + spill * brass * mix(0.5, 1.0, ao) + deep * 1.1 * (1.0 - step(0.5, m.b)));
	ALBEDO = to_screen(c);
}
