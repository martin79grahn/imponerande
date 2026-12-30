shader_type canvas_item;
render_mode unshaded;
// Regn och snö: dropparna räknar ut sin bana från INSTANCE_ID och TIME.
#include "res://shaders/inc.gdshaderinc"
uniform float amount = 0.0;           // hur många av instanserna som syns
uniform float flakes = 0.0;           // 1 = snö
uniform float wind = 0.1;
varying flat vec3 tint;
varying flat float alpha;
float h(float n) { return fract(sin(mod(n, 991.0) * 12.9898 + 3.1) * 43758.5453); }
void vertex() {
	float id = float(INSTANCE_ID);
	float near = h(id * 3.3);
	vec2 area = field + vec2(40.0, 20.0);
	vec2 vel = flakes > 0.5 ? vec2(wind * 24.0, 15.0 + 18.0 * near) : vec2(wind * 90.0, 210.0 + 110.0 * near);
	vec2 p = vec2(h(id * 1.7), h(id * 2.9 + 5.0)) * area + vel * TIME;
	if (flakes > 0.5) p.x += sin(TIME * (0.8 + near) + id) * 5.0;
	p = mod(p, area) - vec2(20.0, 10.0);
	vec2 v = VERTEX;
	if (flakes > 0.5) v *= 1.1 + 2.1 * near * near;
	else { vec2 d = normalize(vel); v = d * (VERTEX.y * (6.0 + 8.0 * near)) + vec2(d.y, -d.x) * VERTEX.x * (0.35 + 0.35 * near); }
	VERTEX = id < amount ? v + p : vec2(-50.0);
	vec3 L = textureLod(light_tex, clamp(p / field, vec2(0.0), vec2(1.0)), 0.0).rgb;
	tint = (flakes > 0.5 ? vec3(0.98) : vec3(0.75, 0.85, 1.0)) * (amb * 1.1 + sun * 0.3 + L * 1.2);
	alpha = flakes > 0.5 ? 0.5 + 0.45 * near : 0.22 + 0.3 * near;
}
void fragment() {
	float d = length(UV * 2.0 - 1.0);
	COLOR = vec4(tint, alpha * (flakes > 0.5 ? smoothstep(1.0, 0.45, d) : smoothstep(0.5, 0.2, abs(UV.x - 0.5)) * smoothstep(0.0, 0.5, UV.y)));
}
