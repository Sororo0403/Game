local OPENING_HINT = "右が欠けています。左のひび割れた段は、踏むと崩れます。"
local COURTYARD_HINT = "崩れた中庭を抜け、奥の石段を登ろう。"

local function text(self, state, hint)
    if state.hint ~= hint then
        state.hint = hint
        self:reference("hint"):set_text(hint)
    end
end

local function comparison(self, state)
    if state.finished then return end
    local x, y, z = self:reference("player"):get_position()
    if math.abs(x) > 4.8 or y < 0.6 or y > 1.45 or z < -7.6 or z > 0.38 then
        state.notice = 2.4
        text(self, state, "階段手前の広場へ戻ってから切り替えられます。")
        return
    end
    state.ramp = not state.ramp
    self:reference("treads"):set_active(not state.ramp)
    self:reference("ramp"):set_active(state.ramp)
    self:reference("mode"):set_text(state.ramp and "比較用　一枚の斜面" or "通常　一段ずつの当たり判定")
    state.notice = 0
    text(self, state, state.ramp and "右の穴へそのまま歩き、斜面の判定を比べよう。" or OPENING_HINT)
end

return {
    start = function(self, state)
        state.ramp, state.courtyard, state.finished = false, false, false
        state.lowerCamera = false
        state.notice = 0
        self:reference("mode"):set_text("通常　一段ずつの当たり判定")
        text(self, state, OPENING_HINT)
    end,
    message = function(self, state, name)
        if name == "back" then
            self:load_scene("select")
        elseif name == "compare" then
            comparison(self, state)
        elseif name == "courtyard" then
            state.courtyard = true
        elseif name == "finish" and not state.finished then
            state.finished = true
            self:reference("player"):set_character_input_enabled(false)
            self:reference("clear"):set_active(true)
            self:reference("chime"):play_audio()
            self:reference("confetti"):emit_particles(68)
            self:reference("mode"):set_text("時計塔のテラスに到着")
            text(self, state, "壊れた回廊を渡り切りました。")
        end
    end,
    update = function(self, state, seconds, input)
        if input.actions.Cancel and input.actions.Cancel.pressed then
            self:load_scene("select")
            return
        end
        if input.actions.FlowerHints and input.actions.FlowerHints.pressed then
            comparison(self, state)
        end
        if state.finished or not input.character then return end
        local x, y, z = self:reference("player"):get_position()
        local lowerCamera = y < (state.lowerCamera and -0.45 or -0.82) and z > 2.15 and z < 9.55
        if lowerCamera ~= state.lowerCamera then
            state.lowerCamera = lowerCamera
            scene.set_camera(self:reference(lowerCamera and "passageCamera" or "upperCamera"))
        end
        state.notice = math.max(0, state.notice - seconds)
        if state.notice > 0 then return end

        if y < -0.58 and z > 1 then
            text(self, state, "下の通路に落ちました。右の修理階段から戻れます。")
        elseif x > 3.45 and y < 0.75 and z > 0.8 and z < 6.2 then
            text(self, state, "木の修理階段で入口へ戻ろう。")
        elseif state.courtyard then
            text(self, state, COURTYARD_HINT)
        elseif state.ramp then
            text(self, state, "右の穴へそのまま歩き、斜面の判定を比べよう。")
        elseif z > 5.05 then
            text(self, state, "この先は左が欠けています。右の石段へ。")
        else
            text(self, state, OPENING_HINT)
        end
    end,
}
