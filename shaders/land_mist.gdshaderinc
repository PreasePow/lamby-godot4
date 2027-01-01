// Pára a távolban, és a színek átadása. Minden szín a képernyő színeiben (sRGB) számolódik,
// így Vulkanon (Android) és OpenGL-en (számítógép) ugyanaz a kép jön ki.
global uniform vec4 mist_tone;
// x = innen kezdődik (méter a kamerától), y = itt a legsűrűbb, z = legfeljebb ennyire takar.
global uniform vec4 mist_range;

float mist_at(float away) {
	float far = clamp((away - mist_range.x) / (mist_range.y - mist_range.x), 0.0, 1.0);
	return mist_range.z * (1.0 - pow(1.0 - far, 2.0));
}

// Hányszorosa lehet a fehérnek a legfényesebb pont: 1 = nincs HDR.
global uniform float hdr;

vec3 to_screen(vec3 color, bool ready) {
	// HDR-ben a fehérnél fényesebb pont megtartja a színét, és annyiszor fényesebb; enélkül egyszerűen levág.
	float most = max(color.r, max(color.g, color.b));
	float gain = 1.0;
	if (hdr > 1.0 && most > 1.0) {
		gain = min(most, hdr);
		color /= most;
		gain = ready ? sqrt(gain) : gain;
	}
	color = clamp(color, 0.0, 1.0);
	// Az sRGB görbe hatványozás nélkül; a képernyőn legfeljebb fél árnyalattal tér el a pontostól (255-ből).
	return (ready ? color : color * (0.066443 + color * (0.195224 + color * (1.767925 + color * (-1.775468 + color * 0.749646))))) * gain;
}
