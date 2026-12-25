extends Node
## 앱 루트 — 타이틀 ↔ 주행 화면 전환.

var current: Node = null


func _ready() -> void:
	_apply_orientation_scale()
	get_viewport().size_changed.connect(_apply_orientation_scale)
	goto_title()


func _apply_orientation_scale() -> void:
	## 세로(접힌 폴드2·일반 폰)에서는 논리 폭 720 으로 UI 를 키우고, 가로는 1280×720 기준 유지.
	if get_viewport() is SubViewport:
		return
	var win: Window = get_window()
	if win == null:
		return
	var sz: Vector2i = win.size
	if sz.y > sz.x * 1.15:
		win.content_scale_size = Vector2i(720, 1280)
	else:
		win.content_scale_size = Vector2i(1280, 720)


func _swap(node: Node) -> void:
	if current != null and is_instance_valid(current):
		current.queue_free()
	current = node
	add_child(node)


func goto_title() -> void:
	var t := TitleScreen.new()
	t.name = "TitleScreen"
	t.start_race.connect(goto_race)
	_swap(t)
	if AudioBusManager.has_method("set_paused"):
		AudioBusManager.set_paused(false)


func goto_race() -> void:
	var r := RaceScreen.new()
	r.name = "RaceScreen"
	r.exit_to_title.connect(goto_title)
	_swap(r)
