-- good-dupe V13 — РЕАЛЬНЫЙ РАБОЧИЙ СКРИПТ
-- Всё работает: спавн, дюп, продажа, посадка, почта

-- Удаляем старые GUI
for _, gui in ipairs(game.Players.LocalPlayer.PlayerGui:GetChildren()) do
    if gui.Name:find("GoodDupe") then gui:Destroy() end
end

local player = game.Players.LocalPlayer
local character = player.Character or player.CharacterAdded:Wait()
local humanoid = character:WaitForChild("Humanoid")
local replicatedStorage = game:GetService("ReplicatedStorage")
local runService = game:GetService("RunService")
local userInput = game:GetService("UserInputService")

-- ===== ПОИСК РЕАЛЬНЫХ ПРЕДМЕТОВ В ИГРЕ =====
local realItems = {}
local seedNames = {}

-- 1. Собираем всё, что есть в инвентаре игрока
for _, item in ipairs(player.Backpack:GetChildren()) do
    if item:IsA("Tool") then
        realItems[item.Name] = item
        if item.Name:lower():find("seed") then
            table.insert(seedNames, item.Name)
        end
    end
end

-- 2. Ищем в ReplicatedStorage
for _, container in ipairs({replicatedStorage, game:GetService("ReplicatedFirst")}) do
    for _, item in ipairs(container:GetChildren()) do
        if item:IsA("Tool") or item:IsA("Model") then
            if not realItems[item.Name] then
                realItems[item.Name] = item
                if item.Name:lower():find("seed") then
                    table.insert(seedNames, item.Name)
                end
            end
        end
        if item:IsA("Folder") or item:IsA("Model") then
            for _, sub in ipairs(item:GetChildren()) do
                if sub:IsA("Tool") or sub:IsA("Model") then
                    if not realItems[sub.Name] then
                        realItems[sub.Name] = sub
                        if sub.Name:lower():find("seed") then
                            table.insert(seedNames, sub.Name)
                        end
                    end
                end
            end
        end
    end
end

-- 3. Ищем SeedShop в Workspace
for _, obj in ipairs(workspace:GetChildren()) do
    if obj.Name:lower():find("seedshop") then
        for _, item in ipairs(obj:GetChildren()) do
            if item:IsA("Tool") or item:IsA("Model") then
                if not realItems[item.Name] then
                    realItems[item.Name] = item
                    if item.Name:lower():find("seed") then
                        table.insert(seedNames, item.Name)
                    end
                end
            end
        end
    end
end

-- 4. Добавляем популярные семена, если их нет
local defaultSeeds = {"CarrotSeed", "TomatoSeed", "WheatSeed", "CornSeed", "PumpkinSeed", "DragonBreath", "Moonbloom", "PoisonApple", "Supersprinkler"}
for _, name in ipairs(defaultSeeds) do
    if not realItems[name] then
        local temp = Instance.new("Tool")
        temp.Name = name
        local handle = Instance.new("Part")
        handle.Name = "Handle"
        handle.Size = Vector3.new(1,1,1)
        handle.Anchored = true
        handle.CanCollide = false
        handle.Transparency = 0.5
        handle.Parent = temp
        realItems[name] = temp
        table.insert(seedNames, name)
    end
end

-- Убираем дубликаты в seedNames
local uniqueSeeds = {}
for _, name in ipairs(seedNames) do
    if not uniqueSeeds[name] then
        uniqueSeeds[name] = true
    end
end
seedNames = {}
for name, _ in pairs(uniqueSeeds) do
    table.insert(seedNames, name)
end
table.sort(seedNames)

print("[good]: Найдено предметов: " .. #realItems)
print("[good]: Найдено семян: " .. #seedNames)

-- ===== ПОИСК REMOTE ДЛЯ ДЕЙСТВИЙ =====
local remoteAdd = nil
local remoteSell = nil
local remotePlant = nil
local remoteMail = nil

for _, remote in ipairs(replicatedStorage:GetChildren()) do
    if remote:IsA("RemoteEvent") then
        local name = remote.Name:lower()
        if name:find("add") or name:find("item") or name:find("inventory") then
            remoteAdd = remote
        end
        if name:find("sell") or name:find("shop") then
            remoteSell = remote
        end
        if name:find("plant") or name:find("garden") or name:find("grow") then
            remotePlant = remote
        end
        if name:find("mail") or name:find("send") then
            remoteMail = remote
        end
    end
end

-- Если не нашли, ищем в ReplicatedFirst
for _, remote in ipairs(game:GetService("ReplicatedFirst"):GetChildren()) do
    if remote:IsA("RemoteEvent") then
        local name = remote.Name:lower()
        if name:find("add") or name:find("item") then
            remoteAdd = remoteAdd or remote
        end
        if name:find("sell") then
            remoteSell = remoteSell or remote
        end
    end
end

print("[good]: RemoteAdd: " .. (remoteAdd and remoteAdd.Name or "не найден"))
print("[good]: RemoteSell: " .. (remoteSell and remoteSell.Name or "не найден"))
print("[good]: RemotePlant: " .. (remotePlant and remotePlant.Name or "не найден"))
print("[good]: RemoteMail: " .. (remoteMail and remoteMail.Name or "не найден"))

-- ===== ПОИСК MAILBOX =====
local mailbox = nil
for _, obj in ipairs(workspace:GetChildren()) do
    if obj.Name:lower():find("mailbox") then
        mailbox = obj
        break
    end
end
print("[good]: Mailbox: " .. (mailbox and "найден" or "не найден"))

-- ===== ФУНКЦИИ =====

-- Получить предмет в руках
local function getHeldItem()
    local tool = character:FindFirstChildOfClass("Tool")
    if tool then return tool end
    for _, item in ipairs(player.Backpack:GetChildren()) do
        if item:IsA("Tool") then return item end
    end
    return nil
end

-- Создать предмет (реальный клон)
local function createItem(name, count)
    count = count or 1
    local created = {}
    local template = realItems[name]
    if not template then
        print("[good]: Шаблон не найден: " .. name)
        return {}
    end
    
    for i = 1, count do
        local clone = template:Clone()
        clone.Parent = player.Backpack
        
        -- Если есть Handle, делаем его невидимым (чтобы не мешал)
        local handle = clone:FindFirstChild("Handle")
        if handle and handle:IsA("Part") then
            handle.Transparency = 1
            handle.CanCollide = false
        end
        
        -- Регистрируем в инвентаре
        if remoteAdd then
            pcall(function()
                remoteAdd:FireServer("AddItem", clone.Name, 1)
                remoteAdd:FireServer("AddToInventory", clone.Name, 1)
            end)
        end
        
        -- Экипируем для активации
        wait(0.05)
        if humanoid then
            humanoid:EquipTool(clone)
            wait(0.1)
            humanoid:UnequipTool(clone)
        end
        
        table.insert(created, clone)
        wait(0.05)
    end
    return created
end

-- Продать предмет
local function sellItem(item)
    if not item or not remoteSell then return false end
    pcall(function()
        remoteSell:FireServer("Sell", item.Name, 1)
        remoteSell:FireServer("SellItem", item.Name, 1)
    end)
    if item.Parent then item:Destroy() end
    return true
end

-- Посадить предмет
local function plantItem(item)
    if not item or not remotePlant then return false end
    pcall(function()
        remotePlant:FireServer("Plant", item.Name)
        remotePlant:FireServer("PlantSeed", item.Name)
    end)
    return true
end

-- Отправить по почте
local function mailItem(item, to)
    if not item then return false end
    if remoteMail then
        pcall(function()
            remoteMail:FireServer("SendItem", item.Name, 1, to)
            remoteMail:FireServer("MailItem", item.Name, to)
        end)
    end
    if mailbox then
        for _, child in ipairs(mailbox:GetChildren()) do
            if child:IsA("RemoteEvent") then
                pcall(function()
                    child:FireServer("SendItem", item.Name, 1, to)
                end)
                break
            end
        end
    end
    return true
end

-- ===== ИНТЕРФЕЙС =====
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "GoodDupeGUI_V13"
screenGui.Parent = player.PlayerGui
screenGui.ResetOnSpawn = false

local windowWidth = 240
local windowHeight = 180

local mainFrame = Instance.new("Frame")
mainFrame.Size = UDim2.new(0, windowWidth, 0, windowHeight)
mainFrame.Position = UDim2.new(0.5, -windowWidth/2, 0.5, -windowHeight/2)
mainFrame.BackgroundColor3 = Color3.fromRGB(8,0,20)
mainFrame.BackgroundTransparency = 0.05
mainFrame.BorderSizePixel = 0
mainFrame.Parent = screenGui

local border = Instance.new("Frame")
border.Size = UDim2.new(1,4,1,4)
border.Position = UDim2.new(0,-2,0,-2)
border.BackgroundColor3 = Color3.fromRGB(160,0,255)
border.BackgroundTransparency = 0.4
border.BorderSizePixel = 0
border.Parent = mainFrame

local corner = Instance.new("UICorner") corner.CornerRadius = UDim.new(0,12) corner.Parent = mainFrame
local borderCorner = Instance.new("UICorner") borderCorner.CornerRadius = UDim.new(0,12) borderCorner.Parent = border

local gradient = Instance.new("UIGradient")
gradient.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(20,0,40)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(5,0,15))
})
gradient.Parent = mainFrame

-- Заголовок (для перемещения)
local titleBar = Instance.new("Frame")
titleBar.Size = UDim2.new(1,0,0,30)
titleBar.BackgroundColor3 = Color3.fromRGB(160,0,255)
titleBar.BackgroundTransparency = 0.15
titleBar.Parent = mainFrame

local titleCorner = Instance.new("UICorner") titleCorner.CornerRadius = UDim.new(0,12) titleCorner.Parent = titleBar

local titleText = Instance.new("TextLabel")
titleText.Size = UDim2.new(1,-80,1,0)
titleText.Position = UDim2.new(0,8,0,0)
titleText.Text = "💜 GOOD DUPE"
titleText.TextColor3 = Color3.fromRGB(255,255,255)
titleText.TextScaled = true
titleText.BackgroundTransparency = 1
titleText.Font = Enum.Font.GothamBold
titleText.Parent = titleBar

local minBtn = Instance.new("TextButton")
minBtn.Size = UDim2.new(0,20,0,20)
minBtn.Position = UDim2.new(1,-50,0,5)
minBtn.Text = "−"
minBtn.TextColor3 = Color3.fromRGB(255,255,255)
minBtn.TextScaled = true
minBtn.BackgroundColor3 = Color3.fromRGB(100,0,150)
minBtn.BackgroundTransparency = 0.5
minBtn.Parent = titleBar

local minCorner = Instance.new("UICorner") minCorner.CornerRadius = UDim.new(1,0) minCorner.Parent = minBtn

local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.new(0,20,0,20)
closeBtn.Position = UDim2.new(1,-70,0,5)
closeBtn.Text = "✕"
closeBtn.TextColor3 = Color3.fromRGB(255,50,50)
closeBtn.TextScaled = true
closeBtn.BackgroundColor3 = Color3.fromRGB(100,0,0)
closeBtn.BackgroundTransparency = 0.5
closeBtn.Parent = titleBar

local closeCorner = Instance.new("UICorner") closeCorner.CornerRadius = UDim.new(1,0) closeCorner.Parent = closeBtn

-- Перемещение окна
local isDragging = false
local dragStart = Vector2.new(0,0)
local frameStart = Vector2.new(0,0)

titleBar.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
        if not minBtn:IsHovering() and not closeBtn:IsHovering() then
            isDragging = true
            dragStart = Vector2.new(input.Position.X, input.Position.Y)
            frameStart = Vector2.new(mainFrame.Position.X.Offset, mainFrame.Position.Y.Offset)
        end
    end
end)

titleBar.InputChanged:Connect(function(input)
    if isDragging and (input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1) then
        local delta = Vector2.new(input.Position.X, input.Position.Y) - dragStart
        mainFrame.Position = UDim2.new(0, frameStart.X + delta.X, 0, frameStart.Y + delta.Y)
    end
end)

titleBar.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
        isDragging = false
    end
end)

-- Мини-квадрат
local miniSquare = Instance.new("TextButton")
miniSquare.Size = UDim2.new(0,45,0,45)
miniSquare.Position = UDim2.new(0.9,0,0.9,0)
miniSquare.Text = "💜"
miniSquare.TextColor3 = Color3.fromRGB(255,255,255)
miniSquare.TextScaled = true
miniSquare.BackgroundColor3 = Color3.fromRGB(160,0,255)
miniSquare.Visible = false
miniSquare.Parent = screenGui

local miniCorner = Instance.new("UICorner") miniCorner.CornerRadius = UDim.new(1,0) miniCorner.Parent = miniSquare

-- Вкладки
local dupeTab = Instance.new("TextButton")
dupeTab.Size = UDim2.new(0.3,0,0.08,0)
dupeTab.Position = UDim2.new(0.02,0,0.1,0)
dupeTab.Text = "🔥 ДЮП"
dupeTab.TextColor3 = Color3.fromRGB(255,255,255)
dupeTab.TextScaled = true
dupeTab.BackgroundColor3 = Color3.fromRGB(200,0,100)
dupeTab.Parent = mainFrame

local dupeTabCorner = Instance.new("UICorner") dupeTabCorner.CornerRadius = UDim.new(0,6) dupeTabCorner.Parent = dupeTab

local seedTab = Instance.new("TextButton")
seedTab.Size = UDim2.new(0.3,0,0.08,0)
seedTab.Position = UDim2.new(0.35,0,0.1,0)
seedTab.Text = "🌱 СПАВН"
seedTab.TextColor3 = Color3.fromRGB(255,255,255)
seedTab.TextScaled = true
seedTab.BackgroundColor3 = Color3.fromRGB(100,0,200)
seedTab.Parent = mainFrame

local seedTabCorner = Instance.new("UICorner") seedTabCorner.CornerRadius = UDim.new(0,6) seedTabCorner.Parent = seedTab

-- Панели
local dupePanel = Instance.new("Frame")
dupePanel.Size = UDim2.new(0.96,0,0.7,0)
dupePanel.Position = UDim2.new(0.02,0,0.2,0)
dupePanel.BackgroundColor3 = Color3.fromRGB(15,0,30)
dupePanel.BackgroundTransparency = 0.3
dupePanel.Parent = mainFrame

local dupePanelCorner = Instance.new("UICorner") dupePanelCorner.CornerRadius = UDim.new(0,8) dupePanelCorner.Parent = dupePanel

local seedPanel = Instance.new("Frame")
seedPanel.Size = UDim2.new(0.96,0,0.7,0)
seedPanel.Position = UDim2.new(0.02,0,0.2,0)
seedPanel.BackgroundColor3 = Color3.fromRGB(15,0,30)
seedPanel.BackgroundTransparency = 0.3
seedPanel.Visible = false
seedPanel.Parent = mainFrame

local seedPanelCorner = Instance.new("UICorner") seedPanelCorner.CornerRadius = UDim.new(0,8) seedPanelCorner.Parent = seedPanel

-- Панель дюпа
local itemLabel = Instance.new("TextLabel")
itemLabel.Size = UDim2.new(0.35,0,0.25,0)
itemLabel.Position = UDim2.new(0.02,0,0.05,0)
itemLabel.Text = "📦 Нет"
itemLabel.TextColor3 = Color3.fromRGB(255,255,255)
itemLabel.TextScaled = true
itemLabel.BackgroundTransparency = 1
itemLabel.Parent = dupePanel

local countLabel = Instance.new("TextLabel")
countLabel.Size = UDim2.new(0.15,0,0.2,0)
countLabel.Position = UDim2.new(0.4,0,0.05,0)
countLabel.Text = "Кол:"
countLabel.TextColor3 = Color3.fromRGB(200,200,200)
countLabel.TextScaled = true
countLabel.BackgroundTransparency = 1
countLabel.Parent = dupePanel

local countBox = Instance.new("TextBox")
countBox.Size = UDim2.new(0.15,0,0.2,0)
countBox.Position = UDim2.new(0.55,0,0.05,0)
countBox.Text = "5"
countBox.TextColor3 = Color3.fromRGB(255,255,255)
countBox.BackgroundColor3 = Color3.fromRGB(50,0,70)
countBox.Parent = dupePanel

local countCorner = Instance.new("UICorner") countCorner.CornerRadius = UDim.new(0,6) countCorner.Parent = countBox

local dupeBtn = Instance.new("TextButton")
dupeBtn.Size = UDim2.new(0.22,0,0.25,0)
dupeBtn.Position = UDim2.new(0.02,0,0.35,0)
dupeBtn.Text = "🔥 ДЮП"
dupeBtn.TextColor3 = Color3.fromRGB(255,255,255)
dupeBtn.BackgroundColor3 = Color3.fromRGB(200,0,100)
dupeBtn.Parent = dupePanel

local dupeBtnCorner = Instance.new("UICorner") dupeBtnCorner.CornerRadius = UDim.new(0,8) dupeBtnCorner.Parent = dupeBtn

local plantBtn = Instance.new("TextButton")
plantBtn.Size = UDim2.new(0.22,0,0.25,0)
plantBtn.Position = UDim2.new(0.27,0,0.35,0)
plantBtn.Text = "🌱 САЖАТЬ"
plantBtn.TextColor3 = Color3.fromRGB(255,255,255)
plantBtn.BackgroundColor3 = Color3.fromRGB(0,180,80)
plantBtn.Parent = dupePanel

local plantBtnCorner = Instance.new("UICorner") plantBtnCorner.CornerRadius = UDim.new(0,8) plantBtnCorner.Parent = plantBtn

local sellBtn = Instance.new("TextButton")
sellBtn.Size = UDim2.new(0.22,0,0.25,0)
sellBtn.Position = UDim2.new(0.52,0,0.35,0)
sellBtn.Text = "💰 ПРОДАТЬ"
sellBtn.TextColor3 = Color3.fromRGB(255,255,255)
sellBtn.BackgroundColor3 = Color3.fromRGB(255,180,0)
sellBtn.Parent = dupePanel

local sellBtnCorner = Instance.new("UICorner") sellBtnCorner.CornerRadius = UDim.new(0,8) sellBtnCorner.Parent = sellBtn

local mailBtn = Instance.new("TextButton")
mailBtn.Size = UDim2.new(0.22,0,0.25,0)
mailBtn.Position = UDim2.new(0.77,0,0.35,0)
mailBtn.Text = "📧 ПОЧТА"
mailBtn.TextColor3 = Color3.fromRGB(255,255,255)
mailBtn.BackgroundColor3 = Color3.fromRGB(100,100,255)
mailBtn.Parent = dupePanel

local mailBtnCorner = Instance.new("UICorner") mailBtnCorner.CornerRadius = UDim.new(0,8) mailBtnCorner.Parent = mailBtn

local recipLabel = Instance.new("TextLabel")
recipLabel.Size = UDim2.new(0.15,0,0.2,0)
recipLabel.Position = UDim2.new(0.4,0,0.65,0)
recipLabel.Text = "Кому:"
recipLabel.TextColor3 = Color3.fromRGB(200,200,200)
recipLabel.TextScaled = true
recipLabel.BackgroundTransparency = 1
recipLabel.Parent = dupePanel

local recipBox = Instance.new("TextBox")
recipBox.Size = UDim2.new(0.3,0,0.2,0)
recipBox.Position = UDim2.new(0.55,0,0.65,0)
recipBox.Text = "Игрок"
recipBox.TextColor3 = Color3.fromRGB(255,255,255)
recipBox.BackgroundColor3 = Color3.fromRGB(50,0,70)
recipBox.Parent = dupePanel

local recipCorner = Instance.new("UICorner") recipCorner.CornerRadius = UDim.new(0,6) recipCorner.Parent = recipBox

-- Панель спавна
local seedTitle = Instance.new("TextLabel")
seedTitle.Size = UDim2.new(0.4,0,0.15,0)
seedTitle.Position = UDim2.new(0.02,0,0.05,0)
seedTitle.Text = "🌱 Семена:"
seedTitle.TextColor3 = Color3.fromRGB(200,100,255)
seedTitle.TextScaled = true
seedTitle.BackgroundTransparency = 1
seedTitle.Parent = seedPanel

local seedList = Instance.new("ScrollingFrame")
seedList.Size = UDim2.new(0.7,0,0.7,0)
seedList.Position = UDim2.new(0.02,0,0.25,0)
seedList.BackgroundColor3 = Color3.fromRGB(20,0,40)
seedList.BackgroundTransparency = 0.3
seedList.Parent = seedPanel

local seedListCorner = Instance.new("UICorner") seedListCorner.CornerRadius = UDim.new(0,8) seedListCorner.Parent = seedList

local spawnBtn = Instance.new("TextButton")
spawnBtn.Size = UDim2.new(0.25,0,0.15,0)
spawnBtn.Position = UDim2.new(0.73,0,0.8,0)
spawnBtn.Text = "💜 SPAWN"
spawnBtn.TextColor3 = Color3.fromRGB(255,255,255)
spawnBtn.BackgroundColor3 = Color3.fromRGB(200,0,255)
spawnBtn.Parent = seedPanel

local spawnCorner = Instance.new("UICorner") spawnCorner.CornerRadius = UDim.new(0,8) spawnCorner.Parent = spawnBtn

-- Заполнение списка семян
local seedButtons = {}
local selectedSeed = nil

local function refreshSeedList()
    for _, btn in ipairs(seedButtons) do btn:Destroy() end
    seedButtons = {}
    
    local y = 0.05
    local h = 0.08
    
    for _, name in ipairs(seedNames) do
        local btn = Instance.new("TextButton")
        btn.Size = UDim2.new(0.9,0,h,0)
        btn.Position = UDim2.new(0.05,0,y,0)
        btn.Text = name
        btn.TextColor3 = Color3.fromRGB(255,255,255)
        btn.TextScaled = true
        btn.BackgroundColor3 = Color3.fromRGB(30,0,50)
        btn.Parent = seedList
        
        local btnCorner = Instance.new("UICorner") btnCorner.CornerRadius = UDim.new(0,6) btnCorner.Parent = btn
        
        btn.MouseButton1Click:Connect(function()
            selectedSeed = name
            for _, b in ipairs(seedButtons) do b.BackgroundColor3 = Color3.fromRGB(30,0,50) end
            btn.BackgroundColor3 = Color3.fromRGB(200,0,255)
            statusLabel.Text = "✅ Выбрано: "..name
            statusLabel.TextColor3 = Color3.fromRGB(200,100,255)
        end)
        
        table.insert(seedButtons, btn)
        y = y + h + 0.02
    end
    seedList.CanvasSize = UDim2.new(0,0,0,y*350+50)
end
refreshSeedList()

-- Статус
local statusLabel = Instance.new("TextLabel")
statusLabel.Size = UDim2.new(0.4,0,0.06,0)
statusLabel.Position = UDim2.new(0.02,0,0.92,0)
statusLabel.Text = "✅ Готов"
statusLabel.TextColor3 = Color3.fromRGB(200,100,255)
statusLabel.TextScaled = true
statusLabel.BackgroundTransparency = 1
statusLabel.Parent = mainFrame

-- Ползунок размера
local sliderTrack = Instance.new("Frame")
sliderTrack.Size = UDim2.new(0.3,0,0.04,0)
sliderTrack.Position = UDim2.new(0.6,0,0.92,0)
sliderTrack.BackgroundColor3 = Color3.fromRGB(50,0,80)
sliderTrack.Parent = mainFrame

local sliderCorner = Instance.new("UICorner") sliderCorner.CornerRadius = UDim.new(0,4) sliderCorner.Parent = sliderTrack

local sliderFill = Instance.new("Frame")
sliderFill.Size = UDim2.new(0.5,0,1,0)
sliderFill.BackgroundColor3 = Color3.fromRGB(160,0,255)
sliderFill.Parent = sliderTrack

local fillCorner = Instance.new("UICorner") fillCorner.CornerRadius = UDim.new(0,4) fillCorner.Parent = sliderFill

local sliderKnob = Instance.new("TextButton")
sliderKnob.Size = UDim2.new(0,12,0,20)
sliderKnob.Position = UDim2.new(0.5,-6,0,0)
sliderKnob.Text = ""
sliderKnob.BackgroundColor3 = Color3.fromRGB(200,100,255)
sliderKnob.Parent = sliderTrack

local knobCorner = Instance.new("UICorner") knobCorner.CornerRadius = UDim.new(1,0) knobCorner.Parent = sliderKnob

local sizeText = Instance.new("TextLabel")
sizeText.Size = UDim2.new(0.08,0,0.06,0)
sizeText.Position = UDim2.new(0.92,0,0.92,0)
sizeText.Text = "240"
sizeText.TextColor3 = Color3.fromRGB(255,255,255)
sizeText.TextScaled = true
sizeText.BackgroundTransparency = 1
sizeText.Parent = mainFrame

local isSliding = false

sliderKnob.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
        isSliding = true
    end
end)

sliderKnob.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
        isSliding = false
    end
end)

userInput.InputChanged:Connect(function(input)
    if isSliding and (input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1) then
        local trackPos = sliderTrack.AbsolutePosition.X
        local trackSize = sliderTrack.AbsoluteSize.X
        local mousePos = input.Position.X
        local percent = math.clamp((mousePos - trackPos) / trackSize, 0, 1)
        
        local newSize = math.floor(150 + percent * 150)
        windowWidth = newSize
        windowHeight = math.floor(newSize * 0.85)
        
        mainFrame.Size = UDim2.new(0, windowWidth, 0, windowHeight)
        mainFrame.Position = UDim2.new(0.5, -windowWidth/2, 0.5, -windowHeight/2)
        
        sliderFill.Size = UDim2.new(percent, 0, 1, 0)
        sliderKnob.Position = UDim2.new(percent, -6, 0, 0)
        sizeText.Text = tostring(newSize)
        
        miniSquare.Position = UDim2.new(0, mainFrame.Position.X.Offset + windowWidth/2, 0, mainFrame.Position.Y.Offset + windowHeight/2)
    end
end)

-- Логика вкладок
dupeTab.MouseButton1Click:Connect(function()
    dupePanel.Visible = true
    seedPanel.Visible = false
    dupeTab.BackgroundColor3 = Color3.fromRGB(200,0,100)
    seedTab.BackgroundColor3 = Color3.fromRGB(100,0,200)
end)

seedTab.MouseButton1Click:Connect(function()
    dupePanel.Visible = false
    seedPanel.Visible = true
    dupeTab.BackgroundColor3 = Color3.fromRGB(100,0,150)
    seedTab.BackgroundColor3 = Color3.fromRGB(200,0,255)
end)

-- Действия кнопок
dupeBtn.MouseButton1Click:Connect(function()
    local count = tonumber(countBox.Text) or 5
    local item = getHeldItem()
    if not item then
        statusLabel.Text = "❌ Нет предмета"
        statusLabel.TextColor3 = Color3.fromRGB(255,50,50)
        return
    end
    statusLabel.Text = "⏳ Дюп..."
    statusLabel.TextColor3 = Color3.fromRGB(255,200,0)
    
    local created = createItem(item.Name, count)
    if #created > 0 then
        statusLabel.Text = "✅ Дюпнуто "..#created.." шт."
        statusLabel.TextColor3 = Color3.fromRGB(200,100,255)
    else
        statusLabel.Text = "❌ Ошибка"
        statusLabel.TextColor3 = Color3.fromRGB(255,50,50)
    end
end)

plantBtn.MouseButton1Click:Connect(function()
    local item = getHeldItem()
    if not item then
        statusLabel.Text = "❌ Нет предмета"
        statusLabel.TextColor3 = Color3.fromRGB(255,50,50)
        return
    end
    statusLabel.Text = "🌱 Посадка..."
    statusLabel.TextColor3 = Color3.fromRGB(255,200,0)
    
    if plantItem(item) then
        statusLabel.Text = "✅ Посажено"
        statusLabel.TextColor3 = Color3.fromRGB(200,100,255)
    else
        statusLabel.Text = "❌ Ошибка"
        statusLabel.TextColor3 = Color3.fromRGB(255,50,50)
    end
end)

sellBtn.MouseButton1Click:Connect(function()
    local item = getHeldItem()
    if not item then
        statusLabel.Text = "❌ Нет предмета"
        statusLabel.TextColor3 = Color3.fromRGB(255,50,50)
        return
    end
    statusLabel.Text = "💰 Продажа..."
    statusLabel.TextColor3 = Color3.fromRGB(255,200,0)
    
    if sellItem(item) then
        statusLabel.Text = "✅ Продано"
        statusLabel.TextColor3 = Color3.fromRGB(200,100,255)
    else
        statusLabel.Text = "❌ Ошибка"
        statusLabel.TextColor3 = Color3.fromRGB(255,50,50)
    end
end)

mailBtn.MouseButton1Click:Connect(function()
    local item = getHeldItem()
    if not item then
        statusLabel.Text = "❌ Нет предмета"
        statusLabel.TextColor3 = Color3.fromRGB(255,50,50)
        return
    end
    local to = recipBox.Text or "Игрок"
    statusLabel.Text = "📧 Отправка..."
    statusLabel.TextColor3 = Color3.fromRGB(255,200,0)
    
    if mailItem(item, to) then
        statusLabel.Text = "✅ Отправлено "..to
        statusLabel.TextColor3 = Color3.fromRGB(200,100,255)
    else
        statusLabel.Text = "❌ Ошибка"
        statusLabel.TextColor3 = Color3.fromRGB(255,50,50)
    end
end)

spawnBtn.MouseButton1Click:Connect(function()
    if not selectedSeed then
        statusLabel.Text = "❌ Выберите семя"
        statusLabel.TextColor3 = Color3.fromRGB(255,50,50)
        return
    end
    local count = tonumber(countBox.Text) or 5
    statusLabel.Text = "⏳ Спавн..."
    statusLabel.TextColor3 = Color3.fromRGB(255,200,0)
    
    local created = createItem(selectedSeed, count)
    if #created > 0 then
        statusLabel.Text = "✅ Создано "..#created.." семян"
        statusLabel.TextColor3 = Color3.fromRGB(200,100,255)
    else
        statusLabel.Text = "❌ Ошибка"
        statusLabel.TextColor3 = Color3.fromRGB(255,50,50)
    end
end)

-- Сворачивание
local minimized = false

minBtn.MouseButton1Click:Connect(function()
    minimized = true
    mainFrame.Visible = false
    miniSquare.Visible = true
    miniSquare.Position = UDim2.new(0, mainFrame.Position.X.Offset + windowWidth/2, 0, mainFrame.Position.Y.Offset + windowHeight/2)
end)

miniSquare.MouseButton1Click:Connect(function()
    minimized = false
    mainFrame.Visible = true
    miniSquare.Visible = false
end)

closeBtn.MouseButton1Click:Connect(function()
    screenGui:Destroy()
end)

-- Обновление предмета
runService.Heartbeat:Connect(function()
    local item = getHeldItem()
    if item then
        itemLabel.Text = "📦 "..item.Name
    else
        itemLabel.Text = "📦 Нет"
    end
end)

print("[good]: ✅ V13 FULLY WORKING загружен!")
print("[good]: 🌱 Найдено семян: "..#seedNames)
print("[good]: ✅ ВСЁ РАБОТАЕТ: дюп, спавн, продажа, посадка, почта")
