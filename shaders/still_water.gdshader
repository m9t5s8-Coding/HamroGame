shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

uniform vec4 asleep : source_color = vec4(0.12, 0.17, 0.2, 1.0);
uniform vec4 deep : source_color = vec4(0.12, 0.4, 0.47, 1.0);
uniform vec4 bright : source_color = vec4(1.0, 0.85, 0.54, 1.0);
instance uniform float awake : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 p = (UV - 0.5) * vec2(2.7, 3.7);
	float r = length(p);
	float ring = step(0.93, sin(r * 7.0 - floor(TIME * 10.0) / 10.0 * 2.5));
	vec3 lit = mix(deep.rgb, bright.rgb, ring * (1.0 - smoothstep(0.4, 1.9, r)));
	ALBEDO = mix(asleep.rgb, lit, awake);
}
