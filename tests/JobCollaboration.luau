local JobCollaboration = require("../src/server/JobCollaboration")
local Jobs = require("../src/server/Jobs")

local time = 0
local nearby = true
local ready = {}
local awards = {}
local owner = { UserId = 101 }
local friend = { UserId = 202 }
local other = { UserId = 303 }
ready[owner] = true
ready[friend] = true
ready[other] = true

local project = assert(Jobs.accept(owner, "Ready"))
assert(Jobs.save(owner, project.id, "Facade", 20))

local collaboration = JobCollaboration.new(Jobs, {
	isReady = function(player) return ready[player] == true end,
	award = function(player, amount, reputation)
		table.insert(awards, { player = player, amount = amount, reputation = reputation })
		return ready[player] == true
	end,
}, {
	now = function() return time end,
	connected = function(player) return player.connected ~= false end,
	nearby = function() return nearby end,
	getPlayer = function(userId)
		for _, player in { owner, friend, other } do
			if player.UserId == userId and player.connected ~= false then return player end
		end
		return nil
	end,
})

assert(not collaboration.invite(owner, friend, project.id), "both object photos are required")
assert(Jobs.save(owner, project.id, "Coffee", 20))
local invitation = assert(collaboration.invite(owner, friend, project.id))
assert(invitation.eligible and invitation.cooldown == 0)
local inviter, response = collaboration.respond(friend, invitation.token, false)
assert(inviter == owner and response == "declined")
assert(not collaboration.partner(owner, project.id))

invitation = assert(collaboration.invite(owner, friend, project.id))
nearby = false
inviter, response = collaboration.respond(friend, invitation.token, true)
assert(inviter == owner and response == "distance", "acceptance must recheck distance")
nearby = true

invitation = assert(collaboration.invite(owner, friend, project.id))
inviter, response = collaboration.respond(friend, invitation.token, true)
assert(inviter == owner and response == "accepted")
assert(collaboration.partner(owner, project.id) == friend)

assert(Jobs.save(owner, project.id, "Model", 20))
local paid, reason = collaboration.photoSaved(owner, project.id, friend)
assert(paid and reason == nil)
assert(#awards == 1 and awards[1].player == friend and awards[1].amount == 8000 and awards[1].reputation == 0)
assert(collaboration.bonusFor(owner, project.id) == 8000)

local paidNpc = collaboration.photoSaved(owner, project.id, nil)
assert(not paidNpc, "the NPC photo has no model reward")
assert(collaboration.bonusFor(owner, project.id) == 0)
paid = collaboration.photoSaved(owner, project.id, friend)
assert(not paid, "restoring an already-paid model does not pay twice")
assert(collaboration.bonusFor(owner, project.id) == 8000)
assert(#awards == 1, "a model is paid at most once in a project")

paid = collaboration.photoSaved(owner, project.id, other)
assert(not paid)
assert(collaboration.bonusFor(owner, project.id) == 0, "a later model replaces final-photo eligibility")
assert(#awards == 1, "only one model is paid per project")

assert(Jobs.cancel(owner, project.id, true))
local nextProject = assert(Jobs.accept(owner, "Ready"))
assert(Jobs.save(owner, nextProject.id, "Facade", 20))
assert(Jobs.save(owner, nextProject.id, "Coffee", 20))
friend.connected = false
collaboration.playerRemoving(friend)
local friendRejoined = { UserId = friend.UserId }
ready[friendRejoined] = true
invitation = assert(collaboration.invite(owner, friendRejoined, nextProject.id))
assert(not invitation.eligible and invitation.cooldown == 180, "pair cooldown survives project cancellation")
inviter, response = collaboration.respond(friendRejoined, invitation.token, true)
assert(inviter == owner and response == "accepted", "cooldown does not prevent posing")
assert(Jobs.save(owner, nextProject.id, "Model", 20))
paid = collaboration.photoSaved(owner, nextProject.id, friendRejoined)
assert(not paid and #awards == 1 and collaboration.bonusFor(owner, nextProject.id) == 0)

time = 179
local cooldownInvite = assert(collaboration.invite(owner, friendRejoined, nextProject.id))
assert(not cooldownInvite.eligible and cooldownInvite.cooldown == 1)
assert(collaboration.respond(friendRejoined, cooldownInvite.token, false))
time = 180
cooldownInvite = assert(collaboration.invite(owner, friendRejoined, nextProject.id))
assert(cooldownInvite.eligible and cooldownInvite.cooldown == 0, "pair is eligible at 180 seconds")
assert(collaboration.respond(friendRejoined, cooldownInvite.token, false))

local third = assert(Jobs.accept(other, "Ready"))
assert(Jobs.save(other, third.id, "Facade", 10))
assert(Jobs.save(other, third.id, "Coffee", 10))
local freshFriend = { UserId = 404 }
ready[freshFriend] = true
local otherInvitation = assert(collaboration.invite(other, freshFriend, third.id))
assert(otherInvitation.eligible, "cooldown is per player pair")
freshFriend.connected = false
inviter, response = collaboration.respond(freshFriend, otherInvitation.token, true)
assert(inviter == other and response == "project", "disconnected invitee cannot accept")

local parkOwner = { UserId = 505 }
ready[parkOwner] = true
local parkProject = assert(Jobs.accept(parkOwner, "Ready", "Park", 100))
assert(Jobs.save(parkOwner, parkProject.id, "Plants", 12))
assert(Jobs.save(parkOwner, parkProject.id, "Panorama", 12))
local parkInvitee = { UserId = 506 }
ready[parkInvitee] = true
local parkInvitation = assert(collaboration.invite(parkOwner, parkInvitee, parkProject.id),
	"the same consent flow opens after both project-specific park objectives")
local parkInviter, parkResponse = collaboration.respond(parkInvitee, parkInvitation.token, true)
assert(parkInviter == parkOwner and parkResponse == "accepted")

print("Job collaboration consent, cooldown, payment, and final-photo eligibility passed")
