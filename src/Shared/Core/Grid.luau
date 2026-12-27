--!strict
-- SPDX-License-Identifier: MIT
-- Deterministic connected maze via randomized depth-first traversal.
local Grid = {}
export type Cell = { x: number, y: number, passages: {[string]: boolean} }
export type Maze = { width: number, height: number, cells: {Cell} }
local dirs = {
    {dx = 0, dy = -1, name = "N", opposite = "S"},
    {dx = 1, dy = 0, name = "E", opposite = "W"},
    {dx = 0, dy = 1, name = "S", opposite = "N"},
    {dx = -1, dy = 0, name = "W", opposite = "E"},
}
function Grid.generate(width: number, height: number, seed: number): Maze
    assert(width >= 1 and width <= 64 and width == math.floor(width))
    assert(height >= 1 and height <= 64 and height == math.floor(height))
    assert(seed == seed and math.abs(seed) < math.huge)
    local rng = math.floor(seed) % 2147483647
    if rng == 0 then rng = 1 end
    local function pick(n: number): number
        rng = (rng * 16807) % 2147483647
        return (rng % n) + 1
    end
    local cells: {Cell} = {}
    for y = 1, height do
        for x = 1, width do
            local cell: Cell = {x = x, y = y, passages = {}}
            table.insert(cells, cell)
        end
    end
    local visited: {[number]: boolean} = {[1] = true}
    local stack = {1}
    while #stack > 0 do
        local current = stack[#stack]
        local cell = cells[current]
        local nexts: {{index: number, name: string, opposite: string}} = {}
        for _, dir in ipairs(dirs) do
            local x, y = cell.x + dir.dx, cell.y + dir.dy
            local index = (y - 1) * width + x
            if x >= 1 and x <= width and y >= 1 and y <= height and not visited[index] then
                table.insert(nexts, {index = index, name = dir.name, opposite = dir.opposite})
            end
        end
        if #nexts == 0 then table.remove(stack) else
            local nextCell = nexts[pick(#nexts)]
            cell.passages[nextCell.name] = true
            cells[nextCell.index].passages[nextCell.opposite] = true
            visited[nextCell.index] = true
            table.insert(stack, nextCell.index)
        end
    end
    return {width = width, height = height, cells = cells}
end
return Grid
