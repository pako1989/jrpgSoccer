shader_type canvas_item;
// Corpo anime in grigio + maschera nella meta' destra: rosso = maglia, verde = calzoncini, blu = calze, bianco = pelle.
uniform vec4 shirt : source_color = vec4(1.0);
uniform vec4 shorts : source_color = vec4(1.0);
uniform vec4 socks : source_color = vec4(1.0);
uniform vec4 skin : source_color = vec4(1.0);

varying vec4 tint;

void vertex() {
	tint = COLOR; // comprende il modulate del nodo e dei genitori
}

void fragment() {
	vec4 b = texture(TEXTURE, UV);
	vec3 m = texture(TEXTURE, UV + vec2(0.5, 0.0)).rgb;
	float s = min(m.r, min(m.g, m.b));
	vec3 w = m - s;
	vec3 c = b.rgb;
	c *= mix(vec3(1.0), shirt.rgb * 1.12, w.r);
	c *= mix(vec3(1.0), shorts.rgb * 1.12, w.g);
	c *= mix(vec3(1.0), socks.rgb * 1.12, w.b);
	c *= mix(vec3(1.0), skin.rgb, s);
	COLOR = vec4(c, b.a) * tint;
}
