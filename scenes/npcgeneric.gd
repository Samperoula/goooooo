extends Interactable

@export var character_name: String = "NPC"
@export var dialogue_id: StringName = &"fraile_taller"


func interact(actor: Node) -> void:
	if can_interact(actor):
		Dialogos.solicitar(dialogue_id, self)
