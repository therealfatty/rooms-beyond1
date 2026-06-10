extends Node2D

@onready var name_input: LineEdit = $Panel/NameInput

@onready var slot_button_1: Button = $Panel/Slot1Button
@onready var slot_button_2: Button = $Panel/Slot2Button
@onready var slot_button_3: Button = $Panel/Slot3Button

@onready var bin_1: Button = $Panel/BIN1
@onready var bin_2: Button = $Panel/BIN2
@onready var bin_3: Button = $Panel/BIN3


var selected_slot := -1

func CreatePlayer(slot:int):

	var save = PlayerSave.new()

	save.PlayerName = name_input.text

	for i in range(20): # inventory size
		save.InventoryItems.append("")
		save.InventoryStacks.append(0)

	ResourceSaver.save(
		save,
		"user://player%d.tres" % slot
	)

	UpdateSlots()

func UpdateSlots():

	for i in range(1, 4):

		var path = "user://player%d.tres" % i

		if ResourceLoader.exists(path):

			var save = load(path) as PlayerSave

			get_node("Panel/Slot%dButton" % i).text = save.PlayerName

		else:

			get_node("Panel/Slot%dButton" % i).text = "Empty Slot"

func _ready():

	for child in $Panel.get_children():
		print(child.name)

	UpdateSlots()
	

func _on_create_button_pressed():

	if name_input.text.strip_edges() == "":
		return

	if !ResourceLoader.exists("user://player1.tres"):
		CreatePlayer(1)

	elif !ResourceLoader.exists("user://player2.tres"):
		CreatePlayer(2)

	elif !ResourceLoader.exists("user://player3.tres"):
		CreatePlayer(3)

	else:
		print("All slots full")

func _on_slot_button_1_pressed():
	selected_slot = 1
	UpdateSelection()

func _on_slot_button_2_pressed():
	selected_slot = 2
	UpdateSelection()

func _on_slot_button_3_pressed():
	selected_slot = 3
	UpdateSelection()

func UpdateSelection():

	slot_button_1.modulate = Color.WHITE
	slot_button_2.modulate = Color.WHITE
	slot_button_3.modulate = Color.WHITE

	if selected_slot == -1:
		return

	match selected_slot:
		1:
			slot_button_1.modulate = Color.GREEN
		2:
			slot_button_2.modulate = Color.GREEN
		3:
			slot_button_3.modulate = Color.GREEN

func _on_bin_1_pressed():
	DeletePlayer(1)

func _on_bin_2_pressed():
	DeletePlayer(2)

func _on_bin_3_pressed():
	DeletePlayer(3)

func DeletePlayer(slot:int):

	var path = "user://player%d.tres" % slot

	if ResourceLoader.exists(path):
		DirAccess.remove_absolute(path)

		print("Deleted player slot ", slot)

		if selected_slot == slot:
			selected_slot = -1

		UpdateSlots()
		UpdateSelection()

func _on_start_button_pressed():

	print("START BUTTON PRESSED")

	if selected_slot == -1:
		print("No player selected")
		return

	GameData.CurrentPlayerSlot = selected_slot

	print("Loading scene...")

	get_tree().change_scene_to_file(
		"res://Scenes/Levels/level0/level_0_treshhold.tscn"
	)
