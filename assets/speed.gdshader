shader_type canvas_item;
// Sfondo delle scene d'azione: stadio in corsa, linee di velocita' orizzontali o radiali.
uniform vec4 tint : source_color = vec4(0.1, 0.2, 0.6, 1.0);
uniform vec4 glow : source_color = vec4(1.0, 0.8, 0.4, 1.0);
uniform float energy = 0.0;   // 0 = stadio, 1 = solo energia
uniform float speed = 1.0;
uniform float radial = 0.0;
uniform vec2 px = vec2(320.0, 180.0);
uniform float clock = 0.0;
varying flat float t;

float h(float n) { return fract(sin(n * 91.345) * 47453.5453); }

void vertex() { t = clock; }

void fragment() {
	vec2 uv = (floor(UV * px) + 0.5) / px;
	vec4 st = texture(TEXTURE, vec2(fract(uv.x * 0.8 + t * 0.35 * speed), uv.y));
	float row = floor(uv.y * 60.0);
	float a = fract(uv.x * (0.35 + 0.4 * h(row)) + t * (1.2 + 2.0 * h(row + 3.0)) * max(speed, 0.4) + h(row + 9.0));
	float ln = step(0.72, a) * step(0.45, h(row + 1.0));
	vec2 c = uv - 0.5;
	c.x *= px.x / px.y;
	float an = floor((atan(c.y, c.x) / 6.2831 + 0.5) * 90.0);
	float r = length(c);
	float ra = step(0.30 + 0.35 * h(an + floor(t * 14.0)), r) * step(0.4, h(an * 1.7 + floor(t * 14.0) * 3.1));
	float line = mix(ln, ra, radial);
	vec3 en = mix(tint.rgb, tint.rgb * 0.35, smoothstep(0.1, 0.75, mix(abs(uv.y - 0.5) * 1.4, r, radial)));
	vec3 base = mix(st.rgb, en, energy);
	float la = mix(0.22 * clamp(speed, 0.0, 1.0), 0.9, energy);
	COLOR = vec4(mix(base, mix(vec3(1.0), glow.rgb, energy), line * la), 1.0);
}
