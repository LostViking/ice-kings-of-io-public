extends Node2D

signal broken(at: Vector2, reward: int)

var radius: float = 30.0
var health: int = 3
var max_health: int = 3
var reward: int = 5
var velocity := Vector2(0, 65)
var dead: bool = false
var flash: float = 0.0
var outline := PackedVector2Array()

func _ready() -> void:
	for i in range(9):
		var angle := TAU * i / 9.0
		outline.append(Vector2.from_angle(angle) * radius * randf_range(0.78, 1.0))

func _process(delta: float) -> void:
	position += velocity * delta
	flash = maxf(0.0, flash - delta)
	if position.y > get_viewport_rect().size.y + radius:
		dead = true
		queue_free()
	queue_redraw()

func hit(damage: int) -> void:
	if dead or is_queued_for_deletion():
		return
	health -= damage
	flash = 0.14
	if health <= 0:
		# Set the guard before emitting: several spears can arrive in one frame.
		dead = true
		broken.emit(global_position, reward)
		queue_free()

func _draw() -> void:
	if outline.is_empty():
		return
	var tint := Color("579dbb").lerp(Color.WHITE, flash / 0.14)
	draw_colored_polygon(outline, tint)
	var edge := outline.duplicate()
	edge.append(outline[0])
	draw_polyline(edge, Color("c3f2ff"), 2.0, true)
	for i in range(0, 9, 2):
		draw_line(Vector2(-radius * 0.15, radius * 0.12), outline[i], Color("91d9ee"), 1.0, true)
	if health < max_health:
		draw_polyline(PackedVector2Array([Vector2(-radius * 0.5, -radius * 0.3), Vector2.ZERO, Vector2(radius * 0.2, radius * 0.6)]), Color("163753"), 3.0, true)
	for i in range(max_health):
		var color := Color("b6f4ff") if i < health else Color("25445c")
		draw_circle(Vector2((i - (max_health - 1) / 2.0) * 9, radius + 9), 2.5, color)
