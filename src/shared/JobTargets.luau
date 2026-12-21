local JobTargets = {}
local paths = {
	Facade = { "VidlyAgency", "02 Cafe", "SignBoardFrame" },
	Coffee = { "VidlyAgency", "02 Cafe", "BaristaProps", "ServeCup" },
	Panorama = { "VidlyAgency", "11 Taman Literasi", "Wayfinding", "Sign Taman" },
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
	if objective == "Plants" then
		local agency = root and root:FindFirstChild("VidlyAgency")
		local park = agency and agency:FindFirstChild("11 Taman Literasi")
		local pathsFolder = park and park:FindFirstChild("Paths")
		return pathsFolder and pathsFolder:FindFirstChild("Planting bed", true)
	end
	local path = paths[objective]
	if not path then return nil end
	local target = root
	for _, name in path do target = target and target:FindFirstChild(name) end
	return target
end

function JobTargets.center(target, objective, kind)
	if not target then
		return nil
	end
	if objective ~= "Model" then
		return target:GetPivot().Position
	end
	local face = target:FindFirstChild("Head")
	if not face or not face:IsA("BasePart") then
		return nil
	end
	if kind == "Park" then
		local body = target:FindFirstChild("UpperTorso") or target:FindFirstChild("Torso") or target:FindFirstChild("HumanoidRootPart")
		if not body or not body:IsA("BasePart") then return nil end
		return (face.Position + body.Position) / 2
	end
	local cup = target:FindFirstChild("Cup")
	if not cup then return nil end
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
