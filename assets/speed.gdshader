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

// Lo stadio scorre a specchio, cosi' i bordi dell'illustrazione combaciano sempre.
float mirror(float x) { return 1.0 - abs(fract(x * 0.5) * 2.0 - 1.0); }

void fragment() {
	vec2 uv = UV;
	vec4 st = textureLod(TEXTURE, vec2(mirror(uv.x * 0.8 + t * 0.35 * speed), uv.y), 0.0);
	// linee di velocita' affusolate: ogni riga ha lunghezza, spessore e passo suoi
	float y = uv.y * 46.0;
	float row = floor(y);
	float a = fract(uv.x * (0.35 + 0.4 * h(row)) + t * (1.2 + 2.0 * h(row + 3.0)) * max(speed, 0.4) + h(row + 9.0));
	float body = smoothstep(0.62, 0.95, a) * (1.0 - smoothstep(0.985, 1.0, a));
	float thick = (0.12 + 0.36 * h(row + 5.0)) * body;
	float ln = (1.0 - smoothstep(thick * 0.6, thick + 0.04, abs(fract(y) - 0.5))) * step(0.45, h(row + 1.0)) * step(0.01, body);
	vec2 c = uv - 0.5;
	c.x *= px.x / px.y;
	float r = length(c);
	float ay = (atan(c.y, c.x) / 6.2831 + 0.5) * 90.0;
	float an = floor(ay);
	float st0 = 0.30 + 0.35 * h(an + floor(t * 14.0));
	float w = 0.5 * smoothstep(st0, st0 + 0.5, r);
	float ra = (1.0 - smoothstep(w * 0.7, w + 0.03, abs(fract(ay) - 0.5))) * step(0.4, h(an * 1.7 + floor(t * 14.0) * 3.1)) * step(st0, r);
	float line = mix(ln, ra, radial);
	vec3 en = mix(tint.rgb, tint.rgb * 0.35, smoothstep(0.1, 0.75, mix(abs(uv.y - 0.5) * 1.4, r, radial)));
	vec3 base = mix(st.rgb, en, energy);
	float la = mix(0.3 * clamp(speed, 0.0, 1.0), 0.9, energy);
	COLOR = vec4(mix(base, mix(vec3(1.0), glow.rgb, energy), line * la), 1.0);
}
