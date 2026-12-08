class_name AttachmentSpec
extends Resource

## Modular weapon attachment specification (suppressor, muzzle brake, bipod, cheek riser).

enum AttachmentSlot {
	MUZZLE = 0,
	UNDERBARREL = 1,
	STOCK = 2,
	OPTIC = 3,
}

@export var id: String = ""
@export var display_name: String = ""
@export var slot: AttachmentSlot = AttachmentSlot.MUZZLE
@export var recoil_scale: float = 1.0
@export var noise_scale: float = 1.0
@export var extra_length_m: float = 0.0
@export var sway_scale: float = 1.0
