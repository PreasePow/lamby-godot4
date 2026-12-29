// Széllengés: az amount az UV.x-ből jön, a place pedig szétszórja, hogy ne egyszerre hajoljanak.
float gust(float amount, float place) {
	return amount * (sin(TIME * 0.9 + place * 1.3) + 0.45 * sin(TIME * 2.3 + place * 2.1));
}
