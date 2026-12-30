shader_type canvas_item;
render_mode unshaded;
// Björkens krona: löv som var för sig får plats, färg och fladder från INSTANCE_ID.
#include "res://shaders/inc.gdshaderinc"
uniform float sway = 0.0;
uniform float wind = 0.1;
uniform float count = 900.0;
varying flat vec3 tint;
float h(float n) { return fract(sin(mod(n, 991.0) * 12.9898 + 3.1) * 43758.5453); }
void vertex() {
	float id = float(INSTANCE_ID);
	float k = id / count;
	float a = h(id * 1.7) * TAU;
	float r = sqrt(h(id * 3.1 + 2.0)) * (0.82 + 0.26 * sin(a * 5.0 + 1.0) * 0.6);
	vec2 o = vec2(cos(a) * 25.0, sin(a) * 31.0) * r;
	if (o.y > 8.0) o.y += (o.y - 8.0) * 0.55;
	float bend = sway * (0.4 + (1.0 - (o.y + 27.0) / 54.0) * 0.6);
	float fl = sin(TIME * (4.0 + 5.0 * abs(wind)) + id * 1.9);
	vec2 at = vec2(222.0, 80.0) + o + vec2(bend + fl * (0.25 + abs(wind) * 0.9), fl * 0.2);
	float rot = h(id * 4.3) * TAU + fl * (0.3 + abs(wind) * 0.8);
	float turn = 0.55 + 0.45 * abs(cos(TIME * 1.7 + id));
	vec2 v = VERTEX * vec2(3.4, 4.8 * turn) * (0.75 + 0.55 * h(id * 5.9));
	VERTEX = mat2(vec2(cos(rot), sin(rot)), vec2(-sin(rot), cos(rot))) * v + at + vec2(ox, 0.0);
	vec2 s = normalize(sunp - vec2(222.0, 83.0));
	float side = dot(o / vec2(24.0, 32.0), s) * 0.5 + 0.5;
	vec3 g = mix(vec3(0.17, 0.42, 0.13), vec3(0.56, 0.78, 0.26), clamp(k * 0.55 + side * 0.45 + (h(id * 8.3) - 0.5) * 0.35, 0.0, 1.0));
	g = mix(g, vec3(0.92, 0.95, 1.0), snow * step(0.55, h(id * 9.1)) * 0.8);
	vec3 L = textureLod(light_tex, clamp((at + vec2(ox, 0.0)) / field, vec2(0.0), vec2(1.0)), 0.0).rgb;
	tint = g * (amb + sun * (0.25 + side * 1.0) + L * 0.8);
}
void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float w = 0.72 * (1.0 - q.y * q.y) * (1.0 - 0.3 * q.y);
	float a = smoothstep(w, w - 0.16, abs(q.x));
	COLOR = vec4(tint * (0.88 + 0.22 * step(0.0, q.x)) * (1.0 - 0.2 * smoothstep(0.1, 0.0, abs(q.x))), a);
}
