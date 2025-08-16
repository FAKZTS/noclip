-- NOCLIP SCRIPT COM TEAM CHECK PARA ROBLOX
-- Versão: 3.0 | Para uso autorizado em testes
-- Configurações: Speed=1x, TeamCheck=disabled, Key=V

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local CoreGui = game:GetService("CoreGui")

local LocalPlayer = Players.LocalPlayer
local Mouse = LocalPlayer:GetMouse()

-- Configurações
local Config = {
    Speed = 1,
    KeyCode = Enum.KeyCode.V,
    TeamCheck = "disabled",
    Active = false,
    LastDetectionTime = {}
}

-- Variáveis do sistema
local Flying = false
local NoclipConnection
local BodyVelocity
local BodyPosition  
local BodyAngularVelocity
local DetectionConnection

-- Função para criar notificação no chat
local function Notify(message, color)
    color = color or Color3.fromRGB(255, 255, 255)
    print("🎮 NOCLIP: " .. message)
    
    -- Tenta mostrar notificação visual se possível
    pcall(function()
        local StarterGui = game:GetService("StarterGui")
        StarterGui:SetCore("ChatMakeSystemMessage", {
            Text = "[NOCLIP] " .. message,
            Color = color,
            Font = Enum.Font.GothamBold,
            FontSize = Enum.FontSize.Size18
        })
    end)
end

-- Função para verificar se deve detectar o jogador baseado na equipe
local function ShouldDetectPlayer(player)
    if not player or not player.Parent then return false end
    
    if Config.TeamCheck == "disabled" then
        return false
    elseif Config.TeamCheck == "same-team" then
        return player.Team and LocalPlayer.Team and player.Team == LocalPlayer.Team
    elseif Config.TeamCheck == "different-team" then
        return player.Team and LocalPlayer.Team and player.Team ~= LocalPlayer.Team
    elseif Config.TeamCheck == "all" then
        return true
    end
    return false
end

-- Função para detectar outros players usando noclip
local function DetectNoclipUsers()
    local currentTime = tick()
    
    for _, player in pairs(Players:GetPlayers()) do
        if player ~= LocalPlayer and player.Character and ShouldDetectPlayer(player) then
            local humanoidRootPart = player.Character:FindFirstChild("HumanoidRootPart")
            local humanoid = player.Character:FindFirstChild("Humanoid")
            
            if humanoidRootPart and humanoid then
                local velocity = humanoidRootPart.AssemblyLinearVelocity or humanoidRootPart.Velocity or Vector3.new(0,0,0)
                local speed = velocity.Magnitude
                local position = humanoidRootPart.Position
                
                -- Cooldown para evitar spam (5 segundos por player)
                local lastTime = Config.LastDetectionTime[player.Name] or 0
                if currentTime - lastTime < 5 then
                    continue
                end
                
                -- Detecta velocidade suspeita
                if speed > 60 and humanoid.Health > 0 then
                    Config.LastDetectionTime[player.Name] = currentTime
                    Notify("SUSPEITO: " .. player.Name .. " velocidade " .. math.floor(speed) .. " studs/s", Color3.fromRGB(255, 165, 0))
                end
                
                -- Detecta atravessar paredes (raycast)
                if speed > 20 then
                    local raycastParams = RaycastParams.new()
                    raycastParams.FilterType = Enum.RaycastFilterType.Blacklist
                    raycastParams.FilterDescendantsInstances = {player.Character}
                    
                    local rayDirection = velocity.Unit * 5
                    if rayDirection.Magnitude > 0 then
                        local rayResult = workspace:Raycast(position, rayDirection, raycastParams)
                        
                        if rayResult and rayResult.Instance then
                            local hitPart = rayResult.Instance
                            if hitPart.CanCollide and not hitPart.Parent:FindFirstChild("Humanoid") then
                                Config.LastDetectionTime[player.Name] = currentTime
                                Notify("NOCLIP DETECTADO: " .. player.Name .. " atravessando " .. hitPart.Name, Color3.fromRGB(255, 0, 0))
                            end
                        end
                    end
                end
                
                -- Detecta Y position muito alto ou baixo
                if position.Y > 1000 or position.Y < -500 then
                    Config.LastDetectionTime[player.Name] = currentTime
                    Notify("POSIÇÃO SUSPEITA: " .. player.Name .. " em Y: " .. math.floor(position.Y), Color3.fromRGB(255, 100, 100))
                end
            end
        end
    end
end

-- Função para ativar o noclip
local function StartFlying()
    local character = LocalPlayer.Character
    if not character then 
        Notify("Erro: Personagem não encontrado", Color3.fromRGB(255, 0, 0))
        return 
    end
    
    local humanoidRootPart = character:FindFirstChild("HumanoidRootPart")
    local humanoid = character:FindFirstChildOfClass("Humanoid")
    
    if not humanoidRootPart or not humanoid then 
        Notify("Erro: HumanoidRootPart não encontrado", Color3.fromRGB(255, 0, 0))
        return 
    end
    
    Flying = true
    
    -- Remove objetos antigos se existirem
    if BodyVelocity then BodyVelocity:Destroy() end
    if BodyPosition then BodyPosition:Destroy() end
    if BodyAngularVelocity then BodyAngularVelocity:Destroy() end
    
    -- Cria BodyVelocity
    BodyVelocity = Instance.new("BodyVelocity")
    BodyVelocity.MaxForce = Vector3.new(9e9, 9e9, 9e9)
    BodyVelocity.Velocity = Vector3.new(0, 0, 0)
    BodyVelocity.Parent = humanoidRootPart
    
    -- Cria BodyAngularVelocity
    BodyAngularVelocity = Instance.new("BodyAngularVelocity")
    BodyAngularVelocity.MaxTorque = Vector3.new(9e9, 9e9, 9e9)
    BodyAngularVelocity.AngularVelocity = Vector3.new(0, 0, 0)
    BodyAngularVelocity.Parent = humanoidRootPart
    
    -- Desativa colisões
    for _, part in pairs(character:GetDescendants()) do
        if part:IsA("BasePart") and part ~= humanoidRootPart then
            part.CanCollide = false
        end
    end
    
    -- Conexão principal do movimento
    NoclipConnection = RunService.Heartbeat:Connect(function()
        if not Flying or not humanoidRootPart.Parent then return end
        
        local moveVector = Vector3.new(0, 0, 0)
        local camera = workspace.CurrentCamera
        
        if not camera then return end
        
        -- Calcula direção baseada na câmera
        local cameraCFrame = camera.CFrame
        local forwardVector = cameraCFrame.LookVector
        local rightVector = cameraCFrame.RightVector
        local upVector = Vector3.new(0, 1, 0)
        
        -- Controles WASD
        if UserInputService:IsKeyDown(Enum.KeyCode.W) then
            moveVector = moveVector + forwardVector
        end
        if UserInputService:IsKeyDown(Enum.KeyCode.S) then
            moveVector = moveVector - forwardVector
        end
        if UserInputService:IsKeyDown(Enum.KeyCode.A) then
            moveVector = moveVector - rightVector
        end
        if UserInputService:IsKeyDown(Enum.KeyCode.D) then
            moveVector = moveVector + rightVector
        end
        
        -- Controles verticais
        if UserInputService:IsKeyDown(Enum.KeyCode.Space) then
            moveVector = moveVector + upVector
        end
        if UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) or UserInputService:IsKeyDown(Enum.KeyCode.RightShift) then
            moveVector = moveVector - upVector
        end
        
        -- Aplica movimento
        if moveVector.Magnitude > 0 then
            moveVector = moveVector.Unit
            BodyVelocity.Velocity = moveVector * (Config.Speed * 50)
        else
            BodyVelocity.Velocity = Vector3.new(0, 0, 0)
        end
        
        -- Mantém rotação estável
        BodyAngularVelocity.AngularVelocity = Vector3.new(0, 0, 0)
    end)
    
    -- Inicia detecção se ativada
    if Config.TeamCheck ~= "disabled" then
        DetectionConnection = RunService.Heartbeat:Connect(function()
            if tick() % 2 < 0.1 then -- A cada 2 segundos
                DetectNoclipUsers()
            end
        end)
    end
    
    Notify("Noclip ATIVADO! Velocidade: " .. Config.Speed .. "x", Color3.fromRGB(0, 255, 0))
    if Config.TeamCheck ~= "disabled" then
        Notify("Detecção ativa: " .. Config.TeamCheck, Color3.fromRGB(0, 255, 255))
    end
end

-- Função para desativar o noclip
local function StopFlying()
    Flying = false
    
    -- Desconecta loops
    if NoclipConnection then
        NoclipConnection:Disconnect()
        NoclipConnection = nil
    end
    
    if DetectionConnection then
        DetectionConnection:Disconnect()
        DetectionConnection = nil
    end
    
    -- Remove objetos de movimento
    if BodyVelocity then
        BodyVelocity:Destroy()
        BodyVelocity = nil
    end
    
    if BodyPosition then
        BodyPosition:Destroy()
        BodyPosition = nil
    end
    
    if BodyAngularVelocity then
        BodyAngularVelocity:Destroy()
        BodyAngularVelocity = nil
    end
    
    -- Restaura colisões
    local character = LocalPlayer.Character
    if character then
        for _, part in pairs(character:GetDescendants()) do
            if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" then
                part.CanCollide = true
            end
        end
    end
    
    Notify("Noclip DESATIVADO", Color3.fromRGB(255, 100, 100))
end

-- Toggle function
local function ToggleNoclip()
    if Flying then
        StopFlying()
    else
        StartFlying()
    end
end

-- Bind da tecla
UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if gameProcessed then return end
    
    if input.KeyCode == Config.KeyCode then
        ToggleNoclip()
    end
end)

-- Auto-reinicia quando personagem respawna
LocalPlayer.CharacterAdded:Connect(function(character)
    task.wait(1) -- Aguarda carregar
    if Config.Active then
        StartFlying()
    end
end)

-- Player deixa o jogo - limpa detecção
Players.PlayerRemoving:Connect(function(player)
    if Config.LastDetectionTime[player.Name] then
        Config.LastDetectionTime[player.Name] = nil
    end
end)

-- Inicialização
task.wait(1)
if Config.Active and LocalPlayer.Character then
    StartFlying()
end

Notify("🚀 Script carregado! Tecla: " .. Config.KeyCode.Name, Color3.fromRGB(0, 200, 255))
if Config.TeamCheck ~= "disabled" then
    Notify("🎯 Modo detecção: " .. Config.TeamCheck, Color3.fromRGB(255, 255, 0))
end
