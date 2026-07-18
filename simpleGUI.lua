-- Services
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local CoreGui = game:GetService("CoreGui")
local UserInputService = game:GetService("UserInputService")

local LocalPlayer = Players.LocalPlayer

-- GUI Setup (Modern Dark Theme)
local ScreenGui = Instance.new("ScreenGui")
-- Protect GUI from being easily detected/deleted by anti-cheats if using an executor
if syn and syn.protect_gui then
    syn.protect_gui(ScreenGui)
    ScreenGui.Parent = CoreGui
elseif gethui then
    ScreenGui.Parent = gethui()
else
    ScreenGui.Parent = LocalPlayer:WaitForChild("PlayerGui")
end

-- Main Frame
local MainFrame = Instance.new("Frame")
MainFrame.Name = "AutoBidderFrame"
MainFrame.Size = UDim2.new(0, 220, 0, 110)
MainFrame.Position = UDim2.new(0.5, -110, 0.4, -55)
MainFrame.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
MainFrame.BorderSizePixel = 0
MainFrame.Active = true
MainFrame.Draggable = true -- Fallback dragging
MainFrame.Parent = ScreenGui

-- Rounded Corners
local UICorner = Instance.new("UICorner")
UICorner.CornerRadius = UDim.new(0, 8)
UICorner.Parent = MainFrame

-- Title
local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(1, 0, 0, 35)
Title.BackgroundTransparency = 1
Title.Text = "AUTO-BIDDER"
Title.TextColor3 = Color3.fromRGB(240, 240, 240)
Title.TextSize = 14
Title.Font = Enum.Font.SourceSansBold
Title.Parent = MainFrame

-- Toggle Button
local ToggleButton = Instance.new("TextButton")
ToggleButton.Size = UDim2.new(0, 180, 0, 40)
ToggleButton.Position = UDim2.new(0.5, -90, 0.5, -10)
ToggleButton.BackgroundColor3 = Color3.fromRGB(200, 50, 50) -- Red by default (OFF)
ToggleButton.Text = "Status: OFF"
ToggleButton.TextColor3 = Color3.fromRGB(255, 255, 255)
ToggleButton.TextSize = 16
ToggleButton.Font = Enum.Font.SourceSansSemibold
ToggleButton.AutoButtonColor = true
ToggleButton.Parent = MainFrame

local ButtonCorner = Instance.new("UICorner")
ButtonCorner.CornerRadius = UDim.new(0, 6)
ButtonCorner.Parent = ToggleButton

-- Dragging Functionality (Smoother than deprecated Draggable property)
local dragging, dragInput, dragStart, startPos
local function update(input)
    local delta = input.Position - dragStart
    MainFrame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
end
MainFrame.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        startPos = MainFrame.Position
        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then
                dragging = false
            end
        end)
    end
end)
MainFrame.InputChanged:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
        dragInput = input
    end
end)
UserInputService.InputChanged:Connect(function(input)
    if input == dragInput and dragging then
        update(input)
    end
end)

-- Auto Bidder Logic Variables
local isEnabled = false
local clickDebounce = false

-- Target Paths
local UIControllerGui = LocalPlayer.PlayerGui:WaitForChild("UIControllerGui", 10)
if not UIControllerGui then
    warn("Could not find UIControllerGui!")
    return
end

local AuctionBiddingContainer = UIControllerGui:WaitForChild("AuctionBiddingContainer")
local Track = AuctionBiddingContainer.BidBarRow.Track
local Cursor = Track.Cursor
local BidZone = Track.BidZone
local BidButton = AuctionBiddingContainer.BidButton

-- Function to check if Cursor is in Zone
local function isCursorInZone()
    local cursorPos = Cursor.AbsolutePosition.X
    local cursorSize = Cursor.AbsoluteSize.X

    local zonePos = BidZone.AbsolutePosition.X
    local zoneSize = BidZone.AbsoluteSize.X

    local cursorCenter = cursorPos + cursorSize / 2

    return cursorCenter >= zonePos and cursorCenter <= (zonePos + zoneSize)
end

-- Robust click function to force trigger the Bid Button
local function clickBidButton()
    if clickDebounce then return end
    clickDebounce = true
    
    task.spawn(function()
        -- Try firing standard executor signals first (most reliable on exploits)
        if firesignal then
            firesignal(BidButton.MouseButton1Down)
            firesignal(BidButton.MouseButton1Up)
            firesignal(BidButton.MouseButton1Click)
            firesignal(BidButton.Activated)
        elseif getconnections then
            -- Fallback: Fire connections directly
            for _, connection in ipairs(getconnections(BidButton.MouseButton1Click)) do
                connection:Fire()
            end
            for _, connection in ipairs(getconnections(BidButton.Activated)) do
                connection:Fire()
            end
        else
            -- If running in basic Studio / no executor APIs, try simulating UI focus
            BidButton:SetActive(true)
        end
        
        -- Prevent clicking 1000 times a second to avoid lag/disconnects
        task.wait(0.05) 
        clickDebounce = false
    end)
end

-- Toggle State Handler
ToggleButton.MouseButton1Click:Connect(function()
    isEnabled = not isEnabled
    if isEnabled then
        ToggleButton.Text = "Status: ON"
        ToggleButton.BackgroundColor3 = Color3.fromRGB(50, 180, 50) -- Green
    else
        ToggleButton.Text = "Status: OFF"
        ToggleButton.BackgroundColor3 = Color3.fromRGB(200, 50, 50) -- Red
    end
end)

-- RenderStepped Connection
RunService.RenderStepped:Connect(function()
    if isEnabled then
        if isCursorInZone() then
            clickBidButton()
        end
    end
end)
