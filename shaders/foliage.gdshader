shader_type spatial;
// 木や草：風でゆれて、主人公をかくすときは点々に透ける
uniform vec3 color : source_color = vec3(0.2, 0.5, 0.3);
uniform vec3 emit : source_color = vec3(0.0);
uniform float sway = 0.05;
global uniform vec3 player_pos;
varying vec3 wp;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	float k = max(VERTEX.y - 0.1, 0.0) * sway;
	VERTEX.x += sin(TIME * 1.3 + o.x * 0.7 + o.z * 0.4) * k;
	VERTEX.z += cos(TIME * 1.1 + o.x * 0.5) * k * 0.6;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec3 a = player_pos + vec3(0.0, 0.7, 0.0); vec3 ab = CAMERA_POSITION_WORLD - a;
	float t = dot(wp - a, ab) / dot(ab, ab);
	if (t > 0.03 && wp.y > 0.5) {
		float d = length(wp - a - ab * t);
		ivec2 q = ivec2(FRAGCOORD.xy) % 2;
		float th = (float(q.x * 2 + q.y) + (q.x == q.y ? 0.5 : 0.0)) / 3.6;
		if (smoothstep(0.7, 1.7, d) <= th) discard;
	}
	ALBEDO = color; EMISSION = emit; ROUGHNESS = 0.85;
}
