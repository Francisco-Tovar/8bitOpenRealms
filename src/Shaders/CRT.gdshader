shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_nearest;
uniform float scanline_count : hint_range(0.0, 1080.0) = 256.0;
uniform float scanline_strength : hint_range(0.0, 1.0) = 0.3;
uniform float aberration_amount : hint_range(0.0, 10.0) = 1.0;

void fragment() {
    vec2 uv = SCREEN_UV;
    
    // Chromatic Aberration
    float offset = aberration_amount * (1.0 / VIEWPORT_SIZE.x);
    float r = texture(screen_texture, vec2(uv.x + offset, uv.y)).r;
    float g = texture(screen_texture, vec2(uv.x, uv.y)).g;
    float b = texture(screen_texture, vec2(uv.x - offset, uv.y)).b;
    
    vec4 color = vec4(r, g, b, 1.0);
    
    // Scanlines
    float scanline = sin(uv.y * scanline_count * 3.14159) * 0.5 + 0.5;
    color.rgb *= mix(1.0, scanline, scanline_strength);
    
    // Phosphor Glow (Basic)
    color.rgb *= 1.1; 
    
    COLOR = color;
}
