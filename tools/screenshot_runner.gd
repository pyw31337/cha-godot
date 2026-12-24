extends SceneTree
## 검수용 스크린샷 러너 (앱 export 제외 — export_presets exclude_filter "tools/*").
## 사용: godot --path . --script res://tools/screenshot_runner.gd -- <scene.tscn> <out.png> [delay_seconds]
## 씬을 루트에 올리고 delay_seconds 뒤(기본 1.2초) 뷰포트를 PNG 로 저장한 다음 종료한다.

var _out_path: String = ""
var _inst: Node = null
var _captured: bool = false


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 2:
		push_error("usage: -- <scene> <out.png> [delay_seconds]")
		quit(2)
		return
	var scene_path := args[0]
	_out_path = args[1]
	var delay := 1.2
	if args.size() >= 3:
		delay = float(args[2])
	var ps = load(scene_path)
	if ps == null or not (ps is PackedScene):
		push_error("cannot load scene: %s" % scene_path)
		quit(3)
		return
	_inst = (ps as PackedScene).instantiate()
	root.add_child(_inst)
	var timer := create_timer(delay)
	timer.timeout.connect(_capture)


func _capture() -> void:
	if _captured:
		return
	_captured = true
	await RenderingServer.frame_post_draw
	var tex := root.get_texture()
	if tex == null:
		push_error("no root viewport texture")
		quit(4)
		return
	var img := tex.get_image()
	var err := img.save_png(_out_path)
	print("SHOT %s err=%d size=%dx%d" % [_out_path, err, img.get_width(), img.get_height()])
	quit(0)
