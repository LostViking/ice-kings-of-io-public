extends Node2D

var start: Vector2
var end: Vector2
var rocks: Node2D
var struck_id: int = 0
var duration: float = 3.0
var tick_interval: float = 0.5
var damage: int = 1
var width: float = 5.0
var age: float = 0.0
var ticks_done: int = 0

func _process(delta: float) -> void:
	if is_queued_for_deletion():
		return
	age = minf(age + delta, duration)
	var interval := maxf(0.05, tick_interval)
	# Catch up every elapsed tick, including the final tick at expiry.
	while (ticks_done + 1) * interval <= age + 0.000001:
		ticks_done += 1
		_damage_crossings()
	if age >= duration:
		queue_free()
	queue_redraw()

func _damage_crossings() -> void:
	if not is_instance_valid(rocks):
		return
	for rock in rocks.get_children():
		if rock.dead or rock.is_queued_for_deletion() or rock.get_instance_id() == struck_id:
			continue
		var nearest := Geometry2D.get_closest_point_to_segment(rock.global_position, start, end)
		if rock.global_position.distance_to(nearest) <= rock.radius + width:
			rock.hit(damage)

func _draw() -> void:
	var alpha := minf(1.0, (duration - age) * 3.0)
	draw_line(start, end, Color(0.55, 0.35, 1.0, alpha * 0.25), 9.0, true)
	var points := PackedVector2Array([start])
	var perpendicular := (end - start).normalized().orthogonal()
	for i in range(1, 16):
		points.append(start.lerp(end, i / 16.0) + perpendicular * sin(i * 2.7 + age * 35) * 5.0)
	points.append(end)
	draw_polyline(points, Color(0.78, 0.65, 1.0, alpha), 2.0, true)
