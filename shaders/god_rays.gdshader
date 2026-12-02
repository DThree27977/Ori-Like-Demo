shader_type canvas_item;
render_mode unshaded, blend_add;

uniform vec4 ray_color : source_color = vec4(0.42, 0.90, 0.79, 1.0);
uniform float energy : hint_range(0.0, 6.0) = 1.7;
uniform float opacity : hint_range(0.0, 1.0) = 0.13;
uniform float slant : hint_range(-1.0, 1.0) = 0.38;
uniform float speed : hint_range(0.0, 0.2) = 0.018;
uniform float density : hint_range(3.0, 40.0) = 23.0;

float hash(float x) { return fract(sin(x * 127.1) * 43758.5453); }
float noise(float x) {
    float i = floor(x);
    float f = fract(x);
    f = f * f * (3.0 - 2.0 * f);
    return mix(hash(i), hash(i + 1.0), f);
}

void fragment() {
    float t = TIME * speed;
    float axis = UV.x + UV.y * slant;
    float broad = pow(noise(axis * density + t), 3.5);
    float fine = pow(noise(axis * density * 3.3 - t * 0.7), 7.0);
    float shafts = broad * 0.78 + fine * 0.22;
    float vertical = smoothstep(0.0, 0.10, UV.y)
        * (1.0 - smoothstep(0.28, 1.0, UV.y));
    float sides = smoothstep(0.0, 0.12, UV.x)
        * (1.0 - smoothstep(0.88, 1.0, UV.x));
    float dust = 0.84 + 0.16 * sin(UV.y * 31.0 + TIME * 0.24);
    COLOR = vec4(ray_color.rgb * energy,
        shafts * vertical * sides * dust * opacity * ray_color.a);
}
