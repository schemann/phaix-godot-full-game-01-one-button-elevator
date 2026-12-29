extends SceneTree
## Headless tests of One Full Game 01. They fail when what the video shows does not work any more.
##   godot --headless --fixed-fps 60 --path . -s tests/run_tests.gd [-- --only=text]
## --fixed-fps 60 runs the game as fast as the machine can, 60 frames for every second of the game.
## It also plays whole runs with players who see only what is on the screen, and prints how much time each floor gives.

const STEPS: Array[String] = ["step_00_start", "step_01_the_doors", "step_02_the_runner", "step_03_one_button", "step_04_the_disguise"]
const RUNS := 40 ## Whole games per player.
const REACTION := 0.5 ## Seconds the careful player takes to press. The average reaction takes about half of that.

var failed := 0
var passed := 0

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	seed(5)
	var only := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			only = arg.get_slice("=", 1)
	for test: Callable in [test_steps_open, test_doors, test_ride, test_runner, test_step_2_doors_do_not_stop_anybody,
			test_four_outcomes, test_early_press_does_nothing, test_disguise, test_the_list_of_floors, test_time_per_floor, test_end, test_players, test_eyes_stay_out, test_no_faces_in_one_plane]:
		if only == "" or test.get_method().contains(only):
			print("- ", test.get_method())
			await test.call()
	print("%d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)

func check(ok: bool, what: String) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
	print("  %s %s" % ["PASS" if ok else "FAIL", what])

func open_step(step: String, stops: Array[String] = []) -> Node:
	var main := (load("res://steps/%s/main.tscn" % step) as PackedScene).instantiate()
	if not stops.is_empty():
		main.set("stops", stops)
	root.add_child(main)
	return main

func close_step(main: Node) -> void:
	main.queue_free()
	await process_frame
	await process_frame

func wait(seconds: float) -> void:
	for i in roundi(seconds * 60.0):
		await physics_frame

func press(main: Node) -> void:
	(main.get_node("HUD/CloseButton") as Button).pressed.emit()

func gap_of(main: Node) -> float:
	return (main.get_node("Elevator/DoorRight") as Node3D).position.x - (main.get_node("Elevator/DoorLeft") as Node3D).position.x

func test_steps_open() -> void:
	for step in STEPS:
		var main := open_step(step)
		await wait(0.2)
		check(main.is_inside_tree() and main.has_node("Elevator/Camera3D"), step + " opens")
		var other := ""
		for file in DirAccess.get_files_at("res://steps/" + step):
			if file.ends_with(".tscn") or file.ends_with(".gd") or file.ends_with(".tres"):
				var text := FileAccess.get_file_as_string("res://steps/%s/%s" % [step, file])
				for name in STEPS:
					if name != step and text.contains(name):
						other = file
		check(other == "", step + " uses no file of another step " + other)
		await close_step(main)

func test_doors() -> void:
	var main := open_step("step_01_the_doors")
	check(is_zero_approx(gap_of(main)), "the doors start shut")
	await wait(0.4)
	check(gap_of(main) > 0.5 and gap_of(main) < 1.5, "halfway after 0.4 s: %.2f m" % gap_of(main))
	press(main)
	await wait(0.6)
	check(is_equal_approx(gap_of(main), 2.0), "open 2 m after 0.8 s, and a press before that does nothing: %.2f m" % gap_of(main))
	await wait(3.0)
	check(is_equal_approx(gap_of(main), 2.0), "they stay open until you press")
	press(main)
	await wait(0.35)
	check(is_zero_approx(gap_of(main)), "shut 0.3 s after the press")
	await close_step(main)

func test_ride() -> void:
	var main := open_step("step_01_the_doors")
	var camera := main.get_node("Elevator/Camera3D") as Node3D
	var height := camera.position.y
	await wait(1.0)
	press(main)
	await wait(0.35)
	var low := height
	for i in 100:
		await physics_frame
		low = minf(low, camera.position.y)
	check(low < height - 0.004 and is_zero_approx(gap_of(main)), "the camera shakes behind shut doors, %.1f mm down" % ((height - low) * 1000.0))
	await wait(1.6)
	check(absf(camera.position.y - height) < 0.0005 and is_equal_approx(gap_of(main), 2.0), "after the ride it stands where it stood, and the doors open again")
	await close_step(main)

func test_runner() -> void:
	var main := open_step("step_02_the_runner")
	await wait(0.1)
	var runner := main.get_node("Runners").get_child(0) as Node3D
	check(runner.position.z < -14.0, "it starts far down the corridor")
	await wait(2.3)
	check(int(main.get("saved")) == 0 and runner.position.z < -0.5, "0.2 s before the line it does not count: z %.2f" % runner.position.z)
	await wait(0.4)
	check(int(main.get("saved")) == 1, "past the line it counts once")
	await wait(1.0)
	check(int(main.get("saved")) == 1 and not is_instance_valid(runner), "behind the camera it is gone")
	await close_step(main)

func test_step_2_doors_do_not_stop_anybody() -> void:
	var main := open_step("step_02_the_runner")
	await wait(1.0)
	press(main)
	await wait(2.0)
	check(int(main.get("saved")) == 1, "step 2: the runner runs through shut doors, the problem step 3 solves")
	await close_step(main)

## Presses when the first runner with this letter is that far from the line, in meters (minus: past it).
func press_at(main: Node, index: int, meters: float) -> void:
	for i in 600:
		await physics_frame
		var runner := main.get_node("Runners").get_child(index) as Node3D
		if runner.position.z >= -0.5 - meters:
			press(main)
			return

func test_four_outcomes() -> void:
	for step: String in ["step_03_one_button", "step_04_the_disguise"]:
		for stop: String in ["S", "M"]:
			# only this stop on every floor: step 3 picks at random, so the list is set by hand through _send_runners
			var main := open_step(step)
			_replace(main, stop)
			await press_at(main, 0, 0.3)
			await wait(1.0)
			var runner := main.get_node("Runners").get_child(0) as Node3D
			check(int(main.get("saved")) == 0 and not bool(main.get("dead")) and is_equal_approx(runner.position.z, -0.5),
					"%s: %s is shut out by a press 0.3 m before the line, and stands at the doors" % [step, stop])
			await close_step(main)
			main = open_step(step)
			_replace(main, stop)
			if stop == "S":
				await press_at(main, 0, -0.1)
				await wait(1.0)
				check(int(main.get("saved")) == 1 and not bool(main.get("dead")), "%s: S is in, the counter goes to 1" % step)
			else:
				await wait(3.5)
				check(bool(main.get("dead")) and (main.get_node("HUD/EndLabel") as Label).text == "IT GOT IN" and gap_of(main) > 1.9, "%s: M is in, the run is over and the doors stay open" % step)
			await close_step(main)

func _replace(main: Node, stop: String) -> void:
	main.call("_send_runners", stop)
	var runners := main.get_node("Runners")
	for child in runners.get_children():
		if child.is_queued_for_deletion():
			runners.remove_child(child)

func test_early_press_does_nothing() -> void:
	var main := open_step("step_04_the_disguise", ["S"])
	await wait(0.5)
	press(main)
	await wait(2.6)
	check(int(main.get("saved")) == 1 and is_equal_approx(gap_of(main), 2.0), "a press before the doors are open does nothing")
	await close_step(main)

## The light of the eyes stands in front of the face, so it is past the doors when a monster stops at them: it leaves out everything of the elevator.
func test_eyes_stay_out() -> void:
	for step: String in ["step_03_one_button", "step_04_the_disguise"]:
		var main := open_step(step)
		var runner := (load("res://steps/%s/runner.tscn" % step) as PackedScene).instantiate()
		var light := runner.get_node("Character/Root/Skeleton3D/Head/Eyes/Glow") as OmniLight3D
		var lit := ""
		for node in main.get_node("Elevator").find_children("*", "GeometryInstance3D", true, false):
			var inside_cabin := node.get_parent() is CSGShape3D # part of the cabin's one mesh, which has the layers of the cabin
			if not node is Label3D and not inside_cabin and (node as VisualInstance3D).layers & light.light_cull_mask != 0:
				lit += " " + node.name
		check(lit == "", step + " the red light of the eyes never shines into the elevator" + lit)
		runner.free()
		await close_step(main)

## Two faces of different materials that lie in one plane and look the same way flicker (z-fighting): nobody can say which one is in front.
## Checked for every box of the elevator, the corridor and its lamps, with the doors shut, half open and open. Two boxes that only touch look at each other: that is fine.
func test_no_faces_in_one_plane() -> void:
	for step in STEPS:
		var main := open_step(step)
		main.process_mode = Node.PROCESS_MODE_DISABLED # the test moves the doors, not the game
		await process_frame
		var found := {}
		for open: float in [0.0, 0.5, 1.0]:
			(main.get_node("Elevator/DoorLeft") as Node3D).position.x = -open
			(main.get_node("Elevator/DoorRight") as Node3D).position.x = open
			var boxes := _boxes(main)
			for i in boxes.size():
				for k in range(i + 1, boxes.size()):
					var face := _shared_faces(boxes[i], boxes[k])
					if face != "":
						found["%s and %s%s" % [main.get_path_to(boxes[i].node), main.get_path_to(boxes[k].node), face]] = open
			if open == 0.0:
				check(boxes.size() > 20 and is_zero_approx(_edge(boxes, "DoorRight", 0) - _edge(boxes, "DoorLeft", 1)), "%s: %d boxes, and shut doors meet without a gap" % [step, boxes.size()])
		check(found.is_empty(), step + " no two faces of different materials in one plane")
		for what: String in found:
			print("       %s (doors %.1f m open)" % [what, found[what]])
		await close_step(main)

func _boxes(main: Node) -> Array[Dictionary]:
	var boxes: Array[Dictionary] = []
	for part: String in ["Elevator", "Corridor"]:
		for node in main.get_node(part).find_children("*", "GeometryInstance3D", true, false):
			var size := Vector3.ZERO
			var material: Material
			if node is CSGBox3D and (node as CSGBox3D).operation == CSGShape3D.OPERATION_UNION:
				size = (node as CSGBox3D).size
				material = (node as CSGBox3D).material
			elif node is MeshInstance3D and (node as MeshInstance3D).mesh is BoxMesh:
				size = ((node as MeshInstance3D).mesh as BoxMesh).size
				material = (node as MeshInstance3D).get_active_material(0)
			if size != Vector3.ZERO:
				boxes.append({"node": node, "material": material, "box": (node as Node3D).global_transform * AABB(-size / 2.0, size)})
	return boxes

## The sides of the two boxes that lie in one plane and overlap, "" when there is none.
func _shared_faces(a: Dictionary, b: Dictionary) -> String:
	if a.material == b.material:
		return ""
	var one := a.box as AABB
	var two := b.box as AABB
	var both := Vector3(minf(one.end.x, two.end.x), minf(one.end.y, two.end.y), minf(one.end.z, two.end.z)) \
			- Vector3(maxf(one.position.x, two.position.x), maxf(one.position.y, two.position.y), maxf(one.position.z, two.position.z))
	var sides := ""
	for axis in 3:
		if both[(axis + 1) % 3] > 0.001 and both[(axis + 2) % 3] > 0.001:
			if absf(one.end[axis] - two.end[axis]) < 0.001:
				sides += " +" + "xyz"[axis]
			if absf(one.position[axis] - two.position[axis]) < 0.001:
				sides += " -" + "xyz"[axis]
	return sides

## The outermost x of a door: 0 the lowest, 1 the highest.
func _edge(boxes: Array[Dictionary], door: String, side: int) -> float:
	var x := INF if side == 0 else -INF
	for entry in boxes:
		if (entry.node as Node).get_parent().name == door:
			var box := entry.box as AABB
			x = minf(x, box.position.x) if side == 0 else maxf(x, box.end.x)
	return x

func test_disguise() -> void:
	var main := open_step("step_04_the_disguise", ["D"])
	await wait(0.1)
	var runner := main.get_node("Runners").get_child(0) as Node3D
	var eyes := runner.get_node("Character/Root/Skeleton3D/Head/Eyes") as Node3D
	var lit := 0.0
	var early := false
	for i in 300:
		await physics_frame
		if eyes.is_visible_in_tree():
			lit = -0.5 - runner.position.z
			break
		early = early or runner.position.z > -9.4
	check(not early and absf(lit - 9.0) < 0.15, "the eyes light up 9 m before the line: %.2f m" % lit)
	await close_step(main)
	main = open_step("step_04_the_disguise", ["SM"])
	await wait(0.1)
	var survivor := main.get_node("Runners").get_child(0).get_node("Character/Root/Skeleton3D/Head/Eyes") as Node3D
	var monster := main.get_node("Runners").get_child(1).get_node("Character/Root/Skeleton3D/Head/Eyes") as Node3D
	check(not survivor.visible and monster.visible, "a survivor has no red eyes, a monster has them from the start")
	await wait(2.4)
	check(not survivor.visible, "and a survivor never gets them")
	await close_step(main)

func test_the_list_of_floors() -> void:
	var game := load("res://steps/step_04_the_disguise/game.gd") as GDScript
	var kinds := game.get_script_constant_map()["STOPS"] as Array[String]
	var fair := true
	for stop in kinds:
		var monster := false
		for letter in stop:
			fair = fair and not (monster and letter == "S")
			monster = monster or letter != "S"
	check(fair, "no survivor comes behind a monster")
	var main := open_step("step_04_the_disguise")
	await wait(0.1)
	var stops := main.get("stops") as Array[String]
	check(stops.size() == 11 and stops[0] == "S" and stops[1] == "SM", "11 floors, the first two show the rule: %s" % [stops])
	await close_step(main)

func test_time_per_floor() -> void:
	var main := open_step("step_04_the_disguise")
	await wait(0.1)
	var tightest := 9.0
	print("  floor  speed  first at the line  gap    eyes on  to the line  time to press")
	for number in range(12, 1, -1):
		main.set("floor_number", number)
		main.call("_set_difficulty")
		var speed := float(main.get("speed"))
		var gap := float(main.get("gap"))
		var warning := float(main.get("reveal")) / speed
		var window := minf(gap, warning)
		tightest = minf(tightest, window)
		print("  %5d  %5.2f  %17.2f  %4.2f  %5.2f m  %9.2f s  %11.2f s" % [number, speed, 15.5 / speed, gap, float(main.get("reveal")), warning, window])
		check(warning >= gap, "floor %d: the eyes of a disguise are lit before the survivor in front of it is in" % number)
		check(15.5 / speed > 0.8 + 0.5, "floor %d: the first runner reaches the line after the doors are open" % number)
	check(tightest >= 0.7 - 0.001, "the player has at least 0.7 s on every floor: %.2f s" % tightest)
	await close_step(main)

func test_end() -> void:
	var main := open_step("step_04_the_disguise", ["S", "S", "", "", "", "", "", "", "", "", "S"])
	current_scene = main
	for i in 11:
		var stop := (main.get("stops") as Array[String])[i]
		if stop == "S":
			await press_at(main, 0, -0.1)
			await wait(2.4)
		else:
			await wait(0.9)
			press(main)
			await wait(2.4)
	var label := main.get_node("HUD/EndLabel") as Label
	check(label.text == "SAVED 3 OF 3" and (main.get_node("Elevator/FloorLabel") as Label3D).text == "1", "floor 1 ends the run with the score: '%s'" % label.text)
	press(main)
	await wait(0.2)
	check(current_scene != main and current_scene != null and int(current_scene.get("saved")) == 0, "AGAIN starts a new run")
	await close_step(current_scene)

## Three players play whole runs. They know only what is on the screen: how far a figure is, and if its eyes are red.
func test_players() -> void:
	for player: String in ["careful", "too early", "trusts every face"]:
		var games: Array[Node] = []
		var clock: Array[float] = []
		var frames: Array[int] = []
		for i in RUNS:
			games.append(open_step("step_04_the_disguise"))
			clock.append(0.0)
			frames.append(0)
		var running := RUNS
		var limit := 60 * 200
		while running > 0 and limit > 0:
			limit -= 1
			await physics_frame
			running = 0
			for i in RUNS:
				if (games[i].get_node("HUD/CloseButton") as Button).text == "AGAIN":
					continue
				running += 1
				frames[i] += 1
				if gap_of(games[i]) < 1.999:
					clock[i] = 0.0
					continue
				if _wants_to_close(games[i], player):
					clock[i] += 1.0 / 60.0
					if clock[i] >= (REACTION if player != "too early" else 0.0):
						press(games[i])
						clock[i] = 0.0
				else:
					clock[i] = 0.0
		var saved := 0
		var all := 0
		var deaths := 0
		var perfect := 0
		var seconds := 0.0
		for i in RUNS:
			var there := "".join(games[i].get("stops") as Array[String]).count("S")
			saved += int(games[i].get("saved"))
			all += there
			deaths += int(bool(games[i].get("dead")))
			perfect += int(int(games[i].get("saved")) == there and not bool(games[i].get("dead")))
			seconds += frames[i] / 60.0 / RUNS
		print("  %s: %d runs, %d perfect, %d deaths, %d of %d saved, %.0f s a run" % [player, RUNS, perfect, deaths, saved, all, seconds])
		if player == "careful":
			check(perfect == RUNS, "a player who presses 0.5 s after he sees it saves everybody on every floor of every run")
			check(seconds > 45.0 and seconds < 100.0, "a run takes about a minute")
		elif player == "too early":
			check(deaths == 0 and saved == 0, "a player who always presses at once lives and saves nobody")
		else:
			check(deaths > RUNS * 0.8, "a player who trusts every face gets caught")
		for game in games:
			game.queue_free()
		await process_frame
		await process_frame

func _wants_to_close(game: Node, player: String) -> bool:
	if player == "too early":
		return true
	for runner: Node3D in game.get_node("Runners").get_children():
		if bool(runner.get("inside")):
			continue
		var red := (runner.get_node("Character/Root/Skeleton3D/Head/Eyes") as Node3D).visible
		var dark := str(runner.get("kind")) == "M" # a monster is black from head to foot, that is on the screen too
		if player == "careful" and not red or player == "trusts every face" and not dark:
			return false
	return true
