local wind_fade_seconds = 0.34

return {
    message = function(self, state, name)
        if name ~= "begin" then
            return
        end

        self:reference("player"):set_character_input_enabled(false)
        local wind = self:reference("wind")
        if wind then
            state.fadeElapsed = 0
            state.windVolume = wind:get_audio_volume()
        end
    end,

    update = function(self, state, seconds)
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
