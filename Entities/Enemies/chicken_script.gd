extends CharacterBody3D

enum State { WANDER, GOING_TO_NEST, HATCHING, DEAD }

@export var speed: float = 2.5
@export var wander_radius: float = 8.0
@export var wander_wait_min: float = 1.0
@export var wander_wait_max: float = 3.5

@export var nest_group: StringName = &"Nests"
@export var nest_arrival_distance: float = 1.2
@export var hatch_interval_min: float = 15.0
@export var hatch_interval_max: float = 30.0
@export var hatch_duration: float = 4.0
@export var egg_scene: PackedScene # Optional: assign in Inspector

var state: State = State.WANDER
var wander_target: Vector3
var wander_pause_timer: float = 0.0
var time_until_nest: float = 10.0
var hatch_timer: float = 0.0
var target_nest: Node3D = null

var health_component: DamageSystem.HealthComponent
var max_hp: float = 30.0
var alive: bool = true
var damage_area: Area3D
var weapon_range: float = 2.0
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")

signal laid_egg(spawn_pos: Vector3, nest: Node3D)

func _ready() -> void:
	health_component = DamageSystem.HealthComponent.new(
		max_hp,
		0.0, 0.0, 0.0,
		{
			DamageSystem.DamageType.PHYSICAL: 0,
			DamageSystem.DamageType.FIRE: 0
		},
		-1, -1
	)

	# Keep hitbox if weapons detect bodies entering Area3D
	damage_area = Area3D.new()
	add_child(damage_area)
	var shape := BoxShape3D.new()
	shape.size = Vector3(weapon_range, 3.0, weapon_range)
	var cs := CollisionShape3D.new()
	cs.shape = shape
	damage_area.add_child(cs)
	damage_area.body_entered.connect(_on_damage_area_body_entered)

	time_until_nest = randf_range(hatch_interval_min, hatch_interval_max)
	_pick_new_wander_target()

func _physics_process(delta: float) -> void:
	if not alive or state == State.DEAD:
		return

	_apply_gravity(delta)

	match state:
		State.WANDER:
			_process_wander(delta)
		State.GOING_TO_NEST:
			_process_going_to_nest()
		State.HATCHING:
			_process_hatching(delta)

	move_and_slide()

func _apply_gravity(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		velocity.y = -0.1

func _process_wander(delta: float) -> void:
	time_until_nest -= delta
	if time_until_nest <= 0.0 and _try_claim_nest():
		state = State.GOING_TO_NEST
		return

	if wander_pause_timer > 0.0:
		wander_pause_timer -= delta
		velocity.x = 0.0
		velocity.z = 0.0
		return

	var to_target := wander_target - global_position
	to_target.y = 0.0

	if to_target.length() <= 0.6:
		velocity.x = 0.0
		velocity.z = 0.0
		wander_pause_timer = randf_range(wander_wait_min, wander_wait_max)
		_pick_new_wander_target()
		return

	_move_toward_xz(wander_target, speed)

func _process_going_to_nest() -> void:
	if not is_instance_valid(target_nest):
		_release_nest()
		state = State.WANDER
		return

	var to_nest := target_nest.global_position - global_position
	to_nest.y = 0.0

	if to_nest.length() <= nest_arrival_distance:
		velocity.x = 0.0
		velocity.z = 0.0
		hatch_timer = hatch_duration
		state = State.HATCHING
		return

	_move_toward_xz(target_nest.global_position, speed)

func _process_hatching(delta: float) -> void:
	velocity.x = 0.0
	velocity.z = 0.0
	hatch_timer -= delta

	if is_instance_valid(target_nest):
		_face_xz(target_nest.global_position)

	if hatch_timer <= 0.0:
		var spawn_pos := (target_nest.global_position if is_instance_valid(target_nest) else global_position) + Vector3.UP * 0.25
		laid_egg.emit(spawn_pos, target_nest)
		_release_nest()
		time_until_nest = randf_range(hatch_interval_min, hatch_interval_max)
		_pick_new_wander_target()
		state = State.WANDER

func _move_toward_xz(world_pos: Vector3, move_speed: float) -> void:
	var dir := world_pos - global_position
	dir.y = 0.0
	if dir.length_squared() < 0.0001:
		velocity.x = 0.0
		velocity.z = 0.0
		return

	dir = dir.normalized()
	velocity.x = dir.x * move_speed
	velocity.z = dir.z * move_speed
	_face_xz(world_pos)

func _face_xz(world_pos: Vector3) -> void:
	var flat_target := Vector3(world_pos.x, global_position.y, world_pos.z)
	if global_position.distance_squared_to(flat_target) > 0.0001:
		look_at(flat_target, Vector3.UP)

func _pick_new_wander_target() -> void:
	var angle := randf() * TAU
	var radius := randf_range(1.5, wander_radius)
	wander_target = global_position + Vector3(cos(angle) * radius, 0.0, sin(angle) * radius)

func _try_claim_nest() -> bool:
	var nests := get_tree().get_nodes_in_group(nest_group)
	var best_nest: Node3D = null
	var best_dist := INF

	for node in nests:
		var nest := node as Node3D
		if not nest:
			continue
		if nest.has_method("is_occupied") and nest.call("is_occupied"):
			continue
		var d := global_position.distance_to(nest.global_position)
		if d < best_dist:
			best_dist = d
			best_nest = nest

	if best_nest == null:
		return false

	target_nest = best_nest
	if target_nest.has_method("claim"):
		target_nest.call("claim", self)
	return true

func _release_nest() -> void:
	if is_instance_valid(target_nest) and target_nest.has_method("release"):
		target_nest.call("release", self)
	target_nest = null

func _spawn_egg() -> void:
	if egg_scene == null:
		return
	var egg := egg_scene.instantiate() as Node3D
	if egg == null:
		return
	get_parent().add_child(egg)
	egg.global_position = (target_nest.global_position if is_instance_valid(target_nest) else global_position) + Vector3.UP * 0.25

func _on_damage_area_body_entered(body: Node) -> void:
	if not alive or not body is Player:
		return
	if body.has_method("get_attack"):
		var attack = body.get_attack()
		if attack != null:
			take_damage(attack, body)

func is_alive_for_damage() -> bool:
	return alive

func take_damage(attack: DamageSystem.Attack, source: Node = null) -> void:
	if not alive:
		return
	health_component.apply_attack(attack)
	if health_component.hp <= 0:
		die()

func die() -> void:
	alive = false
	state = State.DEAD
	_release_nest()
	queue_free()
