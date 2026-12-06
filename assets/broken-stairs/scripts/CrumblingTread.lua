local PIECES = {
    {name = "leftPiece", drift = -0.40, spin = -1.9},
    {name = "middlePiece", drift = 0.12, spin = 1.5},
    {name = "rightPiece", drift = 0.52, spin = -1.3},
}

local FALL_SECONDS = 0.70

local function animate_pieces(self, elapsed)
    for index, piece in ipairs(PIECES) do
        local object = self:reference(piece.name)
        local angle = piece.spin * elapsed / 2
        object:set_local_position(piece.drift * elapsed, -6.3 * elapsed * elapsed, (index - 2) * 0.25 * elapsed)
        object:set_rotation(0, 0, math.sin(angle), math.cos(angle))
    end
end

local function restore(self, state, surface, intact)
    local x, y, z = self:reference("player"):get_position()
    x, y, z = self:world_to_local(x, y, z)
    if math.abs(x) < state.halfWidth + 0.36 and math.abs(z) < state.halfDepth + 0.36
        and math.abs(y) < 0.9 then
        return
    end
    for _, piece in ipairs(PIECES) do
        self:reference(piece.name):set_active(false)
    end
    intact:set_local_position(0, 0, 0)
    intact:set_mesh_tint(1, 1, 1, 1)
    intact:set_active(true)
    surface:set_active(true)
    state.phase = nil
end

return {
    update = function(self, state, seconds, input)
        local surface = self:reference("surface")
        local intact = self:reference("intact")
        if state.phase == "warning" then
            state.elapsed = state.elapsed + seconds
            if state.elapsed < state.warningSeconds then
                intact:set_local_position(math.sin(state.elapsed * 63) * 0.024, 0, 0)
                return
            end
            state.phase, state.elapsed = "falling", 0
            surface:set_active(false)
            intact:set_active(false)
            animate_pieces(self, 0)
            for _, piece in ipairs(PIECES) do
                self:reference(piece.name):set_active(true)
            end
            self:reference("dust"):emit_particles(32)
        elseif state.phase == "falling" then
            state.elapsed = state.elapsed + seconds
            animate_pieces(self, state.elapsed)
            if state.elapsed >= FALL_SECONDS then
                for _, piece in ipairs(PIECES) do
                    self:reference(piece.name):set_active(false)
                end
                state.phase, state.elapsed = "open", 0
            end
        elseif state.phase == "open" then
            state.elapsed = state.elapsed + seconds
            if state.elapsed >= state.resetSeconds then
                restore(self, state, surface, intact)
            end
        elseif input.character and input.character.ground == surface then
            state.phase, state.elapsed = "warning", 0
            intact:set_mesh_tint(1, 0.68, 0.43, 1)
            self:reference("dust"):emit_particles(8)
        end
    end,
}
