extends Node
class_name InventoryHandler

@export var PlayerBody : CharacterBody3D
@export_flags_3d_physics var CollisionMask : int
 
@export var ItemSlotsCount : int = 20


@export var InventoryGrid : GridContainer
@export var InventorySlotPrefab : PackedScene = preload("res://Scenes/Player/Inventory/inventory_slot.tscn")

#text
@export var title: Label
@export var description: Label

var InventorySlots : Array[InventorySlot] = []

var EquippedSlot : int = -1

func _ready():
	for i in ItemSlotsCount:
		var slot = InventorySlotPrefab.instantiate() as InventorySlot
		InventoryGrid.add_child(slot)
		slot.InventorySlotID = i
		slot.OnItemHovered.connect(ShowItemInfo.bind())
		slot.OnItemUnhovered.connect(ClearItemInfo.bind())
		slot.OnItemDropped.connect(ItemDroppedOnSlot.bind())
		slot.OnItemEquiped.connect(ItemEquipped.bind())
		slot.OnItemUsed.connect(ItemUsed.bind())
		InventorySlots.append(slot)

func ShowItemInfo(slotID : int) -> void:

	var slot = InventorySlots[slotID]

	if slot.SlotData == null:
		return

	title.text = slot.SlotData.ItemName
	description.text = slot.SlotData.Description


func ClearItemInfo() -> void:
	title.text = ""
	description.text = ""

func ItemUsed(slotID : int):

	var slot = InventorySlots[slotID]

	if slot.SlotData == null:
		return

	if slot.SlotData.Type != ItemData.ItemType.CONSUMABLE:
		return

	PlayerBody.AddSanity(slot.SlotData.SanityAmount)
	PlayerBody.AddHealth(slot.SlotData.HealthAmount)
	PlayerBody.AddToxin(slot.SlotData.ToxinAmount)
	PlayerBody.AddHunger(slot.SlotData.HungerAmount)
	PlayerBody.AddThirst(slot.SlotData.ThirstAmount)

	# Remove 1 item from stack
	slot.StackCount -= 1

	if slot.StackCount <= 0:
		slot.FillSlot(null, false)
	else:
		slot.stack.text = str(slot.StackCount) if slot.StackCount > 1 else ""

func PickupItem(item : ItemData):

	# Try to stack first
	if item.Stackable:
		for slot in InventorySlots:
			if slot.SlotFilled \
			and slot.SlotData == item \
			and slot.StackCount < item.MaxStack:

				slot.StackCount += 1

				if slot.StackCount > 1:
					slot.stack.text = str(slot.StackCount)
				else:
					slot.stack.text = ""

				return

	# Find an empty slot
	for slot in InventorySlots:
		if !slot.SlotFilled:
			slot.FillSlot(item, false, 1)
			return

	# Inventory full
	var newItem = item.ItemModelPrefab.instantiate() as Node3D

	PlayerBody.get_parent().add_child(newItem)

	newItem.global_position = (
		PlayerBody.global_position +
		PlayerBody.global_transform.basis.x * 2.0
	)

func ItemEquipped(slotID : int):
	if (EquippedSlot != -1):
		InventorySlots[EquippedSlot].FillSlot(
			InventorySlots[EquippedSlot].SlotData,
			false,
			InventorySlots[EquippedSlot].StackCount
		)

	if (slotID != EquippedSlot && InventorySlots[slotID].SlotData != null):
		InventorySlots[slotID].FillSlot(
			InventorySlots[slotID].SlotData,
			true,
			InventorySlots[slotID].StackCount
		)
		EquippedSlot = slotID
	else:
		EquippedSlot = -1

func ItemDroppedOnSlot(fromSlotID : int, toSlotID : int, amount : int):

	var fromSlot = InventorySlots[fromSlotID]
	var toSlot = InventorySlots[toSlotID]

	if fromSlot.SlotData == null:
		return

	# Same item -> merge stacks
	if toSlot.SlotData != null \
	and toSlot.SlotData == fromSlot.SlotData:

		toSlot.StackCount += amount

		if toSlot.StackCount > 1:
			toSlot.stack.text = str(toSlot.StackCount)
		else:
			toSlot.stack.text = ""

		fromSlot.StackCount -= amount

		if fromSlot.StackCount <= 0:
			fromSlot.FillSlot(null, false)
		else:
			if fromSlot.StackCount > 1:
				fromSlot.stack.text = str(fromSlot.StackCount)
			else:
				fromSlot.stack.text = ""

		return

	# SHIFT = move whole stack
	if amount >= fromSlot.StackCount:

		var tempItem = toSlot.SlotData
		var tempCount = toSlot.StackCount

		toSlot.FillSlot(
			fromSlot.SlotData,
			EquippedSlot == toSlotID,
			fromSlot.StackCount
		)

		fromSlot.FillSlot(
			tempItem,
			EquippedSlot == fromSlotID,
			tempCount
		)

		return

	# NORMAL DRAG (move 1)

	# Empty slot
	if toSlot.SlotData == null:

		toSlot.FillSlot(
			fromSlot.SlotData,
			EquippedSlot == toSlotID,
			1
		)

		fromSlot.StackCount -= 1

	# Same item -> stack
	elif toSlot.SlotData == fromSlot.SlotData:

		toSlot.StackCount += 1

		if toSlot.StackCount > 1:
			toSlot.stack.text = str(toSlot.StackCount)

		fromSlot.StackCount -= 1

	# Different item -> don't do anything
	else:
		return

	# Update source slot
	if fromSlot.StackCount <= 0:
		fromSlot.FillSlot(null, false)
	else:
		if fromSlot.StackCount > 1:
			fromSlot.stack.text = str(fromSlot.StackCount)
		else:
			fromSlot.stack.text = ""

func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	return typeof(data) == TYPE_DICTIONARY and data["Type"] == "Item"

func _drop_data(_at_position: Vector2, data: Variant) -> void:
	var slot = InventorySlots[data["ID"]]

	if slot.SlotData == null:
		return

	if EquippedSlot == data["ID"]:
		EquippedSlot = -1

	var amount_to_drop := 1

	if Input.is_key_pressed(KEY_SHIFT):
		amount_to_drop = slot.StackCount

	for i in range(amount_to_drop):
		var newItem = slot.SlotData.ItemModelPrefab.instantiate() as Node3D

		PlayerBody.get_parent().add_child(newItem)
		newItem.global_position = GetWorldMousePosition()

	slot.StackCount -= amount_to_drop

	if slot.StackCount <= 0:
		slot.FillSlot(null, false)
	else:
		if slot.StackCount > 1:
			slot.stack.text = str(slot.StackCount)
		else:
			slot.stack.text = ""

func GetEquippedItem() -> ItemData:
	if EquippedSlot == -1:
		return null

	return InventorySlots[EquippedSlot].SlotData

func GetWorldMousePosition() -> Vector3:
	var mousePos = get_viewport().get_mouse_position()
	var cam = get_viewport().get_camera_3d()
	var ray_start = cam.project_ray_origin(mousePos)
	var ray_end = ray_start + cam.project_ray_normal(mousePos) * cam.global_position.distance_to(PlayerBody.global_position) * 2.0
	var world3d : World3D = PlayerBody.get_world_3d()
	var space_state = world3d.direct_space_state
	
	var query = PhysicsRayQueryParameters3D.create(ray_start, ray_end, CollisionMask)
	
	var results = space_state.intersect_ray(query)
	if (results):
		return results["position"] as Vector3 + Vector3(0.0, 0.5, 0.0)
	else:
		return ray_start.lerp(ray_end, 0.5) + Vector3(0.0, 0.5, 0.0)
	

func SaveInventory(save: PlayerSave) -> void:
	save.InventoryItems.clear()
	save.InventoryStacks.clear()

	for slot in InventorySlots:
		if slot.SlotFilled and slot.SlotData != null:
			save.InventoryItems.append(slot.SlotData.resource_path)
			save.InventoryStacks.append(slot.StackCount)
		else:
			save.InventoryItems.append("")
			save.InventoryStacks.append(0)

	save.EquippedSlot = EquippedSlot

func LoadInventory(save: PlayerSave) -> void:

	if save.InventoryItems.size() == 0:
		return

	for i in range(InventorySlots.size()):

		if i >= save.InventoryItems.size():
			break

		var path = save.InventoryItems[i]
		var count = save.InventoryStacks[i]

		if path == "" or count <= 0:
			InventorySlots[i].FillSlot(null, false)
			continue

		var item: ItemData = load(path)
		InventorySlots[i].FillSlot(item, false, count)
