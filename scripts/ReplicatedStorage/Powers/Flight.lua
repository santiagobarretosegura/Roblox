-- Where a thrown attack goes. The picture and the damage both use this, so they always land in the same spot.
local Flight = {}

-- walls and floor stop it exactly on the line; characters are easier to hit (radius)
function Flight.path(from, dir, reach, radius, ignore)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignore
	local line = workspace:Raycast(from, dir * reach, params)
	local far = line and line.Distance or reach
	for _ = 1, 8 do
		local hit = workspace:Spherecast(from, radius, dir * far, params)
		if not hit then break end
		local model = hit.Instance:FindFirstAncestorOfClass("Model")
		if model and model:FindFirstChildOfClass("Humanoid") then
			far = hit.Distance
			break
		end
		params:AddToFilter(hit.Instance)
	end
	return from + dir * math.max(0.5, far - 0.4)
end

return Flight
