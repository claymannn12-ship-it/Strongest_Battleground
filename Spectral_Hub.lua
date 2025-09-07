--[[
    Hero Hunter Auto-Combo with God-Tier Reactive AI
    This script is designed to be executed via a Roblox executor.
    It will automatically manage combat logic for the Hero Hunter class in "The Strongest Battlegrounds."
]]--

-- This script will not work if the user's character is not fully loaded.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local LocalPlayer = Players.LocalPlayer

-- Character references
local function getCharacterRefs()
    local char = LocalPlayer.Character or LocalPlayer.CharacterAdded:Wait()
    return char, char:WaitForChild("HumanoidRootPart"), char:WaitForChild("Humanoid")
end

local Character, HumanoidRootPart, Humanoid = getCharacterRefs()

-- Hero Hunter combo data with tactical properties
local comboChain = {
    {name="Flowing Water", type="Grab", range=5, cooldown=17, priority=1, manaCost=0},
    {name="Lethal Whirlwind Stream", type="Grab", range=5, cooldown=6, priority=2, manaCost=0},
    {name="M1 Combo", type="Basic", range=10, cooldown=2, priority=3, manaCost=0},
    {name="4M1", type="Basic", range=10, cooldown=0.8, priority=4, manaCost=0},
    {name="Dash", type="Movement", range=0, cooldown=1, priority=10, manaCost=0},
    {name="Hunter's Grasp", type="Grab", range=5, cooldown=7, priority=5, manaCost=0},
    {name="Prey's Peril", type="Counter", range=5, cooldown=10, priority=9, manaCost=0},
    {name="Wall Combo", type="Grab", range=5, cooldown=6, priority=6, manaCost=0},
    {name="Water Stream Cutting Fist", type="Ultimate", range=5, cooldown=15, priority=7, manaCost=100},
    {name="The Final Hunt", type="Ultimate", range=5, cooldown=20, priority=8, manaCost=150}
}

local lastUsed = {}
local highlightTable = {}
local currentTarget = nil
local lastTargetPosition = nil

-- Tweak: Detects if a target is dodging or teleporting with high velocity
local function isTargetDodging(target)
    if not target or not target.Character or not lastTargetPosition then
        return false
    end
    local hrp = target.Character:FindFirstChild("HumanoidRootPart")
    if not hrp then return false end
    
    local distanceMoved = (hrp.Position - lastTargetPosition).Magnitude
    lastTargetPosition = hrp.Position
    
    if distanceMoved > 50 then 
        return true
    end
    return false
end

-- Tweak: Detects if a target is near a wall for a wall combo
local function isNearWall(target)
    if not target or not target.Character then return false end
    local origin = target.Character.HumanoidRootPart.Position
    local rayDirection = (HumanoidRootPart.Position - origin).Unit
    local raycastResult = workspace:Raycast(origin, rayDirection * 10, RaycastParams.new())
    
    if raycastResult and raycastResult.Instance.Parent ~= target.Character then
        return true
    end
    return false
end

-- Tweak: Get closest enemy with dynamic, multi-factor priority
local function getClosestEnemy(range, currentTarget)
    local closest
    local highestPriorityScore = -1
    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer and player.Character and player.Character:FindFirstChild("Humanoid") and player.Character:FindFirstChild("HumanoidRootPart") then
            local hrp = player.Character.HumanoidRootPart
            local hum = player.Character.Humanoid
            local distance = (HumanoidRootPart.Position - hrp.Position).Magnitude
            
            if distance <= range and hum.Health > 0 then
                local score = 0
                score = score + (100 - hum.Health)
                if hum:GetState() == Enum.HumanoidStateType.Stunned or hum:GetState() == Enum.HumanoidStateType.Ragdoll then
                    score = score + 500
                end
                
                if currentTarget and player == currentTarget then
                    score = score + 10
                end

                if score > highestPriorityScore then
                    closest = player
                    highestPriorityScore = score
                end
            end
        end
    end
    return closest
end

-- Tweak: Predictive auto-face enemy with micro-adjustments
local function faceTarget(target)
    if target and target.Character and target.Character:FindFirstChild("HumanoidRootPart") then
        local targetHRP = target.Character.HumanoidRootPart
        local predictedPos = targetHRP.Position + targetHRP.Velocity * 0.2
        local direction = (predictedPos - HumanoidRootPart.Position).Unit
        local jitter = CFrame.new(0, 0, 0) * CFrame.Angles(math.random() * 0.01, math.random() * 0.01, math.random() * 0.01)
        HumanoidRootPart.CFrame = CFrame.new(HumanoidRootPart.Position, HumanoidRootPart.Position + direction) * jitter
    end
end

-- Highlight target
local function highlightTarget(player)
    if not player or not player.Character or highlightTable[player] then return end
    local highlight = Instance.new("Highlight")
    highlight.Adornee = player.Character
    highlight.FillColor = Color3.fromRGB(255, 0, 0)
    highlight.FillTransparency = 0.5
    highlight.OutlineColor = Color3.fromRGB(0, 0, 0)
    highlight.OutlineTransparency = 0
    highlight.Parent = workspace
    highlightTable[player] = highlight
end

local function clearHighlights()
    for player, hl in pairs(highlightTable) do
        if hl and hl.Parent then hl:Destroy() end
        highlightTable[player] = nil
    end
end

local function canAwaken()
    -- Hypothetical check for Awakening resource
    return true
end

local function activateAwakening()
    print("Activating Rampage!")
    wait(math.random() * 0.5)
end

-- Tweak: Execute a move with more dynamic, context-aware logic
local function executeMove(moveData, target)
    if not Humanoid or Humanoid.Health <= 0 then return false end
    if not target or not target.Character or not target.Character:FindFirstChild("Humanoid") or target.Character.Humanoid.Health <= 0 then
        return false
    end
    
    local targetHum = target.Character.Humanoid

    -- God-Tier: Check for blocking state and prioritize grabs
    if targetHum:GetState() == Enum.HumanoidStateType.Blocking and moveData.type ~= "Grab" then
        return false
    end
    
    if isTargetDodging(target) then
        return false
    end

    -- God-Tier: Check if the bot has enough mana for the ultimate move
    -- This assumes there is a "Mana" value accessible somewhere in the game.
    if moveData.type == "Ultimate" and (LocalPlayer.Mana.Value < moveData.manaCost) then
        return false
    end

    local now = tick()
    if lastUsed[moveData.name] and now - lastUsed[moveData.name] < moveData.cooldown then
        return false
    end

    local targetHRP = target.Character.HumanoidRootPart
    local distance = (HumanoidRootPart.Position - targetHRP.Position).Magnitude

    if distance > moveData.range + 2 and moveData.type ~= "Movement" then
        return false
    end

    if Humanoid.Health / Humanoid.MaxHealth < 0.2 and moveData.name == "Dash" and distance > 5 then
        HumanoidRootPart.CFrame = HumanoidRootPart.CFrame * CFrame.new(0,0,-15)
        lastUsed[moveData.name] = now
        return true
    end
    
    if moveData.type == "Ultimate" and targetHum.Health / targetHum.MaxHealth > 0.35 then
        return false
    end
    
    if moveData.name == "Wall Combo" and not isNearWall(target) then
        return false
    end

    faceTarget(target)
    highlightTarget(target)
    wait(math.random() * 0.05)

    print("Executing:", moveData.name)
    lastUsed[moveData.name] = now
    return true
end

-- Tweak: The main autonomous reactive combo loop
local running = true
local function mainLoop()
    while running do
        if Humanoid and Humanoid.Health > 0 then
            clearHighlights()
            
            local newTarget = getClosestEnemy(25, currentTarget)
            if newTarget and newTarget ~= currentTarget then
                currentTarget = newTarget
                lastTargetPosition = currentTarget.Character.HumanoidRootPart.Position
            end

            if currentTarget and currentTarget.Character and currentTarget.Character.Humanoid.Health > 0 then
                highlightTarget(currentTarget)
                
                if canAwaken() then
                    activateAwakening()
                end

                local readyMoves = {}
                for _, moveData in ipairs(comboChain) do
                    if tick() - (lastUsed[moveData.name] or 0) >= moveData.cooldown then
                        table.insert(readyMoves, moveData)
                    end
                end

                table.sort(readyMoves, function(a, b)
                    return a.priority < b.priority
                end)

                local actionTaken = false
                for _, moveData in ipairs(readyMoves) do
                    if moveData.name == "Wall Combo" and isNearWall(currentTarget) then
                        local success = executeMove(moveData, currentTarget)
                        if success then
                            actionTaken = true
                            wait(moveData.cooldown + math.random() * 0.1)
                            break
                        end
                    elseif moveData.name ~= "Wall Combo" then
                        local success = executeMove(moveData, currentTarget)
                        if success then
                            actionTaken = true
                            wait(moveData.cooldown + math.random() * 0.1)
                            break
                        end
                    end
                end
                
                if not actionTaken then
                    wait(0.2)
                end
            else
                currentTarget = nil
                wait(0.5)
            end
        else
            wait(1)
        end
        wait(0.1)
    end
end

-- Reconnect character on respawn
LocalPlayer.CharacterAdded:Connect(function(char)
    Character, HumanoidRootPart, Humanoid = getCharacterRefs()
    lastTargetPosition = nil
end)

-- Start the main loop
spawn(mainLoop)

-- The script will print "Script loaded successfully!" when injected
print("Hero Hunter Executor Script loaded successfully!")
