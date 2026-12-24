class_name LeaderboardClient
extends Node
## 전 기기 공유 리더보드 클라이언트 — 라이브 배포된 Cloudflare Worker + D1 사용.
##   GET  https://cha-leaderboard.pyw213.workers.dev/scores?limit=20
##        -> [{ id, name, score, distance, maxCombo, date }]
##   POST https://cha-leaderboard.pyw213.workers.dev/scores
##        body { name, score, distance, maxCombo, date } -> { entry, rank }
## 오프라인이거나 서버가 응답하지 않으면 user://chacha_leaderboard.json 에 로컬 보관하고
## 원격 목록이 들어오면 합쳐서 보여 준다(웹 v3 src/lib/leaderboard.ts 와 같은 계약).
## Android: export_presets.cfg 에 permissions/internet=true 가 켜져 있어야 한다.

signal board_loaded(result: Dictionary)
signal score_posted(result: Dictionary)

const API_URL := "https://cha-leaderboard.pyw213.workers.dev"
const FETCH_TIMEOUT_SEC := 4.5
const DEFAULT_NICKNAME := "박서준"
const LOCAL_PATH := "user://chacha_leaderboard.json"
const LOCAL_MAX := 100
const NICKNAME_MAX := 12
const SCORE_MAX := 1000000000
const DISTANCE_MAX := 10000000
const COMBO_MAX := 999


## 로컬에 저장된 최고 기록(오프라인에서도 즉시 표시용).
func local_best() -> Dictionary:
	var local := _read_local()
	if local.is_empty():
		return {}
	return local[0]


func fetch_scores(limit: int = 20) -> Array[Dictionary]:
	var resp: Dictionary = await _request("%s/scores?limit=%d" % [API_URL, clampi(limit, 1, 100)], HTTPClient.METHOD_GET)
	if not bool(resp["ok"]):
		return []
	return _parse_scores(resp["data"])


## 원격 + 로컬을 합친 상위 목록.
func load_board(limit: int = 20) -> Dictionary:
	var local := _read_local()
	var remote: Array[Dictionary] = []
	var remote_ok := false
	var resp: Dictionary = await _request("%s/scores?limit=%d" % [API_URL, clampi(limit, 1, 100)], HTTPClient.METHOD_GET)
	if bool(resp["ok"]):
		remote = _parse_scores(resp["data"])
		remote_ok = true
	var result := {
		"entries": _merge(remote, local, limit),
		"remote_ok": remote_ok,
		"updated_at": Time.get_ticks_msec(),
	}
	board_loaded.emit(result)
	return result


## 로컬에 먼저 저장하고 원격에 올린다. 항상 합친 목록과 이번 기록의 순위를 돌려준다.
## input: { name, score, distance, maxCombo(또는 max_combo), date }
func submit_score(input: Dictionary) -> Dictionary:
	var base := _normalize(input, true)
	if base.is_empty():
		return {"entry": {}, "entries": _merge([], _read_local(), 20), "rank": 0, "remote_ok": false}

	# 1) 로컬 우선 저장
	var local := _read_local()
	local.append(base)
	local.sort_custom(_compare_entries)
	local = _limit(local, LOCAL_MAX)
	_write_local(local)

	# 2) 원격 제출
	var remote_ok := false
	var saved: Dictionary = base
	var body := JSON.stringify({
		"name": base["name"],
		"score": base["score"],
		"distance": base["distance"],
		"maxCombo": base["max_combo"],
		"date": base["date"],
	})
	var resp: Dictionary = await _request(API_URL + "/scores", HTTPClient.METHOD_POST, body)
	if bool(resp["ok"]) and resp["data"] is Dictionary:
		remote_ok = true
		var obj: Dictionary = resp["data"]
		var raw_entry = obj.get("entry", obj)
		var parsed := _normalize(raw_entry, false)
		if not parsed.is_empty():
			saved = parsed
			for i in local.size():
				if _entry_key(local[i]) == _entry_key(base):
					local[i] = saved
					break
			_write_local(local)

	# 3) 합친 목록으로 순위 계산
	var merged: Array[Dictionary] = []
	if remote_ok:
		var resp2: Dictionary = await _request(API_URL + "/scores?limit=50", HTTPClient.METHOD_GET)
		if bool(resp2["ok"]):
			merged = _merge(_parse_scores(resp2["data"]), _read_local(), 20)
	if merged.is_empty():
		merged = _merge([], _read_local(), 20)
	var rank := _rank_of(merged, saved)
	if rank <= 0:
		rank = _rank_of(merged, base)
	var result := {"entry": saved, "entries": merged, "rank": rank, "remote_ok": remote_ok}
	score_posted.emit(result)
	return result


func sanitize_nickname(raw: String) -> String:
	var cleaned := raw.replace("\r", " ").replace("\n", " ").replace("\t", " ").strip_edges()
	while cleaned.contains("  "):
		cleaned = cleaned.replace("  ", " ")
	if cleaned.length() > NICKNAME_MAX:
		cleaned = cleaned.substr(0, NICKNAME_MAX)
	return cleaned if cleaned != "" else DEFAULT_NICKNAME


static func _now_iso() -> String:
	return Time.get_datetime_string_from_system(true) + "Z"


func _request(url: String, method: int, body: String = "") -> Dictionary:
	var http := HTTPRequest.new()
	http.timeout = FETCH_TIMEOUT_SEC
	http.body_size_limit = 256 * 1024
	add_child(http)
	var headers := PackedStringArray(["Accept: application/json"])
	if body != "":
		headers.append("Content-Type: application/json")
	var err := http.request(url, headers, method, body)
	if err != OK:
		http.queue_free()
		return {"ok": false, "status": 0, "data": null}
	var completed: Array = await http.request_completed
	http.queue_free()
	var result_code := int(completed[0])
	var status := int(completed[1])
	var raw: PackedByteArray = completed[3]
	if result_code != HTTPRequest.RESULT_SUCCESS or status < 200 or status >= 300:
		return {"ok": false, "status": status, "data": null}
	var text := raw.get_string_from_utf8()
	var parsed = JSON.parse_string(text)
	if parsed == null:
		return {"ok": false, "status": status, "data": null}
	return {"ok": true, "status": status, "data": parsed}


func _parse_scores(payload) -> Array[Dictionary]:
	var rows: Array = []
	if payload is Array:
		rows = payload
	elif payload is Dictionary:
		for key in ["scores", "entries", "results", "rows", "data"]:
			if payload.has(key) and payload[key] is Array:
				rows = payload[key]
				break
	var out: Array[Dictionary] = []
	for row in rows:
		if row is Dictionary:
			var norm := _normalize(row, false)
			if not norm.is_empty():
				out.append(norm)
	out.sort_custom(_compare_entries)
	return out


func _normalize(raw, force_local: bool) -> Dictionary:
	if not (raw is Dictionary):
		return {}
	var row: Dictionary = raw
	var name := sanitize_nickname(str(row.get("name", "")))
	var score_f := _to_float(row.get("score", 0))
	var score := clampi(int(round(score_f)), 0, SCORE_MAX)
	var distance := clampi(int(round(_to_float(row.get("distance", 0)))), 0, DISTANCE_MAX)
	var combo_raw = row.get("maxCombo", row.get("max_combo", row.get("combo", 0)))
	var max_combo := clampi(int(round(_to_float(combo_raw))), 0, COMBO_MAX)
	var date := _to_iso(row.get("date", row.get("created_at", row.get("createdAt", ""))))
	var id := str(row.get("id", ""))
	if id == "":
		id = "local-%d-%s" % [score, name]
	return {
		"id": id,
		"name": name,
		"score": score,
		"distance": distance,
		"max_combo": max_combo,
		"date": date,
		"local": force_local or bool(row.get("local", false)),
	}


func _to_float(value) -> float:
	if value is float or value is int:
		return float(value)
	if value is String and String(value).is_valid_float():
		return float(value)
	return 0.0


func _to_iso(value) -> String:
	var text := str(value)
	if text != "" and (text.contains("-") or text.contains("T")):
		return text
	return _now_iso()


func _entry_key(e: Dictionary) -> String:
	var date := str(e.get("date", ""))
	if date.length() > 19:
		date = date.substr(0, 19)
	return "%s|%d|%s|%d|%d" % [str(e.get("name", "")).to_lower(), int(e.get("score", 0)), date, int(e.get("distance", 0)), int(e.get("max_combo", 0))]


func _compare_entries(a: Dictionary, b: Dictionary) -> bool:
	var sa := int(a.get("score", 0))
	var sb := int(b.get("score", 0))
	if sa != sb:
		return sa > sb
	return str(a.get("date", "")) > str(b.get("date", ""))


func _merge(remote: Array[Dictionary], local: Array[Dictionary], limit: int) -> Array[Dictionary]:
	var seen: Dictionary = {}
	var order: Array[Dictionary] = []
	for row in remote + local:
		var key := _entry_key(row)
		if not seen.has(key):
			seen[key] = true
			order.append(row)
	order.sort_custom(_compare_entries)
	return _limit(order, limit)


func _rank_of(entries: Array[Dictionary], target: Dictionary) -> int:
	var key := _entry_key(target)
	for i in entries.size():
		if _entry_key(entries[i]) == key:
			return i + 1
	return 0


func _read_local() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not FileAccess.file_exists(LOCAL_PATH):
		return out
	var text := FileAccess.get_file_as_string(LOCAL_PATH)
	var parsed = JSON.parse_string(text)
	if not (parsed is Array):
		return out
	for row in parsed:
		var norm := _normalize(row, true)
		if not norm.is_empty():
			out.append(norm)
	out.sort_custom(_compare_entries)
	return out


func _write_local(entries: Array[Dictionary]) -> void:
	var file := FileAccess.open(LOCAL_PATH, FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify(_limit(entries, LOCAL_MAX)))
	file.close()


func _limit(entries: Array[Dictionary], count: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i in mini(entries.size(), count):
		out.append(entries[i])
	return out
