shader_type spatial;
render_mode blend_mix, depth_draw_always, cull_back, specular_schlick_ggx;

uniform vec4 deep_color : hint_color = vec4(0.01, 0.09, 0.17, 1.0);
uniform vec4 shallow_color : hint_color = vec4(0.04, 0.30, 0.42, 1.0);
uniform vec4 foam_color : hint_color = vec4(0.82, 0.92, 0.96, 1.0);
uniform float wave_scale = 0.22;
uniform float wave_speed = 0.75;
uniform float wave_height = 0.16;
uniform float wave_strength = 1.0;

varying vec3 world_position;

float wave_height_at(vec2 p, float t) {
	float h = sin(p.x * 0.35 + t * 0.9) * 0.45;
	h += sin(p.y * 0.48 - t * 1.15) * 0.32;
	h += sin((p.x + p.y) * 0.71 + t * 1.7) * 0.23;
	return h;
}

void vertex() {
	vec3 world = (WORLD_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_position = world;
	VERTEX.y += wave_height_at(world.xz * wave_scale, TIME * wave_speed) * wave_height;
}

void fragment() {
	vec2 p = world_position.xz * wave_scale;
	float t = TIME * wave_speed;
	float center = wave_height_at(p, t);
	float dx = wave_height_at(p + vec2(0.35, 0.0), t) - center;
	float dz = wave_height_at(p + vec2(0.0, 0.35), t) - center;
	vec3 normal_world = normalize(vec3(-dx * wave_strength, 0.55, -dz * wave_strength));
	vec3 normal_view = normalize((CAMERA_MATRIX * vec4(normal_world, 0.0)).xyz);
	NORMAL = normal_view;
	vec3 camera_world = (INV_CAMERA_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec3 view_world = normalize(camera_world - world_position);
	float fresnel = pow(1.0 - clamp(dot(normal_world, view_world), 0.0, 1.0), 3.5);
	float glint = smoothstep(0.55, 0.95, center * 0.5 + 0.5);
	ALBEDO = mix(shallow_color.rgb, deep_color.rgb, clamp(fresnel * 1.4 + 0.18, 0.0, 1.0));
	ROUGHNESS = 0.06;
	METALLIC = 0.35;
	SPECULAR = 0.85;
	EMISSION = foam_color.rgb * (0.015 + glint * 0.035);
}
