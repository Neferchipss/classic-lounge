shader_type sky;
#include "res://shaders/look.gdshaderinc"
#include "res://shaders/photo.gdshaderinc"
#include "res://shaders/view.gdshaderinc"
#include "res://shaders/life.gdshaderinc"
uniform sampler2D pano : filter_linear, repeat_enable; // HDRI from sky/make_hdri.py, glow at its centre
uniform float exposure = 0.1505; // brings the HDRI back to the look of the picture it came from
global uniform float sky_turn; // the opening seen from the air turns the sunset behind the tower (radians, clockwise); 0 = where it really sets
global uniform float sky_light; // below 1 = a later, deeper dusk (opening from the air)
global uniform float clouds; // 0..1, city life (scripts/life.gd): soft clouds drifting over the same sunset

// What the depth map of the last stop holds in this direction: log2 of the distance (sky = 14.3, i.e. 20 km). Only while life_test is on.
float far_log(vec3 d) {
	float el = degrees(asin(clamp(d.y, -1.0, 1.0))); if (el > 30.0) return 14.3;
	int c = int(round((atan(d.x, -d.z) / TAU + 0.5) * float(LIFE_COLS))) % LIFE_COLS; int r = clamp(int(round(life_row(el))), 0, LIFE_ROWS - 1);
	return texelFetch(life_far, ivec2(c, r), 0).r;
}

// Soft, slow clouds. base = the sky behind them; they take its colour, lit pink on the side of the glow, grey-blue away from it.
vec3 add_clouds(vec3 base, vec3 d) {
	if (d.y < 0.012 || clouds <= 0.0) return base;
	vec2 uv = d.xz / (d.y + 0.10) * 1.1 + vec2(life_t * 0.0035, life_t * 0.0012);
	float n = life_noise(uv) * 0.52 + life_noise(uv * 2.2 + 3.1) * 0.30 + life_noise(uv * 5.3 + 7.7) * 0.18;
	float dens = smoothstep(0.50, 0.80, n) * smoothstep(0.012, 0.10, d.y) * (1.0 - smoothstep(0.35, 0.75, d.y));
	float toward = pow(dot(normalize(d.xz + vec2(0.0001)), normalize(SUN.xz)) * 0.5 + 0.5, 2.0);
	float lum = dot(base, vec3(0.2126, 0.7152, 0.0722));
	vec3 lit = base * 1.18 + vec3(0.10, 0.035, 0.03) * toward * (1.0 - smoothstep(0.05, 0.4, d.y));      // catches the last light
	vec3 dark = mix(base, vec3(lum) * vec3(0.75, 0.78, 0.95), 0.5) * 0.78;
	return mix(base, mix(dark, lit, toward), dens * 0.55 * clouds);
}
void sky() {
	vec3 far = view_mix > 0.0 ? photo_back(view_at(EYEDIR)) : vec3(0.0);
	float fl = 0.0;
	if (view_mix > 0.0 && life_test > 0.5) {
		fl = far_log(EYEDIR);
		vec3 p = life_eye + EYEDIR * exp2(fl);
		float water = 1.0 - smoothstep(-6.0, -5.2, p.y);           // the Seine in the picture of the last stop moves too (as in relief.gdshader)
		if (water > 0.0 && fl < 14.0) {
			vec2 away = normalize(p.xz - life_eye.xz + vec2(0.001)); vec2 side = vec2(-away.y, away.x); float t = life_t;
			float a = life_noise(p.xz * 0.9 + vec2(t * 0.55, t * 0.2)) + 0.5 * life_noise(p.xz * 2.3 - vec2(t * 0.9, -t * 0.4)) - 0.75;
			float b = life_noise(p.xz * 0.6 + vec2(-t * 0.3, t * 0.45) + 9.0) - 0.5;
			vec3 q = p; q.xz += (away * a * 4.0 + side * b * 0.6) * water;
			far = photo_back(view_at(normalize(q - life_eye))) * (1.0 + (life_noise(p.xz * 1.6 + t * vec2(0.7, -0.4)) - 0.5) * 0.35 * water);
		}
		if (fl > 14.2) far = add_clouds(far, EYEDIR);
	}
	if (view_mix > 0.999) COLOR = far;
	else {
		float u = (atan(EYEDIR.x, -EYEDIR.z) - GLOW_YAW - sky_turn) / TAU + 0.5;
		float late = 1.0 - sky_light;
		float up = asin(clamp(EYEDIR.y, -1.0, 1.0)); up += up > 0.0 ? up * 1.4 * late * (1.0 - up / (PI * 0.5)) : 0.0;      // later: the blue has come down
		vec3 c = textureLod(pano, vec2(u, 0.5 - up / PI), 0.0).rgb * exposure * sky_light;
		float l = dot(c, vec3(0.2126, 0.7152, 0.0722));
		vec3 soft = mix(vec3(l), c, 0.80); soft.g += 0.16 * max(c.r - c.g, 0.0);                                     // and the red is embers, not paint
		vec3 own = add_clouds(mix(c, soft * vec3(0.82, 1.0, 1.35), min(late * 2.0, 1.0)), EYEDIR);
		COLOR = mix(to_screen(own), far, view_mix);
	}
}
