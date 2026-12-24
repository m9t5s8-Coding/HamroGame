shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;

uniform vec4 colour : source_color = vec4(0.8, 0.95, 0.95, 1.0);
instance uniform float strength : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float t = floor(TIME * 8.0) / 8.0;
	float a = atan(p.y, p.x);
	float r = length(p);
	float edge = 0.9 + 0.06 * sin(a * 5.0 + t) + 0.03 * sin(a * 9.0 - t * 1.4);
	float band = step(0.55, sin(r * 9.0 + sin(a * 4.0 + t * 0.7) * 1.4 - t));
	ALBEDO = mix(colour.rgb, vec3(1.0), band);
	ALPHA = step(r, edge) * mix(0.35, 0.6, band) * strength;
}
