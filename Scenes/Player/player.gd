extends CharacterBody3D

const WALK_SPEED := 5.0
const SPRINT_SPEED := 10.0
const CROUCH_SPEED := 2.5
const JUMP_VELOCITY := 4.5

const MOUSE_SENSITIVITY := 0.002

const HEAD_NORMAL_Y := 1.7
const HEAD_CROUCH_Y := 0.7
const CROUCH_LERP_SPEED := 20.0

const COLLIDER_NORMAL_HEIGHT := 2.0
const COLLIDER_CROUCH_HEIGHT := 1.0

@export var AllowResetSave : bool = true

@onready var standing_collision_shape: CollisionShape3D = $StandingCollisionShape
@onready var head: Node3D = $Head
@onready var camera_3d: Camera3D = $Head/Camera3D
@onready var stand_up_check: RayCast3D = $StandUpCheck

@onready var inventory_ui: InventoryHandler = $UI/InventoryUI

#progress bars
@onready var sanity_bar: ProgressBar = $UI/Bars/SanityBar
@onready var health_bar: ProgressBar = $UI/Bars/HealthBar
@onready var hunger_bar: ProgressBar = $UI/Bars/HungerBar
@onready var thirst_bar: ProgressBar = $UI/Bars/ThirstBar

var SaveTimer := 0.0
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var force_crouch := false
var inventory_open := false

@export var MaxToxin : float = 100.0
var Toxin : float = 0.0

@export var MaxSanity : float = 100.0
var Sanity : float = 100.0

@export var MaxHealth : float = 100.0
var Health : float = 100.0

@export var MaxHunger : float = 100.0
var Hunger : float = 100.0

@export var MaxThirst : float = 100.0
var Thirst : float = 100.0

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	inventory_ui.visible = false
	head.position.y = HEAD_NORMAL_Y

	# Hunger
	Hunger = MaxHunger
	hunger_bar.max_value = MaxHunger
	hunger_bar.value = Hunger

	# Sanity
	Sanity = MaxSanity
	sanity_bar.max_value = MaxSanity
	sanity_bar.value = Sanity

	# Health
	Health = MaxHealth
	health_bar.max_value = MaxHealth
	health_bar.value = Health

# Thirst
	Thirst = MaxThirst
	thirst_bar.max_value = MaxThirst
	thirst_bar.value = Thirst

	Toxin = 0.0

	LoadPlayer()

func AddThirst(amount : float):

	Thirst += amount
	Thirst = clamp(Thirst, 0.0, MaxThirst)

	thirst_bar.value = Thirst


func RemoveThirst(amount : float):

	Thirst -= amount
	Thirst = clamp(Thirst, 0.0, MaxThirst)

	thirst_bar.value = Thirst

func AddHunger(amount : float):

	Hunger += amount
	Hunger = clamp(Hunger, 0.0, MaxHunger)

	hunger_bar.value = Hunger


func RemoveHunger(amount : float):

	Hunger -= amount
	Hunger = clamp(Hunger, 0.0, MaxHunger)

	hunger_bar.value = Hunger

func AddToxin(amount : float):

	Toxin += amount
	Toxin = clamp(Toxin, 0.0, MaxToxin)

	print("Toxin:", Toxin)

func AddSanity(amount : float):

	Sanity += amount
	Sanity = clamp(Sanity, 0.0, MaxSanity)

	sanity_bar.value = Sanity


func RemoveSanity(amount : float):

	Sanity -= amount
	Sanity = clamp(Sanity, 0.0, MaxSanity)

	sanity_bar.value = Sanity

func AddHealth(amount : float):

	Health += amount
	Health = clamp(Health, 0.0, MaxHealth)

	health_bar.value = Health


func RemoveHealth(amount : float):

	Health -= amount
	Health = clamp(Health, 0.0, MaxHealth)

	health_bar.value = Health

	if Health <= 0:
		print("Player Died")

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		if event.keycode == KEY_J:
			RemoveHealth(10)
			print("Health:", Health)

		if event.keycode == KEY_H:
			AddHealth(10)
			print("Health:", Health)

	if event.is_action_pressed("reset_save"):
		ResetPlayer()

	if event is InputEventKey and event.pressed:

		if event.keycode == KEY_Y:
			RemoveSanity(10)
			print("Sanity:", Sanity)

		if event.keycode == KEY_U:
			AddSanity(10)
			print("Sanity:", Sanity)

	if event.is_action_pressed("primary"):
		UseEquippedItem()

	if event.is_action_pressed("quit"):
		SavePlayer()
		get_tree().quit()

	# INVENTORY TOGGLE
	if event.is_action_pressed("inventory"):
		inventory_open = !inventory_open
		inventory_ui.visible = inventory_open

		if inventory_open:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		else:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

	# Disable camera look when inventory is open
	if inventory_open:
		return

	if event is InputEventMouseMotion:
		rotation.y -= event.relative.x * MOUSE_SENSITIVITY

		head.rotation.x -= event.relative.y * MOUSE_SENSITIVITY
		head.rotation.x = clamp(
			head.rotation.x,
			deg_to_rad(-89.0),
			deg_to_rad(89.0)
		)

func UseEquippedItem() -> void:

	var item = inventory_ui.GetEquippedItem()

	if item == null:
		return

	# Axe
	if item.Type == ItemData.ItemType.AXE:

		var space_state = get_world_3d().direct_space_state

		var start = camera_3d.global_position
		var end = start + (-camera_3d.global_transform.basis.z * 3.0)

		var query = PhysicsRayQueryParameters3D.create(start, end)

		var result = space_state.intersect_ray(query)

		if result:
			var collider = result["collider"]

			if collider == null:
				return

			var block = collider.get_node_or_null("BreakableBlock")

			if block:
				block.Damage(1)

func _physics_process(delta: float) -> void:

	# Normal thirst drain
	RemoveThirst(delta * 0.15)

# Extra thirst drain while sprinting
	if Input.is_action_pressed("sprint"):
		RemoveThirst(delta * 0.25)

	RemoveHunger(delta * 0.1)
	
	if Hunger <= 0:
		RemoveHealth(delta * 1.0)
	
	if Toxin > 0:

		RemoveHealth(delta * 2.0)

		Toxin -= delta
		Toxin = max(Toxin, 0.0)

	SaveTimer += delta

	if SaveTimer >= 30.0:
		SavePlayer()
		SaveTimer = 0.0

	# Stop movement while inventory is open
	if inventory_open:
		velocity = Vector3.ZERO
		move_and_slide()
		return

	if not is_on_floor():
		velocity.y -= gravity * delta

	if stand_up_check.is_colliding():
		force_crouch = true
	elif not Input.is_action_pressed("crouch"):
		force_crouch = false

	var speed := WALK_SPEED
	var target_head_y := HEAD_NORMAL_Y
	var target_collider_height := COLLIDER_NORMAL_HEIGHT

	if Input.is_action_pressed("crouch") or force_crouch:
		speed = CROUCH_SPEED
		target_head_y = HEAD_CROUCH_Y
		target_collider_height = COLLIDER_CROUCH_HEIGHT
	elif Input.is_action_pressed("sprint"):
		speed = SPRINT_SPEED

	if Input.is_action_just_pressed("jump") \
	and is_on_floor() \
	and not (Input.is_action_pressed("crouch") or force_crouch):
		velocity.y = JUMP_VELOCITY

	if standing_collision_shape.shape is CapsuleShape3D:
		var capsule := standing_collision_shape.shape as CapsuleShape3D

		capsule.height = lerp(
			capsule.height,
			target_collider_height,
			CROUCH_LERP_SPEED * delta
		)

		standing_collision_shape.position.y = capsule.height * 0.5

	head.position.y = lerp(
		head.position.y,
		target_head_y,
		CROUCH_LERP_SPEED * delta
	)

	var input_dir := Input.get_vector(
		"left",
		"right",
		"forward",
        "backward"
	)

	var direction := (
		transform.basis * Vector3(input_dir.x, 0.0, input_dir.y)
	).normalized()

	if direction:
		velocity.x = direction.x * speed
		velocity.z = direction.z * speed
	else:
		velocity.x = move_toward(velocity.x, 0.0, speed)
		velocity.z = move_toward(velocity.z, 0.0, speed)

	move_and_slide()

func SavePlayer():

	var save = PlayerSave.new()

	save.Health = Health
	save.Hunger = Hunger
	save.Thirst = Thirst
	save.Sanity = Sanity

	save.Position = global_position

	inventory_ui.SaveInventory(save)

	var path = "user://player%d.tres" % GameData.CurrentPlayerSlot
	save.PlayerName = load(path).PlayerName
	ResourceSaver.save(save, path)

func LoadPlayer():
	var path = "user://player%d.tres" % GameData.CurrentPlayerSlot

	if not ResourceLoader.exists(path):
		return

	var save = load(path) as PlayerSave

	Health = save.Health
	Hunger = save.Hunger
	Thirst = save.Thirst
	Sanity = save.Sanity
	global_position = save.Position

	health_bar.value = Health
	hunger_bar.value = Hunger
	thirst_bar.value = Thirst
	sanity_bar.value = Sanity

	inventory_ui.LoadInventory(save)

func ResetPlayer():
	if not AllowResetSave:
		print("Reset disabled.")
		return

	# Delete save file
	if ResourceLoader.exists("user://player.tres"):
		DirAccess.remove_absolute("user://player.tres")
		print("Save file deleted.")

	# Reset stats
	Health = MaxHealth
	Hunger = MaxHunger
	Thirst = MaxThirst
	Sanity = MaxSanity
	Toxin = 0.0

	# Reset UI bars
	health_bar.value = Health
	hunger_bar.value = Hunger
	thirst_bar.value = Thirst
	sanity_bar.value = Sanity

	# Clear inventory
	for slot in inventory_ui.InventorySlots:
		slot.FillSlot(null, false)

	inventory_ui.EquippedSlot = -1

	# Reset position (change if you want a different spawn)
	global_position = Vector3.ZERO

	print("Player reset complete.")
