shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// Gale speaks in sweeping spirals.

uniform vec4 colour : source_color = vec4(0.56, 0.89, 0.69, 1.0);
instance uniform float strength : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float t = floor(TIME * 12.0) / 12.0;
	float a = atan(p.y, p.x);
	float r = length(p);
	float sweep = fract((a + r * 4.5 - t * 5.0) / TAU * 3.0);
	float stroke = smoothstep(0.62, 0.68, sweep) * (1.0 - smoothstep(0.86, 0.9, sweep)) * smoothstep(0.12, 0.3, r);
	float border = step(0.93, r);
	float mark = clamp(stroke + border, 0.0, 1.0);
	ALBEDO = mix(colour.rgb * 0.85, vec3(0.96, 1.0, 0.97), mark);
	ALPHA = step(r, 1.0) * mix(0.3, 0.92, mark) * strength;
}
