shader_type canvas_item;
// Scia infuocata del pallone: UV.x = 0 in coda, 1 sul pallone.
uniform vec4 col : source_color = vec4(1.0, 0.6, 0.2, 1.0);
uniform vec4 edge : source_color = vec4(0.9, 0.25, 0.18, 1.0);
uniform float clock = 0.0;

float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	float x = UV.x;
	float y = (UV.y - 0.5) * 2.0;
	float q = n(vec2(x * 5.0 + clock * 9.0, y * 2.5)) * 0.65 + n(vec2(x * 13.0 + clock * 17.0, y * 6.0 + 4.0)) * 0.35;
	// goccia: tonda sul pallone, sfilacciata verso la coda
	float head = sqrt(max(0.0, 1.0 - pow(max(0.0, (x - 0.86) / 0.14), 2.0)));
	float w = mix(0.05, 0.62, pow(x, 0.75)) * head;
	float d = abs(y + (q - 0.5) * 0.5 * (1.0 - x)) - w - (q - 0.55) * 0.75 * (1.0 - x * 0.75);
	float a = 1.0 - smoothstep(-0.03, 0.03, d);
	// fiamma a tre toni netti, come nei cartoni animati
	float mid = 1.0 - smoothstep(-0.03, 0.03, d + 0.16);
	float hot = 1.0 - smoothstep(-0.03, 0.03, d + 0.34 - 0.08 * x);
	vec3 c = mix(edge.rgb, col.rgb, mid);
	c = mix(c, mix(col.rgb, vec3(1.0, 1.0, 0.92), 0.8), hot);
	COLOR = vec4(c, a * smoothstep(0.0, 0.12, x + (q - 0.5) * 0.1) * 0.96);
}
