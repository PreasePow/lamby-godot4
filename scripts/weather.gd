class_name Weather
extends Node
## Az időjárás: mikor esik, mennyire vizes a talaj, és mekkora a szél.
## A szél esőben a legerősebb, este gyengébb, nappal a leggyengébb.

enum Mode { AUTO, DRY, RAIN }

# AUTO = magától váltakozik; a másik kettő kipróbáláshoz jó.
@export var mode := Mode.AUTO
# Két eső között ennyi, egy eső pedig ennyi ideig tart (játékbeli óra). Ideiglenes próbaértékek.
@export var TODO_dry_hours := Vector2(6.0, 12.0)
@export var TODO_rain_hours := Vector2(1.6, 3.0)
# A szél sebessége méter/másodpercben: nappal, este és esőben.
@export var TODO_wind := Vector3(0.9, 1.5, 3.1)

# 0 = száraz, 1 = teljes eső. A wet a talaj nedvessége: lassabban szárad.
var rain := 0.0
var wet := 0.0
# A szél mostani alapsebessége (m/s), lökések nélkül.
var wind := 0.9

var _raining := false
var _left := 2.4
var _time := 0.0
var _rng := RandomNumberGenerator.new()


func _enter_tree() -> void:
	add_to_group("weather")
	_rng.randomize()


func _process(delta: float) -> void:
	var clock := get_tree().get_first_node_in_group("day_clock") as DayClock
	var hour := clock.TODO_hour_seconds if clock != null else 45.0
	_left -= delta / maxf(hour, 0.01)
	if _left <= 0.0:
		_raining = not _raining
		var span := TODO_rain_hours if _raining else TODO_dry_hours
		_left = _rng.randf_range(span.x, span.y)
	var on := _raining if mode == Mode.AUTO else mode == Mode.RAIN
	rain = move_toward(rain, 1.0 if on else 0.0, delta / 9.0)
	wet = move_toward(wet, 1.0 if rain > 0.35 else 0.0, delta / (14.0 if rain > 0.35 else 70.0))
	var night := clock.night() if clock != null else 0.0
	var calm := lerpf(lerpf(TODO_wind.x, TODO_wind.y, night), TODO_wind.z, rain)
	wind = lerpf(wind, calm, 1.0 - exp(-0.5 * delta))
	_time += delta
	RenderingServer.global_shader_parameter_set("weather", Vector4(rain, wet, wind / TODO_wind.z, 0.0))


## A szél ezen a helyen és pillanatban (m/s): lökésekben jön, és az iránya is ingadozik kicsit.
func wind_at(x: float) -> Vector3:
	return blow(wind, _time, x)


## Ugyanaz megadott erővel; külön szálból is hívható, mert semmihez nem nyúl.
static func blow(strength: float, time: float, x: float) -> Vector3:
	var t := time - x * 0.0016
	var push := 0.72 + 0.36 * sin(t * 0.71) + 0.24 * sin(t * 1.73 + 1.1) + 0.13 * sin(t * 4.1 + 0.4)
	var turn := 0.75 + 0.42 * sin(t * 0.37 + 0.8) + 0.2 * sin(t * 1.27)
	return Vector3(cos(turn), 0.1 * sin(t * 2.3), sin(turn)) * strength * maxf(0.05, push)
