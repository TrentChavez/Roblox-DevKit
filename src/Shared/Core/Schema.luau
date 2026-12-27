--!strict
-- SPDX-License-Identifier: MIT
local Schema = {}
export type Field = {
    kind: "string" | "number" | "boolean",
    min: number?, max: number?, integer: boolean?, optional: boolean?,
    choices: {string}?,
}
export type Shape = {[string]: Field}

function Schema.finite(value: any): boolean
    return type(value) == "number" and value == value and math.abs(value) < math.huge
end

function Schema.validate(shape: Shape, payload: any): (boolean, string?)
    if type(payload) ~= "table" then return false, "expected object" end
    local count = 0
    for key in pairs(payload) do
        count += 1
        if count > 32 or type(key) ~= "string" or shape[key] == nil then
            return false, "unexpected field"
        end
    end
    for name, field in pairs(shape) do
        local value = payload[name]
        if value == nil then
            if not field.optional then return false, "missing " .. name end
        elseif type(value) ~= field.kind then
            return false, "invalid type: " .. name
        elseif field.kind == "number" then
            if not Schema.finite(value) then return false, "non-finite number" end
            if field.integer and math.floor(value) ~= value then return false, "expected integer" end
            if (field.min and value < field.min) or (field.max and value > field.max) then
                return false, "out of range"
            end
        elseif field.kind == "string" then
            if #value > (field.max or 128) or #value < (field.min or 0) then return false, "invalid length" end
            if field.choices and not table.find(field.choices, value) then return false, "invalid choice" end
        end
    end
    return true, nil
end

return Schema
