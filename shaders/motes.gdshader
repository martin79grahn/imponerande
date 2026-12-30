shader_type canvas_item;
render_mode unshaded, blend_add;
// Frön som svävar i solstrålarna på dagen och eldflugor på natten.
#include "res://shaders/inc.gdshaderinc"
uniform float night = 0.0;
uniform float dry = 1.0;
uniform float wind = 0.1;
uniform sampler2D ray_tex : filter_linear, repeat_disable;
varying flat vec3 glow;
float h(float n) { return fract(sin(mod(n, 991.0) * 12.9898 + 3.1) * 43758.5453); }
void vertex() {
	float id = float(INSTANCE_ID);
	float a = h(id);
	bool fly = INSTANCE_ID % 4 == 0;
	vec2 area = vec2(field.x + 20.0, fly ? 62.0 : 170.0);
	vec2 p = vec2(h(id * 1.7), h(id * 2.9 + 5.0)) * area + vec2((fly ? 0.0 : 5.0 * sign(wind)) + 3.0 * (a - 0.5), fly ? 0.0 : 1.6 * (a - 0.3)) * TIME;
	p += vec2(sin(TIME * (0.5 + a) + id), cos(TIME * (0.4 + a * 0.6) + id * 2.0)) * (fly ? 7.0 : 4.0);
	p = mod(p, area) + vec2(-10.0, fly ? 98.0 : 0.0);
	if (fly) {
		float blink = pow(max(sin(TIME * (0.9 + a) + id * 4.0), 0.0), 2.0);
		glow = vec3(0.85, 1.1, 0.30) * blink * smoothstep(0.45, 1.0, night) * dry;
		VERTEX *= 4.4;
	} else {
		glow = textureLod(ray_tex, clamp(p / field, vec2(0.0), vec2(1.0)), 0.0).rgb * (0.3 + 0.7 * h(id * 5.3)) * 1.5 * dry;
		VERTEX *= 0.7 + 1.3 * a * a;
	}
	VERTEX += p;
}
void fragment() {
	float d = length(UV * 2.0 - 1.0);
	COLOR = vec4(glow * (smoothstep(1.0, 0.1, d) * 0.6 + smoothstep(0.35, 0.1, d)), 1.0);
}
