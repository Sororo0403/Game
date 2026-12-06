local function show(self, state, room, hint)
    if state.room ~= room then
        state.room = room
        self:reference("room"):set_text(room)
    end
    if state.hint ~= hint then
        state.hint = hint
        self:reference("hint"):set_text(hint)
    end
end

return {
    start = function(self, state)
        state.spiritTime = 0
        state.lowerCamera = false
        show(self, state, "玄関ホール", "古い大階段を登り、屋敷の奥にある鐘を鳴らそう。")
    end,

    message = function(self, state, name)
        if name == "back" then
            self:load_scene("select")
        elseif name == "gallery" then
            self:reference("checkpointTone"):play_audio()
        elseif name == "finish" and not state.finished then
            state.finished = true
            self:reference("player"):set_character_input_enabled(false)
            self:reference("clear"):set_active(true)
            self:reference("chime"):play_audio()
            self:reference("confetti"):emit_particles(68)
            show(self, state, "鐘の間", "鐘を鳴らした。月影屋敷をクリア！")
        end
    end,

    update = function(self, state, seconds, input)
        if input.actions.Cancel and input.actions.Cancel.pressed then
            self:load_scene("select")
            return
        end
        if state.finished or not input.character then return end

        local x, y, z = self:reference("player"):get_position()
        local inCellar = y < (state.lowerCamera and -0.45 or -0.82) and z > 2.15 and z < 9.55
        if inCellar ~= state.lowerCamera then
            state.lowerCamera = inCellar
            scene.set_camera(self:reference(inCellar and "passageCamera" or "upperCamera"))
        end

        if z >= 9.3 and z < 16.2 and y > 2.6 then
            state.spiritTime = state.spiritTime + seconds
            local t = state.spiritTime
            local spirit = self:reference("gallerySpirit")
            spirit:set_active(true)
            spirit:set_local_position(-3.1 + 0.46 * math.sin(t * 0.85), 4.22 + 0.18 * math.sin(t * 1.8), 12.6 + 0.29 * math.sin(t))
        end

        if inCellar then
            show(self, state, "地下通路", "右奥の明かりを目印に、木の階段から玄関に戻ろう。")
        elseif x > 3.5 and z > 0.8 and z < 6.1 and y < 0.82 then
            show(self, state, "裏階段", "木の階段を登ると、玄関ホールに戻れる。")
        elseif z >= 23.1 and y > 4.6 then
            show(self, state, "鐘の間", "光が差している奥の鐘へ。")
        elseif z >= 14.27 and y > 2.3 then
            show(self, state, "二階へ続く階段", "左から登り、広い段で右の足場へ渡ろう。")
        elseif z >= 9.55 and y > 2.4 then
            show(self, state, "肖像画の間", "この広間から再開できる。奥の階段を登ろう。")
        elseif z > 5.00 and y > 1.3 then
            show(self, state, "崩れた大階段", "この先は左が欠けている。広い段で右へ。")
        elseif z > 0.38 then
            show(self, state, "崩れた大階段", "左から登ろう。ひびの入った段は踏むと崩れる。")
        else
            show(self, state, "玄関ホール", "古い大階段を登り、屋敷の奥にある鐘を鳴らそう。")
        end
    end,
}
