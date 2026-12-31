-- Practice targets: each one shows its health, heals when left alone, and comes back a few seconds after it falls.
local folder = workspace:WaitForChild("PracticeDummies")
local function care(dummy)
	local spare, home = dummy:Clone(), dummy:GetPivot()
	local hum = dummy:WaitForChild("Humanoid")
	local last, struck = hum.Health, 0
	hum.HealthChanged:Connect(function(h) if h < last then struck = os.clock() end last = h end)
	task.spawn(function()
		while dummy.Parent and hum.Health > 0 do
			task.wait(0.5)
			if os.clock() - struck > 4 then
				hum.Health = hum.MaxHealth
				if (dummy:GetPivot().Position - home.Position).Magnitude > 6 then dummy:PivotTo(home) end
			end
		end
	end)
	hum.Died:Once(function()
		task.wait(3.4)
		dummy:Destroy()
		spare:PivotTo(home)
		spare.Parent = folder
		care(spare)
	end)
end
for _, d in folder:GetChildren() do care(d) end