shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// Still water of the Hush: flat colour with a few slow drawn ripples.

uniform vec4 colour : source_color = vec4(0.09, 0.33, 0.42, 1.0);
uniform vec4 line_colour : source_color = vec4(0.42, 0.78, 0.76, 1.0);
uniform bool round_edge = true;
varying vec3 world_position;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float t = floor(TIME * 8.0) / 8.0;
	vec2 p = world_position.xz;
	float wave = sin(p.x * 0.9 + sin(p.y * 0.7 + t * 0.5) * 1.8 + t * 0.4) * sin(p.y * 0.8 + sin(p.x * 0.5 - t * 0.3) * 2.0);
	float line = smoothstep(0.86, 0.9, wave) * (1.0 - smoothstep(0.95, 0.98, wave));
	ALBEDO = mix(colour.rgb, line_colour.rgb, line * 0.7);
	ALPHA = (round_edge ? step(length(UV - 0.5), 0.5) : 1.0) * mix(0.62, 0.8, line);
}
