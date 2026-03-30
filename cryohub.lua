local Rayfield = loadstring(game:HttpGet('https://sirius.menu/rayfield'))()

local Window = Rayfield:CreateWindow({
    Name = "Cryo Hub",
    LoadingTitle = "Eat The World",
    LoadingSubtitle = "By Lu4ikki",
})

-- ==================== MAIN FARM TAB ====================
local MainTab = Window:CreateTab("Main Farm", 4483362458)

local autoGrab = false
local autoEat = false
local autoSell = false
local autoSpin = false
local autoCubeAttract = false

local grabDelayNormal = 0.09
local eatDelay = 0.20
local sellDelay = 0.8
local sellThreshold = 0.95
local spinSpeed = 500
local teleportDistance = 80
local pauseAfterSell = 5

local isGrabEnabled = false

MainTab:CreateSection("Farming Functions")

MainTab:CreateToggle({ Name = "Auto Grab", CurrentValue = false, Callback = function(v) autoGrab = v end })
MainTab:CreateToggle({ Name = "Auto Eat", CurrentValue = false, Callback = function(v) autoEat = v end })
MainTab:CreateToggle({ Name = "Auto Sell", CurrentValue = false, Callback = function(v) autoSell = v end })
MainTab:CreateToggle({ Name = "Auto Spin", CurrentValue = false, Callback = function(v) autoSpin = v end })
MainTab:CreateToggle({ Name = "Auto Cube Attractor", CurrentValue = false, Callback = function(v) autoCubeAttract = v end })

MainTab:CreateSection("Settings")

MainTab:CreateSlider({ Name = "Sell Threshold (%)", Range = {80, 99}, Increment = 1, CurrentValue = 95, Callback = function(v) sellThreshold = v/100 end })
MainTab:CreateSlider({ Name = "Teleport Back Distance", Range = {30, 120}, Increment = 5, CurrentValue = 80, Callback = function(v) teleportDistance = v end })

-- ==================== AUTO BUY TAB ====================
local AutoBuyTab = Window:CreateTab("Auto Buy", 4483362458)

local upgradesToBuy = {}

local upgradeList = {
    "MaxSize", "PullSpeed", "Magnet", "Luck", "TokenMultiplier", "CubeMultiplier"
}

for _, upgradeName in ipairs(upgradeList) do
    AutoBuyTab:CreateToggle({
        Name = "Auto Buy " .. upgradeName,
        CurrentValue = false,
        Callback = function(v)
            upgradesToBuy[upgradeName] = v
        end,
    })
end

-- ==================== CORE LOGIC ====================
local player = game.Players.LocalPlayer
local EventsFolder = workspace:WaitForChild(player.Name):WaitForChild("Events")

local GrabRemote = EventsFolder:WaitForChild("Grab")
local EatRemote = EventsFolder:WaitForChild("Eat")
local SellRemote = EventsFolder:WaitForChild("Sell")

local MaxSize = player:WaitForChild("Upgrades"):WaitForChild("MaxSize")
local CurrentSize = nil
local MapTime = game:GetService("ReplicatedStorage").ServerSettings.MapTime
local Tokens = player:WaitForChild("Tokens")

-- Update CurrentSize
player.CharacterAdded:Connect(function(char)
    task.wait(1)
    CurrentSize = char:WaitForChild("Size", 5)
end)
if player.Character then
    CurrentSize = player.Character:WaitForChild("Size", 3)
end

-- Initial Sell + Teleport to Center
task.spawn(function()
    task.wait(2)
    pcall(function() SellRemote:FireServer() end)
    if player.Character and player.Character:FindFirstChild("HumanoidRootPart") then
        player.Character.HumanoidRootPart.CFrame = CFrame.new(0, 100, 0)
    end
end)

-- MapTime Control
MapTime.Changed:Connect(function(timeLeft)
    if timeLeft == -1 then
        isGrabEnabled = false
    elseif timeLeft > 0 and not isGrabEnabled then
        task.wait(5)
        isGrabEnabled = true
    end
end)

-- Auto Grab
spawn(function()
    while true do
        if autoGrab and isGrabEnabled then
            pcall(function() GrabRemote:FireServer() end)
            task.wait(grabDelayNormal)
        else
            task.wait(0.2)
        end
    end
end)

-- Auto Eat
spawn(function()
    while true do
        if autoEat and isGrabEnabled then
            pcall(function() EatRemote:FireServer() end)
        end
        task.wait(eatDelay)
    end
end)

-- Auto Sell + Teleport Back
spawn(function()
    while true do
        if autoSell and CurrentSize and MaxSize.Value > 0 and isGrabEnabled then
            local progress = CurrentSize.Value / MaxSize.Value
            if progress >= sellThreshold then
                pcall(function()
                    SellRemote:FireServer()
                    if player.Character and player.Character:FindFirstChild("HumanoidRootPart") then
                        local hrp = player.Character.HumanoidRootPart
                        local backward = hrp.CFrame.LookVector * -teleportDistance
                        hrp.CFrame = hrp.CFrame + Vector3.new(backward.X, 0, backward.Z)
                    end
                end)

                isGrabEnabled = false
                task.wait(pauseAfterSell)
                isGrabEnabled = true
            end
        end
        task.wait(0.4)
    end
end)

-- Auto Spin
spawn(function()
    while true do
        if autoSpin and autoGrab and isGrabEnabled and player.Character then
            local hrp = player.Character:FindFirstChild("HumanoidRootPart")
            if hrp then
                hrp.CFrame = hrp.CFrame * CFrame.Angles(0, math.rad(spinSpeed * 0.016), 0)
            end
        end
        task.wait(0.016)
    end
end)

-- Auto Cube Attractor
spawn(function()
    while true do
        if autoCubeAttract then
            pcall(function()
                local character = player.Character
                if not character then return end
                local torso = character:FindFirstChild("Torso") or character:FindFirstChild("UpperTorso") or character:FindFirstChild("HumanoidRootPart")
                if not torso then return end

                for _, obj in ipairs(workspace:GetChildren()) do
                    if obj.Name == "Cube" then
                        local part = obj:FindFirstChild("Visual") or obj.PrimaryPart or obj:FindFirstChildWhichIsA("BasePart")
                        if part then
                            local dist = (part.Position - torso.Position).Magnitude
                            if dist < 12 and dist > 4 then
                                local direction = (torso.Position - part.Position).Unit
                                part.CFrame = part.CFrame:Lerp(CFrame.new(part.Position + direction * (dist * 0.18)), 0.65)
                            end
                        end
                    end
                end
            end)
        end
        task.wait(0.025)
    end
end)

-- ==================== AUTO BUY UPGRADES (с проверкой токенов) ====================
spawn(function()
    while true do
        if player:FindFirstChild("Upgrades") and player:FindFirstChild("Tokens") then
            for upgradeName, enabled in pairs(upgradesToBuy) do
                if enabled then
                    local upgradeValue = player.Upgrades:FindFirstChild(upgradeName)
                    if upgradeValue then
                        local ItemInfo = game.ReplicatedStorage:FindFirstChild("ItemInfo")
                        if ItemInfo and ItemInfo.Upgrades and ItemInfo.Upgrades[upgradeName] then
                            local upgradeInfo = ItemInfo.Upgrades[upgradeName]
                            local nextPrice = upgradeInfo.priceFunction(upgradeValue.Value + 1)

                            -- Проверка на наличие токенов
                            if Tokens.Value >= nextPrice then
                                pcall(function()
                                    game.ReplicatedStorage.Events.PurchaseEvent:FireServer(upgradeName)
                                end)
                            end
                        end
                    end
                end
            end
        end
        task.wait(1.5) -- проверяем каждые 1.5 секунды
    end
end)

Rayfield:Notify({
    Title = "Cryo Hub Loaded",
    Content = "Thanks For Using My Script 😘",
    Duration = 8,
})
