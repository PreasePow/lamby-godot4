// Széllengés: az amount az UV.x-ből jön, a place pedig szétszórja, hogy ne egyszerre hajoljanak.
// Szélben nagyobbat lendül, és a szél irányába dől is.
global uniform vec4 weather;

float gust(float amount, float place) {
	float swing = sin(TIME * 0.9 + place * 1.3) + 0.45 * sin(TIME * 2.3 + place * 2.1);
	float flap = 0.5 * sin(TIME * 5.3 + place * 5.0) * smoothstep(0.5, 1.0, weather.z);
	return amount * ((swing + flap) * mix(0.6, 1.5, weather.z) + 2.6 * weather.z * (0.75 + 0.25 * sin(TIME * 0.7 + place * 0.4)));
}
