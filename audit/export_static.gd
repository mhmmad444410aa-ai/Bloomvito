extends SceneTree

# Ask the game itself for every distinct port mask reachable at each cell.
const Net = preload("res://network.gd")


func _initialize():
	for level in Net.SPLITS:
		var n = Net.new(level - 1)
		var fields = [level, n.source, n.drain]
		for i in 25:
			fields.append(int(n.need.has(i)))
		for i in 25:
			fields.append(n.inlet[i] if n.tanks.has(i) else -1)
		for i in 25:
			var masks = []
			for step in 4:
				var mask = n.ports.get(i, 0) if n.valves.get(i, true) else 0
				if not masks.has(mask):
					masks.append(mask)
				n.turn(i)
			fields.append(masks.size())
			fields.append_array(masks)
		print("STATIC ", " ".join(PackedStringArray(fields)))
	quit()
