extends Node3D
## The whole game is one loop: the doors open, you press the button, the doors close, and you ride down.

signal stop_over ## You pressed the button, or a monster got in.

const Elevator := preload("elevator.gd")
const Runner := preload("runner.gd")
const RunnerScene := preload("runner.tscn")

const TOP_FLOOR := 12
const START := 16.0 ## Meters from the doors to the place where a runner starts.
const SIDE := 0.45 ## Meters a runner keeps to the side, so it runs past the camera and not through it.
const FACE := 0.95 ## Where a monster that got in stops: right in front of the camera.
## Who comes on one floor, in this order: S is a survivor, M is a monster, D is a monster in disguise.
## A survivor never comes behind a monster: nobody could save them.
const STOPS: Array[String] = ["", "S", "M", "D", "SS", "SM", "SD", "SSM", "SSD"]

var stops: Array[String] = ["S", "SM"] ## One for every floor. The first two show the rule.
var floor_number := TOP_FLOOR
var saved := 0
var dead := false
var speed := 6.0 ## Meters per second.
var gap := 1.3 ## Seconds from one runner to the next.
var reveal := 9.0 ## Meters before the line where the eyes of a disguise light up.

@onready var elevator: Elevator = $Elevator
@onready var runners: Node3D = $Runners
@onready var close_button: Button = $HUD/CloseButton
@onready var saved_label: Label = $HUD/SavedLabel
@onready var end_label: Label = $HUD/EndLabel
@onready var got_in_sound: AudioStreamPlayer = $GotInSound

func _ready() -> void:
	close_button.grab_focus()
	close_button.pressed.connect(stop_over.emit)
	while stops.size() < TOP_FLOOR - 1:
		stops.append(STOPS.pick_random())
	while not dead and floor_number > 1:
		elevator.floor_label.text = str(floor_number)
		_set_difficulty()
		_send_runners(stops[TOP_FLOOR - floor_number])
		await elevator.open()
		await stop_over
		if not dead:
			_shut_out()
			await elevator.close()
			await elevator.ride()
			floor_number -= 1
	_end()

## Every floor is a little faster than the one before.
func _set_difficulty() -> void:
	var depth := inverse_lerp(TOP_FLOOR, 2, floor_number) # 0 on the top floor, 1 on floor 2
	speed = lerpf(6.0, 8.5, depth)
	gap = lerpf(1.3, 0.7, depth)
	reveal = lerpf(9.0, 6.0, depth)

func _end() -> void:
	if dead:
		end_label.text = "IT GOT IN"
	else:
		elevator.floor_label.text = "1"
		end_label.text = "SAVED %d OF %d" % [saved, "".join(stops).count("S")]
	close_button.text = "AGAIN"
	await close_button.pressed
	get_tree().reload_current_scene()

func _send_runners(stop: String) -> void:
	for old in runners.get_children():
		old.queue_free()
	for i in stop.length():
		var runner := RunnerScene.instantiate() as Runner
		runner.kind = stop[i]
		runner.speed = speed
		runner.reveal = reveal
		runner.position = Vector3(SIDE if i % 2 == 0 else -SIDE, 0.0, -START - i * gap * speed)
		runner.entered.connect(_on_runner_entered)
		runners.add_child(runner)

## The press decides: whoever is still outside now stays outside.
func _shut_out() -> void:
	for runner: Runner in runners.get_children():
		runner.shut_out = not runner.inside

func _on_runner_entered(runner: Runner) -> void:
	if runner.kind == "S":
		saved += 1
		saved_label.text = "SAVED %d" % saved
	else:
		dead = true
		runner.stop(runner.position.z)
		create_tween().tween_property(runner, "position", Vector3(0.0, 0.0, FACE), 0.15)
		got_in_sound.play()
		stop_over.emit()
