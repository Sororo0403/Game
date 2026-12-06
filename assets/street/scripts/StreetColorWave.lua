local function wave_radius(keys, time)
    if time <= keys[1].time then
        return keys[1].radius
    end
    for i = 2, #keys do
        local next = keys[i]
        if time <= next.time then
            local previous = keys[i - 1]
            local t = (time - previous.time) / (next.time - previous.time)
            return previous.radius + (next.radius - previous.radius) * t
        end
    end
    return keys[#keys].radius
end

return {
    start = function(self, state)
        state.x, state.y, state.z = self:reference("origin"):get_position()
        local keys = state.radiusKeys
        assert(#keys >= 2, "Set at least two radius keys in the Script Initial State")
        for i = 2, #keys do
            assert(keys[i].time > keys[i - 1].time, "Wave radius key times must increase")
        end
        local objects, truncated = scene.find_all_by_tag(state.targetTag)
        assert(not truncated, "Too many targets for one street color wave")
        state.pending = {}
        for _, object in ipairs(objects) do
            state.pending[#state.pending + 1] = object:get_id()
            object:set_mesh_radial_reveal(state.x, state.y, state.z,
                keys[1].radius, state.edgeWidth)
        end
    end,

    update = function(self, state, seconds)
        if #state.pending == 0 then
            return
        end
        local keys = state.radiusKeys
        state.elapsed = state.elapsed + seconds
        if state.elapsed <= keys[1].time then
            return
        end

        local radius = wave_radius(keys, state.elapsed)
        local finished = state.elapsed >= keys[#keys].time
        for _, id in ipairs(state.pending) do
            local object = scene.find_id(id)
            if object then
                object:set_mesh_radial_reveal(state.x, state.y, state.z,
                    radius, finished and 0 or state.edgeWidth)
            end
        end
        if finished then
            state.pending = {}
        end
    end
}
