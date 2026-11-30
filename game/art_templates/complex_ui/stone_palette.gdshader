shader_type canvas_item;
render_mode unshaded;

uniform sampler2D stone_mask : filter_nearest;

void fragment() {
	vec4 original = texture(TEXTURE, UV);
	if (texture(stone_mask, UV).r > 0.5) {
		float value = max(original.r, max(original.g, original.b));
		vec3 stone = mix(vec3(0.294, 0.267, 0.333), vec3(0.447, 0.424, 0.486), smoothstep(0.32, 0.45, value));
		stone = mix(stone, vec3(0.596, 0.580, 0.596), smoothstep(0.49, 0.60, value));
		stone = mix(stone, vec3(0.737, 0.710, 0.675), smoothstep(0.65, 0.75, value));
		COLOR = vec4(stone, original.a);
	} else {
		COLOR = original;
	}
}
