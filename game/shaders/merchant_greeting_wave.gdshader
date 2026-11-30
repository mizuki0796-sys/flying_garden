shader_type canvas_item;
uniform float swing = 0.0;

void fragment() {
	// Source-atlas pixels around the glove. Keep the cuff and face fixed.
	vec2 p = UV / TEXTURE_PIXEL_SIZE;
	float palm = (1.0 - smoothstep(110.0,145.0,p.x))
		* smoothstep(1045.0,1061.0,p.y)
		* (1.0 - smoothstep(1128.0,1150.0,p.y));
	float a = swing * palm;
	vec2 wrist = vec2(89.0,1141.0);
	vec2 q = p - wrist;
	vec2 sample_pos = wrist + vec2(q.x*cos(a)+q.y*sin(a), -q.x*sin(a)+q.y*cos(a));
	COLOR = texture(TEXTURE, sample_pos * TEXTURE_PIXEL_SIZE);
}
