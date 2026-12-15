extends Node2D

signal impacted(at: Vector2, struck_id: int)

var target: Node2D
var speed: float = 720.0
var damage: int = 1
var lifetime: float = 3.0
var direction := Vector2.UP
var is_storm: bool = false

func _process(delta: float) -> void:
	lifetime -= delta
	if lifetime <= 0.0:
		queue_free()
		return
	if is_instance_valid(target) and not target.dead and not target.is_queued_for_deletion():
		var offset: Vector2 = target.global_position - global_position
		direction = offset.normalized()
		# Swept travel test prevents tunneling through small targets at low FPS.
		if offset.length() <= speed * delta + target.radius:
			global_position += direction * maxf(0.0, offset.length() - target.radius)
			impacted.emit(global_position, target.get_instance_id())
			target.hit(damage)
			queue_free()
			return
	# An orphan keeps its last heading; it cannot retarget or grant a reward.
	position += direction * speed * delta
	rotation = direction.angle() + PI / 2.0
	if not get_viewport_rect().grow(80).has_point(global_position):
		queue_free()

func _draw() -> void:
	if is_storm:
		draw_line(Vector2(0, 32), Vector2(0, -19), Color(0.65, 0.35, 1, 0.35), 9.0, true)
		draw_line(Vector2(0, 20), Vector2(0, -18), Color("debdff"), 4.0, true)
		draw_colored_polygon(PackedVector2Array([Vector2(0, -28), Vector2(-10, -9), Vector2(0, -14), Vector2(10, -9)]), Color("ddc5ff"))
		draw_polyline(PackedVector2Array([Vector2(-7, 15), Vector2(5, 4), Vector2(-5, -3), Vector2(6, -12)]), Color.WHITE, 2.0, true)
		return
	draw_line(Vector2(0, 24), Vector2(0, 5), Color(0.4, 0.85, 1, 0.3), 5.0, true)
	draw_line(Vector2(0, 13), Vector2(0, -10), Color("e0fbff"), 3.0, true)
	draw_colored_polygon(PackedVector2Array([Vector2(0, -20), Vector2(-5, -8), Vector2(5, -8)]), Color("b8f5ff"))
