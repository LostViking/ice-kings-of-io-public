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

func run() -> void:
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.restart()
	var rock = game.spawn_asteroid()
	check(rock.position.y + rock.radius < 0, "Asteroids spawn entirely above view")
	rock.position = Vector2(480, 250)
	rock.velocity = Vector2.ZERO
	rock.set_process(false)
	game.fire_at(Vector2(50, 400))
	check(game.spears.get_child_count() == 0, "Empty-space clicks do not fire")
	game.fire_at(rock.position)
	check(game.spears.get_child_count() == 1, "One click creates one spear")
	check(rock.health == 3 and game.cores == 0, "Click causes no immediate damage or reward")
	var shot = game.spears.get_child(0)
	shot.set_process(false)
	shot._process(0.01)
	check(rock.health == 3, "Damage waits for projectile travel")
	shot._process(1.0)
	check(rock.health == 2 and rock.flash > 0 and game.cores == 0, "Contact deals one damage and flashes without awarding cores")
	await process_frame
	game.fire_at(rock.position)
	game.fire_at(rock.position)
	game.fire_at(rock.position)
	for spear in game.spears.get_children():
		spear.set_process(false)
		spear._process(1.0)
	check(rock.dead and game.cores == 5, "Simultaneous overkill grants exactly one reward")
	rock.hit(100)
	check(game.cores == 5 and game.counter.text == "ICE CORES   5", "Repeated hit on dead asteroid cannot duplicate reward; HUD updates")
	check(game.fragments.size() == 12 and game.popups.size() == 1, "Break produces fragments and reward feedback")
	await process_frame
	for spear in game.spears.get_children():
		spear._process(4.0)
	await process_frame
	check(game.spears.get_child_count() == 0, "Overkill spears safely expire after target deletion")
	rock = game.spawn_asteroid()
	rock.set_process(false)
	rock.position = Vector2(400, 300)
	game.fire_at(rock.position)
	shot = game.spears.get_child(0)
	shot.set_process(false)
	rock.position.y = 900
	rock._process(0.01)
	await process_frame
	check(game.rocks.get_child_count() == 0 and game.cores == 5, "Offscreen asteroid is removed without reward")
	shot.position = Vector2(-100, 300)
	shot.direction = Vector2.LEFT
	shot._process(0.01)
	await process_frame
	check(game.spears.get_child_count() == 0, "Orphan projectile cleans up offscreen")
	rock = game.spawn_asteroid()
	rock.position = Vector2(400, 300)
	game.fire_at(rock.position)
	game.restart()
	check(game.cores == 0 and game.counter.text == "ICE CORES   0", "Restart clears score and HUD")
	check(game.rocks.get_child_count() == 0 and game.spears.get_child_count() == 0, "Restart removes targets and pending shots immediately")
	check(game.fragments.is_empty() and game.popups.is_empty(), "Restart clears transient effects")
	game._process(0.01)
	check(game.rocks.get_child_count() == 1, "Spawning resumes after restart")
	game.restart()
	# Simulate three minutes of unattended play; live object counts stay bounded.
	for frame in range(10800):
		game._process(1.0 / 60.0)
		for asteroid in game.rocks.get_children():
			asteroid.set_process(false)
			asteroid._process(1.0 / 60.0)
		await process_frame
	check(game.rocks.get_child_count() < 24 and game.cores == 0, "Three-minute idle simulation has bounded targets and no free rewards")
	game.queue_free()
	await process_frame
	print("RESULT: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
