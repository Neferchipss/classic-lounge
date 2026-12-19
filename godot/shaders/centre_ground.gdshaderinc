// The square: the painting from above gives colour and light, real materials give the close-up detail.
#include "res://shaders/look.gdshaderinc"
#include "res://shaders/photo.gdshaderinc"
uniform sampler2D photo : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D kinds : filter_linear_mipmap, repeat_disable;     // r paving, g grass, b asphalt, a water, none = gravel
uniform sampler2D d_paving : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D d_grass : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D d_asphalt : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D d_gravel : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float reach = 13.0;
#if defined(LIGHT) && !defined(PATCH)
#include "res://shaders/view.gdshaderinc"
#endif
varying vec3 wpos;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 c = texture(photo, UV).rgb;
	vec4 k = texture(kinds, UV);
	float l = length(wpos - CAMERA_POSITION_WORLD);
	vec2 p = wpos.xz;
#ifdef LIGHT
	float near = 1.0 - smoothstep(14.0, 45.0, l); vec2 gx = dFdx(p); vec2 gy = dFdy(p);
	if (near > 0.01) {
		vec3 d = k.r > 0.5 ? textureGrad(d_paving, p / 3.2, gx / 3.2, gy / 3.2).rgb : k.g > 0.5 ? textureGrad(d_grass, p / 1.7, gx / 1.7, gy / 1.7).rgb : k.b > 0.5 ? textureGrad(d_asphalt, p / 2.5, gx / 2.5, gy / 2.5).rgb : textureGrad(d_gravel, p / 2.0, gx / 2.0, gy / 2.0).rgb;
		c *= mix(1.0, clamp(mix(1.0, d.r * 2.0, 0.85) + dot(d.gb * 2.0 - 1.0, vec2(-0.55, 0.75)) * 0.55, 0.25, 1.9), near * (1.0 - k.a));
	}
#else
	vec3 stone = texture(d_paving, p / 3.2).rgb;
	vec3 d = texture(d_gravel, p / 2.0).rgb * clamp(1.0 - k.r - k.g - k.b, 0.0, 1.0) + stone * k.r + texture(d_grass, p / 1.7).rgb * k.g + texture(d_asphalt, p / 2.5).rgb * k.b;
	d /= max(1.0, k.r + k.g + k.b);
	float near = 1.0 - smoothstep(20.0, 110.0, l);
	float slab = fract(sin(dot(floor(p / vec2(1.6, 0.8)), vec2(12.99, 78.23))) * 43758.5);
	float shade = mix(1.0, d.r * 2.0, 0.85) + dot(d.gb * 2.0 - 1.0, vec2(-0.55, 0.75)) * 0.55 + (slab - 0.5) * 0.10 * k.r;
	c *= mix(1.0, clamp(shade, 0.25, 1.9), near * (1.0 - k.a));
#endif
	vec3 o = photo_out(c, wpos);
	if (k.a > 0.02) {
		vec3 v = normalize(wpos - CAMERA_POSITION_WORLD);
		vec2 w = vec2(sin(p.x * 1.7 + TIME * 0.7) + sin(p.y * 2.9 - TIME * 0.9 + p.x), sin(p.y * 2.1 + TIME * 0.8) + sin(p.x * 3.1 + TIME * 0.6 - p.y)) * 0.012;
		vec3 n = normalize(vec3(w.x, 1.0, w.y));
		vec3 r = reflect(v, n); r.y = abs(r.y);
		float f = 0.03 + 0.97 * pow(1.0 - max(dot(-v, n), 0.0), 5.0);
		o = mix(o, o * 0.6 + to_screen(sky_colour(normalize(r)) * f * 0.30), k.a);
	}
#ifdef PATCH
	ALPHA = 1.0 - smoothstep(reach * 0.45, reach, l);
#elif defined(LIGHT)
	if (view_mix > 0.0) o = mix(o, photo_back(view_at(wpos - CAMERA_POSITION_WORLD)), view_mix);
#endif
	ALBEDO = o;
}
