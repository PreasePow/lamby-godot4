// Pára a távolban, és a színek átadása. Minden szín a képernyő színeiben (sRGB) számolódik,
// így Vulkanon (Android) és OpenGL-en (számítógép) ugyanaz a kép jön ki.
global uniform vec4 mist_tone;
// x = innen kezdődik (méter a kamerától), y = itt a legsűrűbb, z = legfeljebb ennyire takar.
global uniform vec4 mist_range;

float mist_at(float away) {
	float far = clamp((away - mist_range.x) / (mist_range.y - mist_range.x), 0.0, 1.0);
	return mist_range.z * (1.0 - pow(1.0 - far, 2.0));
}

vec3 to_screen(vec3 color, bool ready) {
	color = clamp(color, 0.0, 1.0);
	return ready ? color : mix(pow((color + 0.055) / 1.055, vec3(2.4)), color / 12.92, lessThan(color, vec3(0.04045)));
}
