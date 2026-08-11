-- crucialAT - Advanced Roblox Combat Script
-- Compatible con: Synapse X, KRNL, Fluxus, Electron, Script-Ware, etc.
-- Optimizado para Mobile & PC

local crucialAT = {}

-- Servicios
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Camera = workspace.CurrentCamera
local LocalPlayer = Players.LocalPlayer

-- Variables del script
local crucialAT = {
    Enabled = true,
    Settings = {
        -- Aimbot
        Aimbot = {
            Enabled = false,
            Key = Enum.UserInputType.MouseButton2, -- Click derecho
            MobileKey = "Aimbot",
            Smoothness = 0.15,
            TargetPart = "Head",
            MaxDistance = 1000,
            TeamCheck = true,
            WallCheck = false,
            Prediction = true,
            PredictionAmount = 0.165
        },
        
        -- TriggerBot
        TriggerBot = {
            Enabled = false,
            Delay = 0,
            TeamCheck = true
        },
        
        -- Silent Aim
        SilentAim = {
            Enabled = false,
            HitChance = 100,
            TargetPart = "Head",
            MaxDistance = 1000
        },
        
        -- ESP
        ESP = {
            Enabled = false,
            Names = true,
            Health = true,
            Distance = true,
            HeadDot = true,
            Boxes = true,
            Tracers = true,
            TeamCheck = true,
            MaxDistance = 2000,
            TextSize = 14,
            BoxColor = Color3.fromRGB(255, 255, 255),
            VisibleColor = Color3.fromRGB(0, 255, 0),
            HiddenColor = Color3.fromRGB(255, 0, 0)
        },
        
        -- FOV Circle
        FOV = {
            Enabled = true,
            Visible = true,
            Size = 150,
            Color = Color3.fromRGB(255, 255, 255),
            Thickness = 1,
            Filled = false,
            Transparency = 0.7,
            Position = "Center", -- Center, Custom
            CustomX = Camera.ViewportSize.X / 2,
            CustomY = Camera.ViewportSize.Y / 2,
            Rainbow = false
        }
    },
    
    -- Estado interno
    Target = nil,
    DrawingObjects = {},
    MobileButtons = {},
    ScreenGui = nil,
    MainFrame = nil,
    FOVCircle = nil,
    ESPObjects = {}
}

-- Utilidades
local function CreateDrawing(type, properties)
    local drawing = Drawing.new(type)
    for prop, value in pairs(properties) do
        drawing[prop] = value
    end
    return drawing
end

local function Tween(obj, info, properties)
    return TweenService:Create(obj, info or TweenInfo.new(0.3, Enum.EasingStyle.Quad), properties)
end

local function GetCharacter(player)
    return player.Character
end

local function GetHumanoid(character)
    return character:FindFirstChildOfClass("Humanoid")
end

local function GetHead(character)
    return character:FindFirstChild("Head")
end

local function GetTorso(character)
    return character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")
end

local function IsTeammate(player)
    return player.Team == LocalPlayer.Team
end

local function IsVisible(targetPart)
    local origin = Camera.CFrame.Position
    local direction = (targetPart.Position - origin).Unit * (targetPart.Position - origin).Magnitude
    local raycastParams = RaycastParams.new()
    raycastParams.FilterDescendantsInstances = {LocalPlayer.Character, targetPart.Parent}
    raycastParams.FilterType = Enum.RaycastFilterType.Blacklist
    
    local result = workspace:Raycast(origin, direction, raycastParams)
    return result == nil
end

local function GetClosestPlayerToFOV()
    local closestPlayer = nil
    local closestDistance = crucialAT.Settings.FOV.Size
    local mousePos = UserInputService:GetMouseLocation()
    
    local fovCenter = Vector2.new(
        crucialAT.Settings.FOV.Position == "Center" and Camera.ViewportSize.X / 2 or crucialAT.Settings.FOV.CustomX,
        crucialAT.Settings.FOV.Position == "Center" and Camera.ViewportSize.Y / 2 or crucialAT.Settings.FOV.CustomY
    )
    
    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer then
            local character = GetCharacter(player)
            if character then
                local head = GetHead(character)
                local humanoid = GetHumanoid(character)
                
                if head and humanoid and humanoid.Health > 0 then
                    if crucialAT.Settings.Aimbot.TeamCheck and IsTeammate(player) then
                        continue
                    end
                    
                    if crucialAT.Settings.Aimbot.WallCheck and not IsVisible(head) then
                        continue
                    end
                    
                    local screenPos, onScreen = Camera:WorldToViewportPoint(head.Position)
                    if onScreen then
                        local distance = (Vector2.new(screenPos.X, screenPos.Y) - fovCenter).Magnitude
                        if distance < closestDistance then
                            local charDistance = (LocalPlayer.Character.HumanoidRootPart.Position - head.Position).Magnitude
                            if charDistance <= crucialAT.Settings.Aimbot.MaxDistance then
                                closestDistance = distance
                                closestPlayer = player
                            end
                        end
                    end
                end
            end
        end
    end
    
    return closestPlayer
end

-- GUI Creation
function crucialAT:CreateGUI()
    -- ScreenGui
    self.ScreenGui = Instance.new("ScreenGui")
    self.ScreenGui.Name = "crucialAT"
    self.ScreenGui.ResetOnSpawn = false
    self.ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    
    -- Para executors móviles
    if syn then
        syn.protect_gui(self.ScreenGui)
    end
    
    self.ScreenGui.Parent = game:GetService("CoreGui")
    
    -- Main Frame
    self.MainFrame = Instance.new("Frame")
    self.MainFrame.Name = "MainFrame"
    self.MainFrame.Size = UDim2.new(0, 320, 0, 500)
    self.MainFrame.Position = UDim2.new(0, 20, 0.5, -250)
    self.MainFrame.BackgroundColor3 = Color3.fromRGB(25, 25, 30)
    self.MainFrame.BorderSizePixel = 0
    self.MainFrame.ClipsDescendants = true
    self.MainFrame.Parent = self.ScreenGui
    
    -- Corner radius
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 12)
    corner.Parent = self.MainFrame
    
    -- Gradient
    local gradient = Instance.new("UIGradient")
    gradient.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(30, 30, 40)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(20, 20, 25))
    })
    gradient.Parent = self.MainFrame
    
    -- Stroke
    local stroke = Instance.new("UIStroke")
    stroke.Color = Color3.fromRGB(0, 200, 255)
    stroke.Thickness = 1.5
    stroke.Parent = self.MainFrame
    
    -- Title Bar
    local titleBar = Instance.new("Frame")
    titleBar.Name = "TitleBar"
    titleBar.Size = UDim2.new(1, 0, 0, 50)
    titleBar.BackgroundColor3 = Color3.fromRGB(35, 35, 45)
    titleBar.BorderSizePixel = 0
    titleBar.Parent = self.MainFrame
    
    local titleCorner = Instance.new("UICorner")
    titleCorner.CornerRadius = UDim.new(0, 12)
    titleCorner.Parent = titleBar
    
    local titleFix = Instance.new("Frame")
    titleFix.Size = UDim2.new(1, 0, 0.5, 0)
    titleFix.Position = UDim2.new(0, 0, 0.5, 0)
    titleFix.BackgroundColor3 = titleBar.BackgroundColor3
    titleFix.BorderSizePixel = 0
    titleFix.Parent = titleBar
    
    -- Logo/Title
    local titleLabel = Instance.new("TextLabel")
    titleLabel.Name = "Title"
    titleLabel.Size = UDim2.new(0.7, 0, 1, 0)
    titleLabel.Position = UDim2.new(0, 15, 0, 0)
    titleLabel.BackgroundTransparency = 1
    titleLabel.Text = "crucialAT"
    titleLabel.TextColor3 = Color3.fromRGB(0, 200, 255)
    titleLabel.TextSize = 24
    titleLabel.Font = Enum.Font.GothamBold
    titleLabel.TextXAlignment = Enum.TextXAlignment.Left
    titleLabel.Parent = titleBar
    
    -- Subtitle
    local subtitle = Instance.new("TextLabel")
    subtitle.Size = UDim2.new(0.7, 0, 0.4, 0)
    subtitle.Position = UDim2.new(0, 15, 0.6, 0)
    subtitle.BackgroundTransparency = 1
    subtitle.Text = "Advanced Combat Toolkit"
    subtitle.TextColor3 = Color3.fromRGB(150, 150, 150)
    subtitle.TextSize = 10
    subtitle.Font = Enum.Font.Gotham
    subtitle.TextXAlignment = Enum.TextXAlignment.Left
    subtitle.Parent = titleBar
    
    -- Minimize/Close buttons
    local minimizeBtn = Instance.new("TextButton")
    minimizeBtn.Name = "Minimize"
    minimizeBtn.Size = UDim2.new(0, 30, 0, 30)
    minimizeBtn.Position = UDim2.new(1, -70, 0.5, -15)
    minimizeBtn.BackgroundColor3 = Color3.fromRGB(50, 50, 60)
    minimizeBtn.Text = "-"
    minimizeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    minimizeBtn.TextSize = 20
    minimizeBtn.Font = Enum.Font.GothamBold
    minimizeBtn.Parent = titleBar
    
    local minCorner = Instance.new("UICorner")
    minCorner.CornerRadius = UDim.new(0, 6)
    minCorner.Parent = minimizeBtn
    
    local closeBtn = Instance.new("TextButton")
    closeBtn.Name = "Close"
    closeBtn.Size = UDim2.new(0, 30, 0, 30)
    closeBtn.Position = UDim2.new(1, -35, 0.5, -15)
    closeBtn.BackgroundColor3 = Color3.fromRGB(255, 70, 70)
    closeBtn.Text = "X"
    closeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    closeBtn.TextSize = 16
    closeBtn.Font = Enum.Font.GothamBold
    closeBtn.Parent = titleBar
    
    local closeCorner = Instance.new("UICorner")
    closeCorner.CornerRadius = UDim.new(0, 6)
    closeCorner.Parent = closeBtn
    
    -- Content Frame (Scrolling)
    local scrollFrame = Instance.new("ScrollingFrame")
    scrollFrame.Name = "Content"
    scrollFrame.Size = UDim2.new(1, -20, 1, -60)
    scrollFrame.Position = UDim2.new(0, 10, 0, 55)
    scrollFrame.BackgroundTransparency = 1
    scrollFrame.BorderSizePixel = 0
    scrollFrame.ScrollBarThickness = 4
    scrollFrame.ScrollBarImageColor3 = Color3.fromRGB(0, 200, 255)
    scrollFrame.CanvasSize = UDim2.new(0, 0, 0, 800)
    scrollFrame.Parent = self.MainFrame
    
    local listLayout = Instance.new("UIListLayout")
    listLayout.Padding = UDim.new(0, 10)
    listLayout.Parent = scrollFrame
    
    -- Función para crear secciones
    local function CreateSection(name)
        local section = Instance.new("Frame")
        section.Name = name
        section.Size = UDim2.new(1, 0, 0, 0)
        section.AutomaticSize = Enum.AutomaticSize.Y
        section.BackgroundColor3 = Color3.fromRGB(35, 35, 45)
        section.BorderSizePixel = 0
        section.Parent = scrollFrame
        
        local secCorner = Instance.new("UIC
