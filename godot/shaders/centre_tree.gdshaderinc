// Trees of the square. COLOR (instance) = crown colour from the painting, INSTANCE_CUSTOM = direction and strength of the nearest lamps.
#include "res://shaders/look.gdshaderinc"
#include "res://shaders/photo.gdshaderinc"
#ifdef LIGHT
#include "res://shaders/view.gdshaderinc"
#endif
global uniform float new_look;      // 0 = before 18 Dec (--nolife)
uniform sampler2D spray : filter_linear_mipmap, repeat_disable;
uniform sampler2D d_bark : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float wind = 1.0;
varying vec3 light; varying vec3 wpos; varying float leaf; varying vec3 tint;
void vertex() {
	vec4 v = COLOR;           // mesh colour x instance colour: mesh r = openness, g = sway, b = leaf
	vec3 at = MODEL_MATRIX[3].xyz;
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 n = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float open = UV2.x; leaf = step(0.5, UV2.y); tint = v.rgb;
	float ph = at.x * 0.13 + at.z * 0.17;
	float g = 0.5 + 0.5 * sin(TIME * 0.21 - wpos.x * 0.018 + wpos.z * 0.011);      // gusts cross the square every half minute or so (city life, 18 Dec)
	float gust = new_look > 0.5 ? 0.04 + 0.075 * g * g : 0.035;
	vec3 sway = vec3(sin(TIME * 0.9 + ph) + 0.4 * sin(TIME * 3.1 + wpos.x * 1.3 + ph), 0.25 * sin(TIME * 2.3 + wpos.z * 1.7), cos(TIME * 0.8 + ph) + 0.4 * sin(TIME * 2.7 + wpos.z * 1.1)) * gust * wind * v.a;
	sway.xz += vec2(0.012 * new_look) * sin(TIME * 6.3 + wpos.y * 5.0 + ph * 3.0) * v.a * wind;      // leaves flutter
	VERTEX += (inverse(mat3(MODEL_MATRIX)) * sway);
	float up = n.y * 0.5 + 0.5;
	float sun = max(dot(n, SUN), 0.0);
	float lamp = max(dot(n, INSTANCE_CUSTOM.xyz) * 0.6 + 0.4, 0.0) * INSTANCE_CUSTOM.w;
	light = vec3(1.0) * (0.44 + 0.40 * up * up) * mix(0.50, 1.20, open);
	light += vec3(0.95, 0.42, 0.22) * sun * sun * open * 1.1;
	vec3 tw = vec3(0.0, 30.0, 0.0) - wpos; float far = length(tw);      // the tower is lit gold and shines on the trees around it
	light += vec3(1.25, 0.72, 0.26) * max(dot(n, tw / far), 0.0) * exp(-far / 70.0) * mix(0.3, 1.0, open);
	light += vec3(2.3, 1.15, 0.34) * lamp * mix(0.35, 1.0, open) * (1.0 - 0.85 * up);
#ifdef LIGHT
	light = photo_out((leaf > 0.5 ? tint * 2.1 * 0.48 : vec3(0.27, 0.245, 0.225)) * light, wpos);      // 0.48 = an average leaf, divided out again below
#endif
}
void fragment() {
	if (leaf > 0.5) {
		vec4 t = texture(spray, UV);
		vec2 px = fwidth(UV * 1024.0);
		float a = t.a * (1.0 + max(0.0, log2(max(max(px.x, px.y), 1.0))) * 0.35);     // far leaves would thin out
		ALPHA = a; ALPHA_SCISSOR_THRESHOLD = 0.42; ALPHA_ANTIALIASING_EDGE = 0.3; ALPHA_TEXTURE_COORDINATE = UV * 1024.0;
#ifdef LIGHT
		ALBEDO = light * pow(t.rgb / 0.48, vec3(1.1));
#else
		ALBEDO = photo_out(tint * t.rgb * 2.1 * light, wpos);
#endif
	} else {
		ALPHA = 1.0; ALPHA_SCISSOR_THRESHOLD = 0.42;
#ifdef LIGHT
		ALBEDO = light;
#else
		vec3 b = texture(d_bark, UV * vec2(1.0, 0.35)).rgb;
		ALBEDO = photo_out(vec3(0.27, 0.245, 0.225) * b.r * 2.0 * (1.0 + (b.g - 0.5) * 0.8) * light, wpos);
#endif
	}
#ifdef LIGHT
	if (view_mix > 0.0) ALBEDO = mix(ALBEDO, photo_back(view_at(wpos - CAMERA_POSITION_WORLD)), view_mix);
#endif
}
