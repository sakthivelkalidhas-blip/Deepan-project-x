extends Node

signal cutscene_finished

var cam : Camera3D
var audio : AudioStreamPlayer3D
var ui : CanvasLayer
var title : RichTextLabel
var credits : RichTextLabel

func _ready() -> void:
    cam = $Camera3D
    audio = AudioStreamPlayer3D.new()
    audio.name = "AmbientCity"
    audio.stream = preload("res://audio/city_ambience.ogg")
    add_child(audio)
    audio.stop()
    ui = CanvasLayer.new()
    ui.name = "UIOverlay"
    add_child(ui)
    title = RichTextLabel.new()
    title.text = "[center]Deepan Gaming Industries presents...[/center]"
    title.align = RichTextLabel.ALIGN_CENTER
    title.valign = RichTextLabel.ALIGN_MIDDLE
    ui.add_child(title)
    credits = RichTextLabel.new()
    credits.text = "[center]© 2026 Deepan Studios[/center]"
    credits.align = RichTextLabel.ALIGN_CENTER
    credits.valign = RichTextLabel.ALIGN_MIDDLE
    ui.add_child(credits)
    ui.visible = false
    title.modulate = Color(1,1,1,0)
    credits.modulate = Color(1,1,1,0)
    _setup_env()

func _setup_env() -> void:
    var env = Environment.new()
    env.background_sky = Color(0.9,0.5,0.2)
    env.ambient_light = Color(0.9,0.6,0.4)
    env.fog_enabled = true
    env.fog_color = Color(0.2,0.1,0)
    env.fog_depth = 5.0
    cam.environment = env
    cam.settings.dof_enabled = true
    cam.settings.dof_focus_distance = 15.0
    cam.settings.dof_aperture = 4.0

func start_cutscene() -> void:
    ui.visible = true
    var t = create_tween()
    t.tween_property(title, "modulate:a", 1.0, 1.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
    t.tween_property(credits, "modulate:a", 1.0, 2.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
    var end_pos = Vector3(0,12,-25)
    var end_rot = Vector3(0,0,0)
    t.tween_property(cam, "global_position", end_pos, 4.0).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
    t.tween_property(cam, "rotation", end_rot, 4.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
    t.tween_callback(_on_cam_done)

func _on_cam_done() -> void:
    var t = create_tween()
    t.tween_property(title, "modulate:a", 0.0, 1.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
    t.tween_property(credits, "modulate:a", 0.0, 1.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
    t.tween_callback(_finish)

func _finish() -> void:
    audio.stop()
    ui.visible = false
    cam.global_position = Vector3(0,5,0)
    cam.rotation = Vector3.ZERO
    var gm = get_node("/root/core/GameManager")
    gm.set_cash(0)
    gm.set_active_job("")
    emit_signal("cutscene_finished")