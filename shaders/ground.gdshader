shader_type spatial;
// 地面：草のむらと、土の小道
uniform vec4 seg[8];
uniform int seg_count = 0;
varying vec3 wp;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = wp.xz;
	float n = noise(p * 0.35) * 0.6 + noise(p * 1.7) * 0.4;
	vec3 grass = mix(vec3(0.045, 0.15, 0.10), vec3(0.10, 0.27, 0.13), n);
	float d = 1e6;
	for (int i = 0; i < seg_count; i++) {
		vec2 a = seg[i].xy; vec2 b = seg[i].zw; vec2 ab = b - a;
		d = min(d, length(p - a - ab * clamp(dot(p - a, ab) / dot(ab, ab), 0.0, 1.0)));
	}
	float edge = d + (noise(p * 2.3) - 0.5) * 0.7;
	vec3 dirt = mix(vec3(0.27, 0.17, 0.10), vec3(0.38, 0.26, 0.15), noise(mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * p * 1.9) * 0.6 + noise(p * 0.8) * 0.4);
	ALBEDO = mix(dirt, grass, smoothstep(0.95, 1.25, edge));
	ROUGHNESS = 0.95;
}
