local function emit(self, role, x, y, z, count)
    local emitter = self:reference(role)
    emitter:set_position(x, y, z)
    emitter:emit_particles(count)
end

return {
    update = function(self, state, seconds, input)
        local player = self:reference("player")
        local character = input.character
        if not character or not character.object or character.object:get_id() ~= player:get_id()
            or not player:is_character_input_enabled() or game.streetDeathActive then
            state.x = nil
            state.stride = 0
            return
        end

        local x, y, z = player:get_position()
        local feet = y - state.feetOffset
        local dx = x - (state.x or x)
        local dz = z - (state.z or z)
        local distance = math.sqrt(dx * dx + dz * dz)
        if not state.x or character.respawnCount ~= state.respawns or distance > 2
            or math.abs(feet - (state.feet or feet)) > 2 then
            state.stride = 0
        elseif character.grounded and not state.grounded and state.velocity < -1.5 then
            local strength = math.min(1, -state.velocity / 9)
            emit(self, "dust", x, feet + 0.07, z, 8 + math.floor(strength * 12))
            emit(self, "flecks", x, feet + 0.08, z, 4 + math.floor(strength * 8))
            state.stride = 0
        elseif not character.grounded and state.grounded and character.verticalVelocity > 2 then
            emit(self, "dust", state.x, state.feet + 0.07, state.z, 8)
            emit(self, "flecks", state.x, state.feet + 0.08, state.z, 5)
            state.stride = 0
        elseif character.grounded and state.grounded and distance > seconds
            and input.moveX * input.moveX + input.moveZ * input.moveZ > 0.01 then
            state.stride = state.stride + distance
            if state.stride >= 0.85 then
                emit(self, "dust", x - dx / distance * 0.22, feet + 0.06, z - dz / distance * 0.22, 3)
                state.stride = state.stride % 0.85
            end
        else
            state.stride = 0
        end

        state.x, state.feet, state.z = x, feet, z
        state.grounded, state.velocity = character.grounded, character.verticalVelocity
        state.respawns = character.respawnCount
    end
}
