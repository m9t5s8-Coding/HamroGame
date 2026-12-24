shader_type spatial;
// Ground of Dhunvale. Vertex colour carries weights: r path, g field, b canal stone.

uniform vec4 grass : source_color = vec4(0.55, 0.72, 0.3, 1.0);
uniform vec4 grass_dark : source_color = vec4(0.46, 0.65, 0.28, 1.0);
uniform vec4 path : source_color = vec4(0.85, 0.71, 0.49, 1.0);
uniform vec4 field : source_color = vec4(0.86, 0.71, 0.33, 1.0);
uniform vec4 stone : source_color = vec4(0.56, 0.6, 0.58, 1.0);
uniform vec4 rock : source_color = vec4(0.55, 0.52, 0.49, 1.0);

varying vec3 world_position;
varying vec3 world_normal;

void vertex() {
	world_position = VERTEX;
	world_normal = NORMAL;
}

void fragment() {
	vec2 p = world_position.xz;
	float wobble = sin(p.x * 0.9 + sin(p.y * 0.6) * 1.7) * sin(p.y * 0.8 + sin(p.x * 0.5) * 2.0);
	float patches = sin(p.x * 0.11 + sin(p.y * 0.07) * 2.0) * sin(p.y * 0.13 + sin(p.x * 0.05) * 2.0);
	vec3 colour = mix(grass.rgb, grass_dark.rgb, step(0.18, patches + wobble * 0.08));
	float furrow = step(0.5, fract(p.y * 0.55));
	colour = mix(colour, field.rgb * mix(0.93, 1.05, furrow), step(0.5, COLOR.g));
	colour = mix(colour, path.rgb, step(0.5 + wobble * 0.08, COLOR.r));
	colour = mix(colour, rock.rgb, step(world_normal.y, 0.8 + wobble * 0.02));
	colour = mix(colour, stone.rgb * (0.94 + 0.08 * step(0.0, wobble)), step(0.5, COLOR.b));
	ALBEDO = colour;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	float facing = dot(NORMAL, LIGHT);
	float band = smoothstep(0.0, 0.06, facing) * 0.55 + smoothstep(0.42, 0.5, facing) * 0.45;
	DIFFUSE_LIGHT += band * ATTENUATION * LIGHT_COLOR / PI;
}
