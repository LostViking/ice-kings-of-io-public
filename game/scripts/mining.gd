extends Node2D

const Asteroid = preload("res://scripts/asteroid.gd")
const Spear = preload("res://scripts/spear.gd")
const Tether = preload("res://scripts/tether.gd")
const Catalog = preload("res://scripts/upgrade_catalog.gd")
const UpgradeScreen = preload("res://scripts/upgrade_screen.gd")

# Provisional playtest values, editable on the root node in the Inspector.
@export var spawn_interval: float = 1.1
@export var drift_min: float = 48.0
@export var drift_max: float = 82.0
@export var asteroid_health: int = 3
@export var core_reward: int = 5
@export var spear_speed: float = 720.0
@export var spear_damage: int = 1
@export var spear_lifetime: float = 3.0
@export var storm_damage: int = 2
@export var tether_duration: float = 3.0
@export var tether_tick_interval: float = 0.5
@export var tether_damage: int = 1

var cores: int = 0
var spawn_clock: float = 0.0
var elapsed: float = 0.0
var rocks: Node2D
var spears: Node2D
var counter: Label
var hint: Label
var tethers: Node2D
var upgrades: CanvasLayer
var owned_upgrades: Array[String] = []
var stars: Array[Vector3] = []
var fragments: Array[Dictionary] = []
var popups: Array[Dictionary] = []

func _ready() -> void:
	rocks = Node2D.new()
	add_child(rocks)
	spears = Node2D.new()
	add_child(spears)
	tethers = Node2D.new()
	add_child(tethers)
	for i in range(130):
		stars.append(Vector3(randf(), randf(), randf_range(0.4, 1.5)))
	var ui := CanvasLayer.new()
	add_child(ui)
	var title := Label.new()
	title.text = "ICE KINGS OF IO"
	title.position = Vector2(24, 16)
	title.add_theme_font_size_override("font_size", 22)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(title)
	counter = Label.new()
	counter.position = Vector2(24, 47)
	counter.add_theme_color_override("font_color", Color("a7eaff"))
	counter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(counter)
	hint = Label.new()
	hint.position = Vector2(24, 687)
	hint.add_theme_font_size_override("font_size", 16)
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(hint)
	var restart_button := Button.new()
	restart_button.text = "Restart [R]"
	restart_button.position = Vector2(812, 22)
	restart_button.size = Vector2(124, 40)
	restart_button.pressed.connect(restart)
	ui.add_child(restart_button)
	upgrades = UpgradeScreen.new()
	upgrades.game = self
	add_child(upgrades)
	restart()

func ship_position() -> Vector2:
	return Vector2(get_viewport_rect().size.x / 2.0, get_viewport_rect().size.y - 100.0)

func restart() -> void:
	# Remove immediately from the tree so old shots cannot hit after reset.
	if is_instance_valid(upgrades):
		upgrades.close()
	owned_upgrades.clear()
	for container in [rocks, spears, tethers]:
		for child in container.get_children():
			container.remove_child(child)
			child.queue_free()
	cores = 0
	counter.text = "ICE CORES   0"
	fragments.clear()
	popups.clear()
	spawn_clock = 0.0
	elapsed = 0.0
	refresh_hud()
	queue_redraw()

func weapon_name() -> String:
	return "Storm Lance" if owned_upgrades.has("storm_lance") else "Mining Spear"

func weapon_damage() -> int:
	return storm_damage if owned_upgrades.has("storm_lance") else spear_damage

func can_purchase(id: String) -> bool:
	var definition := Catalog.find_upgrade(id)
	if definition.is_empty() or owned_upgrades.has(id) or not definition.available:
		return false
	return cores >= definition.cost and (definition.requires == "" or owned_upgrades.has(definition.requires))

func purchase_upgrade(id: String) -> bool:
	# Validate again at the transaction boundary, not just in button state.
	if not can_purchase(id):
		return false
	cores -= int(Catalog.find_upgrade(id).cost)
	owned_upgrades.append(id)
	refresh_hud()
	return true

func refresh_hud() -> void:
	counter.text = "ICE CORES   %d" % cores
	hint.text = "Click ice • %s • %d hits to break • R to restart" % [weapon_name(), ceili(float(asteroid_health) / maxi(1, weapon_damage()))]
	if is_instance_valid(upgrades):
		upgrades.refresh()

func _create_tether(at: Vector2, struck_id: int) -> void:
	var tether := Tether.new()
	tether.start = ship_position() + Vector2(0, -73)
	tether.end = at
	tether.struck_id = struck_id
	tether.rocks = rocks
	tether.duration = tether_duration
	tether.tick_interval = tether_tick_interval
	tether.damage = tether_damage
	tethers.add_child(tether)

func spawn_asteroid() -> Node2D:
	var rock := Asteroid.new()
	rock.radius = randf_range(25, 39)
	rock.health = maxi(1, asteroid_health)
	rock.max_health = rock.health
	rock.reward = core_reward
	rock.position = Vector2(randf_range(65, get_viewport_rect().size.x - 65), -rock.radius - 15)
	rock.velocity = Vector2(0, randf_range(drift_min, drift_max))
	rock.broken.connect(_on_broken)
	rocks.add_child(rock)
	return rock

func fire_at(point: Vector2) -> void:
	if get_tree().paused or upgrades.is_open:
		return
	# Reverse draw order picks the visible topmost asteroid when they overlap.
	var targets := rocks.get_children()
	targets.reverse()
	for rock in targets:
		if not rock.dead and not rock.is_queued_for_deletion() and point.distance_to(rock.position) <= rock.radius:
			var spear := Spear.new()
			spear.position = ship_position() + Vector2(0, -73)
			spear.target = rock
			spear.speed = spear_speed
			spear.damage = weapon_damage()
			spear.is_storm = owned_upgrades.has("storm_lance")
			if owned_upgrades.has("electrified_ropes"):
				spear.impacted.connect(_create_tether)
			spear.lifetime = spear_lifetime
			spear.direction = (rock.position - spear.position).normalized()
			spear.rotation = spear.direction.angle() + PI / 2.0
			spears.add_child(spear)
			return

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		fire_at(get_global_mouse_position())
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_R:
		restart()

func _on_broken(at: Vector2, reward: int) -> void:
	cores += reward
	refresh_hud()
	popups.append({"pos": at, "life": 1.0, "text": "+%d Ice Cores" % reward})
	for i in range(12):
		fragments.append({"pos": at, "vel": Vector2.from_angle(randf() * TAU) * randf_range(45, 160), "life": 0.65, "size": randf_range(3, 8)})

func _process(delta: float) -> void:
	elapsed += delta
	spawn_clock -= delta
	if spawn_clock <= 0.0:
		spawn_asteroid()
		spawn_clock = maxf(0.1, spawn_interval)
	for i in range(fragments.size() - 1, -1, -1):
		fragments[i].life -= delta
		fragments[i].pos += fragments[i].vel * delta
		if fragments[i].life <= 0:
			fragments.remove_at(i)
	for i in range(popups.size() - 1, -1, -1):
		popups[i].life -= delta
		popups[i].pos.y -= delta * 35
		if popups[i].life <= 0:
			popups.remove_at(i)
	queue_redraw()

func _draw() -> void:
	var size := get_viewport_rect().size
	for star in stars:
		var at := Vector2(star.x * size.x, fposmod(star.y * size.y + elapsed * star.z * 6, size.y))
		draw_circle(at, star.z, Color(0.6, 0.8, 1.0, star.z / 2.0))
	for shard in fragments:
		var p: Vector2 = shard.pos
		var s: float = shard.size
		draw_colored_polygon(PackedVector2Array([p + Vector2(0, -s), p + Vector2(s, s), p + Vector2(-s, s * 0.5)]), Color(0.65, 0.92, 1.0, shard.life / 0.65))
	for popup in popups:
		draw_string(ThemeDB.fallback_font, popup.pos + Vector2(-40, 0), popup.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color(0.7, 0.95, 1, popup.life))
	_draw_ship(ship_position())
	var mouse := get_global_mouse_position()
	if is_instance_valid(rocks):
		for rock in rocks.get_children():
			if not rock.dead and mouse.distance_to(rock.position) <= rock.radius:
				draw_arc(rock.position, rock.radius + 5, 0, TAU, 40, Color("e1faff"), 1.5, true)
				break

func _draw_ship(at: Vector2) -> void:
	# Long narrow hull, raised dragon prow, paired oars, shields and mast.
	for side in [-1, 1]:
		for i in range(5):
			var y: float = -28 + i * 17
			draw_line(at + Vector2(side * 20, y), at + Vector2(side * 58, y + 22), Color("7395a7"), 3.0, true)
	var hull := PackedVector2Array([Vector2(0, -76), Vector2(24, -39), Vector2(30, 20), Vector2(19, 56), Vector2(0, 73), Vector2(-19, 56), Vector2(-30, 20), Vector2(-24, -39)])
	for i in range(hull.size()):
		hull[i] += at
	draw_colored_polygon(hull, Color("3c5567"))
	var rim := hull.duplicate()
	rim.append(hull[0])
	draw_polyline(rim, Color("b5d9df"), 3.0, true)
	for i in range(6):
		draw_line(at + Vector2(-19, -30 + i * 14), at + Vector2(19, -30 + i * 14), Color("66828f"), 1.0)
	for side in [-1, 1]:
		for i in range(4):
			draw_circle(at + Vector2(side * 27, -19 + i * 19), 7, Color("a7d9e3"))
			draw_circle(at + Vector2(side * 27, -19 + i * 19), 3, Color("3b617b"))
	draw_line(at + Vector2(0, 40), at + Vector2(0, -44), Color("d0e4e5"), 4.0, true)
	draw_polyline(PackedVector2Array([at + Vector2(0, -64), at + Vector2(0, -88), at + Vector2(12, -94), at + Vector2(18, -85), at + Vector2(7, -81)]), Color("b5d9df"), 5.0, true)
