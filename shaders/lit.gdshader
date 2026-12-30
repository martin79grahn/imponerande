shader_type canvas_item;
render_mode unshaded;
// Allt som ritas för hand. grain 1: hus, tak, kullar och granar med PBR-kartor. grain 0: figurer, studsmattor och
// staket, som rundas av lutningen i skuggkartans silhuett så att de fångar ljuset.
#include "res://shaders/inc.gdshaderinc"
uniform float grain = 0.0;
uniform float boost = 1.0;            // figurerna syns bättre på natten
uniform float snowy = 0.75;
uniform float chan = 0.0;            // vilken kanal i skuggkartan som är den egna silhuetten
uniform float haze = 0.0;            // luftperspektiv
uniform vec3 hazec = vec3(0.7, 0.85, 1.0);
uniform vec2 tile_size = vec2(40.0);
uniform sampler2D tex_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_orm : filter_linear_mipmap_anisotropic, repeat_enable;
float sil(vec2 uv) { vec2 o = texture(occ_tex, uv).rg; return mix(o.r, o.g, chan); }
void fragment() {
	vec4 c = COLOR;
	vec2 suv = SCREEN_UV;
	vec2 p = game(suv);
	vec3 L = texture(light_tex, suv).rgb;
	vec2 lamp = toward_lamp(suv);
	vec3 base = c.rgb;
	vec3 n = vec3(0.0, 0.0, 1.0);
	float ao = 1.0;
	float rough = 0.75;
	if (grain > 0.5) {
		vec2 uv = p / tile_size;
		vec3 orm = texture(tex_orm, uv).rgb;
		n = normalize(texture(tex_n, uv).rgb * 2.0 - 1.0);
		base *= texture(tex_a, uv).rgb * 1.22;
		ao = orm.r;
		rough = mix(orm.g, orm.g * 0.55, wet);
		base = mix(base, vec3(0.93, 0.96, 1.0), snow * smoothstep(0.25, 0.6, n.y + 0.32) * snowy);
	} else {
		for (int i = 1; i <= 2; i++) {
			vec2 o = float(i) * 1.3 / field;
			n.x += (sil(suv - vec2(o.x, 0.0)) - sil(suv + vec2(o.x, 0.0))) * 0.42;
			n.y += (sil(suv + vec2(0.0, o.y)) - sil(suv - vec2(0.0, o.y))) * 0.42;
		}
		n = normalize(n);
	}
	vec3 col = boost * shade(base, n, ao, rough, L, lamp, p);
	col = mix(col, hazec, haze);
	COLOR = vec4(col, c.a);
}
