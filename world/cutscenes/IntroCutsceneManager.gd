extends Node

signal cutscene_complete

var tween: Tween
var camera: Camera3D
var sun_light: DirectionalLight3D
var city_ambience: AudioStreamPlayer3D
var title_label: Label
var credit_label: Label

func _ready() -> void:
    # Create Tween node
    tween = Tween.new()
    add_child(tween)

    # Ensure nodes exist, create if missing
    if not has_node("CinematicCamera"):
        camera = Camera3D.new()
        camera.name = "CinematicCamera"
        camera.position = Vector3(0, 10, 0)  # starting high above city
        camera.look_at(Vector3(0, 0, 0), Vector3.UP)
        add_child(camera)
    else:
        camera = $CinematicCamera

    if not has_node("SunLight"):
        sun_light = DirectionalLight3D.new()
        sun_light.name = "SunLight"
        sun_light.energy = 0.5
        sun_light.color = Color(1.0, 0.6, 0.2)  # golden‑hour hue
        add_child(sun_light)
    else:
        sun_light = $SunLight

    if not has_node("CityAmbience"):
        city_ambience = AudioStreamPlayer3D.new()
        city_ambience.name = "CityAmbience"
        # Placeholder audio file – replace with actual asset later
        city_ambience.stream = preload("res://audio/city_ambience.ogg")
        add_child(city_ambience)
    else:
        city_ambience = $CityAmbience

    if not has_node("TitleLabel"):
        title_label = Label.new()
        title_label.name = "TitleLabel"
        title_label.text = "Deepan Gaming Industries presents..."
        title_label.anchor_left = 0.5
        title_label.anchor_top = 0.3
        title_label.anchor_right = 0.5
        title_label.anchor_bottom = 0.5
        title_label.align = Label.ALIGN_CENTER
        title_label.valign = Label.VALIGN_MIDDLE
        title_label.add_theme_font_override("font", preload("res://assets/fonts/Inter-Regular.ttf"))  # optional
        title_label.modulate = Color(1, 1, 1, 0)  # start invisible
        add_child(title_label)
    else:
        title_label = $TitleLabel

    if not has_node("CreditLabel"):
        credit_label = Label.new()
        credit_label.name = "CreditLabel"
        credit_label.text = "© 2026 Deepan Gaming Industries. All Rights Reserved."
        credit_label.anchor_left = 0.5
        credit_label.anchor_top = 0.6
        credit_label.anchor_right = 0.5
        credit_label.anchor_bottom = 0.6
        credit_label.align = Label.ALIGN_CENTER
        credit_label.valign = Label.VALIGN_MIDDLE
        credit_label.add_theme_font_override("font", preload("res://assets/fonts/Inter-Regular.ttf"))
        credit_label.modulate = Color(1, 1, 1, 0)  # start invisible
        add_child(credit_label)
    else:
        credit_label = $CreditLabel

    # Start the cutscene after the node tree is ready
    _play_cutscene()


func _play_cutscene() -> void:
    # 1. Fade‑in city ambience (volume from -80 dB to -5 dB)
    city_ambience.volume_db = -80
    tween.tween_property(city_ambience, "volume_db", -5, 3.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

    # 2. Ensure golden‑hour lighting
    sun_light.color = Color(1.0, 0.6, 0.2)
    sun_light.energy = 0.8

    # 3. Camera movement across skyline
    var start_pos = camera.global_transform.origin
    var target_pos = Vector3(0, 5, -12)  # move forward and slightly down for dramatic view
    tween.tween_property(camera, "global_transform.origin", target_pos, 5.0).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)

    # 4. Show title card (fade in)
    title_label.modulate = Color(1, 1, 1, 0)
    tween.tween_property(title_label, "modulate:a", 1.0, 1.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
    tween.tween_property(title_label, "modulate:a", 1.0, 2.0).set_delay(1.5)  # hold for 2 s
    tween.tween_property(title_label, "modulate:a", 0.0, 1.5)       # fade out

    # 5. Show credits (fade in after title)
    credit_label.modulate = Color(1, 1, 1, 0)
    tween.tween_property(credit_label, "modulate:a", 1.0, 1.5).set_delay(3.5)  # after title fade‑out
    tween.tween_property(credit_label, "modulate:a", 0.0, 2.0).set_delay(5.0)   # hold 2 s then fade

    # 6. When tween finishes, emit signal to transition to gameplay
    tween.finished.connect(_on_cutscene_finished)


func _on_cutscene_finished() -> void:
    emit_signal("cutscene_complete")