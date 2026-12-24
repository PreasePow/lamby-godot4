extends Node
class_name ShieldTimerController

signal shield_started(duration_seconds: float)
signal shield_tick(remaining_seconds: float)
signal shield_ended

enum Policy {
	KEEP_RUNNING,
	REFRESH,
	EXTEND_CLAMP,
}

# TODO: Tune the UI update cadence; this is not a gameplay balance value.
@export_range(0.01, 5.0, 0.01) var tick_interval_seconds: float = 0.25

var is_running: bool:
	get:
		return _remaining_seconds > 0.0

var remaining_seconds: float:
	get:
		return _remaining_seconds

var _remaining_seconds: float = 0.0
var _duration_seconds: float = 0.0
var _tick_elapsed_seconds: float = 0.0


func start_shield(
	duration_seconds: float,
	policy: Policy = Policy.REFRESH,
	max_duration_seconds: float = 0.0
) -> bool:
	if not is_finite(duration_seconds) or duration_seconds <= 0.0:
		push_warning("Shield duration must be a finite value greater than zero.")
		return false
	if policy == Policy.EXTEND_CLAMP and (
		not is_finite(max_duration_seconds) or max_duration_seconds <= 0.0
	):
		push_warning("EXTEND_CLAMP requires a finite maximum duration greater than zero.")
		return false

	if is_running:
		match policy:
			Policy.KEEP_RUNNING:
				return true
			Policy.REFRESH:
				_remaining_seconds = duration_seconds
				_duration_seconds = duration_seconds
			Policy.EXTEND_CLAMP:
				_remaining_seconds = minf(
					_remaining_seconds + duration_seconds, max_duration_seconds
				)
				_duration_seconds = max_duration_seconds
	else:
		_remaining_seconds = duration_seconds
		_duration_seconds = duration_seconds
		_tick_elapsed_seconds = 0.0
		shield_started.emit(_duration_seconds)

	shield_tick.emit(_remaining_seconds)
	return true


func cancel_shield() -> void:
	if not is_running:
		return
	_end_shield()


func _process(delta: float) -> void:
	if not is_running:
		return

	_remaining_seconds = maxf(0.0, _remaining_seconds - delta)
	_tick_elapsed_seconds += delta

	while _tick_elapsed_seconds >= tick_interval_seconds and is_running:
		_tick_elapsed_seconds -= tick_interval_seconds
		shield_tick.emit(_remaining_seconds)

	if not is_running:
		_end_shield()


func _end_shield() -> void:
	_remaining_seconds = 0.0
	_tick_elapsed_seconds = 0.0
	shield_ended.emit()
