extends Node3D
## The whole game is one loop: the doors open, you press the button, the doors close, and you ride down.

signal stop_over ## You pressed the button, or a monster got in.

const Elevator := preload("elevator.gd")
const Runner := preload("runner.gd")
const RunnerScene := preload("runner.tscn")

const START := 16.0 ## Meters from the doors to the place where a runner starts.
const SIDE := 0.45 ## Meters a runner keeps to the side, so it runs past the camera and not through it.
const FACE := 0.95 ## Where a monster that got in stops: right in front of the camera.
## Who comes on one floor, in this order: S is a survivor, M is a monster.
## A survivor never comes behind a monster: nobody could save them.
const STOPS: Array[String] = ["", "S", "M", "SM", "SSM"]

var saved := 0
var dead := false
var speed := 6.0 ## Meters per second.
var gap := 1.3 ## Seconds from one runner to the next.

@onready var elevator: Elevator = $Elevator
@onready var runners: Node3D = $Runners
@onready var close_button: Button = $HUD/CloseButton
@onready var saved_label: Label = $HUD/SavedLabel
@onready var end_label: Label = $HUD/EndLabel
@onready var got_in_sound: AudioStreamPlayer = $GotInSound

func _ready() -> void:
	close_button.grab_focus()
	close_button.pressed.connect(stop_over.emit)
	while not dead:
		_send_runners(STOPS.pick_random())
		await elevator.open()
		await stop_over
		if not dead:
			_shut_out()
			await elevator.close()
			await elevator.ride()
	end_label.text = "IT GOT IN"

func _send_runners(stop: String) -> void:
	for old in runners.get_children():
		old.queue_free()
	for i in stop.length():
		var runner := RunnerScene.instantiate() as Runner
		runner.kind = stop[i]
		runner.speed = speed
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
