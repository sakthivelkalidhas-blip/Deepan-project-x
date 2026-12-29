extends Reference
class_name WorldLabel

# Billboard text that works with Godot 3.6.3. Label3D in this build has no
# font_size property, so size comes from a DynamicFont resource.


static func create(text: String, font_size: int, color: Color, outline_color: Color, pixel_size: float, outline_size: int = 6, no_depth_test: bool = true, wrap_width: float = 0.0) -> Label3D:
	var label := Label3D.new()
	var font := DynamicFont.new()
	font.size = font_size
	font.outline_size = outline_size
	font.outline_color = outline_color
	label.font = font
	label.text = text
	label.pixel_size = pixel_size
	label.billboard = SpatialMaterial.BILLBOARD_ENABLED
	label.no_depth_test = no_depth_test
	label.shaded = false
	label.double_sided = true
	label.modulate = color
	label.outline_modulate = outline_color
	if wrap_width > 0.0:
		label.autowrap = true
		label.width = wrap_width
	return label


static func set_font_size(label: Label3D, font_size: int, outline_size: int = 6) -> void:
	if label == null:
		return
	var font := label.font as DynamicFont
	if font == null:
		font = DynamicFont.new()
		label.font = font
	font.size = font_size
	if outline_size >= 0:
		font.outline_size = outline_size
