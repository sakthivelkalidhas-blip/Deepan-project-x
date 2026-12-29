extends Node

# Procedural texture library (autoload). It fixes the materials of imported
# GLB buildings and characters for Godot 3.6.3 and adds generated textures:
#   - Cloth weave for shirts, pants, vests and bags.
#   - Skin and hair detail.
# Imported models load with linear albedo texture flags and metallic = 1, so
# they looked flat and white. These helpers set the sRGB flag, correct the
# PBR values and multiply a procedural detail texture into the albedo color.

const SKIN_MATERIALS := ["Skin", "Face"]
const HAIR_MATERIALS := ["Hair"]
const CLOTH_MATERIALS := [
	"Shirt", "Pants", "Vest", "Clothes", "DarkClothes", "Belt", "Hat",
	"Details", "Main", "Red", "Grey", "Black", "Brown", "Beige", "Gold",
	"Band", "Far", "Suit", "Dress", "Apron", "Robe"
]

var _cloth_textures: Dictionary = {}
var _skin_texture: ImageTexture
var _hair_texture: ImageTexture
var _fix_count: int = 0


func get_fix_count() -> int:
	return _fix_count


func _hash01(x: int, y: int, seed_value: int) -> float:
	var value: int = (x * 374761393 + y * 668265263 + seed_value * 1442695041) & 0x7fffffff
	value = (value ^ (value >> 13)) * 1274126177
	value = (value ^ (value >> 16)) & 0x7fffffff
	return float(value % 10000) / 10000.0


# --- Procedural detail textures --------------------------------------------

func _get_cloth_texture(material_name: String) -> ImageTexture:
	var variant: int = material_name.hash() & 3
	if _cloth_textures.has(variant):
		return _cloth_textures[variant]
	var image := Image.new()
	image.create(64, 64, false, Image.FORMAT_RGB8)
	image.lock()
	var seed_value := 101 + variant * 53
	var base := Color(1.0, 1.0, 1.0)
	if variant == 1:
		base = Color(0.96, 0.97, 1.0)
	elif variant == 2:
		base = Color(1.0, 0.97, 0.93)
	elif variant == 3:
		base = Color(0.95, 0.96, 0.95)
	for y in range(64):
		for x in range(64):
			var weave := 0.86
			if (x + y) % 2 == 0:
				weave += 0.08
			if x % 4 == 0 or y % 4 == 0:
				weave -= 0.07
			# Stitch seams and pocket edges.
			if x % 32 == 0 or y % 32 == 0:
				weave -= 0.12
			weave += (_hash01(x, y, seed_value) - 0.5) * 0.08
			image.set_pixel(x, y, Color(base.r * weave, base.g * weave, base.b * weave))
	# Small button dots on two columns.
	for button_y in [12, 34, 54]:
		for dot_y in range(2):
			for dot_x in range(2):
				image.set_pixel(30 + dot_x, button_y + dot_y, Color(0.55, 0.52, 0.48))
	image.unlock()
	var texture := ImageTexture.new()
	texture.create_from_image(image)
	_cloth_textures[variant] = texture
	return texture


func _get_skin_texture() -> ImageTexture:
	if _skin_texture != null:
		return _skin_texture
	var image := Image.new()
	image.create(48, 48, false, Image.FORMAT_RGB8)
	image.lock()
	for y in range(48):
		for x in range(48):
			var shade := 0.94 + (_hash01(x, y, 211) - 0.5) * 0.08
			shade -= 0.04 * (1.0 - cos((x - 24.0) / 24.0 * PI) * 0.5)
			image.set_pixel(x, y, Color(shade, shade * 0.985, shade * 0.965))
	image.unlock()
	_skin_texture = ImageTexture.new()
	_skin_texture.create_from_image(image)
	return _skin_texture


func _get_hair_texture() -> ImageTexture:
	if _hair_texture != null:
		return _hair_texture
	var image := Image.new()
	image.create(48, 48, false, Image.FORMAT_RGB8)
	image.lock()
	for y in range(48):
		for x in range(48):
			var strand := 0.72 + _hash01(x, y / 3, 313) * 0.30
			if x % 3 == 0:
				strand -= 0.10
			image.set_pixel(x, y, Color(strand, strand, strand))
	image.unlock()
	_hair_texture = ImageTexture.new()
	_hair_texture.create_from_image(image)
	return _hair_texture


func _skin_tone_for(node: Node) -> Color:
	var tones := [
		Color(0.87, 0.68, 0.54),
		Color(0.80, 0.60, 0.46),
		Color(0.92, 0.75, 0.62),
		Color(0.62, 0.44, 0.32),
		Color(0.74, 0.55, 0.42),
		Color(0.96, 0.80, 0.68)
	]
	var pick: int = int(abs(float(str(node.get_path()).hash()))) % tones.size()
	return tones[pick] as Color


# --- Material fixes ---------------------------------------------------------

func _fix_textured_material(material: SpatialMaterial) -> void:
	if material.flags_transparent:
		return
	# The imported albedo PNGs store sRGB values. Force the shader to convert
	# them to linear so the colors stay correct under the scene lights.
	material.flags_albedo_tex_force_srgb = true
	if material.metallic > 0.6:
		material.metallic = 0.0
	if material.roughness <= 0.0:
		material.roughness = 0.85
	# Soft self-illumination from the albedo texture keeps the shaded street
	# walls readable instead of black. It is much cheaper than extra lights.
	material.emission_enabled = true
	material.emission = Color(0.86, 0.90, 0.96)
	material.emission_texture = material.albedo_texture
	material.emission_energy = 0.34
	material.emission_operator = SpatialMaterial.EMISSION_OP_MULTIPLY


func apply_building_materials(root: Node) -> void:
	var stack: Array = [root]
	while not stack.empty():
		var node: Node = stack.pop_back()
		for child in node.get_children():
			stack.append(child)
		if not (node is MeshInstance):
			continue
		var mesh_instance := node as MeshInstance
		if mesh_instance.mesh == null:
			continue
		for surface in range(mesh_instance.mesh.get_surface_count()):
			var material = mesh_instance.mesh.surface_get_material(surface)
			if not (material is SpatialMaterial):
				continue
			var spatial := material as SpatialMaterial
			if spatial.has_meta("city_material_fix"):
				continue
			spatial.set_meta("city_material_fix", true)
			_fix_count += 1
			var material_name := str(spatial.resource_name)
			if material_name.findn("glass") >= 0:
				# Glass uses alpha blending without a texture.
				spatial.albedo_color = Color(0.10, 0.16, 0.22, 0.55)
				spatial.albedo_texture = null
				spatial.flags_transparent = true
				spatial.metallic = 0.25
				spatial.roughness = 0.08
				continue
			if spatial.albedo_texture != null:
				_fix_textured_material(spatial)
			material = null
			# Bricks, concrete and trim are matte. The imported metallic = 1
			# made every wall dark and mirror-like.
			spatial.metallic = 0.0
			spatial.metallic_specular = 0.32
			spatial.roughness = 0.88 if material_name.findn("interior") < 0 else 0.95


func apply_character_materials(root: Node) -> void:
	var stack: Array = [root]
	while not stack.empty():
		var node: Node = stack.pop_back()
		for child in node.get_children():
			stack.append(child)
		if not (node is MeshInstance):
			continue
		var mesh_instance := node as MeshInstance
		if mesh_instance.mesh == null:
			continue
		for surface in range(mesh_instance.mesh.get_surface_count()):
			var material = mesh_instance.mesh.surface_get_material(surface)
			if not (material is SpatialMaterial):
				continue
			var spatial := material as SpatialMaterial
			if spatial.has_meta("city_material_fix"):
				continue
			spatial.set_meta("city_material_fix", true)
			_fix_count += 1
			var material_name := str(spatial.resource_name)
			spatial.metallic = 0.0
			spatial.emission_enabled = false
			if spatial.flags_transparent:
				spatial.roughness = 0.35
				continue
			if spatial.albedo_texture != null:
				spatial.flags_albedo_tex_force_srgb = true
				if SKIN_MATERIALS.has(material_name) and spatial.albedo_color.r + spatial.albedo_color.g + spatial.albedo_color.b < 0.3:
					spatial.albedo_color = _skin_tone_for(mesh_instance)
				if spatial.roughness <= 0.0:
					spatial.roughness = 0.8
				continue
			if SKIN_MATERIALS.has(material_name):
				var skin := spatial.albedo_color
				if skin.r + skin.g + skin.b < 0.3:
					skin = _skin_tone_for(mesh_instance)
				spatial.albedo_color = skin
				spatial.albedo_texture = _get_skin_texture()
				spatial.flags_albedo_tex_force_srgb = true
				spatial.roughness = 0.74
				spatial.metallic_specular = 0.3
			elif HAIR_MATERIALS.has(material_name):
				if spatial.albedo_color.r + spatial.albedo_color.g + spatial.albedo_color.b < 0.15:
					spatial.albedo_color = Color(0.22, 0.16, 0.11)
				spatial.albedo_texture = _get_hair_texture()
				spatial.flags_albedo_tex_force_srgb = true
				spatial.roughness = 0.55
				spatial.metallic_specular = 0.4
			elif CLOTH_MATERIALS.has(material_name):
				if spatial.albedo_color.a < 0.05:
					spatial.albedo_color = Color(0.42, 0.42, 0.46)
				spatial.albedo_texture = _get_cloth_texture(material_name)
				spatial.flags_albedo_tex_force_srgb = true
				spatial.roughness = 0.9
				spatial.metallic_specular = 0.25
			else:
				spatial.albedo_texture = _get_cloth_texture("Generic")
				spatial.flags_albedo_tex_force_srgb = true
				spatial.roughness = 0.8
