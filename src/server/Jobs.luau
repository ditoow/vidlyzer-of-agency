local Jobs = {}
local active = {}
local serial = 0
local variation = {}
local listeners = {}

function Jobs.onChanged(listener)
	table.insert(listeners, listener)
end

local function notify(player)
	for _, listener in listeners do
		listener(player, active[player])
	end
end

function Jobs.get(player)
	return active[player]
end

function Jobs.accept(player, status)
	if status ~= "Ready" or active[player] then
		return nil
	end
	serial += 1
	variation[player] = not variation[player]
	local warm = variation[player]
	local project = {
		id = serial,
		photos = {},
		scores = {},
		name = "Coffee Campaign",
		destination = "Cafe",
		cover = if warm then "Coffee" else "Facade",
		tone = if warm then "Karamel" else "Madu",
		brightness = if warm then 10 else 20,
	}
	active[player] = project
	notify(player)
	return project
end

function Jobs.cancel(player, id, confirmed)
	local project = active[player]
	if confirmed ~= true or not project or project.id ~= id then
		return false
	end
	active[player] = nil
	notify(player)
	return true
end

function Jobs.leave(player)
	active[player] = nil
	notify(player)
	variation[player] = nil
end

-- Completion is only allowed after all three validated photos are saved. The optional
-- transaction runs before the active project is cleared so a failed award remains retryable.
function Jobs.complete(player, id, grant)
	local project = active[player]
	if not project or project.id ~= id or type(project.photos) ~= "table" then
		return false
	end
	if not (project.photos.Facade and project.photos.Coffee and project.photos.Model) then
		return false
	end
	if grant ~= nil and type(grant) ~= "function" then
		return false
	end
	if grant and grant() ~= true then
		return false
	end
	active[player] = nil
	notify(player)
	return true
end
-- Only call after the server validates a shot and the player chooses Save.
function Jobs.save(player, id, objective, score)
	if objective ~= "Coffee" and objective ~= "Facade" and objective ~= "Model" then return false end
	if score ~= nil and (type(score) ~= "number" or score % 1 ~= 0 or score < 0 or score > 20) then
		return false
	end
	local project = active[player]
	if not project or project.id ~= id then
		return false
	end
	local photos = project.photos
	if objective == "Model" then
		if not (photos.Coffee and photos.Facade) then
			return false
		end
	elseif objective ~= "Coffee" and objective ~= "Facade" then
		return false
	end
	photos[objective] = true
	if score ~= nil then project.scores[objective] = score end
	if photos.Model then
		project.destination = "Studio"
	elseif photos.Coffee and photos.Facade then
		project.destination = "Bistro"
	elseif photos.Facade then
		project.destination = "Coffee"
	end
	notify(player)
	return true
end

return Jobs
