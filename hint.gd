extends RefCounted
const Net=preload("res://network.gd")
static var _level=-1
static var _ready_legs={}
static var _downstream={}

# Return one legal tap, never a list of moves. The game owns hint charges.
static func suggest(net, level:int, history:Array) -> Dictionary:
	if net.won():return {}
	if not net.lost:
		# Water state is unchanged between turns, so reuse only proven moves
		# for this stage. No network objects or player history are retained.
		if level!=_level or _ready_legs.size()>256:
			_ready_legs.clear()
			_downstream.clear()
			_level=level
			for tank in net.tanks:_downstream[tank]=[]
			for cell in net.need.keys()+net.tanks.keys():
				var parent=cell
				while net.inlet.has(parent):
					if net.tanks.has(parent):_downstream[parent].append(cell)
					parent=net.inlet[parent]
		var solved=Net.new(level)
		for cell in solved.solution:solved.turn(cell)
		# Honor a player's own solution if the next tap already wins.
		for start in net.tanks.keys()+[net.source]:
			var finish=net.copy()
			if not finish.pulse(start).is_empty() and finish.won():
				return _send(net,start)
		var goal=_next_transfer(net,solved,{})
		if not goal.is_empty():
			var live=net.trace(goal.start)
			if live.reason in ["plant","tank"] and live.focus==goal.path.back():
				return _send(net,goal.start)
			# A leak is irreversible without Undo. Otherwise work from the
			# current inlet along just the leg needed for this transfer.
			for cell in [net.drain]+goal.path+solved.solution+goal.ports.keys():
				if cell==-1:continue
				if net.valves.has(cell) and net.valves[cell]!=goal.valves[cell]:
					return {"cell":cell,"action":"open" if goal.valves[cell] else "close"}
				if net.rotatable(cell) and net.ports[cell]!=goal.ports[cell]:
					return {"cell":cell,"action":"rotate"}
	# Covers spilled water and water marooned in a tank on a completed leg.
	if not history.is_empty():return {"cell":-1,"action":"undo"}
	return {}

static func _send(net,start):
	return {"cell":start,"action":"pour" if start==net.source else "release"}

# The reference plumbing is a tree and a tank may never discharge through
# its inlet. Prune a candidate that strands more drops in a subtree than all
# flowers there can accept, counting each occupied downstream tank once.
static func _viable(state):
	for tank in _downstream:
		if not state.tanks[tank]:continue
		var remaining=0
		for cell in _downstream[tank]:
			remaining+=state.need.get(cell,0)-state.tanks.get(cell,0)
		if remaining<0:return false
	return true

# Replay on copies with the ACTUAL outstanding flower needs and tank contents.
# Try the normal branch schedule first. If play diverged, search alternative
# branch positions and origins. Never recommend a transfer without a winning
# continuation. Each state can be aligned independently, so memoize by water.
static func _next_transfer(state,solved,visited) -> Dictionary:
	var key=[state.supply,state.need.values(),state.tanks.values()]
	if _ready_legs.has(key):return _ready_legs[key]
	if visited.has(key) or visited.size()>=128:return {}
	visited[key]=true
	if not _viable(state):return {}
	var delivered=solved.supply
	for remaining in state.need.values():delivered-=remaining
	var branches=solved.splits.keys()
	var preferred=0
	for k in branches.size():
		if delivered>=solved.splits[branches[k]]:preferred|=1<<k
	for variant in (1<<branches.size()):
		var board=state.copy()
		board.valves=solved.valves.duplicate()
		board.ports=solved.ports.duplicate()
		for k in branches.size():
			if (variant^preferred)&(1<<k):board.turn(branches[k])
		for start in board.tanks.keys()+[board.source]:
			if board.tanks.get(start,board.supply)==0:continue
			var probe=board.copy()
			var path=probe.pulse(start)
			if path.is_empty() or probe.lost:continue
			if probe.won() or not _next_transfer(probe,solved,visited).is_empty():
				var leg={"ports":board.ports,"valves":board.valves,"start":start,"path":path}
				_ready_legs[key]=leg
				return leg
	return {}
