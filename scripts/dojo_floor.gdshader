shader_type spatial;
render_mode cull_back;

uniform vec3 wood_a : source_color = vec3(0.46, 0.30, 0.17);
uniform vec3 wood_b : source_color = vec3(0.36, 0.22, 0.12);
uniform vec3 seam_col : source_color = vec3(0.11, 0.06, 0.03);
uniform float plank_width = 0.72;
uniform float plank_length = 4.6;

varying vec3 wpos;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.5);
	return fract(p.x * p.y);
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float px = wpos.x / plank_width;
	float row = floor(px);
	float fx = fract(px);
	float offset = hash21(vec2(row, 3.7)) * plank_length;
	float pz = (wpos.z + offset) / plank_length;
	float col_id = floor(pz);
	float fz = fract(pz);

	float h = hash21(vec2(row, col_id));
	float grain = sin(wpos.z * 9.0 + h * 18.0 + sin(wpos.x * 16.0) * 0.5) * 0.5 + 0.5;
	vec3 base = mix(wood_b, wood_a, h * 0.65 + grain * 0.35);

	float sx = smoothstep(0.0, 0.045, fx) * smoothstep(0.0, 0.045, 1.0 - fx);
	float sz = smoothstep(0.0, 0.015, fz) * smoothstep(0.0, 0.015, 1.0 - fz);
	float seam = sx * sz;

	ALBEDO = mix(seam_col, base, seam);
	ROUGHNESS = mix(0.92, 0.42 + h * 0.16, seam);
	SPECULAR = 0.38;
}
