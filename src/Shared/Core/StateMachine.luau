--!strict
-- SPDX-License-Identifier: MIT
local StateMachine = {}
export type Graph = {[string]: {string}}
export type State = { current: string, graph: Graph }
function StateMachine.new(initial: string, graph: Graph): State
    assert(graph[initial], "unknown initial state")
    return {current = initial, graph = graph}
end
function StateMachine.transition(state: State, target: string): boolean
    if state.current == target then return true end
    local choices = state.graph[state.current]
    if not state.graph[target] or not choices or not table.find(choices, target) then return false end
    state.current = target
    return true
end
return StateMachine
