// Light for things the guest holds: the cabin picture all around (probe) + ceiling lamp + last of the sun + toast glow.
#include "res://shaders/look.gdshaderinc"
#include "res://shaders/surface.gdshaderinc"
global uniform vec3 cabin_pos;
global uniform float toast_glow;

void lamp(int i, vec3 p, out vec3 to, out vec3 c) {
	if (i == 0) { to = SUN; c = vec3(0.55, 0.22, 0.11); return; }
	vec3 at = i == 1 ? vec3(0.0, 2.2, 0.0) : i == 2 ? vec3(-0.85, 1.3, -0.5) : vec3(0.85, 1.3, -0.5);
	c = i == 1 ? vec3(0.66, 0.56, 0.46) : (i == 3 ? vec3(1.0, 0.55, 0.12) : vec3(1.0, 0.04, 0.05)) * toast_glow;
	vec3 d = cabin_pos + at - p;
	float l = length(d);
	float k = clamp(1.0 - l / (i == 1 ? 3.2 : 2.2), 0.0, 1.0);
	to = d / max(l, 0.01);
	c *= k * k * 2.2;
}
