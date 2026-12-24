class_name InputSetup
extends RefCounted
## 키보드·게임패드 입력 액션을 런타임에 등록한다.
## (project.godot 에 Object(...) 직렬화를 넣지 않아 버전 차이로 깨지지 않게 한다.)
## 터치 조작은 HUD 버튼이 VehicleController 메서드를 직접 호출한다.


const KEY_BINDINGS := {
	"steer_left": [KEY_LEFT, KEY_A],
	"steer_right": [KEY_RIGHT, KEY_D],
	"jump": [KEY_UP, KEY_W, KEY_SPACE],
	"turbo": [KEY_DOWN, KEY_S, KEY_SHIFT],
	"pause": [KEY_ESCAPE, KEY_P],
}

const PAD_BUTTONS := {
	"steer_left": [JOY_BUTTON_DPAD_LEFT],
	"steer_right": [JOY_BUTTON_DPAD_RIGHT],
	"jump": [JOY_BUTTON_A],
	"turbo": [JOY_BUTTON_B],
	"pause": [JOY_BUTTON_START],
}


static func ensure_actions() -> void:
	for action in KEY_BINDINGS.keys():
		if not InputMap.has_action(action):
			InputMap.add_action(action, 0.3)
		if not InputMap.action_get_events(action).is_empty():
			continue
		for keycode in KEY_BINDINGS[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = keycode
			InputMap.action_add_event(action, ev)
		for button in PAD_BUTTONS[action]:
			var jb := InputEventJoypadButton.new()
			jb.button_index = button
			InputMap.action_add_event(action, jb)
