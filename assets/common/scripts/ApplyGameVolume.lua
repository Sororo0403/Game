local function saved_gain()
    local level = game.volumeLevel
    if type(level) ~= "number" or level < 0 or level > 10 or level % 1 ~= 0 then
        return 1
    end
    return level / 10
end

return {
    start = function(self, state)
        local gain = saved_gain()
        if gain == 1 then
            return
        end
        for i = 1, state.sourceCount do
            local source = self:reference("source" .. i)
            source:set_audio_volume(source:get_audio_volume() * gain)
        end
    end
}
