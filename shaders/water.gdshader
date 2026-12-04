shader_type canvas_item;
render_mode unshaded;

// Snapshot must be taken AFTER the world/player, BEFORE this surface/UI.
uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear;
uniform vec2 shore_start_uv = vec2(0.0, 0.5);
uniform vec2 shore_end_uv = vec2(1.0, 0.5);
uniform vec2 deep_point_uv = vec2(0.0, 1.0);
uniform vec2 water_size = vec2(1000.0, 260.0);
uniform vec4 shallow_color : source_color = vec4(0.025, 0.15, 0.18, 1.0);
uniform vec4 deep_color : source_color = vec4(0.006, 0.022, 0.055, 1.0);
uniform vec4 foam_color : source_color = vec4(0.45, 1.0, 0.85, 1.0);
uniform float reflection_strength : hint_range(0.0, 1.0) = 0.72;
uniform float wave_pixels : hint_range(0.0, 12.0) = 2.4;
uniform float wave_speed : hint_range(0.0, 3.0) = 0.7;
uniform float foam_width : hint_range(0.5, 12.0) = 3.0;
uniform float foam_energy : hint_range(0.0, 4.0) = 1.6;

void fragment() {
	vec2 screen_size = 1.0 / SCREEN_PIXEL_SIZE;
	vec2 origin = shore_start_uv * screen_size;
	vec2 tangent = normalize((shore_end_uv - shore_start_uv) * screen_size);
	vec2 normal = vec2(-tangent.y, tangent.x);
	if (dot(normal, (deep_point_uv - shore_start_uv) * screen_size) < 0.0) {
		normal = -normal;
	}
	vec2 pixel = SCREEN_UV * screen_size;
	float depth_px = max(dot(pixel - origin, normal), 0.0);
	float x = UV.x * water_size.x;
	float y = UV.y * water_size.y;
	float t = TIME * wave_speed;
	float ripple = sin(x * 0.035 + y * 0.09 - t * 1.8)
		+ 0.45 * sin(x * 0.079 - y * 0.055 + t * 2.3);
	float amplitude = wave_pixels * smoothstep(0.0, 20.0, depth_px);
	// Reflect about the actual projected waterline, including camera rotation.
	vec2 reflected_pixel = pixel - 2.0 * depth_px * normal;
	reflected_pixel += tangent * ripple * amplitude;
	reflected_pixel += normal * sin(x * 0.025 + t) * amplitude * 0.25;
	vec2 reflected_uv = reflected_pixel * SCREEN_PIXEL_SIZE;
	// Out-of-screen samples fade to water instead of smearing edge pixels.
	vec2 border = min(reflected_uv, vec2(1.0) - reflected_uv);
	float valid = smoothstep(0.0, 0.018, min(border.x, border.y));
	vec3 reflection = texture(screen_texture, clamp(reflected_uv, vec2(0.001), vec2(0.999))).rgb;
	vec3 base = mix(shallow_color.rgb, deep_color.rgb, smoothstep(0.0, 0.9, UV.y));
	float fresnel = mix(1.0, 0.3, smoothstep(0.0, 1.0, UV.y));
	vec3 color = mix(base, reflection * vec3(0.78, 0.94, 1.0), reflection_strength * fresnel * valid);
	float edge = foam_width * (0.85 + 0.2 * sin(x * 0.07 + t * 1.3));
	float foam = 1.0 - smoothstep(edge, edge + 1.5, y);
	float flecks = pow(max(0.0, sin(x * 0.12 - t) * sin(x * 0.043 + t * 0.7)), 8.0);
	float foam_band = exp(-pow((y - edge * 2.4) / 2.0, 2.0)) * flecks;
	color += foam_color.rgb * foam_energy * (foam * 0.65 + foam_band);
	float glimmer = pow(max(0.0, ripple * 0.66), 12.0) * exp(-y / 80.0);
	color += foam_color.rgb * glimmer * 0.1;
	COLOR = vec4(color, 1.0);
}
