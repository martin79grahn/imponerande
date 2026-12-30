shader_type canvas_item;
render_mode unshaded;
// Ljusslingan mellan stugan, björken och flaggstången (main.gd ritar tråden längs samma kurva).
#include "res://shaders/inc.gdshaderinc"
uniform float power = 0.0;
varying flat vec3 tint;
varying flat float on;
const float COUNT = 26.0;
void vertex() {
	float u = (float(INSTANCE_ID) + 0.5) / COUNT;
	float x = mix(80.0, 302.0, u);
	float k = x < 222.0 ? (x - 80.0) / 142.0 : (x - 222.0) / 80.0;
	float y = mix(x < 222.0 ? 97.0 : 104.0, x < 222.0 ? 104.0 : 92.0, k) + 11.0 * 4.0 * k * (1.0 - k) * (x < 222.0 ? 1.0 : 0.7);
	vec3 pal[4] = { vec3(1.0, 0.78, 0.38), vec3(1.0, 0.45, 0.42), vec3(0.50, 0.85, 1.0), vec3(0.65, 1.0, 0.55) };
	tint = pal[INSTANCE_ID % 4];
	on = power * (0.82 + 0.18 * sin(TIME * (1.3 + fract(float(INSTANCE_ID) * 0.37)) + float(INSTANCE_ID) * 2.1));
	VERTEX = VERTEX * 11.0 + vec2(x + ox, y + 1.3);
}
void fragment() {
	float d = length((UV * 2.0 - 1.0) * vec2(5.5, 4.8));
	float core = smoothstep(1.5, 1.1, d);
	vec3 c = mix(tint * mix(0.55 * (amb + sun * 0.5), vec3(1.25), on), vec3(1.2), core * on * 0.5 * smoothstep(1.2, 0.0, d));
	COLOR = vec4(c, max(core, exp(-d * 0.75) * 0.55 * on * smoothstep(5.0, 3.0, d)));
}
