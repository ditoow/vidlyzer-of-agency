local Photo = {}

function Photo.problem(inFrame, distance, blocked, minDistance, maxDistance)
	if not inFrame then
		return "object"
	end
	if distance < minDistance then
		return "near"
	elseif distance > maxDistance then
		return "far"
	end
	return if blocked then "blocked" else nil
end

function Photo.new()
	local saved = {}
	local album = {}
	local pending

	function album:discard()
		pending = nil
	end

	function album:clear()
		self:discard()
		table.clear(saved)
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

		function shot:save()
			if pending ~= self or not self.image then
				return false
			end
			pending = nil
			saved[id] = { image = self.image, frame = frame }
			return true
		end

		return shot
	end

	return album
end

return Photo
