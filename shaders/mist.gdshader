shader_type canvas_item;
render_mode unshaded, blend_mix;

uniform vec4 mist_color : source_color = vec4(0.10, 0.40, 0.44, 1.0);
uniform float opacity : hint_range(0.0, 1.0) = 0.12;
uniform float speed = 0.025;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x),
        mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
    vec2 p = UV * vec2(7.0, 3.0) + vec2(TIME * speed, 0.0);
    float n = noise(p) * 0.65 + noise(p * 2.1) * 0.35;
    float edge = smoothstep(0.0, 0.20, UV.y)
        * (1.0 - smoothstep(0.55, 1.0, UV.y));
    edge *= smoothstep(0.0, 0.08, UV.x) * (1.0 - smoothstep(0.92, 1.0, UV.x));
    COLOR = vec4(mist_color.rgb, n * edge * opacity);
}
