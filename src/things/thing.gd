class_name Thing
extends RigidBody2D
## One lost thing in the mountain.

const FELT: Shader = preload("res://src/things/felt.gdshader")

static var _felt_material: ShaderMaterial

var kind: ThingKind
## How much bigger than its ThingKind this thing is drawn.
var draw_scale: float = 1.0
var max_speed: float = 1600.0
## Speed at the previous physics step, to notice bumps.
var last_speed: float = 0.0


static func create(new_kind: ThingKind, rules: PileRules) -> Thing:
	var thing: Thing = Thing.new()
	thing.max_speed = rules.max_speed
	thing.draw_scale = rules.thing_scale
	thing.angular_damp = rules.angular_damp
	thing.linear_damp = rules.linear_damp
	var surface: PhysicsMaterial = PhysicsMaterial.new()
	surface.friction = 0.9
	thing.physics_material_override = surface
	var collider: CollisionShape2D = CollisionShape2D.new()
	collider.shape = _collider(new_kind, rules.collider_scale * rules.thing_scale)
	thing.add_child(collider)
	if _felt_material == null:
		_felt_material = ShaderMaterial.new()
		_felt_material.shader = FELT
	thing.material = _felt_material
	thing.change_kind(new_kind, rules)
	return thing


static func mass_of(stuff: ThingKind.Stuff, rules: PileRules) -> float:
	match stuff:
		ThingKind.Stuff.SOFT:
			return rules.soft_mass
		ThingKind.Stuff.WOOD:
			return rules.wood_mass
		_:
			return rules.metal_mass


## Gives the thing another look and weight. Its collision box stays, so the pile stays calm.
func change_kind(new_kind: ThingKind, rules: PileRules) -> void:
	kind = new_kind
	mass = mass_of(kind.stuff, rules)
	queue_redraw()


## True when the drawn shape covers `world_point`.
func covers(world_point: Vector2) -> bool:
	return kind.covers(to_local(world_point) / draw_scale)


func _integrate_forces(state: PhysicsDirectBodyState2D) -> void:
	# Only write when too fast: writing a velocity wakes the body, so it could never sleep.
	if state.linear_velocity.length_squared() > max_speed * max_speed:
		state.linear_velocity = state.linear_velocity.limit_length(max_speed)


func _draw() -> void:
	draw_mesh(ThingMesh.of(kind, draw_scale), null)


static func _collider(of: ThingKind, scale_by: float) -> Shape2D:
	if of.is_round:
		var circle: CircleShape2D = CircleShape2D.new()
		circle.radius = of.size.x / 2.0 * scale_by * 1.15
		return circle
	var box: RectangleShape2D = RectangleShape2D.new()
	box.size = of.size * scale_by
	return box
