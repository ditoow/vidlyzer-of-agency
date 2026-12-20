--!strict
-- Menghubungkan siklus hidup pemain ke EconomyService dan membayar gaji pasif.

local Players = game:GetService("Players")

local EconomyService = require(script.Parent.EconomyService)

local SALARY_AMOUNT = 5_000
local SALARY_INTERVAL = 60

local function onPlayerAdded(player: Player)
	if not EconomyService.openSession(player) then
		return
	end

	-- Hitungan gaji baru mulai saat pemain benar-benar sudah masuk game.
	while player.Parent and player.Presence ~= Enum.PlayerPresence.Connected do
		task.wait(1)
	end

	while player.Parent do
		task.wait(SALARY_INTERVAL)
		EconomyService.add(player, SALARY_AMOUNT)
	end
end

Players.PlayerAdded:Connect(onPlayerAdded)
Players.PlayerRemoving:Connect(EconomyService.closeSession)
for _, player in Players:GetPlayers() do
	task.spawn(onPlayerAdded, player)
end

game:BindToClose(EconomyService.closeAll)
