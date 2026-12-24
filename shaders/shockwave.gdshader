shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;

uniform vec4 colour : source_color = vec4(1.0, 0.18, 0.494, 1.0);
instance uniform float fade : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	float up = 1.0 - UV.y;
	float crest = step(0.86, up);
	float teeth = step(up, 0.72 + 0.14 * step(0.5, fract(UV.x * 60.0)));
	ALBEDO = mix(colour.rgb, vec3(1.0, 0.9, 0.95), crest);
	ALPHA = max(crest * 0.95, teeth * mix(0.75, 0.15, up)) * fade;
}
