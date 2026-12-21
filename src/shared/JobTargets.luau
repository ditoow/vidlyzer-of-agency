local JobTargets = {}
local paths = {
	Facade = { "VidlyAgency", "02 Cafe", "SignBoardFrame" },
	Coffee = { "VidlyAgency", "02 Cafe", "BaristaProps", "ServeCup" },
}
function JobTargets.resolve(root, objective)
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
return JobTargets
