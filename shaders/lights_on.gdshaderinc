// A napszak: mennyi az idő, és ég-e most egy ablak vagy lámpa.
// rgb = ennyivel szorzódik minden, amit nem a pálya fénye világít meg; w = 0 nappal, 1 éjjel.
global uniform vec4 day_tint;
// Déltől számolva megszakítás nélkül: 12..36.
global uniform float day_hour;

float night_now() {
	return day_tint.w;
}

// A from és a to a kigyulladás és az elalvás ideje, óra / 48.
float lights(float from, float to) {
	return smoothstep(from * 48.0, from * 48.0 + 0.04, day_hour) * (1.0 - smoothstep(to * 48.0, to * 48.0 + 0.04, day_hour));
}

// A képernyő színeiben megadott szorzó átvitele arra a színtérre, amelyikben a shader éppen számol.
vec3 dimmed(vec3 color, bool ready) {
	return color * (ready ? day_tint.rgb : pow(day_tint.rgb, vec3(2.2)));
}
