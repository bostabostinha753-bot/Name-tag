local cloneref = cloneref or function(x) return x end
local Players = cloneref(game:GetService("Players"))
local RunService = cloneref(game:GetService("RunService"))
local UIS = cloneref(game:GetService("UserInputService"))
local VirtualUser = cloneref(game:GetService("VirtualUser"))
local CoreGui = cloneref(game:GetService("CoreGui"))
local lp = Players.LocalPlayer

local env = (getgenv and getgenv()) or _G
if env.MilkEggCleanup then pcall(env.MilkEggCleanup) end

local CONFIG = {
	EggNames = { "egg", "ovo" }, -- substrings em minusculo
	CollectRange = 25,
	ScanDelay = 0.35,
	WalkSpeed = 40,
}

local state = { collect = false, teleport = false, esp = false, noclip = false, speed = false }
local alive = true
local connections = {}
local eggs = {}
local highlights = {}

local function track(conn)
	table.insert(connections, conn)
	return conn
end

local function getRoot()
	local c = lp.Character
	return c and c:FindFirstChild("HumanoidRootPart")
end

local function getHum()
	local c = lp.Character
	return c and c:FindFirstChildOfClass("Humanoid")
end

local function inCharacter(inst)
	for _, p in ipairs(Players:GetPlayers()) do
		if p.Character and inst:IsDescendantOf(p.Character) then
			return true
		end
	end
	return false
end

local function matches(inst)
	if not (inst:IsA("Model") or inst:IsA("BasePart")) then return false end
	local n = inst.Name:lower()
	for _, p in ipairs(CONFIG.EggNames) do
		if n:find(p, 1, true) then return true end
	end
	return false
end

local function getPart(egg)
	if egg:IsA("BasePart") then return egg end
	return egg.PrimaryPart or egg:FindFirstChildWhichIsA("BasePart", true)
end

local function register(inst)
	if eggs[inst] or not matches(inst) or inCharacter(inst) then return end
	if inst.Parent and eggs[inst.Parent] then return end
	eggs[inst] = true
end

for _, d in ipairs(workspace:GetDescendants()) do register(d) end
track(workspace.DescendantAdded:Connect(register))
track(workspace.DescendantRemoving:Connect(function(inst)
	eggs[inst] = nil
	if highlights[inst] then
		pcall(function() highlights[inst]:Destroy() end)
		highlights[inst] = nil
	end
end))

local function nearestEgg()
	local root = getRoot()
	if not root then return nil end
	local best, bestDist = nil, math.huge
	for egg in pairs(eggs) do
		if egg.Parent then
			local part = getPart(egg)
			if part then
				local d = (part.Position - root.Position).Magnitude
				if d < bestDist then best, bestDist = egg, d end
			end
		end
	end
	return best, bestDist
end

local function interact(egg, root)
	local function try(d)
		if d:IsA("ProximityPrompt") and type(fireproximityprompt) == "function" then
			pcall(fireproximityprompt, d)
		elseif d:IsA("ClickDetector") and type(fireclickdetector) == "function" then
			pcall(fireclickdetector, d)
		elseif d:IsA("TouchTransmitter") and type(firetouchinterest) == "function" and d.Parent then
			pcall(function()
				firetouchinterest(root, d.Parent, 0)
				task.wait()
				firetouchinterest(root, d.Parent, 1)
			end)
		end
	end
	try(egg)
	for _, d in ipairs(egg:GetDescendants()) do try(d) end
end

-- main loop
task.spawn(function()
	while alive do
		task.wait(CONFIG.ScanDelay)
		if state.collect then
			local root = getRoot()
			local egg, dist = nearestEgg()
			if root and egg then
				local part = getPart(egg)
				if state.teleport and dist > CONFIG.CollectRange * 0.5 then
					pcall(function() root.CFrame = part.CFrame + Vector3.new(0, 3, 0) end)
					dist = 3
					task.wait(0.1)
				end
				if dist <= CONFIG.CollectRange then
					interact(egg, root)
				end
			end
		end
	end
end)

-- esp
track(RunService.Heartbeat:Connect(function()
	if not state.esp then
		for egg, h in pairs(highlights) do
			pcall(function() h:Destroy() end)
			highlights[egg] = nil
		end
		return
	end
	for egg in pairs(eggs) do
		if egg.Parent and not highlights[egg] then
			local h = Instance.new("Highlight")
			h.FillColor = Color3.fromRGB(255, 230, 120)
			h.OutlineColor = Color3.fromRGB(255, 255, 255)
			h.FillTransparency = 0.5
			h.Adornee = egg
			h.Parent = CoreGui
			highlights[egg] = h
		end
	end
end))

-- noclip + speed
track(RunService.Stepped:Connect(function()
	local c = lp.Character
	if state.noclip and c then
		for _, p in ipairs(c:GetDescendants()) do
			if p:IsA("BasePart") then p.CanCollide = false end
		end
	end
	if state.speed then
		local hum = getHum()
		if hum then hum.WalkSpeed = CONFIG.WalkSpeed end
	end
end))

-- anti afk
track(lp.Idled:Connect(function()
	pcall(function()
		VirtualUser:CaptureController()
		VirtualUser:ClickButton2(Vector2.new())
	end)
end))

-- gui
local parentGui = (gethui and gethui()) or CoreGui
local gui = Instance.new("ScreenGui")
gui.Name = "MilkEgg"
gui.ResetOnSpawn = false
gui.Parent = parentGui

local main = Instance.new("Frame")
main.Size = UDim2.new(0, 220, 0, 250)
main.Position = UDim2.new(0, 40, 0.5, -125)
main.BackgroundColor3 = Color3.fromRGB(28, 28, 32)
main.BorderSizePixel = 0
main.Parent = gui
Instance.new("UICorner", main).CornerRadius = UDim.new(0, 8)

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, 0, 0, 34)
title.BackgroundColor3 = Color3.fromRGB(40, 40, 46)
title.BorderSizePixel = 0
title.Text = "  milk // egg"
title.TextXAlignment = Enum.TextXAlignment.Left
title.TextColor3 = Color3.fromRGB(235, 235, 235)
title.Font = Enum.Font.GothamBold
title.TextSize = 14
title.Parent = main
Instance.new("UICorner", title).CornerRadius = UDim.new(0, 8)

local content = Instance.new("Frame")
content.Size = UDim2.new(1, 0, 1, -42)
content.Position = UDim2.new(0, 0, 0, 40)
content.BackgroundTransparency = 1
content.Parent = main
local layout = Instance.new("UIListLayout", content)
layout.Padding = UDim.new(0, 6)
layout.HorizontalAlignment = Enum.HorizontalAlignment.Center

local ON, OFF = Color3.fromRGB(70, 140, 90), Color3.fromRGB(50, 50, 58)

local function makeToggle(label, order, cb)
	local on = false
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(1, -16, 0, 30)
	b.LayoutOrder = order
	b.BackgroundColor3 = OFF
	b.BorderSizePixel = 0
	b.Text = label .. ": off"
	b.TextColor3 = Color3.fromRGB(235, 235, 235)
	b.Font = Enum.Font.Gotham
	b.TextSize = 13
	b.Parent = content
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
	track(b.MouseButton1Click:Connect(function()
		on = not on
		b.BackgroundColor3 = on and ON or OFF
		b.Text = label .. ": " .. (on and "on" or "off")
		cb(on)
	end))
end

makeToggle("auto coletar", 1, function(v) state.collect = v end)
makeToggle("teleportar pro ovo", 2, function(v) state.teleport = v end)
makeToggle("esp ovos", 3, function(v) state.esp = v end)
makeToggle("noclip", 4, function(v) state.noclip = v end)
makeToggle("velocidade", 5, function(v)
	state.speed = v
	if not v then
		local hum = getHum()
		if hum then hum.WalkSpeed = 16 end
	end
end)

-- drag
local dragging, dragStart, startPos
track(title.InputBegan:Connect(function(i)
	if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
		dragging, dragStart, startPos = true, i.Position, main.Position
	end
end))
track(UIS.InputChanged:Connect(function(i)
	if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
		local d = i.Position - dragStart
		main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
	end
end))
track(UIS.InputEnded:Connect(function(i)
	if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
		dragging = false
	end
end))

-- cleanup
env.MilkEggCleanup = function()
	alive = false
	for _, c in ipairs(connections) do pcall(function() c:Disconnect() end) end
	for _, h in pairs(highlights) do pcall(function() h:Destroy() end) end
	pcall(function() gui:Destroy() end)
	local hum = getHum()
	if hum then hum.WalkSpeed = 16 end
-- anti kick
pcall(function()
	local oldNc
	oldNc = hookmetamethod(game, "__namecall", newcclosure(function(self, ...)
		if alive and self == lp then
			local m = getnamecallmethod()
			if type(m) == "string" and m:lower() == "kick" then
				return
			end
		end
		return oldNc(self, ...)
	end))
end)

pcall(function()
	local oldKick
	oldKick = hookfunction(lp.Kick, newcclosure(function(self, ...)
		if alive and self == lp then return end
		return oldKick(self, ...)
	end))
end)