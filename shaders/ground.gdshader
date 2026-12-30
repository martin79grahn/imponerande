shader_type canvas_item;
render_mode unshaded;
// Gräsmattan i perspektiv, och i duellen havet och landsvägen. PBR-kartor, mjuka skuggor, väta och snö.
#include "res://shaders/inc.gdshaderinc"
uniform float duel = 0.0;
uniform vec3 hor = vec3(0.7, 0.85, 1.0);
uniform vec4 blobs[5];                // skuggor: x, y, halva bredden, styrka
uniform sampler2D tex_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_orm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D road_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D road_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise_tex : filter_linear, repeat_enable;
void fragment() {
	vec2 suv = SCREEN_UV;
	vec2 p = game(suv);
	vec3 L = texture(light_tex, suv).rgb;
	vec2 lamp = toward_lamp(suv);
	float z = 62.0 / (p.y - 98.0);
	vec2 uv = vec2((p.x - 160.0) * z, z * 150.0) / 58.0;
	vec3 orm = texture(tex_orm, uv).rgb;
	vec3 n = normalize(texture(tex_n, uv).rgb * 2.0 - 1.0);
	float patches = texture(noise_tex, uv * 0.23).r;
	vec3 base = mix(vec3(0.24, 0.52, 0.15), vec3(0.42, 0.68, 0.20), patches) * texture(tex_a, uv).rgb * 1.5;
	float stripe = step(0.5, fract((p.x - 160.0) * z / 34.0 + 0.25));      // nyklippta ränder
	base *= mix(1.0, 0.92 + 0.14 * stripe, 1.0 - duel);
	float ao = orm.r;
	float rough = mix(0.85, 0.5, wet);
	base = mix(base, vec3(0.92, 0.95, 1.0), snow * smoothstep(0.15, 0.7, patches + n.y * 0.4 + 0.25) * 0.85);
	float road = duel * smoothstep(119.6, 120.2, p.y) * smoothstep(129.4, 128.8, p.y);
	if (road > 0.0) {
		vec2 ruv = vec2(p.x / 26.0, (p.y - 120.0) / 9.0);
		vec3 rb = vec3(0.30, 0.30, 0.335) * texture(road_a, ruv).rgb * 1.2;
		float edge = smoothstep(0.55, 0.3, abs(p.y - 120.9)) + smoothstep(0.55, 0.3, abs(p.y - 128.1));
		float mid = smoothstep(0.6, 0.35, abs(p.y - 124.5)) * step(fract(p.x / 14.0), 0.5);
		rb = mix(rb, vec3(0.88, 0.86, 0.78), clamp(edge * 0.7 + mid, 0.0, 1.0) * 0.85);
		base = mix(base, rb, road);
		n = normalize(mix(n, texture(road_n, ruv).rgb * 2.0 - 1.0, road));
		rough = mix(rough, mix(0.7, 0.12, wet), road);
		ao = mix(ao, 1.0, road);
	}
	float sh = 0.0;
	for (int i = 0; i < 5; i++) {
		vec4 b = blobs[i];
		vec2 d = (p - b.xy) / vec2(b.z, max(b.z * 0.16, 2.5));
		sh = max(sh, smoothstep(1.25, 0.35, length(d)) * b.w);
	}
	vec3 col = shade(base, n, ao, rough, L, lamp, p);
	col *= 1.0 - sh * 0.62;
	col += hor * wet * road * (0.22 + n.y * 0.4);      // våt asfalt speglar himlen
	col = mix(col, hor * (amb + sun * 0.4), duel * smoothstep(135.0, 113.0, p.y) * 0.22);
	COLOR = vec4(col, 1.0);
}
