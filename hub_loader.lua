-- multi hub/hub_loader.lua
-- Thin Key-Gate Client (Main Hub payload is delivered server-side only after key verification)

local CatherFI = loadstring(game:HttpGet("https://raw.githubusercontent.com/drcreatordev/CatherFI-UI/main/CatherFI.lua"))()
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local LocalPlayer = Players.LocalPlayer

local Config = {
    Title = "TinyHub • Key System",
    Subtitle = "Custom Key Verification",
    Theme = "Cyber",
    SaveKey = true,
    SaveFile = "TinyHub_Key.txt",
    WorkerUrl = "https://super-thunder-ac90.tinyscriptholder.workers.dev",
}

local function trim(s)
    return (tostring(s or ""):gsub("^%s*(.-)%s*$", "%1"))
end

local function copyToClipboard(text)
    local fn = setclipboard or toclipboard or (Clipboard and Clipboard.set)
    if fn then return pcall(fn, tostring(text)) end
    return false
end

local function readSavedKey()
    if not Config.SaveKey then return nil end
    if isfile and readfile then
        local ok, exists = pcall(isfile, Config.SaveFile)
        if ok and exists then
            local ok2, data = pcall(readfile, Config.SaveFile)
            if ok2 and data and trim(data) ~= "" then return trim(data) end
        end
    end
    return nil
end

local function saveKeyToFile(key)
    if not Config.SaveKey then return end
    if writefile then pcall(writefile, Config.SaveFile, trim(key)) end
end

local function getIdentifier()
    local hwid = (gethwid and pcall(gethwid) and gethwid()) or tostring(LocalPlayer and LocalPlayer.UserId or "0")
    return tostring(hwid)
end

local fRequest = request or http_request or syn_request or (syn and syn.request) or (http and http.request)

local function postJson(path, payload)
    if not fRequest then
        return false, "Executor does not support HTTP request."
    end
    local base = trim(Config.WorkerUrl):gsub("/+$", "")
    local okReq, resp = pcall(fRequest, {
        Url = base .. path,
        Method = "POST",
        Headers = { ["Content-Type"] = "application/json" },
        Body = HttpService:JSONEncode(payload),
    })
    if not okReq or type(resp) ~= "table" then
        return false, "Failed to reach key server."
    end
    local okDec, decoded = pcall(function() return HttpService:JSONDecode(resp.Body) end)
    if not okDec or type(decoded) ~= "table" then
        return false, "Invalid server response."
    end
    return true, decoded
end

local function verifyAndLaunch(key)
    local cleaned = trim(key)
    if cleaned == "" then return false, "Key cannot be empty." end
    local ok, res = postJson("/verify", { key = cleaned, identifier = getIdentifier() })
    if not ok then return false, res end
    if res.valid == true and type(res.payload) == "string" and res.payload ~= "" then
        saveKeyToFile(cleaned)
        local fn, err = loadstring(res.payload)
        if not fn then
            return false, "Payload compile error: " .. tostring(err)
        end
        task.spawn(fn)
        return true, tostring(res.message or "Key verified!")
    end
    return false, tostring(res.message or "Invalid key.")
end

local function getKeyLink()
    local ok, res = postJson("/start", { identifier = getIdentifier() })
    if not ok then return false, res end
    if res.success and res.url then return true, res.url end
    return false, tostring(res.message or "Failed to generate link.")
end

local function startKeyGate()
    local saved = readSavedKey()
    if saved then
        local ok = verifyAndLaunch(saved)
        if ok then return end
    end

    local KeyHub = CatherFI.New({
        Title = Config.Title,
        Subtitle = Config.Subtitle,
        Theme = Config.Theme,
        Blur = true,
        Size = UDim2.new(0, 520, 0, 360),
    })

    local KeyTab = KeyHub:AddTab({ Name = "Key System", Icon = "rbxassetid://6031280882" })
    local KeySec = KeyTab:AddSection("AUTHENTICATION", { Collapsible = false })

    KeySec:AddParagraph({
        Title = "Enter Access Key",
        Desc = "Click 'Get Key (Copy Link)', complete the 2 short steps in your browser, and paste your key below.",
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
        local valid, msg = verifyAndLaunch(candidate)
        if valid then
            KeyHub:Toast({ Title = "Access Granted", Desc = msg, Type = "success", Duration = 2 })
            task.wait(0.3)
            KeyHub:Destroy()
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
            local ok, linkOrErr = getKeyLink()
            if ok and linkOrErr then
                if copyToClipboard(linkOrErr) then
                    KeyHub:Toast({ Title = "Copied!", Desc = "Key link copied to clipboard.", Type = "info", Duration = 3 })
                else
                    KeyHub:Toast({ Title = "Key Link", Desc = linkOrErr, Type = "info", Duration = 5 })
                end
            else
                KeyHub:Toast({ Title = "Error", Desc = tostring(linkOrErr or "Failed to get link."), Type = "error", Duration = 3 })
            end
        end,
    })
end

startKeyGate()
