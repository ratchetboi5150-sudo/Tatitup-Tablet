local QBCore = exports['qb-core']:GetCoreObject()

-- Stylized Startup Console Print
CreateThread(function()
    print("^2====================================================================^7")
    print("^5Load...,; (☆ 🔥 TATITUP-TABLET 🔥 ☆)ง ;,^7")
    print("^2====================================================================^7")
end)

-- Register Usable Item for tatitup_tablet
QBCore.Functions.CreateUseableItem("tatitup_tablet", function(source, item)
    local Player = QBCore.Functions.GetPlayer(source)
    if not Player then return end
    
    if Player.Functions.GetItemByName(item.name) ~= nil then
        TriggerClientEvent("tatitup-tablet:client:ToggleTablet", source)
    end
end)

-- ============================================================================
-- QB-BANKING INTEGRATION (Deposit / Withdraw via Tablet)
-- ============================================================================

-- Get player's bank and cash balance
QBCore.Functions.CreateCallback('tablet:server:getPlayerBalance', function(source, cb)
    local Player = QBCore.Functions.GetPlayer(source)
    if not Player then cb({ bank = 0, cash = 0 }) return end
    cb({
        bank = Player.PlayerData.money['bank'],
        cash = Player.PlayerData.money['cash']
    })
end)

-- Deposit cash into bank
RegisterNetEvent('tablet:server:depositMoney', function(amount)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then return end
    
    amount = tonumber(amount)
    if not amount or amount <= 0 then return end
    amount = math.floor(amount)
    
    local cash = Player.PlayerData.money['cash']
    if cash < amount then
        TriggerClientEvent('QBCore:Notify', src, 'Not enough cash!', 'error')
        return
    end
    
    Player.Functions.RemoveMoney('cash', amount, 'tablet-bank-deposit')
    Player.Functions.AddMoney('bank', amount, 'tablet-bank-deposit')
    TriggerClientEvent('QBCore:Notify', src, 'Deposited $' .. amount .. ' into your bank account', 'success')
    
    -- Send updated balance back to NUI
    TriggerClientEvent('tablet:client:updateBalance', src, {
        bank = Player.PlayerData.money['bank'],
        cash = Player.PlayerData.money['cash']
    })
end)

-- Withdraw from bank to cash
RegisterNetEvent('tablet:server:withdrawMoney', function(amount)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then return end
    
    amount = tonumber(amount)
    if not amount or amount <= 0 then return end
    amount = math.floor(amount)
    
    local bank = Player.PlayerData.money['bank']
    if bank < amount then
        TriggerClientEvent('QBCore:Notify', src, 'Insufficient bank funds!', 'error')
        return
    end
    
    Player.Functions.RemoveMoney('bank', amount, 'tablet-bank-withdraw')
    Player.Functions.AddMoney('cash', amount, 'tablet-bank-withdraw')
    TriggerClientEvent('QBCore:Notify', src, 'Withdrew $' .. amount .. ' from your bank account', 'success')
    
    -- Send updated balance back to NUI
    TriggerClientEvent('tablet:client:updateBalance', src, {
        bank = Player.PlayerData.money['bank'],
        cash = Player.PlayerData.money['cash']
    })
end)

-- ============================================================================
-- SMART ITEM ALIASES & VEHICLE UTILITIES
-- ============================================================================

local function GeneratePlate()
    local plate = QBCore.Shared.RandomStr(3) .. QBCore.Shared.RandomInt(3) .. QBCore.Shared.RandomStr(2)
    return plate:upper()
end

local function GetValidItemName(itemId)
    if QBCore.Shared.Items[itemId] then
        return itemId
    end
    
    local aliases = {
        ["joint"] = "weed_joint",
        ["weed_joint"] = "joint",
        ["meth"] = "meth_baggy",
        ["meth_baggy"] = "meth",
        ["oxy"] = "oxycodone",
        ["oxycodone"] = "oxy",
        ["medkit"] = "firstaid",
        ["firstaid"] = "medkit",
        ["repairkit"] = "advancedlockpick",
        ["advancedlockpick"] = "repairkit",
        ["armor"] = "heavyarmor",
        ["heavyarmor"] = "armor"
    }
    
    local alias = aliases[itemId]
    if alias and QBCore.Shared.Items[alias] then
        return alias
    end
    
    return itemId -- fallback
end

-- ============================================================================
-- SILK STREET & DIRECT ORDER PURCHASE VALIDATION (Bank + Inventory)
-- ============================================================================

-- Silk Street Purchase: Check bank, deduct money, add items to inventory
QBCore.Functions.CreateCallback('tablet:server:purchaseSilkStreet', function(source, cb, data)
    local Player = QBCore.Functions.GetPlayer(source)
    if not Player then cb({ success = false, error = "Player not found." }) return end

    local items = data.items
    local totalCost = tonumber(data.totalCost) or 0

    if not items or #items == 0 then
        cb({ success = false, error = "No items in order." })
        return
    end

    -- Validate total cost server-side (recalculate from items)
    local serverTotal = 0
    for _, item in ipairs(items) do
        local price = tonumber(item.price) or 0
        local qty = tonumber(item.qty) or 0
        serverTotal = serverTotal + (price * qty)
    end

    if serverTotal <= 0 then
        cb({ success = false, error = "Invalid order total." })
        return
    end

    -- Check bank balance
    local bank = Player.PlayerData.money['bank']
    if bank < serverTotal then
        cb({ success = false, error = "Insufficient bank funds! Need $" .. serverTotal .. " but only have $" .. math.floor(bank) })
        return
    end

    -- Deduct money from bank
    Player.Functions.RemoveMoney('bank', serverTotal, 'silk-street-purchase')

    -- Add items to player inventory (using dynamic alias mapper)
    for _, item in ipairs(items) do
        local qty = tonumber(item.qty) or 1
        local validItem = GetValidItemName(item.id)
        Player.Functions.AddItem(validItem, qty)
        TriggerClientEvent('inventory:client:ItemBox', source, QBCore.Shared.Items[validItem], 'add', qty)
    end

    TriggerClientEvent('QBCore:Notify', source, 'Silk Street order confirmed — $' .. serverTotal .. ' deducted from bank', 'success')

    -- Send updated balance to NUI
    TriggerClientEvent('tablet:client:updateBalance', source, {
        bank = Player.PlayerData.money['bank'],
        cash = Player.PlayerData.money['cash']
    })

    cb({ success = true })
end)

-- Direct Order Purchase: Check bank, deduct money, add items/vehicles to inventory
QBCore.Functions.CreateCallback('tablet:server:purchaseDirectOrder', function(source, cb, data)
    local Player = QBCore.Functions.GetPlayer(source)
    if not Player then cb({ success = false, error = "Player not found." }) return end

    local items = data.items
    local totalCost = tonumber(data.totalCost) or 0

    if not items or #items == 0 then
        cb({ success = false, error = "No items in order." })
        return
    end

    -- Validate total cost server-side
    local serverTotal = 0
    for _, item in ipairs(items) do
        local price = tonumber(item.price) or 0
        local qty = tonumber(item.qty) or 0
        serverTotal = serverTotal + (price * qty)
    end

    -- Add delivery fee ($250)
    serverTotal = serverTotal + 250

    if serverTotal <= 0 then
        cb({ success = false, error = "Invalid order total." })
        return
    end

    -- Check bank balance
    local bank = Player.PlayerData.money['bank']
    if bank < serverTotal then
        cb({ success = false, error = "Insufficient bank funds! Need $" .. serverTotal .. " but only have $" .. math.floor(bank) })
        return
    end

    -- Deduct money from bank
    Player.Functions.RemoveMoney('bank', serverTotal, 'direct-order-purchase')

    -- Add items to player inventory (standard items only, motors saved to DB)
    local motorItems = {}
    for _, item in ipairs(items) do
        local qty = tonumber(item.qty) or 1
        if item.type == "motor" then
            table.insert(motorItems, item)
            
            -- Persistently save vehicle to QBCore player owned vehicles database
            for i = 1, qty do
                local plate = GeneratePlate()
                MySQL.insert('INSERT INTO player_vehicles (license, citizenid, vehicle, hash, mods, plate, state) VALUES (?, ?, ?, ?, ?, ?, ?)', {
                    Player.PlayerData.license,
                    Player.PlayerData.citizenid,
                    item.id,
                    GetHashKey(item.id),
                    '{}',
                    plate,
                    1
                })
            end
        elseif item.type == "clothing" then
            -- deliver clothing usable items from j_clothe with custom style/texture metadata!
            local info = {
                id_clothe = tonumber(item.skin1) or 0,
                id_texture = tonumber(item.skin2) or 0,
                description = item.desc or ("This is a " .. item.id)
            }
            for i = 1, qty do
                Player.Functions.AddItem(item.id, 1, nil, info)
                TriggerClientEvent('inventory:client:ItemBox', source, QBCore.Shared.Items[item.id], 'add', 1)
            end
        else
            local validItem = GetValidItemName(item.id)
            Player.Functions.AddItem(validItem, qty)
            TriggerClientEvent('inventory:client:ItemBox', source, QBCore.Shared.Items[validItem], 'add', qty)
        end
    end

    TriggerClientEvent('QBCore:Notify', source, 'Direct Order confirmed — $' .. serverTotal .. ' deducted from bank', 'success')

    -- Send updated balance to NUI
    TriggerClientEvent('tablet:client:updateBalance', source, {
        bank = Player.PlayerData.money['bank'],
        cash = Player.PlayerData.money['cash']
    })

    cb({ success = true, motors = motorItems })
end)

-- Guard and Mercenary hiring callbacks utilizing QB Banking
QBCore.Functions.CreateCallback('tablet:server:hireEliteGuard', function(source, cb)
    local Player = QBCore.Functions.GetPlayer(source)
    if not Player then cb({ success = false, error = "Player not found." }) return end

    local cost = 15000
    local bank = Player.PlayerData.money['bank']
    if bank < cost then
        cb({ success = false, error = "Insufficient bank funds! Need $" .. cost })
        return
    end

    Player.Functions.RemoveMoney('bank', cost, 'direct-order-guard')
    TriggerClientEvent('QBCore:Notify', source, 'Bodyguard hired — $' .. cost .. ' deducted from bank', 'success')
    
    TriggerClientEvent('tablet:client:updateBalance', source, {
        bank = Player.PlayerData.money['bank'],
        cash = Player.PlayerData.money['cash']
    })

    cb({ success = true })
end)

QBCore.Functions.CreateCallback('tablet:server:hireMercenary', function(source, cb)
    local Player = QBCore.Functions.GetPlayer(source)
    if not Player then cb({ success = false, error = "Player not found." }) return end

    local cost = 30000
    local bank = Player.PlayerData.money['bank']
    if bank < cost then
        cb({ success = false, error = "Insufficient bank funds! Need $" .. cost })
        return
    end

    Player.Functions.RemoveMoney('bank', cost, 'silk-street-mercenary')
    TriggerClientEvent('QBCore:Notify', source, 'Merryweather Guard hired — $' .. cost .. ' deducted from bank', 'success')
    
    TriggerClientEvent('tablet:client:updateBalance', source, {
        bank = Player.PlayerData.money['bank'],
        cash = Player.PlayerData.money['cash']
    })

    cb({ success = true })
end)

-- ============================================================================
-- UBER APP
-- ============================================================================

QBCore.Functions.CreateCallback('tablet:server:payUber', function(source, cb)
    local Player = QBCore.Functions.GetPlayer(source)
    if not Player then return cb(false) end

    local cost = 50
    if Player.PlayerData.money['cash'] >= cost then
        Player.Functions.RemoveMoney('cash', cost, "uber-ride")
        
        -- Send updated balance to NUI
        TriggerClientEvent('tablet:client:updateBalance', source, {
            bank = Player.PlayerData.money['bank'],
            cash = Player.PlayerData.money['cash']
        })
        
        cb(true)
    else
        cb(false)
    end
end)

RegisterNetEvent('tablet:server:payoutUberJob', function(earnings)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then return end

    Player.Functions.AddMoney('bank', earnings, "uber-payout")
    
    -- Explicit qb-banking transaction log integration
    TriggerEvent('qb-banking:server:AddToTransactionHistory', src, earnings, "Uber Ride Payout", "deposit", "Earnings from completing Uber ride dispatch inside tablet app")
    
    -- Send updated balance to NUI
    TriggerClientEvent('tablet:client:updateBalance', src, {
        bank = Player.PlayerData.money['bank'],
        cash = Player.PlayerData.money['cash']
    })
end)

-- ============================================================================
-- SPOTIFY 3D SPATIAL AUDIO SYSTEM (Server Synchronization)
-- ============================================================================

RegisterNetEvent('tablet:server:syncSpotify', function(isPlaying, url, title)
    local src = source
    TriggerClientEvent('tablet:client:syncSpotify', -1, src, isPlaying, url, title)
end)
