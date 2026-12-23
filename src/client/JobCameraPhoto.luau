local Photo = {}

-- sight is nil, "blocked", or "turned"; framing and distance hints come first.
function Photo.problem(inFrame, distance, sight, minDistance, maxDistance)
	if not inFrame then
		return "object"
	end
	if distance < minDistance then
		return "near"
	elseif distance > maxDistance then
		return "far"
	end
	return sight
end

function Photo.new()
	local saved = {}
	local submitting = {}
	local album = {}
	local pending

	function album:discard()
		pending = nil
	end

	function album:clear()
		self:discard()
		table.clear(saved)
		table.clear(submitting)
	end

	function album:get(id)
		return saved[id]
	end

	function album:beginCapture(id, frame)
		local shot = { frame = frame }
		pending = shot

		function shot:preview(image)
			if pending ~= self or self.image or not image or image == "" then
				return false
			end
			self.image = image
			return true
		end

		function shot:save(approve)
			if pending ~= self or not self.image or submitting[id] then
				return false
			end
			pending = nil
			if approve then
				-- A confirmed save can outlive the view on respawn, but never its project.
				submitting[id] = self
				local ok, accepted, reason = pcall(approve, frame)
				if submitting[id] ~= self then return false end
				submitting[id] = nil
				if not ok or accepted ~= true then
					return false, if ok then reason else nil
				end
			end
			saved[id] = { image = self.image, frame = frame }
			return true
		end

		return shot
	end

	return album
end

return Photo
