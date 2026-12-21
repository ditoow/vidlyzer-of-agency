-- Consent, one-time model pay, and the photographer bonus for a project.
local JobCollaboration = {}

local INVITE_LIFETIME = 30
local PAIR_COOLDOWN = 180
local MODEL_PAYMENT = 8000
local PHOTOGRAPHER_BONUS = 8000

local function pairKey(firstId, secondId)
	if firstId < secondId then
		return `{firstId}:{secondId}`
	end
	return `{secondId}:{firstId}`
end

function JobCollaboration.new(jobs, economy, options)
	options = options or {}
	local now = options.now or time
	local connected = options.connected or function(player)
		return player ~= nil
	end
	local nearby = options.nearby or function()
		return true
	end
	local getPlayer = options.getPlayer or function()
		return nil
	end
	local invitesByTarget = {}
	local invitesByOwner = {}
	local projectStates = {}
	local lastPaidAt = {}
	local inviteSerial = 0
	local service = {}

	function service.isNearby(owner, target)
		return nearby(owner, target) == true
	end

	function service.setPartnerEnded(listener)
		options.onPartnerEnded = listener
	end

	local function projectFor(owner, projectId)
		local project = jobs.get(owner)
		if not project or project.id ~= projectId or type(project.objectives) ~= "table" then
			return nil
		end
		for _, objective in project.objectives do
			if objective ~= "Model" and project.photos[objective] ~= true then
				return nil
			end
		end
		return project
	end

	local function stateFor(owner, projectId, create)
		local state = projectStates[owner]
		if state and state.projectId == projectId then
			return state
		end
		if not create then
			return nil
		end
		state = {
			projectId = projectId,
			partnerUserId = nil,
			paidModelUserId = nil,
			finalModelUserId = nil,
		}
		projectStates[owner] = state
		return state
	end

	local function clearInvite(record)
		if invitesByTarget[record.target] == record then
			invitesByTarget[record.target] = nil
		end
		if invitesByOwner[record.owner] == record then
			invitesByOwner[record.owner] = nil
		end
	end

	local function endPartner(owner, state, reason)
		local userId = state.partnerUserId
		if not userId then
			return
		end
		state.partnerUserId = nil
		if options.onPartnerEnded then
			pcall(options.onPartnerEnded, owner, userId, state.projectId, reason)
		end
	end

	local function remainingFor(firstId, secondId)
		local key = pairKey(firstId, secondId)
		local paidAt = lastPaidAt[key]
		if not paidAt then
			return 0
		end
		local remaining = paidAt + PAIR_COOLDOWN - now()
		if remaining <= 0 then
			lastPaidAt[key] = nil
			return 0
		end
		return remaining
	end

	local function canPay(firstId, secondId, modelPlayer)
		return remainingFor(firstId, secondId) <= 0 and economy.isReady(modelPlayer)
	end

	function service.invite(owner, target, projectId)
		if owner == target or not connected(owner) or not connected(target) then
			return nil, "player"
		end
		if type(owner.UserId) ~= "number" or type(target.UserId) ~= "number" then
			return nil, "player"
		end
		if not projectFor(owner, projectId) then
			return nil, "project"
		end
		if not nearby(owner, target) then
			return nil, "distance"
		end
		local state = stateFor(owner, projectId, false)
		if state and state.partnerUserId and state.partnerUserId ~= target.UserId then
			return nil, "busy"
		end
		for activeOwner, activeState in projectStates do
			if activeOwner ~= owner and activeState.partnerUserId == target.UserId then
				return nil, "busy"
			end
		end
		local current = invitesByOwner[owner]
		if current and current.expiresAt > now() then
			return nil, "pending"
		elseif current then
			clearInvite(current)
		end
		current = invitesByTarget[target]
		if current and current.expiresAt > now() then
			return nil, "busy"
		elseif current then
			clearInvite(current)
		end

		inviteSerial += 1
		local record = {
			token = tostring(inviteSerial),
			owner = owner,
			target = target,
			projectId = projectId,
			expiresAt = now() + INVITE_LIFETIME,
		}
		invitesByOwner[owner] = record
		invitesByTarget[target] = record
		local remaining = remainingFor(owner.UserId, target.UserId)
		return {
			token = record.token,
			eligible = canPay(owner.UserId, target.UserId, target),
			cooldown = remaining,
		}
	end

	function service.respond(target, token, accept)
		local record = invitesByTarget[target]
		if not record or record.token ~= token or record.expiresAt <= now() then
			if record then
				clearInvite(record)
			end
			return nil, "expired"
		end
		clearInvite(record)
		if not accept then
			return record.owner, "declined"
		end
		if not connected(record.owner) or not connected(target) or not projectFor(record.owner, record.projectId) then
			return record.owner, "project"
		end
		if not nearby(record.owner, target) then
			return record.owner, "distance"
		end
		local state = stateFor(record.owner, record.projectId, true)
		if state.partnerUserId and state.partnerUserId ~= target.UserId then
			return record.owner, "busy"
		end
		for activeOwner, activeState in projectStates do
			if activeOwner ~= record.owner and activeState.partnerUserId == target.UserId then
				return record.owner, "busy"
			end
		end
		state.partnerUserId = target.UserId
		return record.owner, "accepted", canPay(record.owner.UserId, target.UserId, target),
			remainingFor(record.owner.UserId, target.UserId)
	end

	function service.partner(owner, projectId)
		local state = stateFor(owner, projectId, false)
		if not state or not state.partnerUserId then
			return nil
		end
		local target = getPlayer(state.partnerUserId)
		if not target or not connected(target) then
			return nil
		end
		return target
	end

	-- Called only after JobModelPhoto has validated the shot and Jobs.save accepted it.
	function service.photoSaved(owner, projectId, modelPlayer)
		local project = projectFor(owner, projectId)
		if not project or project.photos.Model ~= true then
			return false, "project"
		end
		local state = stateFor(owner, projectId, true)
		local modelUserId = if modelPlayer and connected(modelPlayer) then modelPlayer.UserId else nil
		state.finalModelUserId = modelUserId
		if not modelPlayer or not modelUserId or state.paidModelUserId then
			return false, nil, remainingFor(owner.UserId, modelUserId or owner.UserId)
		end
		local remaining = remainingFor(owner.UserId, modelUserId)
		if remaining > 0 or not economy.isReady(modelPlayer) then
			return false, nil, remaining
		end
		if not economy.award(modelPlayer, MODEL_PAYMENT, 0) then
			return false, "data", 0
		end
		state.paidModelUserId = modelUserId
		lastPaidAt[pairKey(owner.UserId, modelUserId)] = now()
		return true, nil, 0
	end

	function service.bonusFor(owner, projectId)
		local state = stateFor(owner, projectId, false)
		if state and state.paidModelUserId and state.finalModelUserId == state.paidModelUserId then
			return PHOTOGRAPHER_BONUS
		end
		return 0
	end

	function service.endPartner(target)
		for owner, state in projectStates do
			if state.partnerUserId == target.UserId then
				local projectId = state.projectId
				endPartner(owner, state, "left")
				return owner, projectId
			end
		end
		return nil
	end

	function service.playerRemoving(player)
		local record = invitesByTarget[player] or invitesByOwner[player]
		if record then
			clearInvite(record)
		end
		local state = projectStates[player]
		if state then
			endPartner(player, state, "owner-left")
		end
		for owner, ownerState in projectStates do
			if ownerState.partnerUserId == player.UserId then
				endPartner(owner, ownerState, "left")
			end
		end
	end

	jobs.onChanged(function(owner, project)
		local state = projectStates[owner]
		if state and (not project or state.projectId ~= project.id) then
			endPartner(owner, state, "project")
			projectStates[owner] = nil
		end
		local record = invitesByOwner[owner]
		if record and (not project or record.projectId ~= project.id) then
			clearInvite(record)
		end
	end)

	return service
end

return JobCollaboration
