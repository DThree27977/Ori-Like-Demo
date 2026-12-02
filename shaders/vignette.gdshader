shader_type canvas_item;
render_mode unshaded;

uniform float strength : hint_range(0.0, 1.0) = 0.52;

void fragment() {
    vec2 p = UV * 2.0 - 1.0;
    float edge = smoothstep(0.40, 1.25, length(p * vec2(0.83, 1.0)));
    COLOR = vec4(0.002, 0.009, 0.025, edge * strength);
}
