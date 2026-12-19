shader_type canvas_item;
render_mode unshaded;

uniform sampler2D scene : hint_screen_texture, repeat_disable, filter_nearest;
uniform float amount : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	vec3 original = texture(scene, SCREEN_UV).rgb;
	float grey = dot(original, vec3(0.299, 0.587, 0.114));
	vec2 edge = SCREEN_UV - vec2(0.5);
	float light = (grey * 1.13 + 0.027) * (1.0 - 0.85 * dot(edge, edge));
	COLOR = vec4(mix(original, vec3(light), amount), 1.0);
}
