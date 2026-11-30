extends Area2D
## Acid bubble spat by floaters. Can be destroyed with the melee attack.

var velocity := Vector2.ZERO
var game: Node2D
var player: CharacterBody2D
var age := 0.0


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1 | 2
	var shape := CircleShape2D.new()
	shape.radius = 5.0
	var cs := CollisionShape2D.new()
	cs.shape = shape
	add_child(cs)
	body_entered.connect(_on_body)
	add_to_group("enemy_bullets")


func _physics_process(delta: float) -> void:
	age += delta
	position += velocity * delta
	if age > 3.5:
		queue_free()
	queue_redraw()


func _on_body(body: Node) -> void:
	if body == player:
		if player.inv > 0.0:
			return
		player.hurt(1, position.x)
	queue_free()


func _draw() -> void:
	draw_circle(Vector2.ZERO, 6, Color("ff3d00"))
	draw_circle(Vector2.ZERO, 2.5, Color("ffe0c0"))
