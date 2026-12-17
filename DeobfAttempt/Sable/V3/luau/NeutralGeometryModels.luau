-- Numeric geometry only: no services, clocks, movement, or external callbacks.
local M = {}

-- Point lies over a closed XZ rectangle and its Y window overlaps the box.
-- Preconditions: finite ordered bounds and an array without holes.
function M.firstLowestBox(boxes, x, z, lowerY, upperY)
    local winner
    for i, b in ipairs(boxes) do
        local horizontal = b.minX <= x and x <= b.maxX
            and b.minZ <= z and z <= b.maxZ
        local vertical = lowerY <= b.maxY and b.minY <= upperY
        if horizontal and vertical and (not winner or b.minY < boxes[winner].minY) then
            winner = i
        end
    end
    return winner
end

-- Returns a candidate disk, not a segment-intersection certificate.
-- Coordinates are relative to the origin and (ux, uz) is a unit vector.
-- Finite inputs with representable projections, nonnegative radius/horizon.
-- Scale before squaring when comparing distance against radius.
function M.firstForwardDisk(disks, ux, uz, horizon)
    local winner, projected, lateral
    for i, disk in ipairs(disks) do
        local x, z, r = disk.x, disk.z, disk.r
        local along = ux * x + uz * z
        local cross = ux * z - uz * x
        local inStrip = 0 < along and along < horizon + r and math.abs(cross) < r
        local scale = math.max(math.abs(x), math.abs(z), r)
        local startsOutside = false
        if scale > 0 then
            local sx, sz, sr = x / scale, z / scale, r / scale
            startsOutside = sr * sr < sx * sx + sz * sz
        end
        if inStrip and startsOutside and (not projected or along < projected) then
            winner, projected, lateral = i, along, cross
        end
    end
    return winner, projected, lateral
end

return M
