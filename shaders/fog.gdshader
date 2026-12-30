shader_type canvas_item;
render_mode unshaded, blend_add;
// Lägger solstrålarna och lampornas sken i luften, med dis som driver förbi.
uniform vec2 field = vec2(320.0, 180.0);
uniform float density = 0.2;
uniform float mist = 0.0;
uniform vec3 hor = vec3(0.7, 0.8, 1.0);
uniform sampler2D light_tex : filter_linear, repeat_disable;
uniform sampler2D ray_tex : filter_linear, repeat_disable;
uniform sampler2D noise_tex : filter_linear, repeat_enable;
void fragment() {
	vec2 p = SCREEN_UV * field;
	float f = texture(noise_tex, p / 170.0 + vec2(TIME * 0.012, -TIME * 0.004)).r;
	f *= texture(noise_tex, p / 70.0 - vec2(TIME * 0.015, TIME * 0.006)).r * 1.6;
	vec2 o = 1.6 / field;
	vec3 r = (texture(ray_tex, SCREEN_UV + o).rgb + texture(ray_tex, SCREEN_UV - o).rgb + texture(ray_tex, SCREEN_UV + vec2(o.x, -o.y)).rgb + texture(ray_tex, SCREEN_UV + vec2(-o.x, o.y)).rgb) * 0.25;
	vec3 c = r * (0.6 + f * 0.9) + texture(light_tex, SCREEN_UV).rgb * (0.35 + f * 1.3) * density;
	c += hor * mist * f * exp(-pow((p.y - 146.0) / 20.0, 2.0));       // markdimma på morgonen
	COLOR = vec4(c, 1.0);
}
