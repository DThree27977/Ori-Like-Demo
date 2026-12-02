shader_type canvas_item;
render_mode unshaded, blend_mix;

uniform vec4 root_color : source_color = vec4(0.015, 0.12, 0.12, 1.0);
uniform vec4 tip_color : source_color = vec4(0.28, 0.89, 0.54, 1.0);
uniform float energy : hint_range(0.0, 8.0) = 2.3;
uniform float sway_pixels : hint_range(0.0, 24.0) = 7.0;
uniform float wind_speed : hint_range(0.0, 5.0) = 1.4;
uniform float spatial_frequency = 0.018;
varying float phase;

void vertex() {
    // Explicit polygon UV: roots y=1, tips y=0. Never divide by TEXTURE_PIXEL_SIZE.
    float tip = clamp(1.0 - UV.y, 0.0, 1.0);
    vec2 world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
    phase = world.x * spatial_frequency;
    float wave = sin(TIME * wind_speed + phase)
        + 0.35 * sin(TIME * wind_speed * 1.73 + phase * 1.9);
    VERTEX.x += wave * sway_pixels * tip * tip;
}

void fragment() {
    float tip = clamp(1.0 - UV.y, 0.0, 1.0);
    float light = smoothstep(0.52, 1.0, tip);
    float pulse = 0.93 + 0.07 * sin(TIME * 1.1 + phase);
    COLOR = vec4(mix(root_color.rgb, tip_color.rgb * energy * pulse, light), 1.0);
}
