local QBCore = exports['qb-core']:GetCoreObject()
local isTabletActive = false
local tabletEntity = nil
local isCameraActive = false

-- Configuration Options
local Config = {
    PropName = "m25_2_prop_m52_aitablet_02a",
    BoneIndex = 57005, -- Right hand (use 28422 for left hand or alternative bone)
    
    -- Prop placement offsets
    Offset = {
        X = 0.12,
        Y = 0.10,
        Z = -0.13,
        RotX = 25.0,
        RotY = 160.0,
        RotZ = 180.0
    },

    -- Dynamic Animations List
    -- The script will automatically select the best animation based on what the player is doing!
    Animations = {
        -- Used when the player is standing or walking
        Standing = {
            Dict = "amb@code_human_in_bus_passenger_idles@female@tablet@idle_a", -- Premium typing/tapping animation
            Name = "idle_a"
        },
        -- Used when the player is sitting in a vehicle
        Vehicle = {
            Dict = "amb@code_human_in_car_mp_tablet@passenger@base", -- Vehicle-compatible tablet animation
            Name = "base"
        },
        -- Alternative (e.g. if you want standard holding without typing, you can switch Standing to this)
        Holding = {
            Dict = "amb@world_human_tourist_map@male@base",
            Name = "base"
        }
    },
    
    AutoDetectVehicle = true -- Set to true to automatically switch animations when in a car!
}

-- Get Unsigned 32-bit Hash
local function GetUnsignedHash(model)
    local hash = type(model) == "string" and GetHashKey(model:lower()) or model
    if hash < 0 then
        hash = hash + 4294967296
    end
    return hash
end

-- Load Animation Dictionary Helper
local function LoadAnimDict(dict)
    RequestAnimDict(dict)
    while not HasAnimDictLoaded(dict) do
        Wait(5)
    end
end

-- Load Model Helper
local function LoadModel(model)
    local modelHash = GetUnsignedHash(model)
    
    -- Fast exit if the model is not in CD image / valid at all
    if not IsModelInCdimage(modelHash) or not IsModelValid(modelHash) then
        print("^1[Tablet Error] Model '" .. tostring(model) .. "' is not valid or not present in Cdimage!^7")
        return false
    end
    
    RequestModel(modelHash)
    local timeout = 200 -- 200 * 10ms = 2000ms (2 seconds)
    while not HasModelLoaded(modelHash) and timeout > 0 do
        Wait(10)
        timeout = timeout - 1
    end
    if timeout <= 0 then
        print("^1[Tablet Error] Timed out waiting for model " .. tostring(model) .. " (" .. tostring(modelHash) .. ") to load!^7")
        return false
    end
    return true
end

-- Get appropriate animation based on player state
local function GetCurrentAnimation()
    local ped = PlayerPedId()
    if Config.AutoDetectVehicle and IsPedInAnyVehicle(ped, false) then
        return Config.Animations.Vehicle.Dict, Config.Animations.Vehicle.Name
    end
    return Config.Animations.Standing.Dict, Config.Animations.Standing.Name
end

-- Stop Tablet Animation and delete Prop
local function StopTablet()
    if not isTabletActive then return end
    isTabletActive = false
    local ped = PlayerPedId()
    local currentDict, currentName = GetCurrentAnimation()
    
    -- Hide NUI Screen & release mouse/keyboard focus
    SendNUIMessage({ action = "close" })
    SetNuiFocus(false, false)
    
    -- Stop the animation task
    StopAnimTask(ped, currentDict, currentName, 1.0)
    ClearPedTasks(ped)
    
    -- Delete the prop entity
    if tabletEntity and DoesEntityExist(tabletEntity) then
        DeleteEntity(tabletEntity)
        tabletEntity = nil
    end
end

-- Start Tablet Animation and attach Prop
local function StartTablet()
    if isTabletActive then return end
    isTabletActive = true
    local ped = PlayerPedId()
    local modelHash = GetUnsignedHash(Config.PropName)
    local currentDict, currentName = GetCurrentAnimation()
    
    -- 1. Load Animation and Model
    LoadAnimDict(currentDict)
    local modelLoaded = LoadModel(modelHash)
    
    -- Fallback to standard base-game tablet if custom prop fails to load
    if not modelLoaded and Config.PropName ~= "prop_cs_tablet" then
        print("^3[Tablet Warning] Custom tablet prop failed to load, falling back to base-game tablet...^7")
        modelHash = GetUnsignedHash("prop_cs_tablet")
        modelLoaded = LoadModel(modelHash)
    end
    
    -- 2. Create and attach the Prop Entity (only if model loaded successfully)
    if modelLoaded then
        local pos = GetEntityCoords(ped)
        tabletEntity = CreateObject(modelHash, pos.x, pos.y, pos.z, false, true, false)
        SetEntityAsMissionEntity(tabletEntity, true, true)
        
        -- 3. Attach Prop to Player Ped Hand
        AttachEntityToEntity(
            tabletEntity, ped, GetPedBoneIndex(ped, Config.BoneIndex),
            Config.Offset.X, Config.Offset.Y, Config.Offset.Z,
            Config.Offset.RotX, Config.Offset.RotY, Config.Offset.RotZ,
            true, true, false, true, 2, true
        )
        
        -- Set model as no longer needed in memory
        SetModelAsNoLongerNeeded(modelHash)
    else
        print("^3[Tablet Warning] Custom tablet prop failed to load; opening UI without the physical prop attached.^7")
    end
    
    -- 4. Enable NUI UI Focus & Mouse Control (Always open the tablet even if the physical prop fails to load!)
    SendNUIMessage({ action = "open" })
    SetNuiFocus(true, true)
    
    -- 5. Play Animation Loop (Flag 49 allows moving/sitting while holding the tablet)
    CreateThread(function()
        while isTabletActive do
            local activeDict, activeName = GetCurrentAnimation()
            
            -- If player enters/leaves vehicle, load the new anim dict on the fly
            if not HasAnimDictLoaded(activeDict) then
                LoadAnimDict(activeDict)
            end
            
            if not IsEntityPlayingAnim(ped, activeDict, activeName, 3) then
                -- Clear previous anim task if it changed
                ClearPedTasks(ped)
                TaskPlayAnim(ped, activeDict, activeName, 3.0, 3.0, -1, 49, 0, false, false, false)
            end
            Wait(500)
        end
    end)
end

-- Toggle Tablet State
local function ToggleTablet(state)
    if state == nil then
        state = not isTabletActive
    end
    
    if state then
        StartTablet()
    else
        StopTablet()
    end
end

-- Export Toggle Function for other scripts (e.g. MDT, Job Center, etc.)
exports("ToggleTablet", ToggleTablet)
exports("IsTabletActive", function()
    return isTabletActive
end)

-- NUI Callbacks
RegisterNUICallback("closeTablet", function(data, cb)
    StopTablet()
    TriggerServerEvent('tablet:server:syncSpotify', false, "", "")
    cb("ok")
end)

-- Camera Viewfinder Modes Integration
RegisterNUICallback("openTabletCamera", function(data, cb)
    isCameraActive = true
    SetNuiFocus(false, false)
    
    CreateThread(function()
        while isCameraActive and isTabletActive do
            Wait(0)
            
            -- Disable attack and weapon usage controls while taking a picture
            DisablePlayerFiring(PlayerId(), true)
            DisableControlAction(0, 24, true)  -- Attack / Left-Click
            DisableControlAction(0, 142, true) -- MeleeAttack
            DisableControlAction(0, 257, true) -- Attack2
            DisableControlAction(0, 25, true)  -- Aim
            DisableControlAction(0, 140, true) -- Light melee
            DisableControlAction(0, 141, true) -- Heavy melee
            DisableControlAction(0, 47, true)  -- Detonate / Weapon actions
            
            -- Key detection: Left-Click (24), Enter (18), or Space (22)
            if IsDisabledControlJustPressed(0, 24) or IsControlJustPressed(0, 18) or IsControlJustPressed(0, 22) then
                SendNUIMessage({ action = "snapCameraPhoto" })
                PlaySoundFrontend(-1, "Camera_Shoot", "Phone_Soundset_Franklin", true)
                Wait(800) -- Throttle snaps to prevent spam
            end
            
            -- Exit keys: Backspace (177) or Escape (200)
            if IsControlJustPressed(0, 177) or IsControlJustPressed(0, 200) then
                SendNUIMessage({ action = "exitTabletCamera" })
                isCameraActive = false
                SetNuiFocus(true, true)
            end
        end
    end)
    cb("ok")
end)

RegisterNUICallback("closeTabletCamera", function(data, cb)
    isCameraActive = false
    SetNuiFocus(true, true)
    cb("ok")
end)

-- Live Prop Position Adjuster Callback
RegisterNUICallback("adjustPropOffset", function(data, cb)
    if not isTabletActive or not tabletEntity or not DoesEntityExist(tabletEntity) then
        cb("ok")
        return
    end

    local ped = PlayerPedId()
    
    -- Update the Config offset values
    Config.Offset.X = tonumber(data.x) or Config.Offset.X
    Config.Offset.Y = tonumber(data.y) or Config.Offset.Y
    Config.Offset.Z = tonumber(data.z) or Config.Offset.Z
    Config.Offset.RotX = tonumber(data.rx) or Config.Offset.RotX
    Config.Offset.RotY = tonumber(data.ry) or Config.Offset.RotY
    Config.Offset.RotZ = tonumber(data.rz) or Config.Offset.RotZ

    -- Detach and reattach with new offsets
    DetachEntity(tabletEntity, true, true)
    AttachEntityToEntity(
        tabletEntity, ped, GetPedBoneIndex(ped, Config.BoneIndex),
        Config.Offset.X, Config.Offset.Y, Config.Offset.Z,
        Config.Offset.RotX, Config.Offset.RotY, Config.Offset.RotZ,
        true, true, false, true, 2, true
    )

    cb("ok")
end)

-- Print Prop Config to F8 Console
RegisterNUICallback("printPropConfig", function(data, cb)
    print("^5========================================^7")
    print("^3[Tablet Prop Config] Copy this into your client.lua:^7")
    print("^2" .. (data.config or "No config provided") .. "^7")
    print("^5========================================^7")
    cb("ok")
end)

-- Helper function to spawn vehicle safely in front of player
local function SpawnCheatVehicle(modelName)
    local hash = GetUnsignedHash(modelName)
    
    -- Load model robustly with a timeout
    RequestModel(hash)
    local timer = 0
    while not HasModelLoaded(hash) and timer < 100 do
        Wait(10)
        timer = timer + 1
    end
    
    if not HasModelLoaded(hash) then
        print("^1[Tablet Cheats Error]^7 Failed to load vehicle model: " .. tostring(modelName))
        QBCore.Functions.Notify("Vehicle model load timed out!", "error")
        return false
    end
    
    local ped = PlayerPedId()
    local pos = GetEntityCoords(ped)
    local forward = GetEntityForwardVector(ped)
    local spawnPos = pos + (forward * 3.5)
    
    local vehicle = CreateVehicle(hash, spawnPos.x, spawnPos.y, spawnPos.z, GetEntityHeading(ped), true, false)
    SetPedIntoVehicle(ped, vehicle, -1)
    SetModelAsNoLongerNeeded(hash)
    return true
end

-- Track active cheat states
local isMoonGravityActive = false
local isIncendiaryActive = false
local isHighExActive = false
local isHotHandsActive = false
local isDrunkActive = false
local slowMoLevel = 0
local deadEyeLevel = 0
local isDeadEyeActive = false
local isSnowdayActive = false
local currentWeatherIdx = 1
local weathers = {"EXTRASUNNY", "CLEAR", "CLOUDS", "SMOG", "OVERCAST", "RAIN", "THUNDER", "CLEARING", "XMAS"}

-- Cheat Code Callback
RegisterNUICallback("triggerCheat", function(data, cb)
    local success = false
    local cheat = (data and data.cheat) and data.cheat:upper():gsub("%s+", ""):gsub("-", "") or ""
    
    print("^3[Tablet Cheats]^7 Attempting to trigger cheat: " .. tostring(cheat))
    local ped = PlayerPedId()
    
    local status, err = pcall(function()
        if cheat == "PAINKILLER" then
            -- Invincibility
            local player = PlayerId()
            SetPlayerInvincible(player, true)
            SetEntityHealth(ped, 200)
            
            -- Start 5-minute timer
            CreateThread(function()
                Wait(300000) -- 5 minutes
                SetPlayerInvincible(player, false)
                QBCore.Functions.Notify("Invincibility cheat expired!", "primary")
            end)
            success = true
        elseif cheat == "TURTLE" then
            -- Max Health & Armor
            SetEntityHealth(ped, 200)
            SetPedArmour(ped, 100)
            success = true
        elseif cheat == "CATCHME" then
            -- Fast Run sprint speed toggle
            local player = PlayerId()
            local currentMult = GetRunSprintMultiplierForPlayer(player)
            if currentMult > 1.0 then
                SetRunSprintMultiplierForPlayer(player, 1.0)
            else
                SetRunSprintMultiplierForPlayer(player, 1.49)
            end
            success = true
        elseif cheat == "BANDIT" then
            success = SpawnCheatVehicle("bmx")
        elseif cheat == "COMET" then
            success = SpawnCheatVehicle("comet2")
        elseif cheat == "VINEWOOD" then
            success = SpawnCheatVehicle("stretch")
        elseif cheat == "BUZZOFF" then
            success = SpawnCheatVehicle("buzzard2")
        elseif cheat == "DEATHCAR" then
            success = SpawnCheatVehicle("dukes2")
        elseif cheat == "FUGITIVE" then
            -- Raise Wanted Level
            local player = PlayerId()
            local stars = GetPlayerWantedLevel(player)
            if stars < 5 then
                SetPlayerWantedLevel(player, stars + 1, false)
                SetPlayerWantedLevelNow(player, false)
            end
            success = true
        elseif cheat == "LAWYERUP" then
            -- Lower Wanted Level
            local player = PlayerId()
            local stars = GetPlayerWantedLevel(player)
            if stars > 0 then
                SetPlayerWantedLevel(player, stars - 1, false)
                SetPlayerWantedLevelNow(player, false)
            else
                SetPlayerWantedLevel(player, 0, false)
                SetPlayerWantedLevelNow(player, false)
            end
            success = true
        elseif cheat == "FLOATER" then
            -- Moon Gravity Physics Toggle
            isMoonGravityActive = not isMoonGravityActive
            CreateThread(function()
                while isMoonGravityActive do
                    SetGravityLevel(3) -- Low gravity
                    Wait(0)
                end
                SetGravityLevel(0) -- Normal gravity
            end)
            success = true
        elseif cheat == "INCENDIARY" then
            -- Flaming Bullets Toggle (no boolean arg in FiveM)
            isIncendiaryActive = not isIncendiaryActive
            if isIncendiaryActive then
                CreateThread(function()
                    while isIncendiaryActive do
                        SetFireAmmoThisFrame(PlayerId())
                        Wait(0)
                    end
                end)
            end
            success = true
        elseif cheat == "HIGHEX" then
            -- Explosive Bullets Toggle (no boolean arg in FiveM)
            isHighExActive = not isHighExActive
            if isHighExActive then
                CreateThread(function()
                    while isHighExActive do
                        SetExplosiveAmmoThisFrame(PlayerId())
                        Wait(0)
                    end
                end)
            end
            success = true
        elseif cheat == "HOTHANDS" then
            -- Explosive Melee Attack Toggle (no boolean arg in FiveM)
            isHotHandsActive = not isHotHandsActive
            if isHotHandsActive then
                CreateThread(function()
                    while isHotHandsActive do
                        SetExplosiveMeleeThisFrame(PlayerId())
                        Wait(0)
                    end
                end)
            end
            success = true
        elseif cheat == "SKYDIVE" then
            -- Give Parachute
            GiveWeaponToPed(ped, GetHashKey("GADGET_PARACHUTE"), 1, false, true)
            success = true
        elseif cheat == "LIQUOR" then
            -- Drunk Mode Toggle
            isDrunkActive = not isDrunkActive
            if isDrunkActive then
                CreateThread(function()
                    RequestAnimSet("move_m@drunk@verydrunk")
                    while not HasAnimSetLoaded("move_m@drunk@verydrunk") do Wait(5) end
                    SetPedMovementClipset(ped, "move_m@drunk@verydrunk", 1.0)
                    ShakeGameplayCam("DRUNK_SHAKE", 1.0)
                    SetPedIsDrunk(ped, true)
                    SetTransitionTimecycleModifier("spectator5", 10.0)
                end)
            else
                ResetPedMovementClipset(ped, 0.0)
                StopGameplayCamShaking(true)
                SetPedIsDrunk(ped, false)
                ClearTimecycleModifier()
            end
            success = true
        elseif cheat == "POWERUP" then
            -- Recharge Ability / Stamina
            RestorePlayerStamina(PlayerId(), 1.0)
            success = true
        elseif cheat == "SLOWMO" then
            -- Slow Motion TimeScale (cycles 1-3)
            slowMoLevel = slowMoLevel + 1
            if slowMoLevel > 3 then
                slowMoLevel = 0
                SetTimeScale(1.0)
            else
                local scales = {0.6, 0.4, 0.2}
                SetTimeScale(scales[slowMoLevel])
            end
            success = true
        elseif cheat == "SKYFALL" then
            -- Skyfall high-sky teleport
            local coords = GetEntityCoords(ped)
            SetEntityCoords(ped, coords.x, coords.y, coords.z + 1000.0, false, false, false, false)
            CreateThread(function()
                Wait(500)
                BeginSprintingWithParachute(ped)
            end)
            success = true
        elseif cheat == "ROCKET" then
            success = SpawnCheatVehicle("pcj")
        elseif cheat == "OFFROAD" then
            success = SpawnCheatVehicle("sanchez")
        elseif cheat == "RAPIDGT" then
            success = SpawnCheatVehicle("rapidgt")
        elseif cheat == "TRASHED" then
            success = SpawnCheatVehicle("trash")
        elseif cheat == "BUBBLES" then
            success = SpawnCheatVehicle("submersible2")
        elseif cheat == "EXTINCT" then
            success = SpawnCheatVehicle("dodo")
        elseif cheat == "BARNSTORM" then
            success = SpawnCheatVehicle("stunt")
        elseif cheat == "DEADEYE" then
            -- DeadEye Slow-mo Aiming Toggle
            deadEyeLevel = deadEyeLevel + 1
            if deadEyeLevel > 3 then
                deadEyeLevel = 0
                isDeadEyeActive = false
                SetTimeScale(1.0)
            else
                isDeadEyeActive = true
                local scales = {0.6, 0.4, 0.2}
                CreateThread(function()
                    while isDeadEyeActive and deadEyeLevel > 0 do
                        local player = PlayerId()
                        if IsPlayerFreeAiming(player) then
                            SetTimeScale(scales[deadEyeLevel])
                        else
                            SetTimeScale(1.0)
                        end
                        Wait(100)
                    end
                    SetTimeScale(1.0)
                end)
            end
            success = true
        elseif cheat == "MAKEITRAIN" then
            -- Change Weather Cycle
            currentWeatherIdx = currentWeatherIdx + 1
            if currentWeatherIdx > #weathers then currentWeatherIdx = 1 end
            local weather = weathers[currentWeatherIdx]
            SetWeatherTypeOvertimePersist(weather, 15.0)
            ClearOverrideWeather()
            ClearWeatherTypePersist()
            SetWeatherTypePersist(weather)
            SetWeatherTypeNow(weather)
            SetWeatherTypeNowPersist(weather)
            success = true
        elseif cheat == "SNOWDAY" then
            -- Slippery Cars
            isSnowdayActive = not isSnowdayActive
            if isSnowdayActive then
                CreateThread(function()
                    while isSnowdayActive do
                        local vehicle = GetVehiclePedIsIn(PlayerPedId(), false)
                        if vehicle ~= 0 then
                            SetVehicleReduceGrip(vehicle, true)
                        end
                        Wait(500)
                    end
                    local vehicle = GetVehiclePedIsIn(PlayerPedId(), false)
                    if vehicle ~= 0 then
                        SetVehicleReduceGrip(vehicle, false)
                    end
                end)
            end
            success = true
        elseif cheat == "EMPDROP" then
            -- Random Explosion / Phone Prop Swap Easter Egg
            local coords = GetEntityCoords(ped)
            local forward = GetEntityForwardVector(ped)
            local explodePos = coords + (forward * 10.0) + vector3(0.0, 0.0, 5.0)
            
            -- Explosion and flash
            AddExplosion(explodePos.x, explodePos.y, explodePos.z + 10.0, 29, 5.0, true, false, 1.0)
            ForceLightningFlash()
            
            -- Swap prop name
            if Config.PropName == "m25_2_prop_m52_aitablet_02a" then
                Config.PropName = "prop_npc_phone_02"
            else
                Config.PropName = "m25_2_prop_m52_aitablet_02a"
            end
            
            -- Hot-reload prop
            if isTabletActive then
                StopTablet()
                Wait(200)
                StartTablet()
            end
            success = true
        end
    end)
    
    if not status then
        print("^1[Tablet Cheats Error]^7 Execution failed for " .. tostring(cheat) .. ": " .. tostring(err))
    end
    
    cb({ success = success })
end)

-- ============================================================================
-- SILK STREET & DIRECT ORDER PLATFORM INTEGRATION Backend
-- ============================================================================

local activeGuards = {}
local activeMercs = {}
local currentSecurityDuty = false
local currentActiveContract = nil
local activeMissionEntities = {}

-- Spawns Contraband & Weapons Drone Parachute Drop (Custom event handler for tablet)
RegisterNetEvent('tablet_prop:client:startSilkStreetContrabandDrop', function(items)
    StartDroneDropDelivery(items, true)
end)

-- Spawns ordered vehicles (Custom event handler for tablet)
RegisterNetEvent('tablet_prop:client:spawnOrderedVehicle', function(model, plate)
    TriggerEvent('qb-phone:client:spawnOrderedVehicle', model, plate)
end)

-- Robust helper function to retrieve the ground height (Z coordinate) at given 2D coordinates (x, y)
local function GetCoordHeight(x, y)
    local groundZ = 0.0
    local attempts = 0
    RequestCollisionAtCoord(x, y, 1000.0)
    while not HasCollisionLoadedAtCoord(x, y, 1000.0) and attempts < 15 do
        Wait(10)
        attempts = attempts + 1
    end
    
    local success, z = GetGroundZFor_3dCoord(x, y, 1000.0, false)
    if success then
        groundZ = z
    else
        for testZ = 900.0, -100.0, -100.0 do
            local ok, val = GetGroundZFor_3dCoord(x, y, testZ, false)
            if ok then
                groundZ = val
                break
            end
        end
    end
    return groundZ
end

-- Spawns Courier NPC Delivery
local function StartNPCCourierDelivery(items, isSilkStreet)
    SendNUIMessage({
        action = "PhoneNotification",
        PhoneNotify = {
            title = isSilkStreet and "Silk Street" or "Direct Order",
            text = "Courier dispatched to your location!",
            icon = isSilkStreet and "fas fa-user-secret" or "fas fa-truck",
            color = isSilkStreet and "#10b981" or "#ff9900",
            timeout = 3000
        }
    })

    local playerPed = PlayerPedId()
    local coords = GetEntityCoords(playerPed)

    -- Find vehicle node
    local retval, spawnCoords, heading = GetClosestVehicleNodeWithHeading(coords.x + 80.0, coords.y + 80.0, coords.z, 1, 3.0, 0)
    if not retval then spawnCoords = coords + vector3(50.0, 50.0, 0.0) heading = 0.0 end

    local model = `speedo`
    RequestModel(model)
    while not HasModelLoaded(model) do Wait(10) end

    local van = CreateVehicle(model, spawnCoords.x, spawnCoords.y, spawnCoords.z, heading, true, false)
    
    local pedModel = `s_m_m_ups_01`
    RequestModel(pedModel)
    while not HasModelLoaded(pedModel) do Wait(10) end

    local driver = CreatePedInsideVehicle(van, 26, pedModel, -1, true, false)
    SetBlockingOfNonTemporaryEvents(driver, true)

    -- Drive near player
    TaskVehicleDriveToCoord(driver, van, coords.x, coords.y, coords.z, 15.0, 0, model, 786603, 8.0, true)

    CreateThread(function()
        local arrived = false
        while DoesEntityExist(van) and not arrived do
            local vanCoords = GetEntityCoords(van)
            if #(vanCoords - coords) < 15.0 then
                arrived = true
            end
            Wait(1000)
        end

        if not DoesEntityExist(van) then return end

        BringVehicleToStop(van, 2.0, 1, false)
        Wait(1000)

        -- NPC gets out carrying box prop
        TaskLeaveVehicle(driver, van, 0)
        Wait(1500)

        local boxModel = `prop_paper_box_02`
        RequestModel(boxModel)
        while not HasModelLoaded(boxModel) do Wait(10) end

        local box = CreateObject(boxModel, coords.x, coords.y, coords.z, true, true, false)
        AttachEntityToEntity(box, driver, GetPedBoneIndex(driver, 60309), 0.025, 0.08, 0.255, -145.0, 290.0, 0.0, true, true, false, true, 1, true)

        -- Walk to player
        TaskGoToEntity(driver, playerPed, -1, 2.0, 1.0, 1073741824, 0)

        local delivered = false
        while DoesEntityExist(driver) and not delivered do
            local pedCoords = GetEntityCoords(driver)
            if #(pedCoords - GetEntityCoords(playerPed)) < 2.5 then
                delivered = true
            end
            Wait(500)
        end

        -- Hand over animation and deliver items
        ClearPedTasks(driver)
        LoadAnimDict("mp_safehouselost@")
        TaskPlayAnim(driver, "mp_safehouselost@", "package_dropoff", 8.0, -8.0, 2000, 0, 0, false, false, false)
        Wait(1000)
        
        DeleteEntity(box)
        -- Items already in inventory from server purchase validation
        -- Delivery animation is visual flair only

        QBCore.Functions.Notify("Items received from delivery courier!", "success")

        -- Courier returns and leaves
        TaskEnterVehicle(driver, van, -1, -1, 1.5, 1, 0)
        Wait(4000)
        TaskVehicleDriveWander(driver, van, 15.0, 786603)
        
        Wait(10000)
        DeleteEntity(driver)
        DeleteEntity(van)
    end)
end

-- Spawns High Tech Drone Parachute Drop
local function StartDroneDropDelivery(items, isSilkStreet)
    local playerPed = PlayerPedId()
    local coords = GetEntityCoords(playerPed)

    SendNUIMessage({
        action = "PhoneNotification",
        PhoneNotify = {
            title = isSilkStreet and "Silk Street" or "Direct Order",
            text = isSilkStreet and "Routing escrow... Drone dispatched to drop point." or "Drone dispatch approved! Stand by for air-drop.",
            icon = isSilkStreet and "fas fa-user-secret" or "fas fa-paper-plane",
            color = isSilkStreet and "#10b981" or "#ff9900",
            timeout = 3000
        }
    })

    -- Spawn Drone high up
    local droneModel = `xs_prop_arena_drone_01`
    RequestModel(droneModel)
    while not HasModelLoaded(droneModel) do Wait(10) end

    local drone = CreateObject(droneModel, coords.x, coords.y, coords.z + 40.0, true, true, false)
    SetEntityCollision(drone, false, false)

    -- Play drone sound local loop
    PlaySoundFromEntity(-1, "Flight_Loop", drone, "DLC_BATTLE_PROPS_SOUNDS", false, 0)

    -- Hover and lower drone
    CreateThread(function()
        local height = 40.0
        while height > 12.0 do
            height = height - 0.5
            SetEntityCoords(drone, coords.x, coords.y, coords.z + height, false, false, false, false)
            Wait(50)
        end

        Wait(1500)

        -- Spawn parcel and drop with parachute
        local parcelModel = isSilkStreet and `prop_feed_sack_01` or `prop_box_wood02a`
        RequestModel(parcelModel)
        while not HasModelLoaded(parcelModel) do Wait(10) end

        local parcel = CreateObject(parcelModel, coords.x, coords.y, coords.z + 10.0, true, true, false)
        local paraModel = `p_parachute_s`
        RequestModel(paraModel)
        while not HasModelLoaded(paraModel) do Wait(10) end

        local parachute = CreateObject(paraModel, coords.x, coords.y, coords.z + 11.5, true, true, false)
        AttachEntityToEntity(parachute, parcel, 0, 0.0, 0.0, 0.9, 0.0, 0.0, 0.0, true, true, false, false, 2, true)

        -- Simulating falling physics
        local fallHeight = 10.0
        while fallHeight > 0.1 do
            fallHeight = fallHeight - 0.12
            local zCoord = GetCoordHeight(coords.x, coords.y)
            SetEntityCoords(parcel, coords.x, coords.y, zCoord + fallHeight, false, false, false, false)
            Wait(50)
        end

        -- Detach parachute
        DetachEntity(parachute, true, true)
        DeleteEntity(parachute)

        QBCore.Functions.Notify("Air-drop package landed! Collect your items.", "success")
        
        -- Drone flies away
        while height < 50.0 do
            height = height + 0.8
            SetEntityCoords(drone, coords.x, coords.y, coords.z + height, false, false, false, false)
            Wait(50)
        end

        DeleteEntity(drone)

        -- Handle parcel click/interaction to collect
        CreateThread(function()
            local collected = false
            while not collected do
                local dist = #(GetEntityCoords(PlayerPedId()) - GetEntityCoords(parcel))
                if dist < 2.0 then
                    collected = true
                    DeleteEntity(parcel)
                    -- Items already in inventory from server purchase validation
                    -- Delivery animation is visual flair only
                    QBCore.Functions.Notify("Air-drop package collected!", "success")
                end
                Wait(500)
            end
        end)
    end)
end

-- 1. Direct Order delivery callback (routes through server for bank validation + inventory)
RegisterNUICallback('chooseDirectDelivery', function(data, cb)
    QBCore.Functions.TriggerCallback('tablet:server:purchaseDirectOrder', function(res)
        if res.success then
            -- Payment confirmed & items added to inventory — start delivery animation as visual flair
            if math.random(1, 100) > 50 then
                StartDroneDropDelivery(data.items, false)
            else
                StartNPCCourierDelivery(data.items, false)
            end
        end
        cb(res)
    end, data)
end)

-- 2. Direct Order immediate vehicle buy callback
RegisterNUICallback('purchaseDirectMotor', function(data, cb)
    TriggerServerEvent('qb-phone:server:purchaseDirectMotor', data.id)
    cb('ok')
end)

-- 3. Direct Order bodyguards callbacks
RegisterNUICallback('hireEliteGuard', function(_, cb)
    local playerPed = PlayerPedId()
    local coords = GetEntityCoords(playerPed)

    if #activeGuards >= 3 then
        cb({ success = false, error = "Maximum bodyguards (3) hired!" })
        return
    end

    QBCore.Functions.TriggerCallback('tablet:server:hireEliteGuard', function(res)
        if res.success then
            local pedModel = `s_m_y_blackops_01`
            RequestModel(pedModel)
            while not HasModelLoaded(pedModel) do Wait(10) end

            local guard = CreatePed(26, pedModel, coords.x + 2.0, coords.y + 2.0, coords.z, 0.0, true, false)
            GiveWeaponToPed(guard, `WEAPON_CARBINERIFLE`, 250, false, true)
            SetPedCombatAttributes(guard, 5, true)
            SetPedCombatAttributes(guard, 46, true)
            SetPedAccuracy(guard, 85)
            SetPedRelationshipGroupHash(guard, GetPedRelationshipGroupHash(playerPed))

            local group = GetPedGroupIndex(playerPed)
            if group == 0 then
                group = CreateGroup(0)
                SetPedAsGroupLeader(playerPed, group)
            end
            SetPedAsGroupMember(guard, group)
            SetGroupSeparationRange(group, 3.0)

            table.insert(activeGuards, guard)
            cb({ success = true, count = #activeGuards })
        else
            cb(res)
        end
    end)
end)

RegisterNUICallback('dismissEliteGuards', function(_, cb)
    for _, guard in pairs(activeGuards) do
        if DoesEntityExist(guard) then
            TaskLeaveGroup(guard)
            SetEntityAsNoLongerNeeded(guard)
            DeleteEntity(guard)
        end
    end
    activeGuards = {}

    -- Also dismiss active darknet mercenaries
    for _, merc in pairs(activeMercs) do
        if DoesEntityExist(merc) then
            TaskLeaveGroup(merc)
            SetEntityAsNoLongerNeeded(merc)
            DeleteEntity(merc)
        end
    end
    activeMercs = {}
    cb('ok')
end)

-- 4. Direct Order ATM Hack / Blackout
RegisterNUICallback('paigeHackATM', function(_, cb)
    local playerPed = PlayerPedId()
    local coords = GetEntityCoords(playerPed)

    local atmModels = {`prop_atm_01`, `prop_atm_02`, `prop_atm_03`, `prop_atm_04`}
    local closestAtm = 0

    for _, model in pairs(atmModels) do
        local obj = GetClosestObjectOfType(coords.x, coords.y, coords.z, 2.5, model, false, false, false)
        if DoesEntityExist(obj) then
            closestAtm = obj
            break
        end
    end

    if closestAtm ~= 0 then
        cb({ success = true })
        TriggerEvent('qb-phone:client:startATMHack', closestAtm)
    else
        cb({ success = false, error = "Please stand right in front of a bank ATM!" })
    end
end)

RegisterNUICallback('paigeTriggerBlackout', function(_, cb)
    TriggerServerEvent('qb-phone:server:triggerBlackout')
    cb({ success = true })
end)

-- 5. Silk Street black market order (routes through server for bank validation + inventory)
RegisterNUICallback('purchaseSilkStreetContraband', function(data, cb)
    QBCore.Functions.TriggerCallback('tablet:server:purchaseSilkStreet', function(res)
        if res.success then
            -- Payment confirmed & items added to inventory — start delivery animation as visual flair
            if math.random(1, 100) > 50 then
                StartDroneDropDelivery(data.items, true)
            else
                StartNPCCourierDelivery(data.items, true)
            end
        end
        cb(res)
    end, data)
end)

-- 6. Silk Street hire mercenary
RegisterNUICallback('silkStreetOrderMerc', function(_, cb)
    local playerPed = PlayerPedId()
    local coords = GetEntityCoords(playerPed)

    if #activeMercs >= 3 then
        cb({ success = false, error = "Maximum mercenaries (3) hired!" })
        return
    end

    QBCore.Functions.TriggerCallback('tablet:server:hireMercenary', function(res)
        if res.success then
            local pedModel = `s_m_y_marine_01`
            RequestModel(pedModel)
            while not HasModelLoaded(pedModel) do Wait(10) end

            local merc = CreatePed(26, pedModel, coords.x + 2.0, coords.y + 2.0, coords.z, 0.0, true, false)
            GiveWeaponToPed(merc, `WEAPON_COMBATPDW`, 250, false, true)
            SetPedCombatAttributes(merc, 5, true)
            SetPedCombatAttributes(merc, 46, true)
            SetPedAccuracy(merc, 90)
            SetPedRelationshipGroupHash(merc, GetPedRelationshipGroupHash(playerPed))

            local group = GetPedGroupIndex(playerPed)
            if group == 0 then
                group = CreateGroup(0)
                SetPedAsGroupLeader(playerPed, group)
            end
            SetPedAsGroupMember(merc, group)
            SetGroupSeparationRange(group, 3.0)

            table.insert(activeMercs, merc)
            cb({ success = true, count = #activeMercs })
        else
            cb(res)
        end
    end)
end)

-- 7. Silk Street toggles duty and drug dealing
RegisterNUICallback('silkStreetToggleDuty', function(data, cb)
    TriggerEvent('qb-phone:client:toggleSecurityDuty', data.active)
    cb('ok')
end)

RegisterNUICallback('silkStreetToggleDealing', function(data, cb)
    QBCore.Functions.TriggerCallback('qb-phone:server:silkStreetToggleDealing', function(res)
        cb(res)
    end, data)
end)

-- 8. Silk Street contracts
RegisterNUICallback('getSilkStreetContracts', function(_, cb)
    QBCore.Functions.TriggerCallback('qb-phone:server:getSilkStreetContracts', function(res)
        cb(res)
    end)
end)

RegisterNUICallback('acceptDarkContract', function(data, cb)
    TriggerEvent('qb-phone:client:startSilkStreetContract', data.id)
    cb(true)
end)


-- ============================================================================
-- QB-BANKING INTEGRATION NUI CALLBACKS
-- ============================================================================

-- Get balance callback
RegisterNUICallback('getBankBalance', function(_, cb)
    QBCore.Functions.TriggerCallback('tablet:server:getPlayerBalance', function(data)
        cb(data)
    end)
end)

-- Deposit callback
RegisterNUICallback('bankDeposit', function(data, cb)
    local amount = tonumber(data.amount)
    if not amount or amount <= 0 then
        cb({ success = false, error = "Invalid amount" })
        return
    end
    TriggerServerEvent('tablet:server:depositMoney', amount)
    cb({ success = true })
end)

-- Withdraw callback
RegisterNUICallback('bankWithdraw', function(data, cb)
    local amount = tonumber(data.amount)
    if not amount or amount <= 0 then
        cb({ success = false, error = "Invalid amount" })
        return
    end
    TriggerServerEvent('tablet:server:withdrawMoney', amount)
    cb({ success = true })
end)

-- Receive updated balance from server and forward to NUI
RegisterNetEvent('tablet:client:updateBalance', function(balanceData)
    SendNUIMessage({
        action = "updateBankBalance",
        bank = balanceData.bank,
        cash = balanceData.cash
    })
end)

-- ============================================================================
-- UBER APP (RIDER & IMMERSIVE DRIVER MODE)
-- ============================================================================

Config = Config or {}
Config.RestrictToUberJob = false -- Set to false to allow any player to roleplay Driver Mode

local uberDestinations = {
    ["Pillbox Hospital"] = vector3(333.19, -581.42, 43.28),
    ["Diamond Casino"] = vector3(924.96, 45.41, 81.11),
    ["Legion Square"] = vector3(153.25, -1004.83, 29.35),
    ["Los Santos Airport"] = vector3(-1037.3, -2737.8, 20.1),
    ["Del Perro Pier"] = vector3(-1605.7, -830.4, 10.0),
    ["Vinewood Mansions"] = vector3(228.5, 472.9, 143.5),
    ["Sandy Shores Airfield"] = vector3(1730.2, 3277.5, 41.1),
    ["Paleto Bay Sheriff"] = vector3(-448.2, 6012.3, 31.4),
    ["Mirror Park"] = vector3(1048.5, -429.5, 64.0),
    ["Burger Shot"] = vector3(-1170.8, -889.3, 13.7)
}

-- Rider Spawn Logic: Upgraded to White Mercedes Benz AMG & Random Drivers
RegisterNUICallback('requestUber', function(data, cb)
    local destName = data.destination
    if not uberDestinations[destName] then
        uberDestinations[destName] = vector3(math.random(-1000, 1000), math.random(-1000, 1000), 30.0)
    end
    TriggerEvent("tablet:client:callUber", destName)
    cb({ success = true })
end)

RegisterNetEvent('tablet:client:callUber', function(destName)
    local playerPed = PlayerPedId()
    local playerCoords = GetEntityCoords(playerPed)
    
    local found, spawnNode, outHeading = GetClosestVehicleNodeWithHeading(playerCoords.x + math.random(-50, 50), playerCoords.y + math.random(-50, 50), playerCoords.z, 1, 3, 0)
    if not found then
        spawnNode = playerCoords + vector3(20.0, 20.0, 0.0)
        outHeading = 0.0
    end

    -- Custom white Mercedes AMG ("uber")
    local vehicleModel = GetUnsignedHash("uber")
    
    -- Pick randomly from user's requested driver peds
    local driverModels = {
        "a_f_y_vinewood_04",
        "cs_mrsphillips",
        "csb_avi_04",
        "a_m_m_indian_01"
    }
    local randomDriver = driverModels[math.random(#driverModels)]
    local driverModel = GetUnsignedHash(randomDriver)
    
    RequestModel(vehicleModel)
    while not HasModelLoaded(vehicleModel) do Wait(10) end
    
    RequestModel(driverModel)
    while not HasModelLoaded(driverModel) do Wait(10) end

    local vehicle = CreateVehicle(vehicleModel, spawnNode.x, spawnNode.y, spawnNode.z, outHeading, true, false)
    
    -- Make the vehicle always white
    SetVehicleColours(vehicle, 111, 111) -- Classic White
    
    local driver = CreatePedInsideVehicle(vehicle, 4, driverModel, -1, true, false)
    
    SetEntityAsMissionEntity(vehicle, true, true)
    SetEntityAsMissionEntity(driver, true, true)
    
    QBCore.Functions.Notify("Your white Mercedes Uber has been dispatched!", "success")

    -- Drive to player
    TaskVehicleDriveToCoord(driver, vehicle, playerCoords.x, playerCoords.y, playerCoords.z, 20.0, 0, vehicleModel, 786603, 5.0)

    -- Monitor arrival
    CreateThread(function()
        local arrived = false
        while not arrived do
            Wait(1000)
            if not DoesEntityExist(vehicle) or not DoesEntityExist(driver) then break end
            local dist = #(GetEntityCoords(vehicle) - GetEntityCoords(PlayerPedId()))
            if dist < 15.0 then
                arrived = true
                TaskVehicleTempAction(driver, vehicle, 27, -1) -- Stop car
                QBCore.Functions.Notify("Your Mercedes Uber has arrived. Use Third Eye to pay.", "success", 5000)
                
                -- Add qb-target
                exports['qb-target']:AddTargetEntity(driver, {
                    options = {
                        {
                            type = "client",
                            event = "tablet:client:payUber",
                            icon = "fas fa-money-bill",
                            label = "Pay Uber Ride ($50)",
                            driver = driver,
                            vehicle = vehicle,
                            destination = destName
                        }
                    },
                    distance = 3.0
                })
            end
        end
    end)
end)

RegisterNetEvent('tablet:client:payUber', function(data)
    local driver = data.driver
    local vehicle = data.vehicle
    local destName = data.destination
    local destCoords = uberDestinations[destName]

    QBCore.Functions.TriggerCallback('tablet:server:payUber', function(hasMoney)
        if hasMoney then
            exports['qb-target']:RemoveTargetEntity(driver, "Pay Uber Ride ($50)")
            QBCore.Functions.Notify("Payment accepted. Headed to " .. destName, "success")
            
            -- Drive to destination
            TaskVehicleDriveToCoord(driver, vehicle, destCoords.x, destCoords.y, destCoords.z, 25.0, 0, GetEntityModel(vehicle), 786603, 5.0)
            
            -- Monitor final arrival
            CreateThread(function()
                local finished = false
                while not finished do
                    Wait(2000)
                    if not DoesEntityExist(vehicle) or not DoesEntityExist(driver) then break end
                    local dist = #(GetEntityCoords(vehicle) - destCoords)
                    if dist < 20.0 then
                        finished = true
                        TaskVehicleTempAction(driver, vehicle, 27, 5000) -- Stop briefly
                        QBCore.Functions.Notify("You have arrived at your destination.", "primary")
                        Wait(5000)
                        TaskVehicleDriveWander(driver, vehicle, 20.0, 786603)
                        SetEntityAsNoLongerNeeded(vehicle)
                        SetEntityAsNoLongerNeeded(driver)
                    end
                end
            end)
        else
            QBCore.Functions.Notify("You do not have enough cash!", "error")
        end
    end, 50)
end)

-- ============================================================================
-- IMMERSIVE UBER DRIVER MODE STATE MACHINE & LOGIC
-- ============================================================================

local uberDriverOnline = false
local uberActiveJob = nil
local uberStats = { jobs = 0, rating = 5.0, miles = 0.0, earnings = 0 }
local uberActiveState = 0 -- 0: None, 1: Dispatch Offered, 2: Driving to Pickup, 3: Active Ride, 4: Payout/Finished
local tempRequest = {}

local passengerNames = {"Avi Schwartzman", "Mrs. Phillips", "Michael De Santa", "Franklin Clinton", "Kifflom Devotee", "Vinewood Starlet", "Jimmy De Santa", "Brucie Kibbutz", "Lamar Davis"}
local passengerRatings = {4.85, 4.92, 4.70, 4.88, 4.95, 4.65, 4.12, 4.78, 4.54}

-- NUI Go Online / Go Offline
RegisterNUICallback('toggleUberOnline', function(data, cb)
    local PlayerData = QBCore.Functions.GetPlayerData()
    
    if Config.RestrictToUberJob then
        local hasJob = (PlayerData.job.name == "uber_driver" or PlayerData.job.name == "taxi")
        if not hasJob then
            cb({ success = false, error = "You are not employed as an Uber or Taxi Driver!" })
            return
        end
    end

    uberDriverOnline = data.online
    if not uberDriverOnline then
        uberActiveState = 0
        if uberActiveJob then
            TriggerEvent('tablet:client:cancelUberDriverJob')
        end
    end

    -- Return stats to UI
    cb({ success = true })
    SendNUIMessage({
        action = "uber_update_stats",
        jobs = uberStats.jobs,
        rating = uberStats.rating,
        miles = uberStats.miles,
        earnings = uberStats.earnings
    })
end)

-- Decline dispatch request
RegisterNUICallback('declineUberJob', function(data, cb)
    uberActiveState = 0
    tempRequest = {}
    cb({ success = true })
end)

-- Accept dispatch request
RegisterNUICallback('acceptUberJob', function(data, cb)
    if uberActiveState ~= 1 or not tempRequest.pickup then
        cb({ success = false })
        return
    end

    -- Accept job
    uberActiveState = 2
    uberActiveJob = {
        name = tempRequest.name,
        rating = tempRequest.rating,
        distance = tempRequest.distance,
        fare = tempRequest.fare,
        pickup = tempRequest.pickup,
        destination = tempRequest.destination,
        destCoords = tempRequest.destCoords,
        satisfaction = 100,
        milesDriven = 0.0
    }
    
    -- Trigger job initialization
    TriggerEvent('tablet:client:startUberDriverJob')
    cb({ success = true })
end)

-- Cancel active job
RegisterNUICallback('cancelUberJob', function(data, cb)
    TriggerEvent('tablet:client:cancelUberDriverJob')
    cb({ success = true })
end)

-- Dispatch thread
CreateThread(function()
    while true do
        Wait(5000)
        if uberDriverOnline and uberActiveState == 0 then
            local ped = PlayerPedId()
            local veh = GetVehiclePedIsIn(ped, false)
            
            -- Must be driving a vehicle to get ride requests
            if veh ~= 0 and GetPedInVehicleSeat(veh, -1) == ped then
                Wait(math.random(15000, 30000)) -- wait 15-30 seconds between requests
                
                if uberDriverOnline and uberActiveState == 0 then
                    -- Generate dispatch coordinates
                    local playerCoords = GetEntityCoords(ped)
                    
                    -- Sidewalk Spawn Node
                    local found, pickupCoords = GetSafeCoordForPed(playerCoords.x + math.random(-180, 180), playerCoords.y + math.random(-180, 180), playerCoords.z, false, 16)
                    
                    if found then
                        -- Select random destination
                        local destNames = {}
                        for k, _ in pairs(uberDestinations) do table.insert(destNames, k) end
                        local randomDest = destNames[math.random(#destNames)]
                        local destCoords = uberDestinations[randomDest]

                        local dist = #(playerCoords - pickupCoords) * 0.000621371 -- converted to miles
                        local tripDist = #(pickupCoords - destCoords) * 0.000621371
                        local fare = math.floor(100 + (tripDist * 80)) -- Payout structure

                        local idx = math.random(#passengerNames)
                        tempRequest = {
                            name = passengerNames[idx],
                            rating = passengerRatings[idx],
                            distance = dist + tripDist,
                            fare = fare,
                            pickup = pickupCoords,
                            destination = randomDest,
                            destCoords = destCoords
                        }

                        uberActiveState = 1
                        PlaySoundFrontend(-1, "Event_Start_Text", "GTAO_FM_Events_Soundset", 0)
                        SendNUIMessage({
                            action = "uber_dispatch_received",
                            name = tempRequest.name,
                            rating = tempRequest.rating,
                            distance = tempRequest.distance,
                            fare = tempRequest.fare
                        })
                    end
                end
            end
        end
    end
end)

-- Main State Machine Active Job Thread
local passengerPed = nil
local pickupBlip = nil
local destBlip = nil

RegisterNetEvent('tablet:client:startUberDriverJob', function()
    local ped = PlayerPedId()
    local veh = GetVehiclePedIsIn(ped, false)
    if veh == 0 or not uberActiveJob then return end

    -- Trigger started state in UI
    SendNUIMessage({
        action = "uber_trip_started",
        name = uberActiveJob.name
    })

    -- Spawn Passenger Ped
    local pedModels = {"a_f_y_vinewood_04", "cs_mrsphillips", "csb_avi_04", "a_m_m_indian_01", "a_m_y_beach_01"}
    local model = pedModels[math.random(#pedModels)]
    local modelHash = GetHashKey(model)
    
    RequestModel(modelHash)
    while not HasModelLoaded(modelHash) do Wait(10) end
    
    passengerPed = CreatePed(26, modelHash, uberActiveJob.pickup.x, uberActiveJob.pickup.y, uberActiveJob.pickup.z - 1.0, 0.0, true, false)
    SetBlockingOfNonTemporaryEvents(passengerPed, true)
    SetEntityInvincible(passengerPed, true)
    FreezeEntityPosition(passengerPed, true)
    
    -- Add Pickup blip
    pickupBlip = AddBlipForCoord(uberActiveJob.pickup.x, uberActiveJob.pickup.y, uberActiveJob.pickup.z)
    SetBlipSprite(pickupBlip, 280) -- Person/Customer
    SetBlipColour(pickupBlip, 1) -- Red
    SetBlipScale(pickupBlip, 0.8)
    SetBlipRoute(pickupBlip, true)
    BeginTextCommandSetBlipName("STRING")
    AddTextComponentSubstringPlayerName("Uber Passenger Pickup")
    EndTextCommandSetBlipName(pickupBlip)

    QBCore.Functions.Notify("GPS Waypoint mapped. Drive to " .. uberActiveJob.name .. "'s location.", "primary")

    -- State 2 & 3 Thread loop
    CreateThread(function()
        local startHealth = GetEntityHealth(veh)
        local totalDistDriven = 0.0
        local lastPos = GetEntityCoords(veh)

        while uberActiveJob and uberActiveState == 2 do
            Wait(1000)
            local coords = GetEntityCoords(ped)
            local dist = #(coords - uberActiveJob.pickup)
            
            if dist < 15.0 then
                FreezeEntityPosition(passengerPed, false)
                SendNUIMessage({
                    action = "uber_trip_updated",
                    status = "Arrived at Pickup. HONK your HORN to alert " .. uberActiveJob.name .. "!",
                    stars = math.ceil(uberActiveJob.satisfaction / 20)
                })
                
                -- Wait for horn honk
                while uberActiveJob and uberActiveState == 2 do
                    Wait(10)
                    local currentVeh = GetVehiclePedIsIn(ped, false)
                    if currentVeh ~= 0 and IsHonking(currentVeh) then
                        PlaySoundFrontend(-1, "Hack_Success", "DLC_HEIST_BIOLAB_PREP_SOUNDS", 0)
                        QBCore.Functions.Notify(uberActiveJob.name .. " is entering your vehicle.", "success")
                        
                        TaskEnterVehicle(passengerPed, currentVeh, -1, 2, 1.5, 1, 0)
                        
                        -- Wait for entry
                        local timeout = 0
                        while not IsPedInVehicle(passengerPed, currentVeh, false) and timeout < 1000 do
                            Wait(10)
                            timeout = timeout + 1
                        end
                        
                        -- Set destination waypoint
                        RemoveBlip(pickupBlip)
                        pickupBlip = nil
                        
                        destBlip = AddBlipForCoord(uberActiveJob.destCoords.x, uberActiveJob.destCoords.y, uberActiveJob.destCoords.z)
                        SetBlipSprite(destBlip, 501) -- Route destination flag
                        SetBlipColour(destBlip, 2) -- Green
                        SetBlipScale(destBlip, 0.8)
                        SetBlipRoute(destBlip, true)
                        BeginTextCommandSetBlipName("STRING")
                        AddTextComponentSubstringPlayerName("Uber Destination")
                        EndTextCommandSetBlipName(destBlip)
                        
                        uberActiveState = 3
                        QBCore.Functions.Notify("Headed to " .. uberActiveJob.destination .. ". Drive safely!", "success")
                        break
                    end
                end
            end
        end

        -- Active trip loop
        local speedWarningActive = false
        while uberActiveJob and uberActiveState == 3 do
            Wait(500)
            local currentVeh = GetVehiclePedIsIn(ped, false)
            if currentVeh == 0 then
                -- Player left car, trigger warning
                QBCore.Functions.Notify("Return to your vehicle to resume trip!", "error")
                Wait(5000)
                if GetVehiclePedIsIn(ped, false) == 0 then
                    TriggerEvent('tablet:client:cancelUberDriverJob')
                    break
                end
            else
                -- Check speeding (over 70 mph inside city limits)
                local speedMph = GetEntitySpeed(currentVeh) * 2.236936
                if speedMph > 75.0 then
                    if not speedWarningActive then
                        speedWarningActive = true
                        PlaySoundFrontend(-1, "Text_Arrive_Tone", "Phone_SoundSet_Default", 0)
                        QBCore.Functions.Notify("Rider: Slow down please! I want to get there safely!", "error")
                        uberActiveJob.satisfaction = math.max(0, uberActiveJob.satisfaction - 10)
                    end
                else
                    speedWarningActive = false
                end

                -- Check collisions (vehicle health check)
                local health = GetEntityHealth(currentVeh)
                if health < startHealth - 30 then
                    startHealth = health
                    PlaySoundFrontend(-1, "BEEP", "MULTIPLAYER_GAME_SOUNDS", 0)
                    QBCore.Functions.Notify("Rider: WATCH OUT! Oh my gosh!", "error")
                    uberActiveJob.satisfaction = math.max(0, uberActiveJob.satisfaction - 20)
                end

                -- Calculate distance driven
                local currentPos = GetEntityCoords(currentVeh)
                local movement = #(currentPos - lastPos) * 0.000621371
                uberActiveJob.milesDriven = uberActiveJob.milesDriven + movement
                lastPos = currentPos

                -- Update satisfaction UI
                SendNUIMessage({
                    action = "uber_trip_updated",
                    status = "Headed to " .. uberActiveJob.destination .. " (" .. string.format("%.1f", #(currentPos - uberActiveJob.destCoords) * 0.000621371) .. " miles left)",
                    stars = math.max(1, math.ceil(uberActiveJob.satisfaction / 20))
                })

                -- Check arrival
                local destDist = #(currentPos - uberActiveJob.destCoords)
                if destDist < 25.0 then
                    uberActiveState = 4
                    TaskLeaveVehicle(passengerPed, currentVeh, 0)
                    SetEntityAsNoLongerNeeded(passengerPed)
                    
                    RemoveBlip(destBlip)
                    destBlip = nil

                    -- Calculate final payout and rating
                    local ratingEarned = math.max(1.0, (uberActiveJob.satisfaction / 20))
                    local earnings = math.floor(uberActiveJob.fare * (uberActiveJob.satisfaction / 100))

                    -- Update Stats
                    uberStats.jobs = uberStats.jobs + 1
                    uberStats.rating = ((uberStats.rating * (uberStats.jobs - 1)) + ratingEarned) / uberStats.jobs
                    uberStats.miles = uberStats.miles + uberActiveJob.milesDriven
                    uberStats.earnings = uberStats.earnings + earnings

                    -- Trigger server QBCore payment
                    TriggerServerEvent('tablet:server:payoutUberJob', earnings)

                    -- Trigger notification
                    PlaySoundFrontend(-1, "Job_Deliver_Safe", "DLC_HEISTS_GENERAL_FRONTEND_SOUNDS", 0)
                    QBCore.Functions.Notify("Ride completed! Rated ⭐️ " .. string.format("%.2f", ratingEarned) .. ". Earned $" .. earnings, "success", 7000)

                    SendNUIMessage({
                        action = "uber_trip_finished"
                    })
                    SendNUIMessage({
                        action = "uber_update_stats",
                        jobs = uberStats.jobs,
                        rating = uberStats.rating,
                        miles = uberStats.miles,
                        earnings = uberStats.earnings
                    })

                    Wait(3000)
                    DeleteEntity(passengerPed)
                    passengerPed = nil
                    uberActiveJob = nil
                    uberActiveState = 0
                end
            end
        end
    end)
end)

RegisterNetEvent('tablet:client:cancelUberDriverJob', function()
    uberActiveState = 0
    uberActiveJob = nil
    tempRequest = {}
    
    if DoesEntityExist(passengerPed) then
        TaskVehicleDriveWander(passengerPed, GetVehiclePedIsIn(passengerPed, false), 20.0, 786603)
        SetEntityAsNoLongerNeeded(passengerPed)
        passengerPed = nil
    end

    if pickupBlip then RemoveBlip(pickupBlip) pickupBlip = nil end
    if destBlip then RemoveBlip(destBlip) destBlip = nil end

    SendNUIMessage({
        action = "uber_trip_finished"
    })
    QBCore.Functions.Notify("Uber dispatch route cancelled.", "error")
end)


-- Command to Toggle Tablet manually
RegisterCommand("tablet", function()
    ToggleTablet()
end, false)

-- Usable Item NetEvent callback
RegisterNetEvent("tatitup-tablet:client:ToggleTablet", function()
    ToggleTablet()
end)

-- Register Keymapping (Allows players to bind a key to /tablet in settings)
RegisterKeyMapping("tablet", "Toggle Tablet Prop/Animation", "keyboard", "PRIOR")

-- Clean up on resource stop to prevent floating/ghost props
AddEventHandler('onResourceStop', function(resourceName)
    if GetCurrentResourceName() == resourceName then
        if tabletEntity and DoesEntityExist(tabletEntity) then
            DeleteEntity(tabletEntity)
        end
        SetNuiFocus(false, false)
    end
end)

-- Clean up on player death
CreateThread(function()
    while true do
        Wait(500)
        if isTabletActive then
            local ped = PlayerPedId()
            if IsEntityDead(ped) then
                StopTablet()
            end
        end
    end
end)

-- ============================================================================
-- SPOTIFY 3D SPATIAL AUDIO SYSTEM (FiveM Sync Engine)
-- ============================================================================

local ActiveSounds = {}

-- Receive play state from server and sync to NUI
RegisterNetEvent('tablet:client:syncSpotify', function(sourcePlayer, isPlaying, url, title)
    if isPlaying then
        ActiveSounds[sourcePlayer] = {
            url = url,
            title = title,
            isPlaying = true
        }
        SendNUIMessage({
            action = "playSyncedSpotify",
            source = sourcePlayer,
            url = url,
            isPlaying = true,
            volume = 0.0
        })
    else
        SendNUIMessage({
            action = "playSyncedSpotify",
            source = sourcePlayer,
            isPlaying = false
        })
        ActiveSounds[sourcePlayer] = nil
    end
end)

-- Forward local play request to server
RegisterNUICallback('playSpotify', function(data, cb)
    local isPlaying = data.isPlaying
    local url = data.url
    local title = data.title
    
    TriggerServerEvent('tablet:server:syncSpotify', isPlaying, url, title)
    cb('ok')
end)

-- Distance-based volume sync thread (3D Spatial Audio simulation)
CreateThread(function()
    while true do
        local sleep = 500
        local myPed = PlayerPedId()
        local myCoords = GetEntityCoords(myPed)
        
        local hasActiveSounds = false
        for sourcePlayer, sound in pairs(ActiveSounds) do
            hasActiveSounds = true
            break
        end
        
        if hasActiveSounds then
            sleep = 250
            for sourcePlayer, sound in pairs(ActiveSounds) do
                local playerIndex = GetPlayerFromServerId(sourcePlayer)
                if playerIndex ~= -1 then
                    local ped = GetPlayerPed(playerIndex)
                    if DoesEntityExist(ped) then
                        local pedCoords = GetEntityCoords(ped)
                        local dist = #(myCoords - pedCoords)
                        
                        if dist < 30.0 then
                            local volume = (1.0 - (dist / 30.0)) * 0.4
                            SendNUIMessage({
                                action = "setSpotifyVolume",
                                source = sourcePlayer,
                                volume = volume
                            })
                        else
                            SendNUIMessage({
                                action = "setSpotifyVolume",
                                source = sourcePlayer,
                                volume = 0.0
                            })
                        end
                    else
                        SendNUIMessage({
                            action = "playSyncedSpotify",
                            source = sourcePlayer,
                            isPlaying = false
                        })
                        ActiveSounds[sourcePlayer] = nil
                    end
                else
                    SendNUIMessage({
                        action = "playSyncedSpotify",
                        source = sourcePlayer,
                        isPlaying = false
                    })
                    ActiveSounds[sourcePlayer] = nil
                end
            end
        end
        Wait(sleep)
    end
end)
