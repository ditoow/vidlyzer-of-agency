local Economy = require(script.Parent.EconomyService)
local Shop = {}

function Shop.owns(player)
	local collection = Economy.getCollection(player)
	return collection ~= nil and collection.glasses == true
end

function Shop.request(player, action)
	local collection = Economy.getCollection(player)
	local state = { owned = collection ~= nil and collection.glasses == true, price = 60000 }
	if action == "Buy" then
		if not Economy.isReady(player) then
			state.error = "Unavailable"
		elseif state.owned then
			state.error = "Owned"
		elseif Economy.tryPurchase(player, "glasses", state.price, 0) then
			state.owned = true
		else
			state.error = "Insufficient"
		end
	elseif state.owned and (action == "Wear" or action == "Remove") then
		player:SetAttribute("WearingGlasses", action == "Wear")
	end
	state.wearing = player:GetAttribute("WearingGlasses") == true
	return state
end

return Shop
