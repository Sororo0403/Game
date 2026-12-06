local SECTIONS = {
    {"船着き場", "木の桟橋の先にある台船へ。乗ると出発します。"},
    {"東の荷揚げ場", "桟橋の奥から右へ。荷台が下りたら飛び乗ろう。"},
    {"売り場の高架", "テラスの奥に回り、左の高架をジャンプで渡ろう。"},
    {"西棟の回廊", "奥の階段を下り、下の荷台へ。"},
    {"屋上への搬送路", "斜めに上がる荷台に乗り、到着したら奥へ。"},
}

local function set_hint(self, state, text)
    if state.hint ~= text then
        state.hint = text
        self:reference("hint"):set_text(text)
    end
end

local function show_section(self, state, index)
    state.section = index
    state.guideReady = false
    self:reference("ferryGo"):set_active(false)
    self:reference("liftGo"):set_active(false)
    self:reference("jumpDebug"):set_active(false)
    self:reference("section"):set_text(SECTIONS[index][1])
    set_hint(self, state, SECTIONS[index][2])
end

local function jump_distance(landing, player, jump)
    local px, py, pz = player:get_position()
    local moveSpeed, jumpSpeed = player:get_character_speeds()
    local x, _, z = landing:world_to_local(px, py, pz)
    local sx, _, sz = landing:get_scale()
    local width = jump.deckHalfWidth - jump.landingMargin / sx
    local depth = jump.deckHalfDepth - jump.landingMargin / sz
    local tx, ty, tz = landing:local_to_world(
        math.max(-width, math.min(width, x)), 0, math.max(-depth, math.min(depth, z)))
    local dx, dz = tx - px, tz - pz
    local distance = math.sqrt(dx * dx + dz * dz)
    local dy = ty - (py - jump.feetOffset)
    local discriminant = jumpSpeed * jumpSpeed - 2 * jump.gravity * dy
    local reach = 0
    if discriminant > 0 then
        local flight = (jumpSpeed + math.sqrt(discriminant)) / jump.gravity
        reach = moveSpeed * math.max(0, flight - jump.timeReserve)
    end
    return distance, reach, tx, ty, tz, math.atan(dx, dz)
end

local function guide_rider(self, state, character)
    local index = state.section
    if index > 2 or not character.grounded then return end
    local byFerry = index == 1
    local deck = self:reference(byFerry and "ferry" or "eastLift")
    local riding = character.ground == deck
    local marker = self:reference(byFerry and "ferryGo" or "liftGo")
    local debug = self:reference("jumpDebug")
    debug:set_active(riding and state.debug)
    local ready = false
    if riding then
        local distance, reach, x, y, z, yaw = jump_distance(self:reference(byFerry and "ferryLanding" or "liftLanding"),
            self:reference("hero"), state.jumpGuide)
        ready = reach > 0 and distance <= reach
        if ready then
            marker:set_position(x, y, z)
            marker:set_rotation(0, math.sin(yaw / 2), 0, math.cos(yaw / 2))
        end
        if state.debug then
            local text = string.format("着地候補まで %.1f m   /   届く距離の目安 %.1f m", distance, reach)
            if state.debugText ~= text then
                debug:set_text(text)
                state.debugText = text
            end
        end
    end
    if ready ~= state.guideReady then
        state.guideReady = ready
        marker:set_active(ready)
    end
    if ready then
        set_hint(self, state, byFerry and "光った場所へジャンプ！　桟橋に降りられます。" or "光った場所へジャンプ！　右のテラスに届きます。")
    elseif riding then
        local x = deck:get_position()
        if byFerry then
            set_hint(self, state, x >= 3.7 and "台船の先へ進もう。届く着地点が光ります。" or "台船で横断中。向こうの桟橋へ。")
        else
            set_hint(self, state, "昇降機で上昇中。着地点が光ったら右へ。")
        end
    elseif byFerry and deck:get_position() > -4.25 then
        set_hint(self, state, "桟橋で台船を待とう。台船は戻ってきます。")
    else
        set_hint(self, state, SECTIONS[index][2])
    end
end

return {
    start = function(self, state)
        state.elapsed = 0
        state.respawns = 0
        state.debug = false
        show_section(self, state, 1)
    end,

    message = function(self, state, name)
        if name == "back" then
            self:load_scene("select")
        elseif name == "finish" then
            if state.finished then return end
            state.finished = true
            self:reference("hero"):set_character_input_enabled(false)
            self:reference("jumpDebug"):set_active(false)
            self:reference("section"):set_text("時計塔の展望台に到着！")
            self:reference("hint"):set_text(string.format("タイム %.1f 秒　落下 %d 回", state.elapsed, state.respawns))
            self:reference("finish"):set_active(true)
            self:reference("clear"):play_audio()
            self:reference("goalParticles"):emit_particles(70)
        else
            local index = tonumber(name)
            if not state.finished and index and SECTIONS[index] and index > state.section then
                show_section(self, state, index)
            end
        end
    end,

    update = function(self, state, dt, input)
        if input.actions.Cancel and input.actions.Cancel.pressed then
            self:load_scene("select")
            return
        end
        if not state.finished then
            if input.actions.FlowerHints and input.actions.FlowerHints.pressed then
                state.debug = not state.debug
                if not state.debug then self:reference("jumpDebug"):set_active(false) end
            end
            state.elapsed = state.elapsed + dt
            if input.character then
                state.respawns = input.character.respawnCount
                guide_rider(self, state, input.character)
            end
        end
    end,
}
