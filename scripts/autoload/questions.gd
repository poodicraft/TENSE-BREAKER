extends Node
## Question bank: loads questions.json and deals questions without repeats.
## Also holds the TimeTalk group chats (chats.json) Tempo has at home.

const PATH := "res://data/questions.json"
const CHATS_PATH := "res://data/chats.json"
const TENSE_KEYS := ["present_simple", "present_progressive", "past_simple", "future_simple"]

var tenses: Dictionary = {}
var type_labels: Dictionary = {}
var by_tense: Dictionary = {}   # tense -> Array of question dicts
var _used: Dictionary = {}      # question id -> true (this session)
var _last_ids: Array = []
var chats: Dictionary = {}          # "1".."5" -> chat
var chat_friends: Dictionary = {}   # id -> {name, color, status}


func _ready() -> void:
	_load()
	_load_chats()


func _load_chats() -> void:
	var f := FileAccess.open(CHATS_PATH, FileAccess.READ)
	if f == null:
		push_error("Chat data missing: " + CHATS_PATH)
		return
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("Chat data could not be parsed.")
		return
	chats = parsed["chats"]
	chat_friends = parsed["friends"]


func _load() -> void:
	var f := FileAccess.open(PATH, FileAccess.READ)
	if f == null:
		push_error("Question bank missing: " + PATH)
		return
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("Question bank could not be parsed.")
		return
	tenses = parsed["tenses"]
	type_labels = parsed["type_labels"]
	for t in TENSE_KEYS:
		by_tense[t] = []
	for q in parsed["questions"]:
		q["difficulty"] = int(q["difficulty"])
		by_tense[q["tense"]].append(q)


func count() -> int:
	var n := 0
	for t in by_tense:
		n += by_tense[t].size()
	return n


func tense_name(t: String) -> String:
	if t == "mixed":
		return "All Tenses"
	return tenses.get(t, {}).get("name", t)


func tense_color(t: String) -> Color:
	if t == "mixed":
		return Color("ffd23f")
	return Color(tenses.get(t, {}).get("color", "#ffffff"))


## Returns a ready-to-show question:
## {id, tense, type, type_label, prompt, options (shuffled), correct (index), explain, answer, difficulty}
func get_question(tense: String, dmin := 1, dmax := 3) -> Dictionary:
	var pool_tense := tense
	if tense == "mixed" or not by_tense.has(tense):
		pool_tense = TENSE_KEYS.pick_random()
	var all: Array = by_tense.get(pool_tense, [])
	if all.is_empty():
		return {}
	var candidates := all.filter(func(q): return q["difficulty"] >= dmin and q["difficulty"] <= dmax and not _used.has(q["id"]))
	if candidates.is_empty():
		# all questions of this range were seen: forget them (keep the very latest to avoid instant repeats)
		for q in all:
			if q["difficulty"] >= dmin and q["difficulty"] <= dmax and not q["id"] in _last_ids:
				_used.erase(q["id"])
		candidates = all.filter(func(q): return q["difficulty"] >= dmin and q["difficulty"] <= dmax and not _used.has(q["id"]))
	if candidates.is_empty():
		candidates = all.filter(func(q): return not q["id"] in _last_ids)
	if candidates.is_empty():
		candidates = all
	var q: Dictionary = candidates.pick_random()
	_used[q["id"]] = true
	_last_ids.append(q["id"])
	if _last_ids.size() > 8:
		_last_ids.pop_front()
	var opts: Array = [q["answer"]] + q["wrong"]
	opts.shuffle()
	return {
		"id": q["id"], "tense": q["tense"], "type": q["type"],
		"type_label": type_labels.get(q["type"], "Choose the right answer"),
		"prompt": q["prompt"], "options": opts, "correct": opts.find(q["answer"]),
		"answer": q["answer"], "explain": q["explain"], "difficulty": q["difficulty"],
	}
