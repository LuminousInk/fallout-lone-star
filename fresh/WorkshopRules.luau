local Rules = {}
function Rules.open(root)
	return not root:GetAttribute("GameOver") and root:GetAttribute("remaining") == 0
end
function Rules.authorized(player,builder,open)
	return open == true and player ~= nil and player == builder
end
function Rules.successor(queue, player)
	local i = table.find(queue,player)
	if not i then return queue[1] end
	return queue[i % #queue + 1]
end
return Rules
