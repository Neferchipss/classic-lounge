#include "res://shaders/look.gdshaderinc"
#include "res://shaders/surface.gdshaderinc"
// Same as tower_pbr, but lit by baked light (lightmap on the second UV, one picture) instead of the made-up gold.
// Textured tower: colour, normal and packed (shade, roughness, metal) pictures, lit by the shared dusk look and the tower's gold lamps.
uniform sampler2D bc : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D orm : filter_linear_mipmap, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0, 1.0, 1.0, 0.0); // a = how far this plain colour replaces the picture
uniform float gain = 1.0;
uniform float flat_rough = 0.0; // above 0: no pictures at all, this roughness
uniform float rough_mul = 1.0;  // below 1 = glossier than the picture says
uniform float metal = 0.0;
uniform float emit = 0.0;
uniform float bump = 1.0;
uniform float top_fade = 0.0; // 1 = the rails: calm the baked lamp above the hall, so they meet the tower's own rails
uniform float calm_sky = 0.0; // 1 = the hall: stone lit only by the dusk sky stays stone-coloured, not violet
uniform vec3 paint_mul = vec3(1.0);
uniform sampler2D lm : filter_linear, repeat_disable; // light from the sky picture, the tower lamps and the hall or cabin lamps, bounces included (scripts/bake_export.py)
varying vec3 wpos;
varying vec3 wn;
#ifndef LIGHT
varying vec3 wt;
varying vec3 wb;
#endif
// The bake's lamps are very orange. 0 = as baked, 1 = plain warm white.
uniform float whiter = 0.70;
vec3 indoor(vec3 c) { return mix(c, dot(c, vec3(0.36, 0.50, 0.14)) * vec3(1.17, 0.98, 0.83), whiter); }
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = MODEL_NORMAL_MATRIX * NORMAL;
#ifndef LIGHT
	wt = MODEL_NORMAL_MATRIX * TANGENT;
	wb = MODEL_NORMAL_MATRIX * BINORMAL;
#endif
}
void fragment() {
	vec3 v = normalize(CAMERA_POSITION_WORLD - wpos);
	vec3 n = normalize(wn);
	vec3 ng = n;
	float side = dot(n, v) < 0.0 ? -1.0 : 1.0;
	vec3 paint = as_light(tint.rgb);
	vec3 a = paint * COLOR.rgb;
	vec3 s = vec3(1.0, flat_rough, metal);
	if (flat_rough <= 0.0) {
		a = mix(as_light(texture(bc, UV).rgb) * COLOR.rgb, a, tint.a);
		s = texture(orm, UV).rgb;
		s.g = clamp(s.g * rough_mul, 0.12, 1.0);
		s.b = max(s.b, metal);
#ifndef LIGHT
		vec2 t = (texture(nrm, UV).xy * 2.0 - 1.0) * bump;
		n = normalize(n * sqrt(max(1.0 - dot(t, t), 0.05)) + wt * t.x + wb * t.y);
#endif
	}
	n *= side;
	a *= gain * paint_mul;
	ng *= side;
	vec3 light = texture(lm, UV2).rgb;
	light = light * light * light * 6.0;
	float sky_part = calm_sky * smoothstep(0.55, 1.05, light.b / max(light.r, 0.0001));       // lamps give almost no blue
	light = mix(light, dot(light, vec3(0.35, 0.45, 0.20)) * vec3(1.12, 1.0, 0.94) * 1.15, sky_part * 0.88);
	float porch = calm_sky * smoothstep(43.2, 42.6, wpos.x) * smoothstep(1.0, 2.5, wpos.y); // the entrance's outer end: the bake left a black corner against the old plinth
	light = max(light, porch * vec3(0.20, 0.165, 0.15) * (0.75 + 0.25 * ng.y));
	light += vec3(1.0, 0.66, 0.36) * 0.42 * smoothstep(0.04, -0.06, wpos.y) * exp(wpos.y * 0.8) * (0.7 + 0.3 * ng.y); // the lift pit: the bake has no light down there
	light = indoor(light);
	light *= mix(1.0, 0.10, top_fade * smoothstep(2.2, 5.5, wpos.y));
#ifndef LIGHT
	light *= clamp(1.0 + dot(n - ng, vec3(0.2, 0.9, 0.3)) * 0.9, 0.5, 1.5); // rivets and joints still catch it
#endif
	float open = clamp(dot(light, vec3(2.5)), 0.0, 1.0);                     // dark corners don't mirror the room
#ifdef LIGHT
	float rough = s.g;
#else
	float rough = calm(s.g, n);
#endif
	vec3 f0 = mix(vec3(0.04), a, s.b);
#ifdef LIGHT
	vec3 shine = rough < 0.72 ? indoor(probe(reflect(-v, n), rough)) * mirrored(f0, rough, max(dot(n, v), 0.001)) * open : light * f0 * 0.35;
#else
	vec3 shine = indoor(probe(reflect(-v, n), rough)) * mirrored(f0, rough, max(dot(n, v), 0.001)) * open;
#endif
	vec3 o = (a * (1.0 - s.b) * light + shine) * s.r + paint * emit;
#ifndef LIGHT
	o = haze(o, wpos, CAMERA_POSITION_WORLD, 0.00012);
#endif
	ALBEDO = to_screen(o);
}
