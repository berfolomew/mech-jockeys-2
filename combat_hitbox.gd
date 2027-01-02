extends RefCounted

# Shared equipment-aware interpretation of authored move geometry. All combat
# modes consume this profile so an equipped limb assembly has one consistent
# effect on strike reach, footprint and authored offset.
static func profile(move: Dictionary, equipment: Dictionary) -> Dictionary:
	var hitbox: Dictionary = move.get("hitbox", {})
	var strike_part := str(move.get("strike_part", "ARM"))
	var arm_reach := _bounded_stat(equipment, "arm_reach", 1.0, 0.9, 1.16)
	var arm_width := _bounded_stat(equipment, "arm_width", 1.0, 0.9, 1.18)
	var leg_stride := _bounded_stat(equipment, "leg_stride", 1.0, 0.85, 1.2)
	var leg_stance := _bounded_stat(equipment, "leg_stance", 1.0, 0.85, 1.3)
	var reach_scale := arm_reach if strike_part == "ARM" else leg_stride
	var width_scale := arm_width if strike_part == "ARM" else leg_stride
	var height_scale := arm_width if strike_part == "ARM" else leg_stance
	var base_reach := maxf(1.0, _finite_number(move.get("reach", 80.0), 80.0))
	var base_width := maxf(1.0, _finite_number(hitbox.get("width", base_reach * 1.2), base_reach * 1.2))
	var base_height := maxf(1.0, _finite_number(hitbox.get("height", 72.0), 72.0))
	var authored_offset: Vector2 = hitbox.get("offset", Vector2(base_reach * 0.55, -8.0))
	return {
		"strike_part":strike_part,
		"reach":base_reach * reach_scale,
		"reach_scale":reach_scale,
		"width":base_width * width_scale,
		"height":base_height * height_scale,
		"offset":Vector2(authored_offset.x * reach_scale, authored_offset.y * height_scale)
	}

static func _bounded_stat(equipment: Dictionary, key: String, fallback: float, minimum: float, maximum: float) -> float:
	var value: Variant = equipment.get(key, fallback)
	if typeof(value) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(float(value)):
		return fallback
	return clampf(float(value), minimum, maximum)

static func _finite_number(value: Variant, fallback: float) -> float:
	if typeof(value) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(float(value)):
		return fallback
	return float(value)
