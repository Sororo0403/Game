local wind_fade_seconds = 0.34
local camera_offset = { x = 0.70, y = 0.86, z = 2.25 }
local clear_camera_fov = 49

local function frame_player(self, player)
    local camera = self:reference("camera")
    local x, y, z = player:get_position()
    camera:set_position(x + camera_offset.x, y + camera_offset.y, z + camera_offset.z)
    camera:look_at(x, y - 0.29, z)
end

return {
    message = function(self, state, name)
        if name ~= "begin" then
            return
        end

        local player = self:reference("player")
        player:set_character_input_enabled(false)
        self:reference("camera"):set_camera_fov(clear_camera_fov)
        frame_player(self, player)
        local yaw = math.atan(camera_offset.x, camera_offset.z)
        self:reference("visual"):set_rotation(0, math.sin(yaw / 2), 0, math.cos(yaw / 2))
        state.cleared = true

        local wind = self:reference("wind")
        if wind then
            state.fadeElapsed = 0
            state.windVolume = wind:get_audio_volume()
        end
    end,

    update = function(self, state, seconds)
        if state.cleared then
            frame_player(self, self:reference("player"))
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
