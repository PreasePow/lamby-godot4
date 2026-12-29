// Fák és füvek: a szélben finoman hajladoznak. UV.x = mennyit, UV.y = mikor lendül.
shader_type canvas_item;
render_mode unshaded;

void vertex() {
	float gust = sin(TIME * 0.9 + UV.y) + 0.45 * sin(TIME * 2.3 + UV.y * 1.7 + VERTEX.y * 0.01);
	VERTEX.x += UV.x * gust;
}
