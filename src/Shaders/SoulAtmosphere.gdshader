shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_nearest;
uniform float vignette_strength : hint_range(0.0, 1.0) = 0.36;
uniform float vignette_softness : hint_range(0.05, 1.0) = 0.62;
uniform vec3 vignette_color : source_color = vec3(0.05, 0.04, 0.11);
uniform float warmth : hint_range(-0.2, 0.2) = 0.03;
uniform float contrast : hint_range(0.8, 1.3) = 1.05;
uniform float saturation : hint_range(0.7, 1.4) = 1.08;

void fragment() {
	vec2 uv = SCREEN_UV;
	vec3 col = texture(screen_texture, uv).rgb;

	// Subtle warm contrast & fantasy saturation polish
	col = (col - 0.5) * contrast + 0.5;
	float luma = dot(col, vec3(0.299, 0.587, 0.114));
	col = mix(vec3(luma), col, saturation);
	col.r += warmth * 0.7;
	col.g += warmth * 0.35;
	col.b -= warmth * 0.3;

	// Soft dark-indigo cinematic edge vignette
	vec2 centered = uv - vec2(0.5);
	float dist = length(centered * vec2(1.15, 1.0));
	float vig = smoothstep(vignette_softness - 0.32, vignette_softness + 0.18, dist);
	col = mix(col, vignette_color, clamp(vig * vignette_strength, 0.0, 1.0));

	COLOR = vec4(clamp(col, 0.0, 1.0), 1.0);
}
