local Economy = require(script.Parent.EconomyService)
local Shop = {}

Shop.CATALOG = {
	glasses = { name = "Kacamata", slot = "Wajah", price = 60000, reputation = 0, attribute = "WearingGlasses" },
	headphones = { name = "Headphone", slot = "Kepala", price = 180000, reputation = 0, attribute = "WearingHeadphones" },
	bag = { name = "Tas kamera", slot = "Punggung", price = 350000, reputation = 60, attribute = "WearingCameraBag" },
}

local function itemState(player, collection, id, item)
	local owned = collection ~= nil and collection[id] == true
	return {
		id = id,
		name = item.name,
		slot = item.slot,
		price = item.price,
		reputation = item.reputation,
		owned = owned,
		locked = (Economy.getReputation(player) or 0) < item.reputation,
		wearing = player:GetAttribute(item.attribute) == true,
	}
end

function Shop.owns(player, id)
	local collection = Economy.getCollection(player)
	return collection ~= nil and collection[id or "glasses"] == true
end

function Shop.request(player, action, id)
	local collection = Economy.getCollection(player)
	local state = { items = {} }
	for itemId, item in Shop.CATALOG do
		state.items[itemId] = itemState(player, collection, itemId, item)
	end
	if id == nil then
		id = "glasses"
	end
	local item = Shop.CATALOG[id]
	if not item then
		if action ~= "Sync" then
			state.error = "Invalid"
		end
		return state
	end
	local selected = state.items[id]
	state.id = id
	state.price = item.price
	state.owned = selected.owned
	if action == "Buy" then
		if not Economy.isReady(player) then
			state.error = "Unavailable"
		elseif selected.owned then
			state.error = "Owned"
		elseif selected.locked then
			state.error = "Reputation"
		elseif Economy.tryPurchase(player, id, item.price, item.reputation) then
			selected.owned = true
			state.owned = true
		else
			state.error = "Insufficient"
		end
	elseif selected.owned and (action == "Wear" or action == "Remove") then
		player:SetAttribute(item.attribute, action == "Wear")
		selected.wearing = action == "Wear"
	end
	state.wearing = player:GetAttribute(item.attribute) == true
	return state
end

return Shop
