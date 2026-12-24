shader_type spatial;
// Shared look for everything solid: two light bands and tinted ambient shadow.

uniform vec4 albedo : source_color = vec4(0.8, 0.8, 0.8, 1.0);
uniform float grid_strength : hint_range(0.0, 1.0) = 0.0;
uniform float grid_size = 2.0;
uniform float rim : hint_range(0.0, 1.0) = 0.0;
instance uniform float flash : hint_range(0.0, 1.0) = 0.0;

varying vec3 world_position;
varying vec3 world_normal;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

float grid_line(vec2 p) {
	vec2 g = abs(fract(p / grid_size - 0.5) - 0.5) * grid_size;
	vec2 w = fwidth(p) + 0.015;
	vec2 l = 1.0 - smoothstep(vec2(0.0), w * 1.5, g);
	return max(l.x, l.y);
}

void fragment() {
	vec3 colour = albedo.rgb;
	if (grid_strength > 0.0) {
		vec3 n = abs(world_normal);
		vec2 p = n.y > 0.6 ? world_position.xz : (n.x > n.z ? world_position.zy : world_position.xy);
		colour = mix(colour, colour * 1.35, grid_line(p) * grid_strength);
	}
	ALBEDO = mix(colour, vec3(1.0), flash);
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = vec3(flash) * 0.8 + colour * smoothstep(0.4, 0.5, edge) * rim;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	float facing = dot(NORMAL, LIGHT);
	float band = smoothstep(0.0, 0.06, facing) * 0.55 + smoothstep(0.42, 0.5, facing) * 0.45;
	DIFFUSE_LIGHT += band * ATTENUATION * LIGHT_COLOR / PI;
}
