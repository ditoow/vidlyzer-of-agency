-- Server-owned lifecycle and acceptance for the Coffee Campaign customer photo.
local JobModelPhoto = {}

local MIN_DISTANCE = 2
local MAX_DISTANCE = 14
local MAX_SCORE = 20

local function finite(value)
	return type(value) == "number" and value == value and math.abs(value) < math.huge
end

local function validScore(score)
	return finite(score) and score % 1 == 0 and score >= 0 and score <= MAX_SCORE
end

function JobModelPhoto.new(jobs, adapter, scoreComposition)
	local sessions = {}
	local starting = {}
	local service = {}

	local function projectWithObjects(player, projectId)
		local project = jobs.get(player)
		if not project or project.id ~= projectId or type(project.objectives) ~= "table" then
			return nil
		end
		for _, objective in project.objectives do
			if objective ~= "Model" and not project.photos[objective] then
				return nil
			end
		end
		return project
	end

	function service.release(player, projectId)
		local session = sessions[player]
		if not session or (projectId and session.projectId ~= projectId) then
			return false
		end
		sessions[player] = nil
		pcall(adapter.setPose, session.target, "")
		pcall(adapter.destroy, player, session.target, session.modelPlayer)
		return true
	end

	function service.start(player, projectId, modelPlayer)
		if starting[player] then
			return false, "busy"
		end
		local project = projectWithObjects(player, projectId)
		if not project then
			return false, "project"
		end

		local session = sessions[player]
		local current = adapter.resolve(player, modelPlayer)
		if session and session.projectId == projectId and session.modelPlayer == modelPlayer and current == session.target then
			adapter.setPose(current, if project.kind == "Park" then "Relax" else "WatchCup")
			return true, current
		end
		if session then
			service.release(player)
		end

		starting[player] = true
		local ok, target, reason = pcall(adapter.create, player, modelPlayer)
		starting[player] = nil
		if not ok or not target then
			return false, if ok then reason or "model" else "model"
		end

		local resolved, actualTarget = pcall(adapter.resolve, player, modelPlayer)
		if not resolved or actualTarget ~= target then
			pcall(adapter.destroy, player, target, modelPlayer)
			return false, "target"
		end
		if not projectWithObjects(player, projectId) then
			pcall(adapter.setPose, target, "")
			pcall(adapter.destroy, player, target, modelPlayer)
			return false, "project"
		end

		local posed = pcall(adapter.setPose, target, if project.kind == "Park" then "Relax" else "WatchCup")
		if not posed then
			pcall(adapter.destroy, player, target, modelPlayer)
			return false, "model"
		end
		sessions[player] = { projectId = projectId, target = target, modelPlayer = modelPlayer, kind = project.kind }
		return true, target
	end

	function service.save(player, projectId, frame)
		if not projectWithObjects(player, projectId) then
			return false, "project"
		end
		local session = sessions[player]
		if not session or session.projectId ~= projectId then
			return false, "target"
		end
		local resolved, target = pcall(adapter.resolve, player, session.modelPlayer)
		if not resolved or target ~= session.target then
			service.release(player, projectId)
			return false, "target"
		end

		local project = projectWithObjects(player, projectId)
		local measured, geometry, measurementReason = pcall(adapter.measure, player, target, frame, project)
		if not measured or type(geometry) ~= "table" then
			return false, if measured then measurementReason or "camera" else "camera"
		end
		if not finite(geometry.distance) then
			return false, "camera"
		elseif geometry.distance < MIN_DISTANCE then
			return false, "near"
		elseif geometry.distance > MAX_DISTANCE then
			return false, "far"
		end
		if geometry.faceVisible ~= true or geometry.cupVisible ~= true then
			return false, "blocked"
		end

		local scored, score = pcall(scoreComposition, "Model", geometry.fov, geometry.aspect, geometry.center, geometry.samples, geometry.clearCount)
		if not scored or not validScore(score) then
			return false, "composition"
		end
		if not jobs.save(player, projectId, "Model", score) then
			return false, "project"
		end
		return true, nil, score, if session.modelPlayer then session.modelPlayer.UserId else nil
	end

	function service.releaseForModel(modelPlayer)
		local released = 0
		for player, session in sessions do
			if session.modelPlayer == modelPlayer and service.release(player, session.projectId) then
				released += 1
			end
		end
		return released
	end

	jobs.onChanged(function(player, project)
		local session = sessions[player]
		if session and (not project or project.id ~= session.projectId) then
			service.release(player, session.projectId)
		end
	end)

	return service
end

return JobModelPhoto
