--!strict
-- A single ordered RemoteEvent carries a private stream per player. Values kept
-- as baselines never alias live server tables. Client snapshots stay immutable
-- so menus comparing a previous snapshot can observe a change.
local Stream={}
local function copy(v:any):any
	if type(v)~="table" then return v end
	local out={}
	for k,item in v do out[k]=copy(item) end
	return out
end
local function same(a:any,b:any):boolean
	if a==b then return true end
	if type(a)~="table" or type(b)~="table" or #a~=#b then return false end
	for k,item in a do if not same(item,b[k]) then return false end end
	for k in b do if a[k]==nil then return false end end
	return true
end

function Stream.encode(cursor:any,state:any,force:boolean?):any
	local seq=(cursor.seq or 0)+1
	cursor.seq=seq
	local old=cursor.last
	if not old or force or seq%120==0 then
		cursor.last=copy(state)
		return {seq=seq,full=cursor.last}
	end
	local nextState=table.clone(old)
	local edits,clear,rows,drop={},{},{},{}
	for key in old do
		if state[key]==nil then
			table.insert(clear,key)
			nextState[key]=nil
		end
	end
	for key,value in state do
		if key=="buildings" and old.buildings then
			local before=old.buildings
			-- Removals shift indices. Delete missing UIDs from the tail first,
			-- then patch or append rows at their new indices. The common
			-- unchanged frame shares the previous list without copying it.
			if #before~=#value or (#value>0 and before[#value].uid~=value[#value].uid) then
				local keep={}
				for _,row in value do keep[row.uid]=true end
				before=table.clone(before)
				for i=#before,1,-1 do
					if not keep[before[i].uid] then
						table.insert(drop,i)
						table.remove(before,i)
					end
				end
				nextState.buildings=before
			end
			for index,row in value do
				if not same(row,before[index]) then
					if nextState.buildings==old.buildings then nextState.buildings=table.clone(before) end
					local saved=table.clone(row)
					nextState.buildings[index]=saved
					-- Remote arrays must be dense, even when only row 73 changed.
					table.insert(rows,{index,saved})
				end
			end
		elseif not same(value,old[key]) then
			local saved=copy(value)
			edits[key]=saved
			nextState[key]=saved
		end
	end
	cursor.last=nextState
	return {seq=seq,drop=if #drop>0 then drop else nil,set=if next(edits) then edits else nil,
		clear=if #clear>0 then clear else nil,rows=if #rows>0 then rows else nil}
end

function Stream.decode(cursor:any,packet:any):any
	local state=packet.full
	if not state then
		if not cursor.last or packet.seq~=cursor.seq+1 then return nil end
		state=table.clone(cursor.last)
		if packet.set then for k,v in packet.set do state[k]=v end end
		if packet.clear then for _,k in packet.clear do state[k]=nil end end
		if packet.rows or packet.drop then
			-- A partial update requires a valid baseline. Request a full state
			-- without moving the receive cursor if the list has disappeared.
			if type(state.buildings)~="table" then return nil end
			state.buildings=table.clone(state.buildings)
			if packet.drop then for _,i in packet.drop do table.remove(state.buildings,i) end end
			if packet.rows then for _,edit in packet.rows do state.buildings[edit[1]]=edit[2] end end
		end
	end
	cursor.seq,cursor.last=packet.seq,state
	return state
end
return table.freeze(Stream)
