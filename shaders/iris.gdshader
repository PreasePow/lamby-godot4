// Pályaváltás: a kép egy körre szűkül, a többi fekete. A center és a radius képpontban.
shader_type canvas_item;
render_mode unshaded;

uniform vec2 center;
uniform float radius = 10000.0;
uniform vec2 size = vec2(1152.0, 648.0);

void fragment() {
	float away = length(UV * size - center) - radius;
	float soft = max(fwidth(away), 0.001) * 1.2;
	COLOR = vec4(0.015, 0.012, 0.025, smoothstep(-soft, soft, away));
}
