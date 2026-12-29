extends Node3D
## The whole game is one loop: the doors open, you press the button, the doors close, and you ride down.

const Elevator := preload("elevator.gd")
const Runner := preload("runner.gd")
const RunnerScene := preload("runner.tscn")

const START := 16.0 ## Meters from the doors to the place where a runner starts.
const SIDE := 0.45 ## Meters a runner keeps to the side, so it runs past the camera and not through it.

var saved := 0

@onready var elevator: Elevator = $Elevator
@onready var runners: Node3D = $Runners
@onready var close_button: Button = $HUD/CloseButton
@onready var saved_label: Label = $HUD/SavedLabel

func _ready() -> void:
	close_button.grab_focus()
	while true:
		_send_runner()
		await elevator.open()
		await close_button.pressed
		await elevator.close()
		await elevator.ride()

func _send_runner() -> void:
	var runner := RunnerScene.instantiate() as Runner
	runner.position = Vector3(SIDE, 0.0, -START)
	runner.entered.connect(_on_runner_entered)
	runners.add_child(runner)

func _on_runner_entered(_runner: Runner) -> void:
	saved += 1
	saved_label.text = "SAVED %d" % saved
