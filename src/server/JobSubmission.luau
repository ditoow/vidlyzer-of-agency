local JobSubmission = {}

local PHOTO_KEYS = { "Facade", "Coffee", "Model" }
local BASE_FEE = 40000
local QUALITY_BONUSES = { 0, 3000, 6000, 9000, 12000 }

local function validPhotoScore(value)
	return type(value) == "number" and value == value and value % 1 == 0 and value >= 0 and value <= 20
end

local function starsFor(score)
	if score >= 90 then
		return 5
	elseif score >= 75 then
		return 4
	elseif score >= 60 then
		return 3
	elseif score >= 40 then
		return 2
	end
	return 1
end

function JobSubmission.new(jobs, economy, editing, collaboration)
	local service = {}

	function service:submit(player, projectId, draft)
		local project = jobs.get(player)
		if not project or project.id ~= projectId then
			return nil, "project"
		end
		if type(project.scores) ~= "table" or type(project.photos) ~= "table" then
			return nil, "photos"
		end

		local photoKeys = if type(project.objectives) == "table" then project.objectives else PHOTO_KEYS
		local photoScores = {}
		local composition = 0
		for _, objective in photoKeys do
			local score = project.scores[objective]
			if not project.photos or project.photos[objective] ~= true or not validPhotoScore(score) then
				return nil, "photos"
			end
			photoScores[objective] = score
			composition += score
		end

		local editingScore, editingParts = editing.score(project, draft)
		if type(editingScore) ~= "number" or editingScore ~= editingScore or editingScore % 1 ~= 0
			or editingScore < 0 or editingScore > 40 or type(editingParts) ~= "table"
		then
			return nil, "editing"
		end

		local score = composition + editingScore
		local stars = starsFor(score)
		local qualityBonus = QUALITY_BONUSES[stars]
		local collaborationBonus = if collaboration then collaboration.bonusFor(player, projectId) else 0
		local reputation = if stars == 5 then 25 else 20
		local result = {
			projectId = projectId,
			name = project.name,
			score = score,
			stars = stars,
			composition = composition,
			editing = editingScore,
			photoScores = photoScores,
			photoKeys = table.clone(photoKeys),
			editingParts = editingParts,
			baseFee = BASE_FEE,
			qualityBonus = qualityBonus,
			collaborationBonus = collaborationBonus,
			payout = BASE_FEE + qualityBonus + collaborationBonus,
			reputation = reputation,
		}

		local awardAccepted = false
		local completed = jobs.complete(player, projectId, function()
			awardAccepted = economy.award(player, result.payout, result.reputation)
			return awardAccepted
		end)
		if not completed then
			return nil, if awardAccepted then "project" else "data"
		end
		return result
	end

	return service
end

return JobSubmission
