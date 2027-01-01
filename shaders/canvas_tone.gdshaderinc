// A síkbeli rajzok a képernyő színeiben (sRGB) számolnak. Ha HDR-kép megy a kijelzőre, a vászon lineáris: ilyenkor át kell váltani.
global uniform float canvas_linear;

vec3 canvas_tone(vec3 color) {
	return mix(color, pow(max(color, vec3(0.0)), vec3(2.2)), canvas_linear);
}
