extends Node3D
## The elevator. Its two doors slide to the sides. The cabin never moves, only the camera shakes a little.

const SLIDE := 1.0 ## Meters each door slides to its side.
const OPEN_TIME := 0.8 ## Seconds the doors take to open.
const CLOSE_TIME := 0.3 ## Seconds they take to close.
const RIDE_TIME := 2.0 ## Seconds from floor to floor.
const SHAKE := 0.008 ## Meters the camera goes down and up during the ride.

@onready var door_left: Node3D = $DoorLeft
@onready var door_right: Node3D = $DoorRight
@onready var camera: Camera3D = $Camera3D
@onready var floor_label: Label3D = $FloorLabel
@onready var open_sound: AudioStreamPlayer = $OpenSound
@onready var close_sound: AudioStreamPlayer = $CloseSound
@onready var ride_sound: AudioStreamPlayer = $RideSound
@onready var bell: AudioStreamPlayer = $Bell

func open() -> void:
	bell.play()
	open_sound.play()
	await _slide(SLIDE, OPEN_TIME)

func close() -> void:
	close_sound.play()
	await _slide(0.0, CLOSE_TIME)

func _slide(distance: float, seconds: float) -> void:
	var tween := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	tween.tween_property(door_left, "position:x", -distance, seconds)
	tween.tween_property(door_right, "position:x", distance, seconds)
	await tween.finished

func ride() -> void:
	ride_sound.play()
	var tween := create_tween().set_loops(10)
	tween.tween_property(camera, "position:y", -SHAKE, RIDE_TIME / 20.0).as_relative()
	tween.tween_property(camera, "position:y", SHAKE, RIDE_TIME / 20.0).as_relative()
	await tween.finished
