shader_type canvas_item;

uniform sampler2D daylight : source_color, filter_nearest, repeat_disable;
uniform float wave : hint_range(0, 1.3) = 0.0;

void fragment() {
	vec2 uv = UV;
	float edge = wave + 0.025*sin(uv.y*21.0) + 0.009*sin(uv.y*82.0);
	float dark_side = 1.0 - smoothstep(edge-0.04,edge+0.04,uv.x);
	vec4 night = texture(TEXTURE, uv);
	vec4 sun = texture(daylight, vec2(0.09 + 0.82*uv.x, uv.y));
	float glimmer = (1.0 - smoothstep(0.0,0.031,abs(uv.x-edge))) * 0.22;
	COLOR = vec4(mix(sun.rgb,night.rgb,dark_side) + vec3(0.32,0.8,0.46)*glimmer,1.0);
}
