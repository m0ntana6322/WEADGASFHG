# Устранение ошибок в 1v55 режиме

## Если ошибки в events.lua продолжаются

### Проблема:
```
scripts\vscripts\events\events.lua:272: in function <scripts\vscripts\events\events.lua:261>
```

### Быстрое решение:

1. **Замените events.lua на упрощенную версию:**
   ```bash
   # В папке вашего аддона
   cd scripts/vscripts/events/
   mv events.lua events_backup.lua
   mv events_simple.lua events.lua
   ```

2. **Или измените addon_game_mode.lua:**
   ```lua
   -- Замените строку:
   require("events/events")
   
   -- На:
   require("events/events_simple")
   ```

### Что делает упрощенная версия:

✅ **Работает:**
- Обработка смерти героев
- Обработка выбора героев  
- Обработка изменений состояния игры
- Обработка спавна NPC

❌ **Отключено (чтобы избежать ошибок):**
- Обработка подключения игроков
- Обработка отключения игроков

### Альтернативное решение - ручная инициализация игроков:

Если нужна обработка подключения игроков, добавьте в `addon_game_mode.lua`:

```lua
function GameMode:OnPlayerConnect(keys)
    local player_id = keys.PlayerID
    
    if PlayerResource:IsValidPlayerID(player_id) then
        print("[GameMode] Player connected: " .. GetPlayerNameSafe(player_id))
        
        -- Задержка для полной загрузки
        CreateTimer(2.0, function()
            if _G.PlayerManager and _G.PlayerManager.OnPlayerConnectFull then
                _G.PlayerManager:OnPlayerConnectFull(keys)
            end
        end)
    end
end

-- Добавьте в GameMode:Init()
ListenToGameEvent("player_connect_full", Dynamic_Wrap(GameMode, "OnPlayerConnect"), self)
```

### Проверка работоспособности:

После применения исправлений вы должны увидеть:
```
[1v55] All modules loaded successfully
[Events] Initializing...
[Events] Initialized
[Events] Game started!
```

**Без ошибок!**

### Команды для тестирования:

- `-status` - показать состояние игроков
- `-kill` - убить своего героя (только в dev режиме)

### Если проблемы продолжаются:

1. Проверьте, что все файлы на месте
2. Убедитесь, что нет синтаксических ошибок в Lua
3. Используйте `print()` вместо `DebugPrint()` для отладки
4. Проверьте консоль Dota 2 на дополнительные ошибки

### Минимальная рабочая версия:

Если ничего не помогает, можете использовать только базовые функции:
- Отключите все события в events.lua
- Используйте только основную логику игры
- Добавляйте функции постепенно, тестируя каждую