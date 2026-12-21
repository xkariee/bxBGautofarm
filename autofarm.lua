local autofarm = false
local instant = false
local loop_id = 0
local autofarm_time = 5
local autokick = false

local ORDER_TIMEOUT = 60
local IDLE_RESET_TIME = 120
local ANTI_AFK_INTERVAL = 60
local PLACEHOLDER_IMAGE = "rbxassetid://2037427845"
local PART_ORDER = {"1", "2", "3"}
local CLICK_Y_OFFSET = 0
local CLICK_DELAY_MIN = 0.05
local CLICK_DELAY_MAX = 0.12
local SAME_BUTTON_GAP = 0.3
local ORDER_START_DELAY = 1.2
local MIN_ORDER_TIME = 0
local INSTANT_MIN_TIME = 6
local STATION_RADIUS = 25
local FAST_PAGES = true
local LOG_CLICKS = false

local image_to_object = {
    ["rbxassetid://14358866788"] = "patty_left",
    ["rbxassetid://14358886220"] = "patty_right",
    ["rbxassetid://14358865402"] = "lettuce",
    ["rbxassetid://14358884748"] = "tomato",
    ["rbxassetid://14358880695"] = "cheese",
    ["rbxassetid://14467423053"] = "fries",
    ["rbxassetid://14467425084"] = "soda",
    ["rbxassetid://14467509651"] = "moz_sticks",
    ["rbxassetid://14358878251"] = "onion",
    ["rbxassetid://14467511580"] = "onion_rings",
    ["rbxassetid://9555980177"] = "fruit_juice",
    ["rbxassetid://1588110682"] = "milkshake"
}

local ITEM_PATHS = {
    bottom_bun = {"burger", "Bottom Bun [Raw]", "Button"},
    cheese = {"burger", "Cheese [Chopped]", "Button"},
    lettuce = {"burger", "Lettuce [Chopped]", "Button"},
    patty_left = {"burger", "Meat Patty [Cooked]", "Button"},
    onion = {"burger", "Onion [Chopped]", "Button"},
    patty_right = {"burger", "Plantbased Patty [Cooked]", "Button"},
    tomato = {"burger", "Tomato [Chopped]", "Button"},
    top_bun = {"burger", "Top Bun [Raw]", "Button"},
    undo = {"burger_page", "Undo"},

    d_s = {"drink", "Size", "Small"},
    d_m = {"drink", "Size", "Medium"},
    d_l = {"drink", "Size", "Large"},
    soda = {"drink", "Type", "Fountain Drink"},
    fruit_juice = {"drink", "Type", "FruityFruit Juice"},
    milkshake = {"drink", "Type", "Vanilla Milkshake"},

    s_s = {"side", "Size", "Small"},
    s_m = {"side", "Size", "Medium"},
    s_l = {"side", "Size", "Large"},
    fries = {"side", "Type", "Fries [Ready]"},
    moz_sticks = {"side", "Type", "Mozarella Sticks [Ready]"},
    onion_rings = {"side", "Type", "Onion Rings [Ready]"},

    burger_tab = {"tabs", "Burger"},
    confirm = {"tabs", "Confirm"},
    drink_tab = {"tabs", "Drink"},
    side_tab = {"tabs", "Side"},

    repeat_order = {"main", "RepeatOrderFrame", "Button"},
}

local BURGER_SLOTS = {Cheese = 2, Lettuce = 3, Tomato = 4, Onion = 5}
local SIDE_NAMES = {"Fries", "Mozarella Sticks", "Onion Rings"}
local DRINK_NAMES = {"Fountain Drink", "FruityFruit Juice", "Vanilla Milkshake"}
local SIZE_NAMES = {"Small", "Medium", "Large"}
local SIZE_INDEX = {s = 1, m = 2, l = 3}
local OPTION_CODES = {
    s = {fries = 1, moz_sticks = 2, onion_rings = 3},
    d = {soda = 1, fruit_juice = 2, milkshake = 3},
}
local PART_INFO = {
    ["2"] = {kind = "s", label = "side", tab = "side_tab", target = "Side", names = SIDE_NAMES, bracketed = true},
    ["3"] = {kind = "d", label = "drink", tab = "drink_tab", target = "Drink", names = DRINK_NAMES, bracketed = false},
}

local current
local last_done_customer
local use_frames = true
local frames_wrong = 0
local instant_wrong = 0
local captured = {}
local customer_seen = {}
local last_click_at = {}

local my_station
local station_checked_at = 0
local hooked_station
local station_conn
local spawned_conn
local cashier_module
local module_checked = false

local last_customer_seen = 0
local last_input = 0
local page_check_failures = 0
local warned = {}

local ingredients = {}
local main_gui
local burger_page
local ingredients_path
local drink_path
local side_path
local tabs_path
local pages_layout
local checkmark_path
local layout_animated
local time_started = 0

local confirm_count = 0
local wrong_count = 0
local farm_time_total = 0
local session_started = 0

local Players = game:GetService("Players")
local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")
local VirtualUser = game:GetService("VirtualUser")
local vim = game:GetService("VirtualInputManager")
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local COLORS = {
    bg = Color3.fromRGB(22, 22, 28),
    card = Color3.fromRGB(32, 32, 41),
    stroke = Color3.fromRGB(62, 62, 78),
    text = Color3.fromRGB(240, 240, 245),
    muted = Color3.fromRGB(140, 140, 155),
    green = Color3.fromRGB(60, 200, 120),
    red = Color3.fromRGB(230, 70, 80),
    amber = Color3.fromRGB(240, 180, 60),
    blue = Color3.fromRGB(90, 150, 240),
    off = Color3.fromRGB(70, 70, 85),
}

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "karieeAutofarm"
screenGui.ResetOnSpawn = false
screenGui.Parent = playerGui

local function roundify(obj, radius)
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, radius)
    corner.Parent = obj
end

local function addStroke(obj, color, transparency)
    local stroke = Instance.new("UIStroke")
    stroke.Color = color
    stroke.Transparency = transparency
    stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    stroke.Parent = obj
end

local function tween(obj, props)
    TweenService:Create(obj, TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props):Play()
end

local function makeLabel(parent, text, font, size, color)
    local label = Instance.new("TextLabel")
    label.BackgroundTransparency = 1
    label.Text = text
    label.Font = font
    label.TextSize = size
    label.TextColor3 = color
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.Parent = parent
    return label
end

local frame = Instance.new("Frame")
frame.Size = UDim2.new(0, 270, 0, 272)
frame.Position = UDim2.new(0, 20, 0.5, -136)
frame.BackgroundColor3 = COLORS.bg
frame.BorderSizePixel = 0
frame.Parent = screenGui
roundify(frame, 14)
addStroke(frame, COLORS.stroke, 0.2)

local title = makeLabel(frame, "kariee autofarm", Enum.Font.GothamBold, 17, COLORS.text)
title.Size = UDim2.new(1, -60, 0, 44)
title.Position = UDim2.new(0, 16, 0, 0)

local closeButton = Instance.new("TextButton")
closeButton.Size = UDim2.new(0, 26, 0, 26)
closeButton.Position = UDim2.new(1, -40, 0, 9)
closeButton.BackgroundColor3 = COLORS.card
closeButton.Text = "X"
closeButton.TextColor3 = COLORS.muted
closeButton.Font = Enum.Font.GothamBold
closeButton.TextSize = 13
closeButton.AutoButtonColor = false
closeButton.Parent = frame
roundify(closeButton, 8)

local statusDot = Instance.new("Frame")
statusDot.Size = UDim2.new(0, 8, 0, 8)
statusDot.Position = UDim2.new(0, 16, 0, 50)
statusDot.BackgroundColor3 = COLORS.off
statusDot.BorderSizePixel = 0
statusDot.Parent = frame
roundify(statusDot, 4)

local statusLabel = makeLabel(frame, "Off", Enum.Font.GothamMedium, 13, COLORS.muted)
statusLabel.Size = UDim2.new(1, -46, 0, 20)
statusLabel.Position = UDim2.new(0, 30, 0, 44)
statusLabel.TextTruncate = Enum.TextTruncate.AtEnd

local function makeStatCard(xScale, xOffset, caption, value)
    local card = Instance.new("Frame")
    card.Size = UDim2.new(0.5, -21, 0, 58)
    card.Position = UDim2.new(xScale, xOffset, 0, 74)
    card.BackgroundColor3 = COLORS.card
    card.BorderSizePixel = 0
    card.Parent = frame
    roundify(card, 10)
    addStroke(card, COLORS.stroke, 0.5)

    local captionLabel = makeLabel(card, caption, Enum.Font.GothamMedium, 11, COLORS.muted)
    captionLabel.Size = UDim2.new(1, -20, 0, 14)
    captionLabel.Position = UDim2.new(0, 10, 0, 9)

    local valueLabel = makeLabel(card, value, Enum.Font.GothamBold, 20, COLORS.text)
    valueLabel.Size = UDim2.new(1, -20, 0, 24)
    valueLabel.Position = UDim2.new(0, 10, 0, 25)
    return valueLabel, captionLabel
end

local runtimeValue, runtimeCaption = makeStatCard(0, 14, "RUNTIME", "00:00:00")
local confirmsValue, confirmsCaption = makeStatCard(0.5, 7, "ORDERS", "0")

local button = Instance.new("TextButton")
button.Size = UDim2.new(1, -28, 0, 44)
button.Position = UDim2.new(0, 14, 0, 144)
button.BackgroundColor3 = COLORS.green
button.Text = "START"
button.TextColor3 = Color3.fromRGB(255, 255, 255)
button.Font = Enum.Font.GothamBold
button.TextSize = 16
button.AutoButtonColor = false
button.Parent = frame
roundify(button, 10)

local function makeToggle(y, text)
    local label = makeLabel(frame, text, Enum.Font.GothamMedium, 13, COLORS.text)
    label.Size = UDim2.new(1, -90, 0, 22)
    label.Position = UDim2.new(0, 16, 0, y)

    local toggle = Instance.new("TextButton")
    toggle.Size = UDim2.new(0, 40, 0, 22)
    toggle.Position = UDim2.new(1, -54, 0, y)
    toggle.BackgroundColor3 = COLORS.off
    toggle.Text = ""
    toggle.AutoButtonColor = false
    toggle.Parent = frame
    roundify(toggle, 11)

    local knob = Instance.new("Frame")
    knob.Size = UDim2.new(0, 16, 0, 16)
    knob.Position = UDim2.new(0, 3, 0.5, -8)
    knob.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    knob.BorderSizePixel = 0
    knob.Parent = toggle
    roundify(knob, 8)
    return toggle, knob
end

local function setToggle(toggle, knob, on)
    tween(toggle, {BackgroundColor3 = on and COLORS.green or COLORS.off})
    tween(knob, {Position = on and UDim2.new(1, -19, 0.5, -8) or UDim2.new(0, 3, 0.5, -8)})
end

local autoKickCheck, autoKickKnob = makeToggle(202, "AutoKick after " .. autofarm_time .. "h")
local instantCheck, instantKnob = makeToggle(236, "Instant mode (remote)")


local function SetStatus(text)
    if statusLabel.Text == text then
        return
    end
    statusLabel.Text = text
    print("[autofarm] " .. text)

    local color = COLORS.green
    if not autofarm then
        color = COLORS.off
    elseif string.find(text, "Waiting") then
        color = COLORS.blue
    elseif string.find(text, "Making") or string.find(text, "Picking") or string.find(text, "Confirming") or string.find(text, "Instant") then
        color = COLORS.amber
    end
    tween(statusDot, {BackgroundColor3 = color})
    statusLabel.TextColor3 = autofarm and COLORS.text or COLORS.muted
end

local function UpdateStats()
    confirmsValue.Text = tostring(confirm_count)
    confirmsCaption.Text = wrong_count > 0 and ("ORDERS (" .. wrong_count .. " BAD)") or "ORDERS"
end

local function SetInstant(on)
    instant = on
    setToggle(instantCheck, instantKnob, on)
end

local function FormatTime(seconds)
    seconds = math.floor(seconds)
    return string.format("%02d:%02d:%02d", math.floor(seconds / 3600), math.floor(seconds % 3600 / 60), seconds % 60)
end

local function WarnOnce(key, msg)
    if not warned[key] then
        warned[key] = true
        warn("[autofarm] " .. msg)
    end
end

local function Notify(msg)
    pcall(function()
        game.StarterGui:SetCore("SendNotification",{
            Title = 'kariee autofarm';
            Text = msg;
            Icon = "rbxassetid://6031097225",
            Duration = 5;
        })
    end)
end

local function Notify2(title, msg, icon)
    pcall(function()
        game.StarterGui:SetCore("SendNotification",{
            Title = title;
            Text = msg;
            Icon = icon;
            Duration = 5;
        })
    end)
end

local function FindPath(root, ...)
    local current = root
    for _, name in {...} do
        if not current then
            return nil
        end
        current = current:FindFirstChild(name)
    end
    return current
end

local function WaitUntil(check, timeout)
    local deadline = os.clock() + timeout
    while os.clock() < deadline do
        if check() then
            return true
        end
        task.wait()
    end
    return check() and true or false
end

local function IsShownOnScreen(obj)
    if not obj or not obj:IsDescendantOf(playerGui) then
        return false
    end
    local current = obj
    while current and current ~= playerGui do
        if current:IsA("GuiObject") and not current.Visible then
            return false
        end
        if current:IsA("LayerCollector") and not current.Enabled then
            return false
        end
        current = current.Parent
    end
    return true
end

local function IsPageShown(page)
    if not IsShownOnScreen(page) then
        return false
    end
    local container = page.Parent
    local layout = container:FindFirstChildWhichIsA("UIPageLayout")
    if layout then
        if layout.CurrentPage ~= page then
            return false
        end
    elseif not (container:IsA("GuiObject") and container.ClipsDescendants) then
        return true
    end
    if not container:IsA("GuiObject") then
        return true
    end
    local center = page.AbsolutePosition + page.AbsoluteSize / 2
    local min = container.AbsolutePosition
    local max = min + container.AbsoluteSize
    return center.X >= min.X and center.X <= max.X and center.Y >= min.Y and center.Y <= max.Y
end

local function GetScreenCenter(obj)
    local inset = GuiService:GetGuiInset()
    return obj.AbsolutePosition + obj.AbsoluteSize / 2 + inset + Vector2.new(0, CLICK_Y_OFFSET)
end

local function ParseAmount(text)
    return tonumber(string.match(tostring(text or ""), "%d+")) or 1
end

local function GetLabelText(icon, holder_name)
    local holder = icon:FindFirstChild(holder_name)
    local label = holder and holder:FindFirstChild("TextLabel")
    return label and label.Text
end


local function RestoreLayout()
    if pages_layout and layout_animated ~= nil then
        pcall(function()
            pages_layout.Animated = layout_animated
        end)
    end
    layout_animated = nil
end

local function ResetResources()
    RestoreLayout()
    main_gui = nil
    burger_page = nil
    ingredients_path = nil
    ingredients = {}
    drink_path = nil
    side_path = nil
    tabs_path = nil
    pages_layout = nil
    checkmark_path = nil
end

local function ResetOrderState()
    current = nil
end

local function ResourcesValid()
    local objects = {burger_page, ingredients_path, drink_path, side_path, tabs_path}
    for i = 1, 5 do
        local obj = objects[i]
        if not obj or not obj:IsDescendantOf(playerGui) then
            return false
        end
    end
    return true
end


local function Load_items()
    local roots = {burger = ingredients_path, burger_page = burger_page, drink = drink_path, side = side_path, tabs = tabs_path, main = main_gui}
    for name, path in ITEM_PATHS do
        local item = FindPath(roots[path[1]], table.unpack(path, 2))
        ingredients[name] = item
        if not item then
            WarnOnce("path_" .. name, "missing GUI element for " .. name .. " (" .. table.concat(path, "/") .. ")")
        end
    end
end

local function GetItem(name)
    local item = ingredients[name]
    if item and item:IsDescendantOf(playerGui) then
        return item
    end
    Load_items()
    return ingredients[name]
end


local function AntiAfk()
    last_input = os.clock()
    pcall(function()
        VirtualUser:CaptureController()
        VirtualUser:ClickButton2(Vector2.new())
    end)
    pcall(function()
        local viewport = workspace.CurrentCamera.ViewportSize
        vim:SendMouseMoveEvent(viewport.X / 2, viewport.Y / 2, game)
        task.wait(0.1)
        vim:SendMouseMoveEvent(viewport.X / 2 + 10, viewport.Y / 2 + 10, game)
    end)
end


local function GetRoot()
    local character = player.Character
    return character and character:FindFirstChild("HumanoidRootPart")
end

local function CaptureFrames(customer)
    if typeof(customer) ~= "Instance" then
        return
    end
    for _, name in PART_ORDER do
        local part_frame = customer:FindFirstChild(name)
        if part_frame and part_frame:IsA("GuiObject") then
            local store = captured[customer]
            if not store then
                store = {at = os.clock()}
                captured[customer] = store
            end
            store[name] = store[name] or part_frame
        end
    end
end

local function HookStation(station)
    if hooked_station == station then
        return
    end
    if station_conn then
        station_conn:Disconnect()
        station_conn = nil
    end
    hooked_station = station
    local occupied = station and station:FindFirstChild("Occupied")
    if occupied and occupied:IsA("ObjectValue") then
        station_conn = occupied.Changed:Connect(function(value)
            if value then
                customer_seen[value] = customer_seen[value] or os.clock()
                CaptureFrames(value)
            end
        end)
    end
end

local function HookSpawned()
    if spawned_conn and spawned_conn.Connected then
        return
    end
    local spawned = FindPath(workspace, "_game", "SpawnedCharacters")
    if not spawned then
        return
    end
    spawned_conn = spawned.DescendantAdded:Connect(function(obj)
        local name = obj.Name
        if (name == "1" or name == "2" or name == "3") and obj:IsA("GuiObject") then
            local parent = obj.Parent
            if parent and parent:IsA("Model") then
                CaptureFrames(parent)
            end
        end
    end)
end

local function FindStation()
    local stations = FindPath(workspace, "Environment", "Locations", "City", "BloxBurgers", "Interior", "ScriptableObjects", "Cashier", "Workstations")
    local root = GetRoot()
    if not stations or not root then
        return nil
    end
    local best, best_dist = nil, STATION_RADIUS
    for _, station in stations:GetChildren() do
        local part = station:FindFirstChild("StationPart")
        if part and part:IsA("BasePart") then
            local dist = (part.Position - root.Position).Magnitude
            if dist < best_dist then
                best, best_dist = station, dist
            end
        end
    end
    return best
end

local function GetStation()
    local now = os.clock()
    if now - station_checked_at < 2 and (my_station == nil or my_station.Parent) then
        return my_station
    end
    station_checked_at = now
    local station = FindStation()
    if station ~= my_station then
        my_station = station
        HookStation(station)
        if station then
            print("[autofarm] station " .. station.Name)
        end
    end
    if not station then
        WarnOnce("no_station", "can't find your cashier station, using the nearest customer instead")
    end
    return station
end

local function NearestBubbleCustomer()
    local spawned = FindPath(workspace, "_game", "SpawnedCharacters")
    local root = GetRoot()
    if not spawned or not root then
        return nil
    end
    local best, best_dist = nil, 40
    for _, character in spawned:GetChildren() do
        if character.Name == "BloxBurgersCustomer" then
            local head = character:FindFirstChild("Head")
            if head and head:IsA("BasePart") and FindPath(head, "ChatBubble", "Body", "IconFrame") then
                local dist = (head.Position - root.Position).Magnitude
                if dist < best_dist then
                    best, best_dist = character, dist
                end
            end
        end
    end
    return best
end

local function GetCustomer()
    local station = GetStation()
    if station then
        local occupied = station:FindFirstChild("Occupied")
        if occupied and occupied:IsA("ObjectValue") then
            return occupied.Value
        end
    end
    return NearestBubbleCustomer()
end

local function PruneCaches()
    local now = os.clock()
    for customer, store in captured do
        if now - store.at > 300 then
            captured[customer] = nil
        end
    end
    for customer, at in customer_seen do
        if now - at > 300 then
            customer_seen[customer] = nil
        end
    end
end


local function ParseFrame(part_frame)
    local items, amounts = {}, {}
    for _, icon in part_frame:GetChildren() do
        if icon:IsA("ImageLabel") and icon.Image ~= "" and icon.Image ~= PLACEHOLDER_IMAGE then
            table.insert(items, icon.Image)
            table.insert(amounts, tostring(GetLabelText(icon, "Amount") or GetLabelText(icon, "Size") or icon:GetAttribute("Amount") or icon:GetAttribute("Size") or ""))
        end
    end
    if #items == 0 then
        return nil
    end
    return {items = items, amounts = amounts}
end

local function ReadBubble(customer)
    local result = {}
    local icon_frame = FindPath(customer, "Head", "ChatBubble", "Body", "IconFrame")
    if not icon_frame then
        return result
    end
    for _, part_frame in icon_frame:GetChildren() do
        local name = part_frame.Name
        if part_frame:IsA("Frame") and (name == "1" or name == "2" or name == "3") then
            local part = ParseFrame(part_frame)
            if part then
                part.has_drink = part_frame:GetAttribute("HasDrink")
                result[name] = part
            end
        end
    end
    return result
end

local function PartKey(part)
    local keys = {}
    for i, image in part.items do
        keys[i] = image .. "=" .. tostring(part.amounts[i])
    end
    table.sort(keys)
    return table.concat(keys, ",")
end

local function NewOrder(customer)
    local now = os.clock()
    return {
        customer = customer,
        seen_at = customer_seen[customer] or now,
        started = now,
        parts = {},
        done = {},
        source = {},
        attempts = 0,
        repeat_at = 0,
    }
end

local function DropFrameParts(order)
    for name, source in order.source do
        if source == "frames" then
            order.parts[name] = nil
            order.done[name] = nil
            order.source[name] = nil
        end
    end
    order.has_drink = nil
    order.frames_at = nil
end

local function UpdateOrder(order)
    local customer = order.customer
    if use_frames then
        CaptureFrames(customer)
        local frames = captured[customer]
        if frames then
            order.frames_at = order.frames_at or frames.at
            for _, name in PART_ORDER do
                if frames[name] and not order.parts[name] then
                    local part = ParseFrame(frames[name])
                    if part then
                        order.parts[name] = part
                        order.source[name] = "frames"
                    end
                end
            end
            if order.has_drink == nil and frames["1"] then
                order.has_drink = frames["1"]:GetAttribute("HasDrink")
            end
        end
    end
    for name, part in ReadBubble(customer) do
        local known = order.parts[name]
        if known and order.source[name] == "frames" then
            if PartKey(known) == PartKey(part) then
                order.source[name] = "checked"
            else
                warn(("[autofarm] order data (%s) doesn't match the chat bubble (%s), switching to bubble reading"):format(PartKey(known), PartKey(part)))
                use_frames = false
                DropFrameParts(order)
                known = nil
            end
        end
        if not known then
            order.parts[name] = part
            order.source[name] = "bubble"
        end
        if name == "1" and order.has_drink == nil and part.has_drink ~= nil then
            order.has_drink = part.has_drink
        end
    end
end

local function CanRepeat()
    local repeat_button = GetItem("repeat_order")
    return repeat_button ~= nil and repeat_button:GetAttribute("CanRepeat") == true
end

local function OrderComplete(order)
    local parts = order.parts
    if not (parts["1"] and parts["2"]) then
        return false
    end
    if parts["3"] or order.has_drink == false then
        return true
    end
    if order.has_drink == nil then
        local now = os.clock()
        if use_frames and order.frames_at and now - order.frames_at > 1 then
            return true
        end
        if now - order.seen_at > 10 and CanRepeat() then
            return true
        end
    end
    return false
end


local function BurgerCode(names)
    local code = {0, 0, 0, 0, 0, 0}
    local first
    for _, name in names do
        if string.find(name, "Bun") then
            code[6] += 1
        elseif string.find(name, "Patty") then
            local kind = string.find(name, "Meat") and 1 or 2
            if not first then
                code[1] = kind * 10
                first = kind
            end
            if kind == first then
                code[1] += 1
            else
                code[1] *= -1
            end
        else
            local base = string.match(name, "^(.-) %[(.+)%]$")
            local slot = base and BURGER_SLOTS[base]
            if slot then
                code[slot] += 1
            end
        end
    end
    return code
end

local function BurgerNames(part)
    local names = {ITEM_PATHS.bottom_bun[2]}
    for i, image in part.items do
        local item = image_to_object[image]
        local path = item and ITEM_PATHS[item]
        if path and path[1] == "burger" then
            for _ = 1, ParseAmount(part.amounts[i]) do
                table.insert(names, path[2])
            end
        end
    end
    table.insert(names, ITEM_PATHS.top_bun[2])
    return names
end

local function TrayNames(target)
    local names = {}
    for _, child in target:GetChildren() do
        table.insert(names, child.Name)
    end
    return names
end

local function SameCode(a, b)
    for i = 1, 6 do
        if a[i] ~= b[i] then
            return false
        end
    end
    return true
end

local function TrayOption(target, names, bracketed)
    local model = target:FindFirstChildWhichIsA("Model")
    if not model then
        return nil
    end
    local name = model.Name
    if bracketed then
        name = string.match(name, "^(.-) %[(.+)%]$")
    end
    local type_index = name and table.find(names, name)
    local size = model:GetAttribute("Size")
    local size_index = size and table.find(SIZE_NAMES, size)
    return (type_index or 0) * 10 + (size_index or 0)
end

local function ExpectedOption(kind, part)
    local item = image_to_object[part.items[1]]
    local type_index = item and OPTION_CODES[kind][item]
    local letter = string.match(tostring(part.amounts[1] or ""), "%a")
    letter = letter and string.lower(letter)
    local size_index = letter and SIZE_INDEX[letter]
    if not type_index or not size_index then
        return nil
    end
    return type_index * 10 + size_index, item, kind .. "_" .. letter
end

local function GetTarget(name)
    local targets = my_station and my_station:FindFirstChild("FoodTargets")
    return targets and targets:FindFirstChild(name)
end

local function CountModels(target)
    local count = 0
    for _, child in target:GetChildren() do
        if child:IsA("Model") then
            count += 1
        end
    end
    return count
end

local function TrayEmpty()
    local targets = my_station and my_station:FindFirstChild("FoodTargets")
    if not targets then
        return nil
    end
    for _, target in targets:GetChildren() do
        if target:FindFirstChildWhichIsA("Model") then
            return false
        end
    end
    return true
end

local function CheckTray(order)
    local bad = {}
    local burger_target = GetTarget("Burger")
    if burger_target and order.parts["1"] then
        if not SameCode(BurgerCode(TrayNames(burger_target)), BurgerCode(BurgerNames(order.parts["1"]))) then
            table.insert(bad, "1")
        end
    end
    for name, info in PART_INFO do
        local part = order.parts[name]
        local target = GetTarget(info.target)
        if part and target then
            local code = ExpectedOption(info.kind, part)
            if code and TrayOption(target, info.names, info.bracketed) ~= code then
                table.insert(bad, name)
            end
        end
    end
    return bad
end

local function CodeString(code)
    if type(code) == "table" then
        return "{" .. table.concat(code, ",") .. "}"
    end
    return tostring(code)
end

local function OrderString(order)
    local parts = order.parts
    local burger = parts["1"] and CodeString(BurgerCode(BurgerNames(parts["1"]))) or "?"
    local side = parts["2"] and ExpectedOption("s", parts["2"]) or "?"
    local drink = parts["3"] and ExpectedOption("d", parts["3"]) or "-"
    return burger .. " " .. tostring(side) .. " " .. tostring(drink)
end

local function SourceString(order)
    local list = {}
    for _, name in PART_ORDER do
        if order.source[name] then
            table.insert(list, name .. "=" .. order.source[name])
        end
    end
    return table.concat(list, " ")
end

local function TrayString()
    local burger_target, side_target, drink_target = GetTarget("Burger"), GetTarget("Side"), GetTarget("Drink")
    if not burger_target then
        return "?"
    end
    return CodeString(BurgerCode(TrayNames(burger_target))) .. " "
        .. tostring(side_target and TrayOption(side_target, SIDE_NAMES, true)) .. " "
        .. tostring(drink_target and TrayOption(drink_target, DRINK_NAMES, false))
end

local function EncodeOrder(order)
    local burger_part = order.parts["1"]
    for _, image in burger_part.items do
        if not image_to_object[image] then
            WarnOnce("instant_image_" .. image, "unknown burger item " .. image .. " (ignored in instant mode)")
        end
    end
    local names = BurgerNames(burger_part)
    local meat, plant = false, false
    for _, name in names do
        if string.find(name, "Patty") then
            if string.find(name, "Meat") then
                meat = true
            else
                plant = true
            end
        end
    end
    if meat and plant then
        return nil, "mixed patties"
    end
    local side = ExpectedOption("s", order.parts["2"])
    if not side then
        return nil, "can't read side"
    end
    local drink
    if order.parts["3"] then
        drink = ExpectedOption("d", order.parts["3"])
        if not drink then
            return nil, "can't read drink"
        end
    end
    return {BurgerCode(names), side, drink}
end


local function Click(name)
    if not autofarm then
        return false
    end
    local target = GetItem(name)
    if not target then
        WarnOnce("missing_" .. tostring(name), "can't find button: " .. tostring(name))
        return false
    end

    local deadline = os.clock() + 1
    while not IsShownOnScreen(target) do
        if os.clock() > deadline then
            WarnOnce("hidden_" .. name, "button looks hidden, clicking anyway: " .. name)
            break
        end
        task.wait(0.05)
    end

    local delay = CLICK_DELAY_MIN + math.random() * (CLICK_DELAY_MAX - CLICK_DELAY_MIN)
    local path = ITEM_PATHS[name]
    if path and path[1] == "burger" then
        delay = math.max(delay, SAME_BUTTON_GAP - (os.clock() - (last_click_at[name] or 0)))
    end
    task.wait(delay)
    if not autofarm then
        return false
    end

    local pos = GetScreenCenter(target)
    if LOG_CLICKS then
        print(("[autofarm] click %s at %d, %d"):format(name, math.floor(pos.X), math.floor(pos.Y)))
    end
    pcall(function()
        vim:SendMouseMoveEvent(pos.X, pos.Y, game)
    end)
    task.wait(0.03)
    vim:SendMouseButtonEvent(pos.X, pos.Y, 0, true, game, 0)
    task.wait(0.05)
    vim:SendMouseButtonEvent(pos.X, pos.Y, 0, false, game, 0)
    last_click_at[name] = os.clock()
    last_input = os.clock()
    return true
end

local function OrderActive()
    for _, name in {"burger_tab", "side_tab", "drink_tab"} do
        local tab = GetItem(name)
        if tab and tab:GetAttribute("Selected") then
            return true
        end
    end
    return false
end

local function WaitForPage(page, timeout)
    local deadline = os.clock() + timeout
    local last_pos
    while os.clock() < deadline do
        if IsPageShown(page) then
            local pos = page.AbsolutePosition
            if last_pos and (pos - last_pos).Magnitude < 1 then
                return true
            end
            last_pos = pos
        else
            last_pos = nil
        end
        task.wait()
    end
    return false
end

local function OpenPage(tab, page)
    if page_check_failures < 3 then
        if pages_layout and pages_layout.Parent then
            if pages_layout.CurrentPage ~= page then
                pcall(function()
                    pages_layout:JumpTo(page)
                end)
            end
            if WaitForPage(page, 1) then
                page_check_failures = 0
                return true
            end
            warn("[autofarm] couldn't jump to the " .. page.Name .. " page, clicking the tab")
        end
        for attempt = 1, 2 do
            if not Click(tab) then
                return false
            end
            if WaitForPage(page, 1.5) then
                page_check_failures = 0
                return true
            end
            warn("[autofarm] " .. tab .. " didn't open (attempt " .. attempt .. "/2)")
        end
        page_check_failures += 1
        return false
    end

    if pages_layout and pages_layout.Parent then
        pcall(function()
            pages_layout:JumpTo(page)
        end)
    elseif not Click(tab) then
        return false
    end
    task.wait(1.3)
    return true
end

local function ClearBurger(target)
    for _ = 1, 25 do
        local before = CountModels(target)
        if before == 0 then
            return true
        end
        if not Click("undo") then
            return false
        end
        if not WaitUntil(function()
            return CountModels(target) < before
        end, 0.5) then
            return false
        end
    end
    return CountModels(target) == 0
end

local function DoBurger(part)
    local target = GetTarget("Burger")
    local expected = BurgerCode(BurgerNames(part))
    local function built()
        return target ~= nil and SameCode(BurgerCode(TrayNames(target)), expected)
    end
    if built() then
        return true
    end

    SetStatus("Making burger...")
    if not OpenPage("burger_tab", burger_page) then
        return false
    end
    if target and CountModels(target) > 0 then
        ClearBurger(target)
    end

    for _ = 1, 3 do
        if not Click("bottom_bun") then
            return false
        end
        if not target or WaitUntil(function()
            return CountModels(target) > 0
        end, 0.4) then
            break
        end
    end
    for i, image in part.items do
        local item = image_to_object[image]
        local path = item and ITEM_PATHS[item]
        if path and path[1] == "burger" then
            for _ = 1, ParseAmount(part.amounts[i]) do
                if not Click(item) then
                    return false
                end
            end
        else
            WarnOnce("image_" .. image, "unknown burger item " .. image)
        end
    end
    if not Click("top_bun") then
        return false
    end
    if target then
        WaitUntil(built, 0.4)
    end
    return true
end

local function DoOption(name, part)
    local info = PART_INFO[name]
    if not info then
        WarnOnce("part_" .. name, "unknown order part " .. name)
        return false
    end
    local code, item, size_key = ExpectedOption(info.kind, part)
    if not code then
        WarnOnce("option_" .. tostring(part.items[1]) .. "_" .. tostring(part.amounts[1]),
            ("can't read %s: %s / %s"):format(info.label, tostring(part.items[1]), tostring(part.amounts[1])))
        return false
    end
    local target = GetTarget(info.target)
    local function placed()
        return target ~= nil and TrayOption(target, info.names, info.bracketed) == code
    end
    if placed() then
        return true
    end

    SetStatus("Picking " .. info.label .. "...")
    if not OpenPage(info.tab, info.kind == "s" and side_path or drink_path) then
        return false
    end
    for attempt = 1, 3 do
        local type_button = GetItem(item)
        if not (type_button and type_button:GetAttribute("Selected")) then
            if not Click(item) then
                return false
            end
            WaitUntil(function()
                return type_button ~= nil and type_button:GetAttribute("Selected") == true
            end, 0.3)
        end
        local size_button = GetItem(size_key)
        if not (size_button and size_button:GetAttribute("Selected")) then
            if not Click(size_key) then
                return false
            end
        end
        if not target then
            task.wait(0.15)
            return true
        end
        if WaitUntil(placed, 0.5) then
            return true
        end
        warn(("[autofarm] %s %s didn't land (attempt %d/3)"):format(item, size_key, attempt))
    end
    return true
end


local function Confirm(order, reason)
    SetStatus("Confirming (" .. reason .. ")")
    if MIN_ORDER_TIME > 0 then
        local left = MIN_ORDER_TIME - (os.clock() - order.seen_at)
        if left > 0 then
            task.wait(left)
        end
    end
    if not autofarm then
        return false
    end

    local tray = TrayString()
    local confirm_tab = GetItem("confirm")
    local checkmark = checkmark_path
    local fresh = checkmark ~= nil and checkmark.Parent ~= nil and checkmark.Size.X.Scale < 0.05
    local had_items = TrayEmpty() == false
    local function registered()
        return (confirm_tab ~= nil and confirm_tab:GetAttribute("Selected") == true)
            or (fresh and checkmark.Size.X.Scale > 0.05)
            or (had_items and TrayEmpty() == true)
    end

    local ok = false
    for attempt = 1, 2 do
        if not Click("confirm") then
            if not autofarm then
                return false
            end
            break
        end
        ok = WaitUntil(registered, attempt == 1 and 1 or 2)
        if ok then
            break
        end
        warn("[autofarm] confirm didn't register (attempt " .. attempt .. "/2)")
    end

    local correct
    if ok then
        if fresh and WaitUntil(function()
            return checkmark.Size.X.Scale > 0.2
        end, 3) then
            local color = checkmark.BackgroundColor3
            correct = color.G > color.R
        end
        confirm_count += 1
        if correct == false then
            wrong_count += 1
        end
        UpdateStats()
    end

    local verdict = not ok and "NOT REGISTERED" or (correct == nil and "sent" or (correct and "correct" or "WRONG"))
    print(("[autofarm] order #%d %s in %.1fs | order %s [%s] | tray %s"):format(
        confirm_count, verdict, os.clock() - order.seen_at, OrderString(order), SourceString(order), tray))

    local used_frames = false
    for _, source in order.source do
        if source == "frames" then
            used_frames = true
        end
    end
    if correct == false and used_frames and use_frames then
        frames_wrong += 1
        if frames_wrong >= 2 then
            use_frames = false
            warn("[autofarm] 2 wrong orders read from order data, switching to chat bubble reading")
        end
    elseif correct then
        frames_wrong = 0
    end

    last_done_customer = order.customer
    if current == order then
        current = nil
    end
    SetStatus("Waiting for next customer...")
    if TrayEmpty() == nil then
        task.wait(2)
    else
        WaitUntil(function()
            return TrayEmpty() ~= false
        end, 3)
    end
    return true
end

local function GetNet()
    if not module_checked then
        module_checked = true
        local ok, result = pcall(function()
            local module_script = FindPath(player, "PlayerScripts", "Modules", "JobHandler", "BloxBurgersEmployee", "BloxBurgersCashier")
            assert(module_script, "cashier module not found")
            return require(module_script)
        end)
        if ok and type(result) == "table" then
            cashier_module = result
        else
            warn("[autofarm] can't require the cashier module: " .. tostring(result))
        end
    end
    if not cashier_module then
        return nil
    end
    local ok, net = pcall(function()
        return cashier_module.net
    end)
    local valid = ok and net ~= nil and pcall(function()
        assert(type(net.InvokeServer) == "function")
    end)
    if not valid then
        warn("[autofarm] cashier module has no usable net (" .. tostring(net) .. ")")
        return nil
    end
    return net
end

local function TryInstant(order, encoded)
    local net = GetNet()
    if not net then
        SetInstant(false)
        Notify("Instant mode unavailable, using clicks")
        return false
    end

    local left = INSTANT_MIN_TIME - (os.clock() - order.seen_at)
    if left > 0 then
        SetStatus(("Instant order in %.1fs..."):format(left))
        task.wait(left)
    end
    if not autofarm or not instant then
        return false
    end
    if GetCustomer() ~= order.customer then
        return true
    end

    SetStatus("Instant confirming...")
    local ok, result = pcall(function()
        return net:InvokeServer({Type = "ConfirmOrderCashier", Order = encoded})
    end)
    if not ok then
        warn("[autofarm] instant confirm error: " .. tostring(result))
        return false
    end

    local correct = result and true or false
    confirm_count += 1
    if not correct then
        wrong_count += 1
    end
    UpdateStats()
    print(("[autofarm] order #%d instant %s in %.1fs | sent %s %s %s [%s]"):format(
        confirm_count, correct and "correct" or "WRONG", os.clock() - order.seen_at,
        CodeString(encoded[1]), tostring(encoded[2]), tostring(encoded[3]), SourceString(order)))

    if correct then
        instant_wrong = 0
    else
        instant_wrong += 1
        if instant_wrong >= 2 then
            SetInstant(false)
            warn("[autofarm] 2 wrong instant orders in a row, instant mode off")
            Notify("Instant mode gave wrong orders, back to clicks")
        end
    end

    last_done_customer = order.customer
    if current == order then
        current = nil
    end
    SetStatus("Waiting for next customer...")
    return true
end


local function FarmStep()
    if not IsShownOnScreen(tabs_path) then
        WarnOnce("tabs_hidden", "cashier GUI looks hidden, trying anyway")
    end
    HookSpawned()

    local customer = GetCustomer()
    local now = os.clock()

    if not customer then
        current = nil
        last_done_customer = nil
        SetStatus("Waiting for customer...")
        return
    end
    CaptureFrames(customer)
    if customer == last_done_customer then
        SetStatus("Waiting for next customer...")
        return
    end

    last_customer_seen = now
    customer_seen[customer] = customer_seen[customer] or now
    if not current or current.customer ~= customer then
        current = NewOrder(customer)
    end
    local order = current

    local elapsed = now - order.seen_at
    if elapsed < ORDER_START_DELAY or (elapsed < 3 and not OrderActive()) then
        SetStatus("Waiting for order...")
        return
    end

    UpdateOrder(order)

    if now - order.started > ORDER_TIMEOUT then
        warn("[autofarm] order stuck for " .. ORDER_TIMEOUT .. "s, forcing confirm")
        Confirm(order, "stuck")
        return
    end

    local complete = OrderComplete(order)
    if not complete and elapsed > 10 and now - order.repeat_at > 12 and CanRepeat() then
        order.repeat_at = now
        SetStatus("Asking customer to repeat...")
        Click("repeat_order")
        return
    end

    if instant and not order.instant_failed then
        if not complete then
            SetStatus("Waiting for the rest of the order...")
            return
        end
        local encoded, err = EncodeOrder(order)
        if encoded and TryInstant(order, encoded) then
            return
        end
        if err then
            warn("[autofarm] instant mode skipped this order (" .. err .. "), using clicks")
        end
        order.instant_failed = true
    end

    for _, name in PART_ORDER do
        local part = order.parts[name]
        if part and not order.done[name] then
            if not autofarm then
                return
            end
            local ok
            if name == "1" then
                ok = DoBurger(part)
            else
                ok = DoOption(name, part)
            end
            if ok then
                order.done[name] = true
            end
        end
    end

    if not OrderComplete(order) then
        SetStatus("Waiting for the rest of the order...")
        return
    end
    for _, name in PART_ORDER do
        if order.parts[name] and not order.done[name] then
            return
        end
    end

    local bad = CheckTray(order)
    if #bad > 0 then
        if order.attempts < 2 then
            order.attempts += 1
            warn(("[autofarm] tray doesn't match the order (part %s) | order %s | tray %s, fixing"):format(
                table.concat(bad, ","), OrderString(order), TrayString()))
            for _, name in bad do
                order.done[name] = nil
            end
            return
        end
        warn("[autofarm] tray still doesn't match, confirming anyway")
    end

    Confirm(order, "order done")
end


local function LoadResources(my_id)
    SetStatus("Waiting for cashier GUI...")
    Notify('Load resources...')
    ResetResources()
    while autofarm and loop_id == my_id do
        main_gui = playerGui:FindFirstChild("MainGUI")
        local inner = FindPath(main_gui, "CashierFrame", "Background", "InnerBackground")
        local pages = FindPath(inner, "Pages")
        burger_page = FindPath(pages, "Burger")
        ingredients_path = FindPath(burger_page, "Ingredients")
        drink_path = FindPath(pages, "Drink")
        side_path = FindPath(pages, "Side")
        tabs_path = FindPath(inner, "Tabs")
        pages_layout = pages and pages:FindFirstChildWhichIsA("UIPageLayout")
        checkmark_path = FindPath(inner, "Checkmark")
        if ResourcesValid() then
            break
        end
        task.wait(1)
    end
    if not (autofarm and loop_id == my_id and ResourcesValid()) then
        return false
    end

    if FAST_PAGES and pages_layout then
        pcall(function()
            layout_animated = pages_layout.Animated
            pages_layout.Animated = false
        end)
    end
    Load_items()
    pcall(function()
        local inset = GuiService:GetGuiInset()
        local station = GetStation()
        print(("[autofarm] GUI loaded | inset %d | page layout %s | checkmark %s | station %s | tabs visible %s"):format(
            inset.Y, tostring(pages_layout ~= nil), tostring(checkmark_path ~= nil),
            station and station.Name or "none", tostring(IsShownOnScreen(tabs_path))))
    end)
    Notify('Success, script will now work for you :)')
    return true
end

local function IdleReset()
    warn("[autofarm] no customer for " .. IDLE_RESET_TIME .. "s, resetting")
    Notify2("Autofarm reset", "Nothing happened for " .. IDLE_RESET_TIME .. "s, resetting...", "rbxassetid://6031097225")
    last_customer_seen = os.clock()
    ResetOrderState()
    last_done_customer = nil
    ResetResources()
    my_station = nil
    station_checked_at = 0
    page_check_failures = 0
    AntiAfk()
end

local function AntiAfkLoop(my_id)
    while autofarm and loop_id == my_id do
        if os.clock() - last_input > ANTI_AFK_INTERVAL then
            AntiAfk()
        end
        task.wait(5)
    end
end


local function StartLoop(my_id)
    time_started = os.time()
    last_customer_seen = os.clock()
    last_input = os.clock()
    ResetOrderState()
    task.spawn(AntiAfkLoop, my_id)
    local last_prune = os.clock()

    while autofarm and loop_id == my_id do
        if not ResourcesValid() then
            if not LoadResources(my_id) then
                break
            end
        end

        local success, err = pcall(FarmStep)
        if not success then
            warn("[autofarm] error: " .. tostring(err))
            task.wait(1)
        end

        if autofarm and os.clock() - last_customer_seen > IDLE_RESET_TIME then
            IdleReset()
        end

        if os.clock() - last_prune > 30 then
            last_prune = os.clock()
            PruneCaches()
        end

        if autokick and os.time() - time_started > (autofarm_time * 3600) then
            autofarm = false
            player:Kick("The autofarm automatically ended after "..tostring(autofarm_time).." hours! Hope you enjoyed!")
            return
        end

        task.wait(0.1)
    end
end


local function UpdateToggle()
    button.Text = autofarm and "STOP" or "START"
    tween(button, {BackgroundColor3 = autofarm and COLORS.red or COLORS.green})
end

autoKickCheck.MouseButton1Click:Connect(function()
    autokick = not autokick
    setToggle(autoKickCheck, autoKickKnob, autokick)
end)

instantCheck.MouseButton1Click:Connect(function()
    if instant then
        SetInstant(false)
        return
    end
    SetInstant(true)
    module_checked = false
    cashier_module = nil
    task.spawn(function()
        if GetNet() then
            instant_wrong = 0
            Notify("Instant mode on, orders go straight to the server")
        else
            SetInstant(false)
            Notify("Instant mode unavailable here, using clicks")
        end
    end)
end)

button.MouseButton1Click:Connect(function()
    loop_id += 1
    if not autofarm then
        autofarm = true
        session_started = os.clock()
        UpdateToggle()
        task.spawn(StartLoop, loop_id)
    else
        autofarm = false
        farm_time_total += os.clock() - session_started
        UpdateToggle()

        ResetResources()
        ResetOrderState()
        time_started = 0
        SetStatus("Off")
    end
end)

button.MouseEnter:Connect(function()
    tween(button, {BackgroundTransparency = 0.15})
end)
button.MouseLeave:Connect(function()
    tween(button, {BackgroundTransparency = 0})
end)

closeButton.MouseEnter:Connect(function()
    tween(closeButton, {BackgroundColor3 = COLORS.red, TextColor3 = Color3.fromRGB(255, 255, 255)})
end)
closeButton.MouseLeave:Connect(function()
    tween(closeButton, {BackgroundColor3 = COLORS.card, TextColor3 = COLORS.muted})
end)

task.spawn(function()
    while screenGui.Parent do
        local total = farm_time_total
        if autofarm then
            total += os.clock() - session_started
        end
        runtimeValue.Text = FormatTime(total)
        if total >= 60 and confirm_count > 0 then
            runtimeCaption.Text = ("RUNTIME (%d/H)"):format(math.floor(confirm_count / total * 3600))
        end
        task.wait(0.5)
    end
end)

local idledConnection = player.Idled:Connect(function()
    if autofarm then
        AntiAfk()
    end
end)

closeButton.MouseButton1Click:Connect(function()
    autofarm = false
    loop_id += 1
    idledConnection:Disconnect()
    if station_conn then
        station_conn:Disconnect()
    end
    if spawned_conn then
        spawned_conn:Disconnect()
    end
    RestoreLayout()
    screenGui:Destroy()
end)

local dragging = false
local dragInput, mousePos, framePos

frame.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		dragging = true
		mousePos = input.Position
		framePos = frame.Position

		input.Changed:Connect(function()
			if input.UserInputState == Enum.UserInputState.End then
				dragging = false
			end
		end)
	end
end)

frame.InputChanged:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseMovement then
		dragInput = input
	end
end)

game:GetService("UserInputService").InputChanged:Connect(function(input)
	if input == dragInput and dragging then
		local delta = input.Position - mousePos
		frame.Position = UDim2.new(
			framePos.X.Scale, framePos.X.Offset + delta.X,
			framePos.Y.Scale, framePos.Y.Offset + delta.Y
		)
	end
end)
