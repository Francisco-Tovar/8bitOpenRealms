shader_type canvas_item;

uniform vec4 outline_color : source_color = vec4(0.0, 0.5, 1.0, 1.0); // Default Blue
uniform float width : hint_range(0.0, 5.0) = 1.0;

void fragment() {
	vec4 vertex_color = COLOR;
	vec4 color = texture(TEXTURE, UV);
	
	vec2 size = TEXTURE_PIXEL_SIZE * width;
	float a = 0.0;
	a += texture(TEXTURE, UV + vec2(-size.x, 0)).a;
	a += texture(TEXTURE, UV + vec2(size.x, 0)).a;
	a += texture(TEXTURE, UV + vec2(0, -size.y)).a;
	a += texture(TEXTURE, UV + vec2(0, size.y)).a;
	a += texture(TEXTURE, UV + vec2(-size.x, -size.y)).a;
	a += texture(TEXTURE, UV + vec2(size.x, size.y)).a;
	a += texture(TEXTURE, UV + vec2(-size.x, size.y)).a;
	a += texture(TEXTURE, UV + vec2(size.x, -size.y)).a;
	a = min(a, 1.0);
	
	vec4 final_outline = mix(vec4(outline_color.rgb, 0.0), outline_color, a);
	COLOR = mix(final_outline, color * vertex_color, color.a);
}
