extends Area3D

signal OnItemPickedUp(item)

@export var ItemTypes : Array[ItemData] = []

@export var InventoryUI : InventoryHandler

var NearbyBodies = []


func _input(event: InputEvent) -> void:

	if event.is_action_pressed("secondary"):
		PickupNearestItem()

	if event.is_action_pressed("primary"):
		BreakNearestBlock()

func HasAxeEquipped() -> bool:

	var equippedItem = InventoryUI.GetEquippedItem()

	if equippedItem == null:
		return false

	return equippedItem.Type == ItemData.ItemType.AXE

func PickupNearestItem():

	var nearestItem : InteractableItem = null
	var nearestDistance : float = INF

	for body in NearbyBodies:

		if body is InteractableItem:

			var distance = body.global_position.distance_to(global_position)

			if distance < nearestDistance:
				nearestDistance = distance
				nearestItem = body

	if nearestItem == null:
		return

	nearestItem.queue_free()
	NearbyBodies.erase(nearestItem)

	var itemPrefab = nearestItem.scene_file_path

	for i in ItemTypes.size():

		if ItemTypes[i].ItemModelPrefab != null \
		and ItemTypes[i].ItemModelPrefab.resource_path == itemPrefab:

			print(
				"Item id:",
				i,
				" Item Name:",
				ItemTypes[i].ItemName
			)

			OnItemPickedUp.emit(ItemTypes[i])
			return

	printerr("Item not found")


func BreakNearestBlock():

	var equippedItem = InventoryUI.GetEquippedItem()

	if equippedItem == null:
		return

	if equippedItem.Type != ItemData.ItemType.AXE:
		return

	var nearestBlock : BreakableBlock = null
	var nearestDistance : float = INF

	for body in NearbyBodies:

		if body is BreakableBlock:

			var distance = body.global_position.distance_to(global_position)

			if distance < nearestDistance:
				nearestDistance = distance
				nearestBlock = body

	if nearestBlock == null:
		return

	nearestBlock.Damage(1)

func RefreshBlockHighlights():

	for body in NearbyBodies:

		if body is BreakableBlock:

			if HasAxeEquipped():
				body.GainFocus()
			else:
				body.LoseFocus()

func OnObjectEnteredArea(body):

	if body is InteractableItem:

		body.GainFocus()

		if !NearbyBodies.has(body):
			NearbyBodies.append(body)

	elif body is BreakableBlock:

		if HasAxeEquipped():
			body.GainFocus()

		if !NearbyBodies.has(body):
			NearbyBodies.append(body)


func OnObjectExitedArea(body):

	if body is InteractableItem:

		body.LoseFocus()

		NearbyBodies.erase(body)

	elif body is BreakableBlock:

		body.LoseFocus()

		NearbyBodies.erase(body)
