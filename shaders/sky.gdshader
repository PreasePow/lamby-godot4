// Ég: három színből álló átmenet és egy halvány nap vagy hold a pára mögött.
shader_type canvas_item;
render_mode unshaded;

uniform vec4 high : source_color;
uniform vec4 middle : source_color;
uniform vec4 low : source_color;
uniform vec4 glow : source_color;
// A fény helye a képernyőn (0..1), a mérete a képernyő magasságához képest.
uniform vec2 light = vec2(0.6, 0.45);
uniform float disc = 0.07;
uniform float aspect = 1.78;

void fragment() {
	float down = UV.y;
	vec3 sky = mix(high.rgb, middle.rgb, smoothstep(0.0, 0.38, down));
	sky = mix(sky, low.rgb, smoothstep(0.25, 0.62, down));
	float away = length((UV - light) * vec2(aspect, 1.0));
	sky = mix(sky, glow.rgb, glow.a * exp(-away * 3.6));
	float edge = fwidth(away);
	sky = mix(sky, mix(glow.rgb, vec3(1.0), 0.55), 0.8 * (1.0 - smoothstep(disc - edge, disc + edge, away)));
	// Apró szemcse, hogy ne csíkozódjon az átmenet.
	sky += (fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715)))) - 0.5) / 255.0;
	COLOR = vec4(sky, 1.0);
}
