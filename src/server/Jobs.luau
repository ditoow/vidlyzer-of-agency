local Jobs = {}
local active = {}
local serial = 0
local variation = {}
local listeners = {}
local JOB_OBJECTIVES = {
	Cafe = { "Facade", "Coffee", "Model" },
	Park = { "Panorama", "Plants", "Model" },
}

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

function Jobs.accept(player, status, kind, reputation)
	if status ~= "Ready" or active[player] then
		return nil
	end
	kind = if kind == nil then "Cafe" else kind
	local validReputation = type(reputation) == "number" and reputation == reputation and reputation >= 100 and reputation < math.huge
	if not JOB_OBJECTIVES[kind] or (kind == "Park" and not validReputation) then
		return nil
	end
	serial += 1
	variation[player] = not variation[player]
	local warm = variation[player]
	local objectives = table.clone(JOB_OBJECTIVES[kind])
	local project = {
		id = serial,
		kind = kind,
		objectives = objectives,
		photos = {},
		scores = {},
		name = if kind == "Park" then "Weekend di Taman Literasi" else "Coffee Campaign",
		destination = if kind == "Park" then "ParkPanorama" else "Cafe",
		cover = if kind == "Park" then (if warm then "Panorama" else "Plants") else (if warm then "Coffee" else "Facade"),
		tone = if warm then "Karamel" else if kind == "Park" then "Asli" else "Madu",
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
	for _, objective in project.objectives or JOB_OBJECTIVES.Cafe do
		if project.photos[objective] ~= true then
			return false
		end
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
	if score ~= nil and (type(score) ~= "number" or score % 1 ~= 0 or score < 0 or score > 20) then
		return false
	end
	local project = active[player]
	if not project or project.id ~= id then
		return false
	end
	local allowed = false
	for _, key in project.objectives or JOB_OBJECTIVES.Cafe do
		if key == objective then
			allowed = true
			break
		end
	end
	if not allowed then
		return false
	end
	local photos = project.photos
	if objective == "Model" then
		for _, key in project.objectives or JOB_OBJECTIVES.Cafe do
			if key ~= "Model" and photos[key] ~= true then
				return false
			end
		end
	end
	photos[objective] = true
	if score ~= nil then project.scores[objective] = score end
	if photos.Model then
		project.destination = "Studio"
	else
		local first, second = project.objectives[1], project.objectives[2]
		if photos[first] and photos[second] then
			project.destination = if project.kind == "Park" then "ParkModel" else "Bistro"
		elseif photos[first] then
			project.destination = if project.kind == "Park" then "Plants" else "Coffee"
		else
			project.destination = if project.kind == "Park" then "Panorama" else "Cafe"
		end
	end
	notify(player)
	return true
end

return Jobs
