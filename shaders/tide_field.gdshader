shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// Drawn-looking water: hard-edged ripples redrawn at 12 fps.

uniform vec4 colour : source_color = vec4(0.18, 0.659, 0.878, 1.0);
uniform vec4 foam : source_color = vec4(0.85, 0.97, 1.0, 1.0);
instance uniform float strength : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float t = floor(TIME * 12.0) / 12.0;
	float a = atan(p.y, p.x);
	float r = length(p);
	float edge = 0.92 + 0.035 * sin(a * 7.0 + t * 2.0) + 0.025 * sin(a * 11.0 - t * 3.0);
	float curl = sin(r * 16.0 - t * 4.0 + sin(a * 3.0 + t) * 1.6);
	float lines = smoothstep(0.86, 0.93, curl) * step(r, edge - 0.08);
	float border = step(edge - 0.07, r) * step(r, edge);
	ALBEDO = mix(colour.rgb, foam.rgb, clamp(lines * 0.8 + border, 0.0, 1.0));
	ALPHA = step(r, edge) * mix(0.55, 0.95, clamp(lines + border, 0.0, 1.0)) * strength;
}
