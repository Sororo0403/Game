local function move_with_wind(player, dx, dy, dz)
    if dx == 0 and dy == 0 and dz == 0 then
        return
    end

    local hit, fraction = scene.cast_collider(player, dx, dy, dz)
    local step = hit and fraction or 1
    local x, y, z = player:get_position()
    player:set_position(x + dx * step, y + dy * step, z + dz * step)
end

return {
    update = function(self, state, seconds, input)
        if not input.character then
            return
        end

        local player = self:reference("player")
        local px, py, pz = player:get_position()
        local vx, vy, vz = 0, 0, 0
        for _, field in ipairs(state.fields) do
            local volume = self:reference(field.reference)
            if volume:is_active() and (not field.airborneOnly or not input.character.grounded) then
                local x, y, z = volume:world_to_local(px, py, pz)
                if math.abs(x) <= 1 and math.abs(y) <= 1 and math.abs(z) <= 1 then
                    vx = vx + field.velocity[1]
                    vy = vy + field.velocity[2]
                    vz = vz + field.velocity[3]
                end
            end
        end
        -- Sweep lift separately so a floor contact cannot block horizontal wind.
        move_with_wind(player, 0, vy * seconds, 0)
        move_with_wind(player, vx * seconds, 0, vz * seconds)
    end
}
