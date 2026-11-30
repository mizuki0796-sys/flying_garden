shader_type canvas_item;
render_mode unshaded, blend_disabled;

uniform vec2 world_start;
uniform vec2 world_size;

void fragment() {
	vec2 p = world_start + UV * world_size;
	vec2 contour = floor(p) + 0.5;
	float radius = length(contour);
	COLOR = vec4(0.0);
	if (radius >= 9985.0 && radius < 10000.0) {
		float outer_edge = 1.0;
		float wall_edge = 1.0;
		// Measure from square edges so the contact shadow follows each stair step.
		if (radius < 9987.0 || radius > 9998.0) {
			for (int y = -1; y <= 1; y++) {
				for (int x = -1; x <= 1; x++) {
					vec2 neighbor = contour + vec2(float(x),float(y));
					float gap = length(max(abs(p-neighbor)-0.5,vec2(0.0)));
					float r = length(neighbor);
					if (r < 9985.0) outer_edge = min(outer_edge,gap);
					if (r >= 10000.0) wall_edge = min(wall_edge,gap);
				}
			}
		}
		float body = mix(0.50,0.72,smoothstep(9985.0,10000.0,length(p)));
		float opacity = mix(0.24,body,smoothstep(0.0,0.45,outer_edge));
		opacity = mix(1.0,opacity,smoothstep(0.0,1.0,wall_edge));
		COLOR = vec4(vec3(0.23),opacity);
	}
}
