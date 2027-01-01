shader_type canvas_item;
#include "canvas_tone.gdshaderinc"
// Gondolatfelhő és a hozzá vezető kis buborékok. Távolságból rajzol, ezért mindig éles.

uniform vec3 trail[3];
uniform vec2 home = vec2(0.0);
uniform float size = 1.0;
uniform vec3 paper : source_color = vec3(1.0, 0.99, 0.97);
uniform vec3 line_color : source_color = vec3(0.16, 0.12, 0.16);

// A felhő körei: középpont és sugár.
const vec3 PUFFS[8] = vec3[](
	vec3(0.0, -4.0, 38.0), vec3(-34.0, 1.0, 23.0), vec3(35.0, 2.0, 23.0), vec3(-22.0, -30.0, 23.0),
	vec3(7.0, -39.0, 22.0), vec3(30.0, -29.0, 22.0), vec3(-19.0, 22.0, 21.0), vec3(18.0, 22.0, 21.0)
);

varying vec2 at;

void vertex() {
	at = VERTEX;
}

void fragment() {
	float d = 1000.0;
	for (int i = 0; i < 3; i++) {
		if (trail[i].z > 0.05) {
			d = min(d, length(at - trail[i].xy) - trail[i].z);
		}
	}
	if (size > 0.02) {
		vec2 p = (at - home) / size;
		for (int i = 0; i < 8; i++) {
			d = min(d, (length(p - PUFFS[i].xy) - PUFFS[i].z) * size);
		}
	}
	float w = max(length(vec2(dFdx(at.x), dFdy(at.y))) * 0.7, 0.0001);
	float inner = 1.0 - smoothstep(-w, w, d);
	float outer = 1.0 - smoothstep(-w, w, d - 1.8);
	COLOR = vec4(canvas_tone(mix(line_color, paper, inner)), outer);
}
