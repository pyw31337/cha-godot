class_name Overlays
extends RefCounted
## 설정 오버레이 · 리더보드 오버레이 (타이틀/레이스 공용). 세이프에어리어 + 스크롤 대응.

static var _settings_open: Control = null


static func _full_shade() -> Control:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.anchor_right = 1.0
	root.anchor_bottom = 1.0
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.04, 0.10, 0.62)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.anchor_right = 1.0
	dim.anchor_bottom = 1.0
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(dim)
	return root


static func _centered_panel(root: Control, min_w: float = 560.0, min_h: float = 0.0) -> VBoxContainer:
	var mc := MarginContainer.new()
	mc.set_anchors_preset(Control.PRESET_FULL_RECT)
	mc.anchor_right = 1.0
	mc.anchor_bottom = 1.0
	root.add_child(mc)
	mc.add_theme_constant_override("margin_left", 26)
	mc.add_theme_constant_override("margin_right", 26)
	mc.add_theme_constant_override("margin_top", 26)
	mc.add_theme_constant_override("margin_bottom", 26)
	var center := CenterContainer.new()
	mc.add_child(center)
	var panel := UiKit.panel(Color(0.075, 0.10, 0.23, 0.94), UiKit.INK, 5, 34, 12)
	panel.custom_minimum_size = Vector2(min_w, min_h)
	center.add_child(panel)
	var inner_margin := MarginContainer.new()
	inner_margin.add_theme_constant_override("margin_left", 22)
	inner_margin.add_theme_constant_override("margin_right", 22)
	inner_margin.add_theme_constant_override("margin_top", 22)
	inner_margin.add_theme_constant_override("margin_bottom", 22)
	panel.add_child(inner_margin)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 16)
	inner_margin.add_child(vb)
	return vb


# ---------------------------------------------------------------- 설정

static func build_settings(on_close: Callable) -> Control:
	var root := _full_shade()
	var vb: VBoxContainer = _centered_panel(root, 540.0)
	var title := UiKit.label("설정", 52, UiKit.WHITE, 10, UiKit.INK, "title")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(title)

	var rows := [["master", "마스터 볼륨", "🔊"], ["bgm", "배경음악 (BGM)", "🎵"], ["sfx", "효과음 (SFX)", "💥"], ["voice", "보이스", "🗣"]]
	for row in rows:
		var key: String = String(row[0])
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 14)
		var nm := UiKit.label("%s %s" % [String(row[2]), String(row[1])], 24, UiKit.CREAM)
		nm.custom_minimum_size = Vector2(196, 40)
		nm.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(nm)
		var sl: HSlider = UiKit.slider(float(SettingsStore.get_value(key, 0.8)))
		sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(sl)
		var vl := UiKit.label("%d%%" % int(round(float(SettingsStore.get_value(key, 0.8)) * 100.0)), 24, UiKit.YELLOW)
		vl.custom_minimum_size = Vector2(64, 40)
		vl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		vl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(vl)
		sl.value_changed.connect(func(v: float) -> void:
			SettingsStore.set_value(key, v)
			vl.text = "%d%%" % int(round(v * 100.0))
			AudioBusManager.apply_volumes()
			if key == "sfx":
				AudioBusManager.play_sfx("click")
		)
		vb.add_child(line)

	# 화면 흔들림 토글
	var shake_line := HBoxContainer.new()
	shake_line.add_theme_constant_override("separation", 14)
	var sl_lbl := UiKit.label("🎬 화면 흔들림", 24, UiKit.CREAM)
	sl_lbl.custom_minimum_size = Vector2(196, 40)
	shake_line.add_child(sl_lbl)
	var shake_btn := UiKit.button("켜짐" if float(SettingsStore.get_value("shake", 1.0)) > 0.5 else "꺼짐", UiKit.MINT, UiKit.INK, 28, Vector2(150, 56))
	shake_btn.pressed.connect(func() -> void:
		var on: bool = float(SettingsStore.get_value("shake", 1.0)) <= 0.5
		SettingsStore.set_value("shake", 1.0 if on else 0.0)
		shake_btn.text = "켜짐" if on else "꺼짐"
		AudioBusManager.play_sfx("click")
	)
	shake_line.add_child(shake_btn)
	vb.add_child(shake_line)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 4)
	vb.add_child(spacer)

	var close_btn := UiKit.button("닫기", UiKit.YELLOW, UiKit.INK, 36, Vector2(300, 80))
	close_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close_btn.pressed.connect(func() -> void:
		AudioBusManager.play_sfx("click")
		root.queue_free()
		on_close.call()
	)
	vb.add_child(close_btn)
	return root


# ---------------------------------------------------------------- 리더보드

static func build_leaderboard(client: LeaderboardClient, on_close: Callable) -> Control:
	var root := _full_shade()
	var vb: VBoxContainer = _centered_panel(root, 580.0)
	var title := UiKit.label("🏆 명예의 전당", 46, UiKit.YELLOW, 10, UiKit.INK, "title")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(title)
	var status := UiKit.label("불러오는 중...", 24, UiKit.CREAM)
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(status)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(470, 330)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 6)
	scroll.add_child(list)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 16)
	vb.add_child(btn_row)
	var refresh_btn := UiKit.button("새로고침", UiKit.SKY, UiKit.WHITE, 30, Vector2(220, 68))
	btn_row.add_child(refresh_btn)
	var close_btn := UiKit.button("닫기", UiKit.YELLOW, UiKit.INK, 30, Vector2(220, 68))
	btn_row.add_child(close_btn)
	close_btn.pressed.connect(func() -> void:
		AudioBusManager.play_sfx("click")
		root.queue_free()
		on_close.call()
	)

	var fill := func(result: Dictionary) -> void:
		if not is_instance_valid(list):
			return
		for c in list.get_children():
			c.queue_free()
		var entries: Array = result.get("entries", [])
		var remote_ok: bool = bool(result.get("remote_ok", false))
		status.text = "전 세계 공유 기록" if remote_ok else "오프라인 — 이 기기 기록으로 표시"
		status.add_theme_color_override("font_color", UiKit.MINT if remote_ok else UiKit.CREAM)
		if entries.is_empty():
			var empty := UiKit.label("아직 기록이 없어요 — 첫 주자가 되어 보세요!", 26, UiKit.CREAM)
			empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			list.add_child(empty)
			return
		for i in entries.size():
			var e: Dictionary = entries[i]
			var row_panel := PanelContainer.new()
			var medal_col := Color(1.0, 0.82, 0.2) if i == 0 else (Color(0.80, 0.84, 0.92) if i == 1 else (Color(0.90, 0.60, 0.36) if i == 2 else Color(0.13, 0.18, 0.36, 0.9)))
			var sb := UiKit.stylebox(medal_col, UiKit.INK, 3, 16, 0)
			sb.content_margin_top = 6
			sb.content_margin_bottom = 6
			row_panel.add_theme_stylebox_override("panel", sb)
			var hb := HBoxContainer.new()
			hb.add_theme_constant_override("separation", 12)
			row_panel.add_child(hb)
			var rk := UiKit.label("%d" % (i + 1), 30, UiKit.YELLOW if i > 2 else UiKit.INK, 0, UiKit.INK, "title")
			rk.custom_minimum_size = Vector2(48, 0)
			rk.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			hb.add_child(rk)
			var nm := UiKit.label(String(e.get("name", "박서준")), 24, UiKit.WHITE if i > 2 else UiKit.INK)
			nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			nm.clip_text = true
			hb.add_child(nm)
			var km_v: float = float(int(e.get("distance", 0))) / 320.0
			var sub := UiKit.label("%.2f km · ×%d" % [km_v, int(e.get("maxCombo", 0))], 20, UiKit.CREAM if i > 2 else UiKit.INK)
			sub.custom_minimum_size = Vector2(140, 0)
			sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			hb.add_child(sub)
			var sc := UiKit.label("%d점" % int(e.get("score", 0)), 24, UiKit.YELLOW if i > 2 else UiKit.INK)
			sc.custom_minimum_size = Vector2(118, 0)
			sc.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			hb.add_child(sc)
			list.add_child(row_panel)

	var do_refresh := func() -> void:
		status.text = "불러오는 중..."
		status.add_theme_color_override("font_color", UiKit.CREAM)
		var result: Dictionary = await client.load_board(20)
		fill.call(result)

	refresh_btn.pressed.connect(func() -> void:
		AudioBusManager.play_sfx("click")
		do_refresh.call()
	)
	# 첫 로드
	do_refresh.call()
	return root
