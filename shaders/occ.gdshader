shader_type canvas_item;
render_mode unshaded, blend_add;
// Silhuetter till skuggkartan.
uniform vec3 mask = vec3(1.0, 0.0, 0.0);
void fragment() { COLOR = vec4(mask, step(0.4, COLOR.a)); }
