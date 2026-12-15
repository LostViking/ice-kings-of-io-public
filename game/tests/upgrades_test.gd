extends SceneTree

var failures: int = 0
var checks: int = 0

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(message)
	else:
		print("PASS: ", message)

func stationary_rock(game, at: Vector2, hp: int = 3):
	var rock = game.spawn_asteroid()
	rock.position = at
	rock.health = hp
	rock.max_health = hp
	rock.velocity = Vector2.ZERO
	rock.set_process(false)
	return rock

func run() -> void:
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.restart()
	await process_frame
	var ui = game.upgrades
	var rock = stationary_rock(game, Vector2(480, 250))
	ui.open_button.pressed.emit()
	check(paused and ui.is_open and ui.overlay.visible, "Opening upgrades pauses the scene and shows modal")
	check(not game.can_process() and not rock.can_process() and ui.can_process(), "Only upgrade UI continues processing while paused")
	game.fire_at(rock.position)
	check(game.spears.get_child_count() == 0, "Paused gameplay rejects firing behind modal")
	check(ui.overlay.mouse_filter == Control.MOUSE_FILTER_STOP, "Modal consumes background mouse input")
	check(ui.purchase_buttons.storm_lance.disabled and ui.purchase_buttons.electrified_ropes.disabled, "Unaffordable and prerequisite-locked buttons disabled")
	game.cores = 99
	check(not game.purchase_upgrade("storm_lance") and game.cores == 99, "Insufficient funds cannot buy or deduct")
	game.cores = 1000
	check(not game.purchase_upgrade("electrified_ropes") and game.cores == 1000, "Ropes require Storm Lance even with enough currency")
	check(not game.purchase_upgrade("unknown"), "Unknown upgrade IDs rejected")
	game.cores = 100
	game.refresh_hud()
	check(not ui.purchase_buttons.storm_lance.disabled, "Exact price enables affordable purchase")
	ui.purchase_buttons.storm_lance.pressed.emit()
	check(game.cores == 0 and game.weapon_damage() == 2 and game.weapon_name() == "Storm Lance", "100-core purchase deducts exactly and immediately equips Storm Lance")
	check(ui.purchase_buttons.storm_lance.disabled and ui.status_labels.storm_lance.text == "OWNED" and "0" in ui.balance.text, "Owned, balance, and prerequisite states refresh immediately")
	game.cores = 500
	ui.purchase_buttons.storm_lance.pressed.emit()
	check(game.cores == 500 and game.owned_upgrades.size() == 1, "Repeated purchase event never charges twice")
	var escape := InputEventKey.new()
	escape.keycode = KEY_ESCAPE
	escape.pressed = true
	root.push_input(escape)
	await process_frame
	check(not paused and not ui.is_open, "Escape closes modal and resumes gameplay")
	game.fire_at(rock.position)
	var shot = game.spears.get_child(0)
	shot.set_process(false)
	check(shot.damage == 2 and shot.is_storm and rock.health == 3, "New shots immediately use distinct Storm Lance; no click damage")
	shot._process(1.0)
	check(rock.health == 1 and game.tethers.get_child_count() == 0, "Untouched ice survives first Storm Lance; no ropes before unlock")
	await process_frame
	game.fire_at(rock.position)
	shot = game.spears.get_child(0)
	shot.set_process(false)
	shot._process(1.0)
	check(rock.dead and game.cores == 505, "Second Storm Lance breaks starting ice and awards once")
	await process_frame
	ui.open()
	game.cores = 1000
	check(game.purchase_upgrade("electrified_ropes") and game.cores == 0, "Ropes cost exactly 1000 after prerequisite")
	game.cores = 10000
	check(not game.purchase_upgrade("storm_web") and game.cores == 10000, "Unavailable web never charges even with prerequisites and funds")
	check(ui.purchase_buttons.storm_web.disabled and ui.purchase_buttons.storm_web.text == "Coming later", "Web clearly remains unavailable")
	ui.close_button.pressed.emit()
	check(not paused and not ui.is_open, "Close button resumes mining")
	rock = stationary_rock(game, Vector2(480, 250), 2)
	game.fire_at(rock.position)
	shot = game.spears.get_child(0)
	shot.set_process(false)
	shot._process(1.0)
	check(rock.dead and game.tethers.get_child_count() == 1, "Lethal impact still creates exactly one electrical tether")
	var tether = game.tethers.get_child(0)
	tether.set_process(false)
	var endpoint: Vector2 = tether.end
	await process_frame
	check(not is_instance_valid(rock) and tether.end == endpoint, "Tether endpoint survives freed target without dereferencing it")
	var crossing = stationary_rock(game, Vector2(480, 400), 20)
	var outside = stationary_rock(game, Vector2(600, 400), 20)
	tether._process(0.49)
	check(crossing.health == 20, "No tether damage before first fixed interval")
	tether._process(0.01)
	check(crossing.health == 19 and outside.health == 20, "Tick damages intersecting ice only")
	outside.position.x = 480
	tether._process(0.5)
	check(outside.health == 19, "Other asteroid entering tether is damaged on next tick")
	outside.position.y = 900
	outside._process(0.0)
	await process_frame
	tether._process(2.0)
	check(tether.ticks_done == 6 and tether.is_queued_for_deletion(), "Three-second rope expires after exactly six ticks including catch-up")
	await process_frame
	check(game.tethers.get_child_count() == 0, "Expired rope removed after original and crossing targets exit")
	# Equal duration at different frame steps gives the same ticks and damage.
	for step in [1.0 / 120.0, 1.0 / 30.0, 0.7, 4.0]:
		game.restart()
		crossing = stationary_rock(game, Vector2(480, 400), 100)
		game._create_tether(Vector2(480, 200), 0)
		tether = game.tethers.get_child(0)
		tether.set_process(false)
		while not tether.is_queued_for_deletion():
			tether._process(step)
		check(tether.ticks_done == 6 and crossing.health == 94, "Frame-independent rope ticks at step %.4f" % step)
		await process_frame
	game.restart()
	game.owned_upgrades.assign(["storm_lance", "electrified_ropes"])
	rock = stationary_rock(game, Vector2(480, 250))
	game.fire_at(rock.position)
	game._create_tether(Vector2(480, 200), 0)
	game.restart()
	check(game.owned_upgrades.is_empty() and game.weapon_damage() == 1 and game.tethers.get_child_count() == 0 and game.spears.get_child_count() == 0, "Restart clears all upgrades, pending shots, and ropes")
	# Anchor geometry in both standard and wider windows.
	for dimensions in [Vector2i(960, 720), Vector2i(1280, 800)]:
		root.size = dimensions
		await process_frame
		await process_frame
		var button: Button = ui.open_button
		var parent_size: Vector2 = button.get_parent().size
		check(is_equal_approx(button.size.x, button.size.y) and is_equal_approx(parent_size.x - button.position.x - button.size.x, 16.0), "Square upgrade button keeps 16-pixel right inset at %s" % str(dimensions))
	ui.close()
	game.queue_free()
	await process_frame
	print("RESULT: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
