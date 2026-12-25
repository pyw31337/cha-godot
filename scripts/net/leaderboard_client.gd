class_name LeaderboardClient
extends Node
## 전 기기 공유 리더보드 — Cloudflare Worker + D1 (https://cha-leaderboard.pyw213.workers.dev)
##   GET  /scores?limit=20 → [{ id, name, score, distance, maxCombo, date }]
##   POST /scores          → { entry, rank }
## 오프라인이어도 user://chacha_leaderboard.json 로컬 기록과 합쳐 보여 준다.

signal board_loaded(result: Dictionary)
signal score_posted(result: Dictionary)

const API_URL := "https://cha-leaderboard.pyw213.workers.dev"
const LOCAL_PATH := "user://chacha_leaderboard.json"
const LOCAL_MAX := 100
const TIMEOUT := 4.5

static var offline_mode: bool = false

var _busy: bool = false


func fetch_scores(limit: int = 20) -> Array:
	var resp: Dictionary = await _request("%s/scores?limit=%d" % [API_URL, clampi(limit, 1, 100)], HTTPClient.METHOD_GET, "")
	if not bool(resp["ok"]):
		return []
	return _parse_scores(resp["data"])


func load_board(limit: int = 20) -> Dictionary:
	var local: Array = _read_local()
	var remote: Array = []
	var remote_ok: bool = false
	var resp: Dictionary = await _request("%s/scores?limit=%d" % [API_URL, clampi(limit, 1, 100)], HTTPClient.METHOD_GET, "")
	if bool(resp["ok"]):
		remote = _parse_scores(resp["data"])
		remote_ok = true
	var result := {"entries": _merge(remote, local, limit), "remote_ok": remote_ok}
	board_loaded.emit(result)
	return result


func submit_score(name: String, score: int, distance: int, max_combo: int) -> Dictionary:
	var entry := {
		"name": sanitize_name(name), "score": maxi(0, score), "distance": maxi(0, distance),
		"maxCombo": maxi(0, max_combo), "date": Time.get_datetime_string_from_system(true),
	}
	var local: Array = _read_local()
	local.append(entry)
	local.sort_custom(_cmp)
	if local.size() > LOCAL_MAX:
		local.resize(LOCAL_MAX)
	_write_local(local)
	var body: String = JSON.stringify(entry)
	var resp: Dictionary = await _request(API_URL + "/scores", HTTPClient.METHOD_POST, body)
	var remote_ok: bool = bool(resp["ok"]) and resp["data"] is Dictionary
	var rank: int = 1
	var entries: Array = local
	if remote_ok:
		var data: Dictionary = resp["data"]
		if data.has("rank"):
			rank = int(data["rank"])
		var resp2: Dictionary = await _request("%s/scores?limit=50" % API_URL, HTTPClient.METHOD_GET, "")
		if bool(resp2["ok"]):
			entries = _merge(_parse_scores(resp2["data"]), local, 20)
	else:
		entries = _merge([], local, 20)
		rank = 0
		for i in entries.size():
			var e: Dictionary = entries[i]
			if int(e.get("score", 0)) == score and String(e.get("name", "")) == String(entry["name"]):
				rank = i + 1
				break
	var result := {"entry": entry, "entries": entries, "rank": rank, "remote_ok": remote_ok}
	score_posted.emit(result)
	return result


func sanitize_name(raw: String) -> String:
	var cleaned: String = raw.replace("\r", " ").replace("\n", " ").replace("\t", " ").strip_edges()
	while cleaned.contains("  "):
		cleaned = cleaned.replace("  ", " ")
	if cleaned.length() > 12:
		cleaned = cleaned.substr(0, 12)
	return cleaned if cleaned != "" else "박서준"


func _request(url: String, method: int, body: String) -> Dictionary:
	if offline_mode or _busy:
		return {"ok": false, "data": null}
	_busy = true
	var http := HTTPRequest.new()
	http.timeout = TIMEOUT
	http.use_threads = true
	add_child(http)
	var headers := PackedStringArray(["Accept: application/json"])
	if method == HTTPClient.METHOD_POST:
		headers.append("Content-Type: application/json")
	var err: int = http.request(url, headers, method, body)
	if err != OK:
		http.queue_free()
		_busy = false
		return {"ok": false, "data": null}
	var res: Array = await http.request_completed
	http.queue_free()
	_busy = false
	var result: int = int(res[0])
	var code: int = int(res[1])
	var raw: PackedByteArray = res[3]
	if result != HTTPRequest.RESULT_SUCCESS or code < 200 or code >= 300:
		return {"ok": false, "data": null}
	var parsed: Variant = JSON.parse_string(raw.get_string_from_utf8())
	return {"ok": true, "data": parsed}


func _parse_scores(data: Variant) -> Array:
	var out: Array = []
	if data is Array:
		for item in data:
			if item is Dictionary:
				var d: Dictionary = item
				out.append({
					"id": d.get("id", 0), "name": String(d.get("name", "박서준")), "score": int(d.get("score", 0)),
					"distance": int(d.get("distance", 0)), "maxCombo": int(d.get("maxCombo", d.get("max_combo", 0))),
					"date": String(d.get("date", "")),
				})
	return out


func _merge(remote: Array, local: Array, limit: int) -> Array:
	var all: Array = []
	var seen := {}
	for e in remote:
		var d: Dictionary = e
		var key: String = "%s|%d|%s" % [String(d.get("name", "")), int(d.get("score", 0)), String(d.get("date", "")).substr(0, 16)]
		if not seen.has(key):
			seen[key] = true
			all.append(d)
	for e in local:
		var d2: Dictionary = e
		var key2: String = "%s|%d|%s" % [String(d2.get("name", "")), int(d2.get("score", 0)), String(d2.get("date", "")).substr(0, 16)]
		if not seen.has(key2):
			seen[key2] = true
			all.append(d2)
	all.sort_custom(_cmp)
	if all.size() > limit:
		all.resize(limit)
	return all


func _cmp(a: Dictionary, b: Dictionary) -> bool:
	return int(a.get("score", 0)) > int(b.get("score", 0))


func _read_local() -> Array:
	if not FileAccess.file_exists(LOCAL_PATH):
		return []
	var f := FileAccess.open(LOCAL_PATH, FileAccess.READ)
	if f == null:
		return []
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if parsed is Array:
		return parsed
	return []


func _write_local(arr: Array) -> void:
	var f := FileAccess.open(LOCAL_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(arr))
