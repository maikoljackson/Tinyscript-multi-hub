-- multi hub/hub_loader.lua
-- Base UI: CatherFI-UI (https://github.com/drcreatordev/CatherFI-UI)
-- Multi-Script Hub Loader + Test Key System + Enhanced Universal Suite

local CatherFI = loadstring(game:HttpGet("https://raw.githubusercontent.com/drcreatordev/CatherFI-UI/main/CatherFI.lua"))()

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")
local HttpService = game:GetService("HttpService")
local TeleportService = game:GetService("TeleportService")
local MarketplaceService = game:GetService("MarketplaceService")
local VirtualUser = game:GetService("VirtualUser")

local LocalPlayer = Players.LocalPlayer

-- ============================================================================
-- CONFIG (Edit your hub settings, links, DB URL, key system, and scripts here)
-- ============================================================================
local Config = {
    HubName = "TinyHub",
    Subtitle = "Multi-Script Loader • v1.3",
    Theme = "Cyber", -- Cyber | Midnight | Glass | Neon

    -- Remote scripts_db.lua URL (replace YOUR_USER/YOUR_REPO when pushed to GitHub)
    DatabaseUrl = "https://raw.githubusercontent.com/YOUR_USER/YOUR_REPO/main/scripts_db.lua",
    LocalDatabaseFile = "scripts_db.lua", -- Fallback for local executor workspace testing

    Links = {
        Discord = "https://discord.gg/EypkZGHv6Q",
        YouTube = "https://www.youtube.com/@Tinyscript",
        Website = "https://tinyscript.xyz/",
    },

    KeySystem = {
        Enabled = true,
        Title = "TinyHub • Key System",
        Subtitle = "Test Key Gate (Edit in Config.KeySystem)",
        SaveKey = true,
        SaveFile = "TinyHub_Key.txt",
        KeyLink = "https://tinyscript.xyz/",
        ValidKeys = {
            "TEST-KEY-1234",
            "TINY-TEST",
            "1234",
        },
    },

    -- Your own scripts -> shown in "Tinyscript Scripts" tab
    TinyscriptScripts = {
        {
            Name = "Grapple Sniper Arena",
            Game = "Grapple Sniper Arena",
            Hub = "TinyScript",
            KeyType = "Keyless",
            Desc = "Official TinyScript suite for Grapple Sniper Arena.",
            Url = "https://raw.githubusercontent.com/maikoljackson/Grapple-Sniper-Arena/main/TinyScript.lua",
            PlaceIds = { 75407502025821 },
        },
        {
            Name = "Killstreak",
            Game = "Killstreak",
            Hub = "TinyScript",
            KeyType = "Keyless",
            Desc = "Official TinyScript suite for Killstreak.",
            Url = "https://raw.githubusercontent.com/maikoljackson/killstreak/main/tinyscript.lua",
            PlaceIds = { 90184287580174 },
        },
        {
            Name = "Murder Mystery 2 Suite",
            Game = "Murder Mystery 2",
            Hub = "TinyScript",
            KeyType = "Keyless",
            Desc = "MM2 Suite — update URL when uploaded to your repo.",
            Url = "https://raw.githubusercontent.com/maikoljackson/mm2/main/mm2_suite.lua",
            PlaceIds = { 142823291 },
        },
        {
            Name = "Revolver Arena",
            Game = "Revolver Arena",
            Hub = "TinyScript",
            KeyType = "Keyless",
            Desc = "Official TinyScript for Revolver Arena — update URL when uploaded.",
            Url = "https://raw.githubusercontent.com/maikoljackson/Revolver-Arena/main/TinyScript.lua",
            PlaceIds = { 108419873026523 },
        },
    },

    -- Loaded dynamically from scripts_db.lua at startup
    CommunityScripts = {},
}

-- ============================================================================
-- HELPERS
-- ============================================================================
local function trim(s)
    return (tostring(s or ""):gsub("^%s*(.-)%s*$", "%1"))
end

local function copyToClipboard(text)
    local fn = setclipboard or toclipboard or (Clipboard and Clipboard.set)
    if fn then
        return pcall(fn, tostring(text))
    end
    return false
end

local function httpFetch(url)
    local ok, res = pcall(function()
        return game:HttpGet(url)
    end)
    if ok and type(res) == "string" and res ~= "" then
        return true, res
    end

    local reqFn = request or http_request or (syn and syn.request) or (http and http.request)
    if reqFn then
        local okReq, resp = pcall(reqFn, {
            Url = url,
            Method = "GET",
            Headers = {
                ["User-Agent"] = "Mozilla/5.0 (Windows NT 10.0; Win64; x64)",
            },
        })
        if okReq and type(resp) == "table" and resp.StatusCode == 200 and type(resp.Body) == "string" and resp.Body ~= "" then
            return true, resp.Body
        end
    end

    return false, res
end

local function loadCommunityDatabase()
    -- 1. Try remote DatabaseUrl if configured
    if Config.DatabaseUrl and Config.DatabaseUrl ~= "" and not string.find(Config.DatabaseUrl, "YOUR_USER", 1, true) then
        local ok, src = httpFetch(Config.DatabaseUrl)
        if ok and type(src) == "string" then
            local fn = loadstring(src)
            if fn then
                local okRun, tbl = pcall(fn)
                if okRun and type(tbl) == "table" then
                    return tbl
                end
            end
        end
    end

    -- 2. Fallback: local scripts_db.lua in executor workspace
    if isfile and readfile and Config.LocalDatabaseFile then
        local okExists, exists = pcall(isfile, Config.LocalDatabaseFile)
        if okExists and exists then
            local okRead, src = pcall(readfile, Config.LocalDatabaseFile)
            if okRead and type(src) == "string" then
                local fn = loadstring(src)
                if fn then
                    local okRun, tbl = pcall(fn)
                    if okRun and type(tbl) == "table" then
                        return tbl
                    end
                end
            end
        end
    end

    return {}
end

local function readSavedKey()
    if not Config.KeySystem.SaveKey then return nil end
    if isfile and readfile then
        local ok, exists = pcall(isfile, Config.KeySystem.SaveFile)
        if ok and exists then
            local ok2, data = pcall(readfile, Config.KeySystem.SaveFile)
            if ok2 and data and trim(data) ~= "" then
                return trim(data)
            end
        end
    end
    return nil
end

local function saveKeyToFile(key)
    if not Config.KeySystem.SaveKey then return end
    if writefile then
        pcall(writefile, Config.KeySystem.SaveFile, trim(key))
    end
end

local function clearSavedKey()
    if delfile and isfile then
        local ok, exists = pcall(isfile, Config.KeySystem.SaveFile)
        if ok and exists then
            pcall(delfile, Config.KeySystem.SaveFile)
        end
    elseif writefile then
        pcall(writefile, Config.KeySystem.SaveFile, "")
    end
end

local function verifyKey(inputKey)
    local cleaned = trim(inputKey)
    if cleaned == "" then
        return false, "Key cannot be empty."
    end
    for _, valid in ipairs(Config.KeySystem.ValidKeys) do
        if cleaned == valid then
            return true, "Test key accepted!"
        end
    end
    return false, "Invalid key. Use TEST-KEY-1234 for testing."
end

local function loadRemoteScript(entry)
    CatherFI:Toast({
        Title = "Loading...",
        Desc = "Fetching " .. entry.Name,
        Type = "info",
        Duration = 2,
    })

    task.spawn(function()
        local okFetch, source = httpFetch(entry.Url)

        if not okFetch or type(source) ~= "string" or source == "" then
            CatherFI:Toast({
                Title = "Fetch Failed",
                Desc = "Could not download " .. entry.Name .. " (" .. tostring(source):sub(1, 50) .. ")",
                Type = "error",
                Duration = 4,
            })
            return
        end

        source = source:gsub("%-%-%[%[rscripts:analytics:start%]%].-%-%-%[%[rscripts:analytics:end%]%]", "")

        local fn, compileErr = loadstring(source)
        if not fn then
            CatherFI:Toast({
                Title = "Compile Error",
                Desc = tostring(compileErr):sub(1, 90),
                Type = "error",
                Duration = 4,
            })
            return
        end

        local okRun, runErr = pcall(fn)
        if okRun then
            CatherFI:Toast({
                Title = "Loaded!",
                Desc = entry.Name .. " executed.",
                Type = "success",
                Duration = 3,
            })
        else
            CatherFI:Toast({
                Title = "Runtime Error",
                Desc = tostring(runErr):sub(1, 90),
                Type = "error",
                Duration = 4,
            })
        end
    end)
end

local function findCurrentGameScript()
    local currentPlace = game.PlaceId
    for _, list in ipairs({ Config.TinyscriptScripts, Config.CommunityScripts }) do
        for _, entry in ipairs(list) do
            if entry.PlaceIds then
                for _, pid in ipairs(entry.PlaceIds) do
                    if pid == currentPlace then
                        return entry
                    end
                end
            end
        end
    end
    return nil
end

local function getGameName()
    local ok, info = pcall(function()
        return MarketplaceService:GetProductInfo(game.PlaceId)
    end)
    if ok and info and info.Name then
        return info.Name
    end
    return "PlaceId " .. tostring(game.PlaceId)
end

local function getExecutorName()
    if identifyexecutor then
        local ok, name = pcall(identifyexecutor)
        if ok and name then return tostring(name) end
    end
    return "Unknown Executor"
end

local function collectUniqueField(list, field, allLabel)
    local seen = {}
    local out = { allLabel }
    for _, item in ipairs(list) do
        local val = item[field]
        if val and val ~= "" and not seen[val] then
            seen[val] = true
            table.insert(out, val)
        end
    end
    return out
end

-- ============================================================================
-- SEARCHABLE & FILTERABLE SCRIPT BROWSER (Game, Hub, Keyless / Keyed)
-- ============================================================================
local function buildScriptBrowser(tab, scriptList, sectionTitle)
    local filterSec = tab:AddSection("SEARCH & FILTERS", { Collapsible = false })

    local searchQuery = ""
    local selectedGame = "All Games"
    local selectedHub = "All Hubs"
    local selectedKey = "All"

    local gameOptions = collectUniqueField(scriptList, "Game", "All Games")
    local hubOptions = collectUniqueField(scriptList, "Hub", "All Hubs")

    local cards = {}
    local countLabel = nil

    local function applyFilters()
        local q = string.lower(trim(searchQuery))
        local shown = 0

        for _, card in ipairs(cards) do
            local entry = card.Entry
            local matchGame = (selectedGame == "All Games") or (entry.Game == selectedGame)
            local matchHub = (selectedHub == "All Hubs") or (entry.Hub == selectedHub)
            local matchKey = (selectedKey == "All") or ((entry.KeyType or "Keyless") == selectedKey)
            local matchSearch = true

            if q ~= "" then
                local haystack = string.lower(table.concat({
                    entry.Name or "",
                    entry.Game or "",
                    entry.Hub or "",
                    entry.KeyType or "",
                    entry.Desc or "",
                }, " "))
                matchSearch = string.find(haystack, q, 1, true) ~= nil
            end

            local visible = matchGame and matchHub and matchKey and matchSearch
            if card.Frame then
                card.Frame.Visible = visible
            end
            if visible then
                shown = shown + 1
            end
        end

        if countLabel then
            countLabel:Set(string.format("Showing %d of %d scripts (%s)", shown, #cards, selectedKey))
        end
    end

    local placeholderText = "Search game, script, or hub..."
    filterSec:AddInput({
        Title = "Search",
        Placeholder = placeholderText,
        Callback = function(text)
            searchQuery = text
            applyFilters()
        end,
    })

    task.defer(function()
        if not tab.Page then return end
        for _, inst in ipairs(tab.Page:GetDescendants()) do
            if inst:IsA("TextBox") and inst.PlaceholderText == placeholderText then
                inst:GetPropertyChangedSignal("Text"):Connect(function()
                    searchQuery = inst.Text
                    applyFilters()
                end)
                break
            end
        end
    end)

    filterSec:AddDropdown({
        Title = "Key Filter",
        Options = { "All", "Keyless", "Keyed" },
        Default = "All",
        Callback = function(val)
            selectedKey = val
            applyFilters()
        end,
    })

    filterSec:AddDropdown({
        Title = "Filter by Game",
        Options = gameOptions,
        Default = "All Games",
        Search = true,
        Callback = function(val)
            selectedGame = val
            applyFilters()
        end,
    })

    filterSec:AddDropdown({
        Title = "Filter by Hub",
        Options = hubOptions,
        Default = "All Hubs",
        Search = true,
        Callback = function(val)
            selectedHub = val
            applyFilters()
        end,
    })

    filterSec:AddButton({
        Title = "Reset Filters",
        Callback = function()
            searchQuery = ""
            selectedGame = "All Games"
            selectedHub = "All Hubs"
            selectedKey = "All"
            if tab.Page then
                for _, inst in ipairs(tab.Page:GetDescendants()) do
                    if inst:IsA("TextBox") and inst.PlaceholderText == placeholderText then
                        inst.Text = ""
                    end
                end
            end
            applyFilters()
        end,
    })

    countLabel = filterSec:AddLabel(string.format("Showing 0 of %d scripts (loading...)", #scriptList))

    local function createCard(entry)
        local beforeCount = #tab.Page:GetChildren()
        local kBadge = (entry.KeyType == "Keyed") and "[KEYED]" or "[KEYLESS]"
        local cardSec = tab:AddSection(string.format("%s %s", kBadge, string.upper(entry.Name)), { Collapsible = false })

        local secFrame = nil
        local children = tab.Page:GetChildren()
        if #children > beforeCount then
            for i = #children, 1, -1 do
                if children[i]:IsA("Frame") then
                    secFrame = children[i]
                    break
                end
            end
        end

        cardSec:AddParagraph({
            Title = string.format("%s  •  %s  •  %s", entry.Game or "Universal", entry.Hub or sectionTitle, entry.KeyType or "Keyless"),
            Desc = entry.Desc or "",
        })
        cardSec:AddButton({
            Title = "Execute " .. entry.Name,
            Callback = function()
                loadRemoteScript(entry)
            end,
        })

        table.insert(cards, {
            Entry = entry,
            Frame = secFrame,
        })
    end

    local immediateCount = math.min(30, #scriptList)
    for i = 1, immediateCount do
        createCard(scriptList[i])
    end
    applyFilters()

    if #scriptList > immediateCount then
        task.spawn(function()
            for i = immediateCount + 1, #scriptList do
                createCard(scriptList[i])
                if (i - immediateCount) % 20 == 0 then
                    applyFilters()
                    task.wait()
                end
            end
            applyFilters()
        end)
    end
end

-- ============================================================================
-- MAIN HUB
-- ============================================================================
local function launchMainHub()
    Config.CommunityScripts = loadCommunityDatabase()
    local totalScripts = #Config.TinyscriptScripts + #Config.CommunityScripts

    local Hub = CatherFI.New({
        Title = Config.HubName,
        Subtitle = Config.Subtitle,
        Theme = Config.Theme,
        Blur = true,
        Size = UDim2.new(0, 660, 0, 480),
    })

    local activeConns = {}
    local function trackConn(c)
        if c then table.insert(activeConns, c) end
        return c
    end

    -- TAB 1: HOME
    local HomeTab = Hub:AddTab({ Name = "Home", Icon = "rbxassetid://6031075938" })
    local InfoSec = HomeTab:AddSection("SESSION INFO", { Collapsible = false })

    local gameName = getGameName()
    InfoSec:AddParagraph({
        Title = "Welcome, " .. (LocalPlayer and LocalPlayer.DisplayName or "Player"),
        Desc = string.format(
            "Game: %s\nPlaceId: %d\nExecutor: %s\nTinyscript Scripts: %d  |  Community Scripts: %d",
            gameName,
            game.PlaceId,
            getExecutorName(),
            #Config.TinyscriptScripts,
            #Config.CommunityScripts
        ),
    })

    if #Config.CommunityScripts == 0 then
        InfoSec:AddLabel("scripts_db.lua not loaded — set Config.DatabaseUrl or place scripts_db.lua in workspace.")
    end

    local detected = findCurrentGameScript()
    if detected then
        local DetectSec = HomeTab:AddSection("DETECTED GAME", { Collapsible = false })
        DetectSec:AddParagraph({
            Title = "Supported Game Found: " .. detected.Name,
            Desc = string.format("[%s • %s] %s", detected.Hub or "Script", detected.KeyType or "Keyless", detected.Desc or ""),
        })
        DetectSec:AddButton({
            Title = "Load " .. detected.Name,
            Callback = function()
                loadRemoteScript(detected)
            end,
        })
    else
        InfoSec:AddLabel("No auto-detected script for this PlaceId — browse the tabs.")
    end

    -- TAB 2: TINYSCRIPT SCRIPTS
    local TinyTab = Hub:AddTab({ Name = "Tinyscript Scripts", Icon = "rbxassetid://6031265976" })
    buildScriptBrowser(TinyTab, Config.TinyscriptScripts, "TinyScript")

    -- TAB 3: SCRIPTS (Community / Third-Party + One-Time Warning)
    local ScriptsTab = Hub:AddTab({ Name = "Scripts", Icon = "rbxassetid://6031158108" })
    local warnedUnofficial = false

    if ScriptsTab.Page then
        ScriptsTab.Page:GetPropertyChangedSignal("Visible"):Connect(function()
            if ScriptsTab.Page.Visible and not warnedUnofficial then
                warnedUnofficial = true
                Hub:Toast({
                    Title = "Unofficial Scripts Warning",
                    Desc = "These are not official scripts, we are not affiliated to them.",
                    Type = "warn",
                    Duration = 6,
                })
            end
        end)
    end

    buildScriptBrowser(ScriptsTab, Config.CommunityScripts, "Community")

    -- TAB 4: UNIVERSAL UTILITIES
    local UtilTab = Hub:AddTab({ Name = "Universal", Icon = "rbxassetid://6031280882" })

    local MoveSec = UtilTab:AddSection("MOVEMENT", { Collapsible = false })
    local targetWS = 16
    local lockWS = false
    local infJumpEnabled = false
    local noclipEnabled = false
    local flyEnabled = false
    local flySpeed = 60
    local clickTpEnabled = false
    local antiVoidEnabled = false

    MoveSec:AddSlider({
        Title = "WalkSpeed",
        Min = 16,
        Max = 300,
        Default = 16,
        Step = 1,
        Suffix = "ws",
        Callback = function(v)
            targetWS = v
            local char = LocalPlayer.Character
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            if hum then hum.WalkSpeed = v end
        end,
    })

    MoveSec:AddToggle({
        Title = "Lock WalkSpeed",
        Desc = "Prevents games from resetting your WalkSpeed",
        Default = false,
        Callback = function(state)
            lockWS = state
        end,
    })

    MoveSec:AddSlider({
        Title = "JumpPower",
        Min = 50,
        Max = 350,
        Default = 50,
        Step = 5,
        Suffix = "jp",
        Callback = function(v)
            local char = LocalPlayer.Character
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            if hum then
                hum.UseJumpPower = true
                hum.JumpPower = v
            end
        end,
    })

    MoveSec:AddToggle({
        Title = "Infinite Jump",
        Desc = "Jump again mid-air",
        Default = false,
        Callback = function(state)
            infJumpEnabled = state
        end,
    })

    MoveSec:AddToggle({
        Title = "Noclip",
        Desc = "Walk through walls and objects",
        Default = false,
        Callback = function(state)
            noclipEnabled = state
        end,
    })

    MoveSec:AddToggle({
        Title = "Fly (WASD + Space/Ctrl)",
        Desc = "Smooth camera-relative flight",
        Default = false,
        Callback = function(state)
            flyEnabled = state
            local char = LocalPlayer.Character
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            if hum then hum.PlatformStand = state end
            if not state and char then
                local root = char:FindFirstChild("HumanoidRootPart")
                if root then
                    local bv = root:FindFirstChild("TinyFlyBV")
                    if bv then bv:Destroy() end
                end
            end
        end,
    })

    MoveSec:AddSlider({
        Title = "Fly Speed",
        Min = 20,
        Max = 250,
        Default = 60,
        Step = 5,
        Suffix = "spd",
        Callback = function(v)
            flySpeed = v
        end,
    })

    MoveSec:AddToggle({
        Title = "Ctrl + Click Teleport",
        Desc = "Hold LeftCtrl and Click to teleport",
        Default = false,
        Callback = function(state)
            clickTpEnabled = state
        end,
    })

    trackConn(UserInputService.JumpRequest:Connect(function()
        if infJumpEnabled then
            local char = LocalPlayer.Character
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            if hum then hum:ChangeState(Enum.HumanoidStateType.Jumping) end
        end
    end))

    trackConn(RunService.Stepped:Connect(function()
        local char = LocalPlayer.Character
        if not char then return end
        if noclipEnabled then
            for _, part in ipairs(char:GetDescendants()) do
                if part:IsA("BasePart") and part.CanCollide then
                    part.CanCollide = false
                end
            end
        end
        if lockWS then
            local hum = char:FindFirstChildOfClass("Humanoid")
            if hum and hum.WalkSpeed ~= targetWS then
                hum.WalkSpeed = targetWS
            end
        end
        if antiVoidEnabled then
            local root = char:FindFirstChild("HumanoidRootPart")
            if root and root.Position.Y < -150 then
                root.CFrame = CFrame.new(root.Position.X, 80, root.Position.Z)
                root.Velocity = Vector3.zero
            end
        end
    end))

    trackConn(RunService.RenderStepped:Connect(function()
        if not flyEnabled then return end
        local char = LocalPlayer.Character
        local root = char and char:FindFirstChild("HumanoidRootPart")
        local cam = workspace.CurrentCamera
        if not root or not cam then return end

        local bv = root:FindFirstChild("TinyFlyBV")
        if not bv then
            bv = Instance.new("BodyVelocity")
            bv.Name = "TinyFlyBV"
            bv.MaxForce = Vector3.new(9e9, 9e9, 9e9)
            bv.Parent = root
        end

        local dir = Vector3.zero
        if UserInputService:IsKeyDown(Enum.KeyCode.W) then dir = dir + cam.CFrame.LookVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.S) then dir = dir - cam.CFrame.LookVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.A) then dir = dir - cam.CFrame.RightVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.D) then dir = dir + cam.CFrame.RightVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.Space) then dir = dir + Vector3.new(0, 1, 0) end
        if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then dir = dir - Vector3.new(0, 1, 0) end

        bv.Velocity = (dir.Magnitude > 0 and dir.Unit or Vector3.zero) * flySpeed
    end))

    local mouse = LocalPlayer and LocalPlayer:GetMouse()
    if mouse then
        trackConn(mouse.Button1Down:Connect(function()
            if not clickTpEnabled then return end
            if not UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then return end
            local char = LocalPlayer.Character
            local root = char and char:FindFirstChild("HumanoidRootPart")
            if root and mouse.Hit then
                root.CFrame = CFrame.new(mouse.Hit.Position + Vector3.new(0, 3, 0))
            end
        end))
    end

    local VisSec = UtilTab:AddSection("VISUALS & CAMERA", { Collapsible = false })
    local espEnabled = false
    local espHighlights = {}
    local savedLighting = {
        Brightness = Lighting.Brightness,
        ClockTime = Lighting.ClockTime,
        FogEnd = Lighting.FogEnd,
        GlobalShadows = Lighting.GlobalShadows,
    }

    local function applyEspToPlayer(plr)
        if plr == LocalPlayer then return end
        local function addHighlight(char)
            if not espEnabled or not char then return end
            if char:FindFirstChild("TinyHubESP") then return end
            local hl = Instance.new("Highlight")
            hl.Name = "TinyHubESP"
            hl.FillColor = Color3.fromRGB(124, 92, 255)
            hl.OutlineColor = Color3.fromRGB(255, 255, 255)
            hl.FillTransparency = 0.55
            hl.OutlineTransparency = 0
            hl.Adornee = char
            hl.Parent = char
            espHighlights[plr] = hl
        end
        if plr.Character then addHighlight(plr.Character) end
        trackConn(plr.CharacterAdded:Connect(addHighlight))
    end

    VisSec:AddToggle({
        Title = "Player Highlight ESP",
        Desc = "See all players through walls",
        Default = false,
        Callback = function(state)
            espEnabled = state
            if state then
                for _, plr in ipairs(Players:GetPlayers()) do
                    applyEspToPlayer(plr)
                end
            else
                for _, hl in pairs(espHighlights) do
                    if hl and hl.Parent then hl:Destroy() end
                end
                espHighlights = {}
            end
        end,
    })

    trackConn(Players.PlayerAdded:Connect(function(plr)
        if espEnabled then applyEspToPlayer(plr) end
    end))

    VisSec:AddToggle({
        Title = "Fullbright",
        Desc = "Removes darkness and shadows",
        Default = false,
        Callback = function(state)
            if state then
                Lighting.Brightness = 2
                Lighting.ClockTime = 14
                Lighting.FogEnd = 100000
                Lighting.GlobalShadows = false
            else
                Lighting.Brightness = savedLighting.Brightness
                Lighting.ClockTime = savedLighting.ClockTime
                Lighting.FogEnd = savedLighting.FogEnd
                Lighting.GlobalShadows = savedLighting.GlobalShadows
            end
        end,
    })

    VisSec:AddSlider({
        Title = "Camera FOV",
        Min = 50,
        Max = 120,
        Default = 70,
        Step = 1,
        Suffix = "fov",
        Callback = function(v)
            if workspace.CurrentCamera then
                workspace.CurrentCamera.FieldOfView = v
            end
        end,
    })

    local ProtSec = UtilTab:AddSection("PLAYER & PROTECTION", { Collapsible = false })
    ProtSec:AddToggle({
        Title = "Anti-AFK",
        Desc = "Prevents 20-minute idle kick",
        Default = false,
        Callback = function(state)
            if state then
                trackConn(LocalPlayer.Idled:Connect(function()
                    VirtualUser:Button2Down(Vector2.new(0, 0), workspace.CurrentCamera.CFrame)
                    task.wait(1)
                    VirtualUser:Button2Up(Vector2.new(0, 0), workspace.CurrentCamera.CFrame)
                end))
            end
        end,
    })

    ProtSec:AddToggle({
        Title = "Anti-Void",
        Desc = "Teleports you back up if falling under -150 Y",
        Default = false,
        Callback = function(state)
            antiVoidEnabled = state
        end,
    })

    ProtSec:AddButton({
        Title = "Reset Character",
        Callback = function()
            local char = LocalPlayer.Character
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            if hum then hum.Health = 0 end
        end,
    })

    local ServerSec = UtilTab:AddSection("SERVER & PERFORMANCE", { Collapsible = false })
    ServerSec:AddButton({
        Title = "FPS Booster (Low Graphics)",
        Callback = function()
            for _, v in ipairs(workspace:GetDescendants()) do
                if v:IsA("ParticleEmitter") or v:IsA("Trail") or v:IsA("Smoke") or v:IsA("Fire") or v:IsA("Sparkles") then
                    v.Enabled = false
                elseif v:IsA("Decal") or v:IsA("Texture") then
                    v.Transparency = 1
                elseif v:IsA("BasePart") then
                    v.Material = Enum.Material.SmoothPlastic
                    v.Reflectance = 0
                end
            end
            Lighting.GlobalShadows = false
            Hub:Toast({ Title = "FPS Booster", Desc = "Low graphics mode applied.", Type = "success", Duration = 3 })
        end,
    })

    ServerSec:AddButton({
        Title = "Rejoin Current Server",
        Callback = function()
            TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, LocalPlayer)
        end,
    })

    ServerSec:AddButton({
        Title = "Server Hop (Random)",
        Callback = function()
            local ok, res = pcall(function()
                local url = string.format(
                    "https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=Asc&limit=100",
                    game.PlaceId
                )
                return HttpService:JSONDecode(game:HttpGet(url))
            end)
            if ok and res and res.data then
                for _, srv in ipairs(res.data) do
                    if srv.playing < srv.maxPlayers and srv.id ~= game.JobId then
                        TeleportService:TeleportToPlaceInstance(game.PlaceId, srv.id, LocalPlayer)
                        return
                    end
                end
            end
            Hub:Toast({ Title = "Server Hop", Desc = "No open server found.", Type = "warn", Duration = 3 })
        end,
    })

    ServerSec:AddButton({
        Title = "Copy PlaceId & JobId",
        Callback = function()
            local info = string.format("PlaceId: %d | JobId: %s", game.PlaceId, tostring(game.JobId))
            copyToClipboard(info)
            Hub:Toast({ Title = "Copied", Desc = info, Type = "info", Duration = 3 })
        end,
    })

    -- TAB 5: INFORMATION
    local InfoTab = Hub:AddTab({ Name = "Information", Icon = "rbxassetid://4483345998" })
    local LinksSec = InfoTab:AddSection("OFFICIAL LINKS", { Collapsible = false })

    LinksSec:AddParagraph({
        Title = Config.HubName .. " Community & Socials",
        Desc = "Click any button below to copy the link to your clipboard.",
    })

    local linkEntries = {
        { Title = "Discord", Url = Config.Links.Discord },
        { Title = "YouTube", Url = Config.Links.YouTube },
        { Title = "Website", Url = Config.Links.Website },
    }

    for _, link in ipairs(linkEntries) do
        LinksSec:AddButton({
            Title = "Copy " .. link.Title .. " (" .. link.Url .. ")",
            Callback = function()
                if copyToClipboard(link.Url) then
                    Hub:Toast({ Title = link.Title .. " Copied", Desc = link.Url, Type = "success", Duration = 3 })
                else
                    Hub:Toast({ Title = link.Title, Desc = link.Url, Type = "info", Duration = 5 })
                end
            end,
        })
    end

    local AboutSec = InfoTab:AddSection("ABOUT", { Collapsible = false })
    AboutSec:AddParagraph({
        Title = Config.HubName .. " • TinyScript",
        Desc = "Official hub loader powered by CatherFI-UI. Your scripts are in 'Tinyscript Scripts'. Verified community scripts are in 'Scripts'.",
    })

    -- TAB 6: SETTINGS
    local SettingsTab = Hub:AddTab({ Name = "Settings", Icon = "rbxassetid://6031280882" })
    local CfgSec = SettingsTab:AddSection("HUB SETTINGS", { Collapsible = false })

    CfgSec:AddDropdown({
        Title = "Theme",
        Options = { "Cyber", "Midnight", "Glass", "Neon" },
        Default = Config.Theme,
        Callback = function(v)
            Hub:SetTheme(v)
        end,
    })

    CfgSec:AddButton({
        Title = "Clear Saved Key",
        Callback = function()
            clearSavedKey()
            Hub:Toast({ Title = "Key Cleared", Desc = "Saved key removed. Key gate will show next run.", Type = "info", Duration = 3 })
        end,
    })

    CfgSec:AddLabel("Toggle UI: K or RightControl")
    CfgSec:AddDivider()
    CfgSec:AddButton({
        Title = "Destroy Hub",
        Callback = function()
            flyEnabled = false
            noclipEnabled = false
            lockWS = false
            for _, c in ipairs(activeConns) do
                pcall(function() c:Disconnect() end)
            end
            for _, hl in pairs(espHighlights) do
                pcall(function() hl:Destroy() end)
            end
            Hub:Destroy()
        end,
    })

    Hub:Toast({
        Title = Config.HubName .. " Ready",
        Desc = "Key verified • " .. totalScripts .. " scripts loaded",
        Type = "success",
        Duration = 3,
    })
end

-- ============================================================================
-- KEY SYSTEM GATE
-- ============================================================================
local function startKeyGate()
    if not Config.KeySystem.Enabled then
        launchMainHub()
        return
    end

    local saved = readSavedKey()
    if saved then
        local ok = verifyKey(saved)
        if ok then
            CatherFI:Toast({
                Title = "Auto-Verified",
                Desc = "Loaded saved key.",
                Type = "success",
                Duration = 2,
            })
            launchMainHub()
            return
        end
    end

    local KeyHub = CatherFI.New({
        Title = Config.KeySystem.Title,
        Subtitle = Config.KeySystem.Subtitle,
        Theme = Config.Theme,
        Blur = true,
        Size = UDim2.new(0, 520, 0, 360),
    })

    local KeyTab = KeyHub:AddTab({ Name = "Key System", Icon = "rbxassetid://6031280882" })
    local KeySec = KeyTab:AddSection("AUTHENTICATION", { Collapsible = false })

    KeySec:AddParagraph({
        Title = "Enter Access Key",
        Desc = "Test mode active. Valid test keys: TEST-KEY-1234, TINY-TEST, 1234",
    })

    local typedKey = ""

    local function readInputBoxText()
        if KeyHub.Gui then
            for _, inst in ipairs(KeyHub.Gui:GetDescendants()) do
                if inst:IsA("TextBox") and inst.PlaceholderText == "Paste your key here..." then
                    return inst.Text
                end
            end
        end
        return typedKey
    end

    local function attemptUnlock(rawText)
        local candidate = trim(rawText ~= "" and rawText or readInputBoxText())
        local valid, msg = verifyKey(candidate)
        if valid then
            saveKeyToFile(candidate)
            KeyHub:Toast({ Title = "Access Granted", Desc = msg, Type = "success", Duration = 2 })
            task.wait(0.35)
            KeyHub:Destroy()
            launchMainHub()
        else
            KeyHub:Toast({ Title = "Access Denied", Desc = msg, Type = "error", Duration = 3 })
        end
    end

    KeySec:AddInput({
        Title = "Key",
        Placeholder = "Paste your key here...",
        Callback = function(text)
            typedKey = text
            attemptUnlock(text)
        end,
    })

    KeySec:AddButton({
        Title = "Verify Key",
        Callback = function()
            attemptUnlock(readInputBoxText())
        end,
    })

    KeySec:AddButton({
        Title = "Get Key (Copy Link)",
        Callback = function()
            if copyToClipboard(Config.KeySystem.KeyLink) then
                KeyHub:Toast({ Title = "Copied!", Desc = "Key link copied to clipboard.", Type = "info", Duration = 3 })
            else
                KeyHub:Toast({ Title = "Key Link", Desc = Config.KeySystem.KeyLink, Type = "info", Duration = 5 })
            end
        end,
    })

    KeySec:AddButton({
        Title = "Copy Test Key (TEST-KEY-1234)",
        Callback = function()
            copyToClipboard("TEST-KEY-1234")
            KeyHub:Toast({ Title = "Test Key Copied", Desc = "TEST-KEY-1234 copied to clipboard.", Type = "success", Duration = 2 })
        end,
    })
end

startKeyGate()
