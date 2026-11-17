local wind_fade_seconds = 0.34
local camera_offset = { x = 0.70, y = 0.86, z = 2.25 }
local clear_camera_fov = 49

local takeoff = 0.76
local landing = 1.30
local jump_height = 0.40
local hero_foot_offset = 0.64
local stretch_keys = {
    { 0.64, 1.00 },
    { 0.75, 0.84 },
    { 0.83, 1.12 },
    { 1.17, 1.00 },
    { 1.32, 0.85 },
    { 1.48, 1.00 },
}

local function frame_player(self, state, player)
    local camera = self:reference("camera")
    local x, y, z = player:get_position()
    camera:set_position(x + (state.cameraOffsetX or camera_offset.x),
        y + camera_offset.y, z + (state.cameraOffsetZ or camera_offset.z))
    camera:look_at(x, y - 0.29, z)
end

local function stretch_at(seconds)
    for i = 2, #stretch_keys do
        local previous, next_key = stretch_keys[i - 1], stretch_keys[i]
        if seconds <= next_key[1] then
            local t = math.max(0, (seconds - previous[1]) / (next_key[1] - previous[1]))
            local eased = t * t * (3 - 2 * t)
            return previous[2] + (next_key[2] - previous[2]) * eased
        end
    end
    return 1
end

local function celebrate(visual, pose, seconds)
    local progress = math.max(0, math.min(1, (seconds - takeoff) / (landing - takeoff)))
    local height = 4 * jump_height * progress * (1 - progress)
    local stretch = stretch_at(seconds)
    local width = 1 / math.sqrt(stretch)
    local foot_adjustment = hero_foot_offset * pose.sy * (stretch - 1)

    visual:set_local_position(pose.x, pose.y + height / pose.parentY + foot_adjustment, pose.z)
    visual:set_scale(pose.sx * width, pose.sy * stretch, pose.sz * width)
end

return {
    message = function(self, state, name)
        if name ~= "begin" then
            return
        end

        local player = self:reference("player")
        player:set_character_input_enabled(false)
        self:reference("camera"):set_camera_fov(clear_camera_fov)
        frame_player(self, state, player)

        local yaw = math.atan(state.cameraOffsetX or camera_offset.x, state.cameraOffsetZ or camera_offset.z)
        local visual = self:reference("visual")
        visual:set_rotation(0, math.sin(yaw / 2), 0, math.cos(yaw / 2))
        local x, y, z = visual:get_local_position()
        local sx, sy, sz = visual:get_scale()
        local _, parent_y = player:get_scale()
        state.jump = { x = x, y = y, z = z, sx = sx, sy = sy, sz = sz,
                       parentY = parent_y, elapsed = 0 }
        state.cleared = true

        local wind = self:reference("wind")
        if wind then
            state.fadeElapsed = 0
            state.windVolume = wind:get_audio_volume()
        end
    end,

    update = function(self, state, seconds, input)
        if state.cleared then
            frame_player(self, state, self:reference("player"))
        end

        local pose = state.jump
        if pose then
            local finish = stretch_keys[#stretch_keys][1]
            local confirm = input.actions.Confirm
            local elapsed = confirm and confirm.pressed and finish
                or math.min(pose.elapsed + seconds, finish)
            celebrate(self:reference("visual"), pose, elapsed)
            if elapsed >= finish then
                state.jump = nil
            else
                pose.elapsed = elapsed
            end
        end

        if state.fadeElapsed == nil then
            return
        end

        local elapsed = math.min(state.fadeElapsed + seconds, wind_fade_seconds)
        self:reference("wind"):set_audio_volume(
            state.windVolume * (1 - elapsed / wind_fade_seconds))
        if elapsed == wind_fade_seconds then
            state.fadeElapsed = nil
        else
            state.fadeElapsed = elapsed
        end
    end
}
