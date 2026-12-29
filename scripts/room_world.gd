class_name RoomWorld
extends Node2D
## A játékvilág: betölti a pályát, elhelyezi benne a játékost, és ráállítja a kamerát.

const LAKE := preload("res://scripts/rooms/lake_room.gd")

var room: LevelRoom

@onready var player: PlayerController = $Player
@onready var camera: FollowCamera = $FollowCamera


func _ready() -> void:
	camera.target = player
	enter(LAKE)


func enter(kind: GDScript) -> void:
	if room != null:
		room.queue_free()
	room = kind.new()
	add_child(room)
	move_child(room, 0)
	# A test közepe 32 egységgel van a talpa fölött.
	player.global_position = room.start - Vector2(0, 33)
	player.velocity = Vector2.ZERO
	player.reset_physics_interpolation()
	camera.bounds = room.bounds
	camera.snap(1.0)
