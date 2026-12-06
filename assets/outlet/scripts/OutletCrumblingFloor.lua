local function restore(tile, player, state)
    local px, py, pz = player:get_position()
    local x, y, z = tile:world_to_local(px, py, pz)
    local clearance = state.restoreClearance
    if not tile:is_active() and math.abs(x) <= state.halfWidth + clearance.margin
        and math.abs(z) <= state.halfLength + clearance.margin and y > clearance.minimumY and y < clearance.maximumY then
        return false
    end
    tile:set_active(true)
    tile:set_mesh_tint(table.unpack(state.normalTint))
    return true
end

local function floor_particles(self, role, tile, count)
    local emitter = self:reference(role)
    if emitter then
        emitter:set_position(tile:local_to_world(0, 0.08, 0))
        emitter:emit_particles(count)
    end
end

return {
    update = function(self, state, seconds, input)
        state.tiles = state.tiles or {}
        local running = self:reference("barriers"):is_active()
        local player = self:reference("player")
        for _, name in ipairs(state.tileNames) do
            local tile = self:reference(name)
            local timing = state.tiles[name]
            if not running then
                if timing and restore(tile, player, state) then
                    state.tiles[name] = nil
                end
            elseif timing then
                timing.seconds = timing.seconds - seconds
                if timing.seconds <= 0 then
                    if timing.open then
                        if restore(tile, player, state) then
                            state.tiles[name] = nil
                        end
                    else
                        floor_particles(self, "collapseParticles", tile, 25)
                        floor_particles(self, "warningDust", tile, 16)
                        tile:set_active(false)
                        timing.open, timing.seconds = true, state.restoreSeconds
                    end
                elseif not timing.open then
                    local flash = math.floor(timing.seconds / state.flashSeconds) % 2 == 0
                    tile:set_mesh_tint(table.unpack(flash and state.warningTint or state.alternateTint))
                end
            elseif input.character and input.character.ground == tile then
                state.tiles[name] = {seconds = state.warningSeconds, open = false}
                floor_particles(self, "warningDust", tile, 8)
            end
        end
    end
}
