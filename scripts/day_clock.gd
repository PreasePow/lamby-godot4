class_name DayClock
extends Node
## A játékvilág órája: múlik az idő, és ezzel változik a fény, az ég és a pára.
## Az ablakok és a lámpák ebből tudják, mikor égjenek.

# Ennyi valódi másodperc egy játékbeli óra. Ideiglenes próbaérték.
@export var TODO_hour_seconds := 45.0
# Hány óra van most (0..24). A kezdőérték a jelenetben átírható, például esti kipróbáláshoz.
@export_range(0.0, 24.0, 0.05) var hour := 17.0


func _enter_tree() -> void:
	add_to_group("day_clock")


func _process(delta: float) -> void:
	hour = fposmod(hour + delta / maxf(TODO_hour_seconds, 0.01), 24.0)


## Az idő déltől számolva megszakítás nélkül (12..36), így az éjfél utáni kikapcsolás is egyszerű.
func running_hour() -> float:
	return hour if hour >= 12.0 else hour + 24.0


# 0 = nappal, 1 = éjszaka.
func night() -> float:
	return smoothstep(18.9, 20.6, hour) if hour >= 12.0 else 1.0 - smoothstep(4.6, 6.2, hour)


# Alkonyat és hajnal.
func _dusk() -> float:
	return smoothstep(17.5, 18.9, hour) * (1.0 - smoothstep(19.3, 20.6, hour)) + smoothstep(4.6, 5.7, hour) * (1.0 - smoothstep(6.2, 7.5, hour))


func _sun_power() -> float:
	return 1.0 - smoothstep(18.7, 19.8, hour) if hour >= 12.0 else smoothstep(5.5, 6.9, hour)


func _moon_power() -> float:
	return smoothstep(19.9, 21.0, hour) if hour >= 12.0 else 1.0 - smoothstep(4.0, 5.2, hour)


## A pálya nappali hangulatából a mostani időnek megfelelőt adja.
func mood_now(day: Dictionary, rain := 0.0) -> Dictionary:
	var dark := night()
	var dusk := _dusk()
	var now := day.duplicate()
	var shade: Vector4 = day.shade
	now.shade = shade.lerp(Vector4(0.6, 0.52, 0.68, 0), dusk * 0.7).lerp(Vector4(0.27, 0.33, 0.5, 0), dark)
	var sun: Vector4 = day.sun
	var moon := Vector4(0.15, 0.19, 0.25, 0)
	now.sun = sun.lerp(Vector4(0.5, 0.27, 0.08, 0), dusk) * _sun_power() + moon * _moon_power()
	# A nap lejjebb száll, a hold a másik oldalról süt. A váltáskor egyik sem világít.
	var low: Vector3 = (day.sun_angle as Vector3).lerp(Vector3(-15, -58, 0), dusk)
	now.sun_angle = low if _sun_power() > 0.0 else Vector3(-40, 36, 0)
	var mist: Vector4 = day.mist
	now.mist = mist.lerp(Vector4(0.9, 0.66, 0.58, 0), dusk * 0.62).lerp(mist * Vector4(0.24, 0.33, 0.5, 1), dark)
	for tone: Array in [
			["high", Color(0.33, 0.38, 0.62), Color(0.05, 0.08, 0.19)],
			["middle", Color(0.86, 0.6, 0.57), Color(0.11, 0.17, 0.33)],
			["low", Color(1.0, 0.71, 0.46), Color(0.23, 0.32, 0.48)],
			["glow", Color(1.0, 0.62, 0.34, 0.85), Color(0.4, 0.5, 0.7, 0.25)],
			["cloud", Color(1.0, 0.73, 0.62, 0.8), Color(0.16, 0.22, 0.38, 0.7)]]:
		now[tone[0]] = (day[tone[0]] as Color).lerp(tone[1], dusk * 0.85).lerp(tone[2], dark)
	# Esőben borult: a nap alig süt át, közelebb jön és kiszürkül a pára, az ég egyszínű.
	now.overcast = rain
	if rain > 0.0:
		now.shade = (now.shade as Vector4).lerp(Vector4(0.6, 0.65, 0.73, 0).lerp(Vector4(0.23, 0.28, 0.42, 0), dark), rain)
		now.sun = (now.sun as Vector4) * lerpf(1.0, 0.16, rain)
		now.mist = (now.mist as Vector4).lerp(Vector4(0.67, 0.73, 0.79, 0).lerp(Vector4(0.16, 0.21, 0.32, 0), dark), rain * 0.85)
		var reach: Vector4 = day.mist_range
		now.mist_range = reach.lerp(Vector4(reach.x * 0.8, reach.y * 0.74, minf(0.96, reach.z + 0.04), 0), rain)
		for tone: Array in [["high", Color(0.5, 0.56, 0.63)], ["middle", Color(0.62, 0.67, 0.73)], ["low", Color(0.72, 0.76, 0.8)], ["cloud", Color(0.56, 0.61, 0.68, 0.95)]]:
			var gray: Color = tone[1]
			now[tone[0]] = (now[tone[0]] as Color).lerp(gray.lerp(Color(0.13, 0.17, 0.27, gray.a), dark), rain * 0.92)
		var glow: Color = now.glow
		now.glow = Color(glow.r, glow.g, glow.b, glow.a * (1.0 - rain))
	now.night = dark
	now.day_tint = Color.WHITE.lerp(Color(1.0, 0.89, 0.84), dusk).lerp(Color(0.56, 0.65, 0.88), dark)
	return now
