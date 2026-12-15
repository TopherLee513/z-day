shader_type spatial;
render_mode unshaded, blend_add, cull_disabled;

uniform vec4 tint : source_color = vec4(0.45, 1.0, 0.72, 1.0);

void fragment() {
	float pulse = 0.72 + 0.28 * sin(TIME * 4.2);
	ALBEDO = tint.rgb * pulse;
	ALPHA = 0.7 + 0.25 * pulse;
}
