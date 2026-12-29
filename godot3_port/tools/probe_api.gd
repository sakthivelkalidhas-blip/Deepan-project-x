extends SceneTree

func _init() -> void:
	print("START")
	var props := []
	for p in ClassDB.class_get_property_list("Label3D", true):
		props.append(str(p["name"]))
	print("L3D_PROPS ", PoolStringArray(props).join(","))
	var names := []
	for m in ClassDB.class_get_method_list("Label3D", true):
		names.append(m["name"])
	print("L3D_METHODS ", PoolStringArray(names).join(","))
	var tp := []
	for p in ClassDB.class_get_method_list("Tween", true):
		tp.append(p["name"])
	print("TWEEN_METHODS ", PoolStringArray(tp).join(","))
	quit()
