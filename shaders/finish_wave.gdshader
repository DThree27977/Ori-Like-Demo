shader_type canvas_item;
render_mode unshaded, blend_add;
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform vec2 origin = vec2(0.5);
uniform float aspect = 1.77778;
void fragment() {
	vec2 p = (UV - origin) * vec2(aspect, 1.0);
	float radius = progress * 3.0;
	float ring = exp(-pow((length(p) - radius) / 0.075, 2.0));
	float veil = (1.0 - smoothstep(0.0, radius + 0.01, length(p))) * 0.14;
	float fade = smoothstep(0.0, 0.08, progress) * (1.0 - smoothstep(0.65, 1.0, progress));
	COLOR = vec4(vec3(0.65, 1.0, 0.84) * 1.6, (ring * 0.65 + veil) * fade);
}
