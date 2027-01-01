extends SceneTree

const SCENES := [
	"res://hub.tscn",
	"res://goliath.tscn",
	"res://arena.tscn",
	"res://lane_battler.tscn",
	"res://campaign.tscn",
	"res://boarding_defense.tscn",
	"res://mission_board.tscn",
	"res://manufacturer_market.tscn",
	"res://move_lab.tscn",
	"res://robot_customizer.tscn",
	"res://course_builder.tscn"
]

func _initialize() -> void:
	call_deferred("_run_scene_smoke")

func _run_scene_smoke() -> void:
	for scene_path in SCENES:
		var packed := load(scene_path) as PackedScene
		if packed == null:
			push_error("SCENE_SMOKE_FAIL // Could not load " + scene_path)
			quit(1)
			return
		var instance := packed.instantiate()
		if instance == null:
			push_error("SCENE_SMOKE_FAIL // Could not instantiate " + scene_path)
			quit(1)
			return
		get_root().add_child(instance)
		await process_frame
		instance.queue_free()
		await process_frame
		print("SCENE_SMOKE_PASS // " + scene_path)
	print("MECH_JOCKEYS_SCENE_SMOKE_PASS")
	quit(0)
