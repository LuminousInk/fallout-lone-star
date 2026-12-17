local talk = require(script.Parent.Talk)
local crew = {
	{
		"5864631043",
		"Cal Rusk",
		-32,
		115,
		-23,
		111,
		"I had both ears when I parked that Monaco. Take it easy past the crates.",
	},
	{
		"85549144682884",
		"Deputy Ames",
		-238,
		-48,
		-228,
		-42,
		"West truck seats four. If you find my badge under the seat, leave it there.",
	},
	{
		"6566750082",
		"Freight clerk 12",
		249,
		46,
		240,
		40,
		"Three drums received. Four on the manifest. Send the missing drum here for weighing.",
	},
}
return function(root, ground, home)
	local bank = game.ServerStorage:FindFirstChild("RoadCrewStock")
	if not bank then
		return
	end
	for _, row in crew do
		local id, name, x, z, tx, tz, line = table.unpack(row)
		local src = bank:FindFirstChild(id)
		if not src then
			continue
		end
		local model = src:Clone()
		model.Name = name
		model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
		local pivot = model:GetPivot()
		local bottom, top = math.huge, -math.huge
		for _, part in model:GetChildren() do
			if part:IsA("BasePart") and part.Transparency < 1 then
				local cf = pivot:ToObjectSpace(part.CFrame)
				local half = (
					math.abs(cf.RightVector.Y) * part.Size.X
					+ math.abs(cf.UpVector.Y) * part.Size.Y
					+ math.abs(cf.LookVector.Y) * part.Size.Z
				) / 2
				bottom = math.min(bottom, cf.Y - half)
				top = math.max(top, cf.Y + half)
			end
		end
		local scale = 6.25 / (top - bottom)
		model:ScaleTo(scale)
		local pos = ground.required(home.x + x, home.z + z)
		local aim = Vector3.new(tx - x, 0, tz - z)
		model:PivotTo(CFrame.lookAt(pos, pos + aim) * CFrame.new(0, -bottom * scale, 0))
		talk(model.UpperTorso, name, 5, function()
			return line
		end)
		model:AddTag("CountyGuide")
		model.Parent = root
	end
end
