extends RefCounted
## Room edges come from the same data as the physical doorways. A collected
## tool is reusable. Consumables belong to individual sockets, including fuel.
const Plan := preload("res://house/floors/Plans.gd")
const LINKS := [
	["attic","hall3"],["attic","robes"],["hall3","west"],["robes","archive"],
	["gallery","foyer"],["archive","service"],["foyer","cellar"],["service","boiler"],
	["cellar","maze"],["boiler","maze"]]
const STANDARD := ["locker","desk_key","code","hammer","cutter","fuse","master_key","lockpick",
	"battery","spark","fuel","fuel","ignition","motor","wheel","matches","lighter","doll"]
const RARE := ["crank","gear"]
const GOALS := ["foyer","service","garage","dock","fire"]
const HIDES := ["attic_cache","book_cache","safe","locker","trunk","mirror"]
const CHANCE := 8
const LARGE := ["fuel","motor","battery","wheel"]
const SPACIOUS := ["crate","locker","fridge","closet","shelf","workbench"]
var edges := []
var slots := []
var rng := RandomNumberGenerator.new()
var run_seed := 0
var well := false
var layout := {}
var rounds := []

func _init(locations: Array) -> void:
	slots = locations
	for l in Plan.LEVELS:
		for g in Plan.PLAN[l].gaps:
			var key: String = g[3] if g.size()>3 else ""
			edges.append([g[0],g[1],"" if key in ["join","low"] else key])
	for link in LINKS:
		edges.append(link+[""])

func reachable(keys: Dictionary) -> Dictionary:
	var visited := {"fire":true}
	var changed := true
	while changed:
		changed = false
		for e in edges:
			if e[2]!="" and not keys.has(e[2]):
				continue
			if visited.has(e[0])!=visited.has(e[1]):
				visited[e[0]] = true
				visited[e[1]] = true
				changed = true
	return visited

func validate(placement: Dictionary,rare: bool) -> bool:
	var pending := placement.duplicate()
	var acquired := {}
	var places := reachable(acquired)
	rounds.clear()
	while not pending.is_empty():
		var wave := []
		for i in pending:
			if i<0 or i>=slots.size():
				return false
			var s: Dictionary = slots[i]
			if not places.has(s.room) or (s.key!="" and not acquired.has(s.key)):
				continue
			if pending[i] in LARGE and s.kind not in SPACIOUS:
				return false
			if pending[i] in RARE and s.kind not in HIDES:
				return false
			wave.append(i)
		if wave.is_empty():
			return false
		for i in wave:
			var id: String = pending[i]
			acquired[id] = acquired.get(id,0)+1
			pending.erase(i)
		rounds.append(wave)
		places = reachable(acquired)
	for id in STANDARD:
		if acquired.get(id,0)!=STANDARD.count(id):
			return false
	for id in RARE:
		if acquired.get(id,0)!=int(rare):
			return false
	for room in GOALS:
		if not places.has(room):
			return false
	return (not rare or places.has("well")) and placement.size()==STANDARD.size()+2*int(rare)

func _pick(options: Array):
	return options[rng.randi_range(0,options.size()-1)]

func generate(number: int) -> bool:
	run_seed = number
	rng.seed = number
	# Roll once, before any retries, so validation cannot bias the rare ending.
	well = rng.randi_range(0,99)<CHANCE
	for attempt in 96:
		layout.clear()
		var free := range(slots.size())
		var items := STANDARD.duplicate()
		if well:
			items = RARE+items
		var vault_item: String = _pick(["cutter","battery","wheel","motor","lighter","ignition","master_key"])
		var used_rooms := {}
		var floors := {}
		for id in items:
			var choices := free.filter(func(n):return slots[n].kind in SPACIOUS) if id in LARGE else free
			if id in RARE:
				choices = free.filter(func(n):return slots[n].kind in HIDES and not used_rooms.has(slots[n].room))
			elif id=="doll" and rng.randf()<.67:
				var toys := free.filter(func(n):return slots[n].room=="toys")
				if not toys.is_empty():
					choices = toys
			elif id=="spark":
				choices = free.filter(func(n):return slots[n].key!="" or slots[n].room=="vault1")
			elif id==vault_item:
				choices = choices.filter(func(n):return slots[n].room=="vault1")
			else:
				var fresh := choices.filter(func(n):return not used_rooms.has(slots[n].room))
				if fresh.size()>2:
					choices = fresh
			if choices.is_empty():
				break
			var index: int = _pick(choices)
			layout[index] = id
			free.erase(index)
			used_rooms[slots[index].room] = true
			floors[slots[index].level] = true
		if floors.size()==6 and validate(layout,well):
			return true
	return fallback()

# Constructive backup for an unlucky sequence of rejected layouts. The three
# universal access items are placed in initially reachable, unlocked slots.
func fallback() -> bool:
	layout.clear()
	var open := reachable({})
	var free := range(slots.size())
	if well:
		var used := {}
		for key in RARE:
			var hidden := free.filter(func(n):return slots[n].kind in HIDES and not used.has(slots[n].room))
			if hidden.is_empty():
				return false
			var h: int = hidden[0]
			layout[h] = key
			used[slots[h].room] = true
			free.erase(h)
	var unseen := Plan.LEVELS.duplicate()
	for i in layout:
		unseen.erase(slots[i].level)
	for key in STANDARD:
		var options := free.filter(func(n):return slots[n].kind in SPACIOUS) if key in LARGE else free
		if key in ["locker","code","desk_key","hammer"]:
			options = free.filter(func(n):return open.has(slots[n].room) and slots[n].key=="")
		if options.is_empty():
			return false
		var preferred := options.filter(func(n):return slots[n].level in unseen)
		var n: int = options[0] if preferred.is_empty() else preferred[0]
		layout[n] = key
		free.erase(n)
		unseen.erase(slots[n].level)
	return unseen.is_empty() and validate(layout,well)
