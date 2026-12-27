--!strict
-- SPDX-License-Identifier: MIT
local Combat = {}
export type Attack = { damage: number, cooldown: number, range: number }
export type State = { nextAttack: number, combo: number, lastHit: number, blocking: boolean }
export type Strike = { damage: number, range: number, combo: number }

function Combat.new(): State
    return {nextAttack = -math.huge, combo = 0, lastHit = -math.huge, blocking = false}
end

function Combat.tryAttack(state: State, attack: Attack, now: number): Strike?
    if not (now == now and math.abs(now) < math.huge and now >= state.nextAttack)
        or not (attack.damage >= 0 and attack.damage < math.huge and attack.cooldown > 0 and attack.cooldown < math.huge and attack.range > 0 and attack.range < math.huge)
        or state.blocking then return nil end
    local combo = if now - state.lastHit <= 1.2 then state.combo % 3 + 1 else 1
    state.combo = combo
    state.lastHit = now
    state.nextAttack = now + attack.cooldown
    return {damage = attack.damage * (if combo == 3 then 1.35 else 1), range = attack.range, combo = combo}
end

function Combat.damage(raw: number, blocking: boolean, reduction: number): number
    if not (raw >= 0 and raw < math.huge and reduction == reduction) then return 0 end
    return raw * (if blocking then 1 - math.clamp(reduction, 0, 1) else 1)
end

return Combat
