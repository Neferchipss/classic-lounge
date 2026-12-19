shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
#include "res://shaders/close_up.gdshaderinc"
uniform sampler2D skin_colour : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D skin_normal : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D skin_data : filter_linear_mipmap;		// r = shine, g = roughness
uniform vec4 tint : source_color = vec4(1.0);
uniform float bump = 1.9;
uniform float light = 0.55;
uniform float there = 1.0;		// 0 = not here
uniform float even = 0.0;		// 1 = smoother, more even skin
uniform float cut = 9.0;			// metres behind the palm where the sleeve takes over
uniform float wrist = 0.315;		// metres behind the palm where the arm has faded out
varying vec3 wpos;
varying float along;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	along = VERTEX.z;
}

void fragment() {
	if (along > cut) discard;
	vec3 t = texture(skin_normal, UV).rgb;
	vec3 nt = vec3(t.xy * 2.0 - 1.0, 0.0);
	nt.z = sqrt(max(1.0 - dot(nt.xy, nt.xy), 0.0));
	mat3 w = mat3(INV_VIEW_MATRIX);
	vec3 soft = normalize(w * NORMAL);
	vec3 n = normalize(w * (TANGENT * nt.x * bump + BINORMAL * nt.y * bump + NORMAL * nt.z));
	vec3 v = normalize(CAMERA_POSITION_WORLD - wpos);
	if (!FRONT_FACING) { soft = v; n = v; }		// looking into the open end of the arm: show plain skin, not a hole
	vec3 base = as_light(texture(skin_colour, UV).rgb) * as_light(tint.rgb);
	base = mix(base, vec3(0.50, 0.27, 0.19), 0.30 * even);
	vec2 d = texture(skin_data, UV).rg;
	float rough = calm(clamp(d.g, 0.3, 0.9), n);
	float fold = mix(0.72, 1.0, smoothstep(0.80, 0.99, nt.z));		// creases and nail edges sit a little darker
	base = mix(vec3(dot(base, vec3(0.3, 0.6, 0.1))), base, 0.92) * mix(vec3(1.0), base / max(dot(base, vec3(0.333)), 0.001), 0.10);
	// light goes into skin and comes out redder: red uses the smooth normal and wraps round further than blue
	vec3 dif = vec3(probe(soft, 1.0).r, probe(normalize(soft + n), 1.0).g, probe(n, 1.0).b) * 1.15;
	vec3 spec = vec3(0.0);
	for (int i = 0; i < 4; i++) {
		vec3 to, c;
		lamp(i, wpos, to, c);
		vec3 nl = vec3(dot(soft, to), dot(normalize(soft + n), to), dot(n, to));
		const vec3 wrap = vec3(0.45, 0.18, 0.10);
		dif += c * clamp((nl + wrap) / ((1.0 + wrap) * (1.0 + wrap)), 0.0, 1.0);
		spec += c * max(nl.b, 0.0) * glint(n, v, to, rough);
	}
	// the eye gets used to the lamps: skin under them still looks like skin. Out in the open the evening light is cool and dim.
	float lum = dot(dif, vec3(0.3, 0.5, 0.2));
	float out_ = smoothstep(5.0, 9.0, distance(wpos, cabin_pos));
	dif = mix(dif, lum * mix(vec3(1.22, 0.96, 0.78), vec3(0.62, 0.66, 0.78), out_), mix(0.55, 0.95, out_));
	float nv = max(dot(n, v), 0.001);
	vec3 s = (spec * 0.028 * 1.0 + probe(reflect(-v, n), rough) * mirrored(vec3(0.028), rough, nv)) * (0.5 + d.r);
	ALBEDO = to_screen(base * dif * light * fold + s * fold);
	// the arm dissolves instead of ending in a hole
	float a = (1.0 - smoothstep(wrist - 0.09, wrist, along)) * there;
	if (a < 0.999 && a <= fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715))))) discard;
}
