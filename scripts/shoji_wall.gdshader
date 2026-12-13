shader_type spatial;
render_mode cull_disabled;

uniform vec3 paper_col : source_color = vec3(0.96, 0.90, 0.76);
uniform vec3 wood_col : source_color = vec3(0.16, 0.09, 0.05);
uniform vec2 grid_scale = vec2(2.2, 2.2);
uniform float frame_thick = 0.09;
uniform float glow_strength = 0.55;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = vec2((wpos.x + wpos.z) * grid_scale.x, wpos.y * grid_scale.y);
	vec2 f = fract(p);
	float gx = step(frame_thick, f.x) * step(frame_thick, 1.0 - f.x);
	float gy = step(frame_thick, f.y) * step(frame_thick, 1.0 - f.y);
	float is_paper = gx * gy;

	// Thicker structural cedar beam every 4 panes horizontally & vertically
	vec2 bf = fract(p * 0.25);
	float bx = step(0.035, bf.x) * step(0.035, 1.0 - bf.x);
	float by = step(0.035, bf.y) * step(0.035, 1.0 - bf.y);
	is_paper *= bx * by;

	// Subtle warm paper gradient (brighter toward top)
	float grad = clamp(0.84 + wpos.y * 0.015, 0.78, 1.05);
	vec3 col = mix(wood_col, paper_col * grad, is_paper);
	ALBEDO = col;
	EMISSION = paper_col * is_paper * glow_strength;
	ROUGHNESS = mix(0.68, 0.92, is_paper);
}
