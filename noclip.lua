-- NOCLIP SCRIPT COM TEAM CHECK
-- Versão: 2.0 | Para uso autorizado em testes
-- Configurações atuais: Speed=1.2x, TeamCheck=disabled, Key=V

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LocalPlayer = Players.LocalPlayer
local Camera = workspace.CurrentCamera

-- Configurações
local Config = {
    Speed = 1.2,
    Key = Enum.KeyCode.V,
    TeamCheck = "disabled",
    Active = false
}

-- Variáveis do sistema
local NoclipConnection
local BodyVelocity
local BodyAngularVelocity
local Flying = false

-- Função para verificar se deve detectar o jogador baseado na equipe
local function ShouldDetectPlayer(player)
    if Config.TeamCheck == "disabled" then
        return true
    elseif Config.TeamCheck == "same-team" then
        return player.Team == LocalPlayer.Team
    elseif Config.TeamCheck == "different-team" then
        return player.Team ~= LocalPlayer.Team
    elseif Config.TeamCheck == "all" then
        return true
    end
    return false
end

-- Função para detectar outros players usando noclip
local function DetectNoclipUsers()
    for _, player in pairs(Players:GetPlayers()) do
        if player ~= LocalPlayer and player.Character and ShouldDetectPlayer(player) then
            local humanoidRootPart = player.Character:FindFirstChild("HumanoidRootPart")
            if humanoidRootPart then
                local velocity = humanoidRootPart.Velocity
                local speed = velocity.Magnitude
                
                -- Detecta movimento suspeito (muito rápido ou através de objetos)
                if speed > 50 then -- Velocidade suspeita
                    print("⚠️ DETECÇÃO: " .. player.Name .. " movendo-se a " .. math.floor(speed) .. " studs/s")
                end
                
                -- Verifica colisão com paredes
                local raycast = workspace:Raycast(humanoidRootPart.Position, velocity.Unit * 10)
                if not raycast and speed > 10 then
                    print("🔍 POSSÍVEL NOCLIP: " .. player.Name .. " pode estar usando noclip")
                end
            end
        end
    end
end

-- Função para ativar o noclip
local function StartFlying()
    local character = LocalPlayer.Character
    if not character then return end
    
    local humanoidRootPart = character:FindFirstChild("HumanoidRootPart")
    local humanoid = character:FindFirstChild("Humanoid")
    
    if not humanoidRootPart or not humanoid then return end
    
    Flying = true
    
    -- Cria BodyVelocity para controle de movimento
    BodyVelocity = Instance.new("BodyVelocity")
    BodyVelocity.MaxForce = Vector3.new(4000, 4000, 4000)
    BodyVelocity.Velocity = Vector3.new(0, 0, 0)
    BodyVelocity.Parent = humanoidRootPart
    
    -- Cria BodyAngularVelocity para controle de rotação
    BodyAngularVelocity = Instance.new("BodyAngularVelocity")
    BodyAngularVelocity.MaxTorque = Vector3.new(4000, 4000, 4000)
    BodyAngularVelocity.AngularVelocity = Vector3.new(0, 0, 0)
    BodyAngularVelocity.Parent = humanoidRootPart
    
    -- Remove colisão
    for _, part in pairs(character:GetDescendants()) do
        if part:IsA("BasePart") then
            part.CanCollide = false
        end
    end
    
    -- Conexão do movimento
    NoclipConnection = RunService.Heartbeat:Connect(function()
        if not Flying then return end
        
        local moveVector = Vector3.new(0, 0, 0)
        local camera = workspace.CurrentCamera
        local cameraCFrame = camera.CFrame
        
        -- Controles de movimento
        if UserInputService:IsKeyDown(Enum.KeyCode.W) then
            moveVector = moveVector + cameraCFrame.LookVector
        end
        if UserInputService:IsKeyDown(Enum.KeyCode.S) then
            moveVector = moveVector - cameraCFrame.LookVector
        end
        if UserInputService:IsKeyDown(Enum.KeyCode.A) then
            moveVector = moveVector - cameraCFrame.RightVector
        end
        if UserInputService:IsKeyDown(Enum.KeyCode.D) then
            moveVector = moveVector + cameraCFrame.RightVector
        end
        if UserInputService:IsKeyDown(Enum.KeyCode.Space) then
            moveVector = moveVector + Vector3.new(0, 1, 0)
        end
        if UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) then
            moveVector = moveVector - Vector3.new(0, 1, 0)
        end
        
        -- Aplica velocidade
        if BodyVelocity then
            BodyVelocity.Velocity = moveVector * (Config.Speed * 16)
        end
        
        -- Detecta outros usuários a cada segundo
        if tick() % 1 < 0.02 then -- Aproximadamente 1 vez por segundo
            DetectNoclipUsers()
        end
    end)
    
    print("✅ Noclip ativado! Velocidade: " .. Config.Speed .. "x")
    print("📋 Team Check: " .. Config.TeamCheck)
end

-- Função para desativar o noclip
local function StopFlying()
    Flying = false
    
    if NoclipConnection then
        NoclipConnection:Disconnect()
        NoclipConnection = nil
    end
    
    if BodyVelocity then
        BodyVelocity:Destroy()
        BodyVelocity = nil
    end
    
    if BodyAngularVelocity then
        BodyAngularVelocity:Destroy()
        BodyAngularVelocity = nil
    end
    
    -- Restaura colisão
    local character = LocalPlayer.Character
    if character then
        for _, part in pairs(character:GetDescendants()) do
            if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" then
                part.CanCollide = true
            end
        end
    end
    
    print("❌ Noclip desativado")
end

-- Toggle do noclip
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
    
    if input.KeyCode == Config.Key then
        ToggleNoclip()
    end
end)

-- Detecta quando o personagem respawna
LocalPlayer.CharacterAdded:Connect(function()
    wait(1) -- Aguarda o personagem carregar completamente
    if Config.Active then
        StartFlying()
    end
end)

-- Inicia automaticamente se configurado
if Config.Active and LocalPlayer.Character then
    StartFlying()
end

print("🚀 Script Noclip com Team Check carregado!")
print("⌨️ Pressione '" .. Config.Key.name .. "' para alternar")
print("🎯 Modo de detecção: " .. Config.TeamCheck)