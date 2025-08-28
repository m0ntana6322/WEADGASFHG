# Workshop Tools Testing Guide

## Проблема
В Workshop Tools вы всегда Player 0, и команды могут быть настроены не так, как в реальной игре.

## Решение
Создана специальная версия для тестирования с принудительной обработкой Player 0 как "many team" игрока.

## Тестовые команды в чате:

### `-test_eliminate`
- Принудительно помечает вас как исключенного игрока
- Убивает вашего героя
- Тестирует систему предотвращения респавна

### `-test_status` 
- Показывает ваш статус исключения
- Показывает общее количество исключенных игроков

### `-test_reset`
- Сбрасывает ваш статус исключения
- Позволяет снова респавниться

## Пошаговое тестирование:

1. **Запустите игру в Workshop Tools**
2. **Выберите героя и заспавньтесь**
3. **Напишите в чат `-test_eliminate`**
4. **Проверьте консоль** - должны увидеть:
   ```
   [Events] TEST: Eliminating player 0
   [Events] Hero killed: Player 0
   [Events] WORKSHOP TESTING: Forcing Player 0 to be treated as 'many team'
   [Events] Player 0 eliminated (many team)
   [Events] Respawn disabled for player 0
   [Events] Player 0 moved to spectator
   ```
5. **Попробуйте заrespawn** - не должно получиться
6. **Если заспавнились, проверьте** - должны сразу умереть:
   ```
   [Events] Hero spawned for player: 0
   [Events] Eliminating spawned hero for eliminated player: 0
   ```

## Что проверить:

### ✅ Успешный тест:
- После `-test_eliminate` герой умирает
- Респавн заблокирован или герой сразу умирает при спавне
- В консоли видны сообщения о блокировке

### ❌ Неуспешный тест:
- Герой нормально респавнится после `-test_eliminate`
- Нет сообщений о блокировке в консоли

## Отладочная информация:

При каждой смерти героя в консоли будет:
```
[Events] Hero killed: Player 0
[Events] Player 0 is on team: X
[Events] MANY_TEAM = Y, SOLO_TEAM = Z
[Events] IsManyPlayer(0) = true/false
[Events] WORKSHOP TESTING: Forcing Player 0 to be treated as 'many team'
```

## Архив: `dota2_1v55_workshop_final.tar.gz`

Этот архив содержит версию специально адаптированную для тестирования в Workshop Tools с принудительной обработкой Player 0 как "many team" игрока.