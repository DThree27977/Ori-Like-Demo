shader_type canvas_item;
render_mode unshaded, blend_add;

uniform float energy : hint_range(0.0, 8.0) = 2.0;

void fragment() {
    // COLOR already includes the texture and CanvasItem/particle tint.
    COLOR.rgb *= energy;
}
