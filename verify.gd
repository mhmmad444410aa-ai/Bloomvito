extends SceneTree
const Net=preload("res://network.gd")

func fingerprint(n):
	return [n.stage,n.ports.duplicate(),n.valves.duplicate(),n.tanks.duplicate(),n.supply,n.need.duplicate(),n.moves,n.lost,n.initial.duplicate(),n.solution.duplicate(),n.splits.duplicate(),n.inlet.duplicate()]

func check_water(n):
	var owed=0
	for remaining in n.need.values():
		assert(remaining>=0)
		owed+=remaining
	var available=n.supply
	assert(available>=0)
	for stored in n.tanks.values():
		assert(stored==0 or stored==1)
		available+=stored
	assert(available==owed)

func _init():
	var loop=Net.new()
	loop.ports={10:2,11:14,12:12,17:9,16:3}
	assert(loop.pulse(10).is_empty() and loop.supply==1)
	assert(loop.pulse(11).is_empty())
	var valve=Net.new(8)
	for action in valve.solution:
		if not valve.valves.has(action):valve.turn(action)
	assert(valve.pulse(valve.source).is_empty() and valve.supply==2)
	for action in valve.valves:valve.turn(action)
	for drop in 2:assert(not valve.pulse(valve.source).is_empty())
	assert(valve.won() and valve.pulse(valve.source).is_empty())
	var spill=Net.new(9)
	assert(not spill.can_run() and spill.trace(spill.source).reason=="leak")
	assert(spill.pulse(spill.source).size()==2 and spill.lost and not spill.won())
	assert(Net.COUNT==Net.LEVELS.size())
	var length=0
	var total=0
	var streams=0
	var pulses=0
	var routes=[]
	for l in Net.COUNT:
		var n=Net.new(l)
		var layout=Net.LEVELS[l][0]
		assert(not routes.has(layout),"duplicate board "+str(l+1))
		routes.append(layout)
		for j in n.inlet:
			assert(abs(j%5-n.inlet[j]%5)+abs(int(j/5)-int(n.inlet[j]/5))==1)
		var initial=fingerprint(n)
		var undo=n.copy()
		var actions=n.plan()
		assert(fingerprint(n)==initial)
		assert(actions.size()>length,"check progression "+str(l+1))
		length=actions.size()
		total+=length
		var log=[]
		var flowing=false
		check_water(n)
		for i in actions:
			assert(not n.won() and not n.lost)
			var before=fingerprint(n)
			if i==n.source or n.tanks.has(i):
				# The hold-to-water loop must also follow this exact sequence.
				assert(n.can_run() and n.primary()==i)
				if not flowing:streams+=1
				flowing=true
				pulses+=1
				var trace=n.trace(i)
				assert(fingerprint(n)==before)
				assert(trace.reason in ["plant","tank"])
				var path=n.pulse(i)
				assert(path.size()>1 and path==trace.path and path.front()==i)
				for edge in range(1,path.size()):
					var a=path[edge-1]
					var b=path[edge]
					var k=Net.D.find(b-a)
					assert(k>=0 and (n.ports[a]&(1<<k)) and (n.ports[b]&(1<<((k+2)%4))))
					assert(n.valves.get(b,true))
					assert(path.find(b)==edge)
				log.append(">"+String.chr(i+97))
			else:
				if flowing:assert(not n.can_run())
				flowing=false
				assert(n.rotatable(i) or n.valves.has(i))
				var moves=n.moves
				n.turn(i)
				assert(n.moves==moves+1)
				log.append(String.chr(i+97))
			assert(before!=fingerprint(n))
			check_water(n)
		assert(n.moves==n.par() and n.won() and n.supply==0 and not n.tanks.values().has(1))
		assert(n.pulse(n.source).is_empty() and not n.can_run())
		assert(initial==fingerprint(undo) and initial==fingerprint(Net.new(l)))
		print(l+1," | "," ".join(log))
	print("PASS ",Net.COUNT," levels, ",total," actions, longest ",length," taps")
	print("HOLD ",streams," uninterrupted streams, ",pulses," pulses")
	quit()
