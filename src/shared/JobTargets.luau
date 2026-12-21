local JobTargets = {}
local paths = {
	Facade = { "VidlyAgency", "02 Cafe", "SignBoardFrame" },
	Coffee = { "VidlyAgency", "02 Cafe", "BaristaProps", "ServeCup" },
}
function JobTargets.resolve(root, objective, ownerId)
	if objective == "Model" then
		if type(ownerId) ~= "number" or ownerId % 1 ~= 0 then
			return nil
		end
		local models = root and root:FindFirstChild("VidlyJobModels")
		local owner = models and models:FindFirstChild(tostring(ownerId))
		return owner and owner:FindFirstChild("Customer")
	end
	if objective == "Facade" then
		local agency = root and root:FindFirstChild("VidlyAgency")
		local cafe = agency and agency:FindFirstChild("02 Cafe")
		return cafe and cafe:FindFirstChild("SignBoardFrame", true)
	end
	local path = paths[objective]
	if not path then return nil end
	local target = root
	for _, name in path do target = target and target:FindFirstChild(name) end
	return target
end

function JobTargets.center(target, objective)
	if not target then
		return nil
	end
	if objective ~= "Model" then
		return target:GetPivot().Position
	end
	local face = target:FindFirstChild("Head")
	local cup = target:FindFirstChild("Cup")
	if not face or not face:IsA("BasePart") or not cup then
		return nil
	end
	local cupPosition
	if cup:IsA("BasePart") then
		cupPosition = cup.Position
	elseif cup:IsA("Model") then
		cupPosition = cup:GetPivot().Position
	else
		return nil
	end
	return (face.Position + cupPosition) / 2
end

return JobTargets
