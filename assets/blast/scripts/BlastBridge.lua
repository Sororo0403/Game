local HALF_PI = math.pi / 2

local function active(self, name, value)
    self:reference(name):set_active(value)
end

local function pose(self, state)
    self:reference("pillar"):set_rotation(0, 0, math.sin(state.angle / 2), math.cos(state.angle / 2))
    local x = state.playerX
    local rise = math.max(0, math.min(1, (x + 0.4) / 0.8, (5.6 - x) / 0.8))
    self:reference("traveler"):set_local_position(x, 0.98 + rise * 0.30, 0)
end

local function reset(self, state)
    state.phase = "ready"
    state.angle = 0
    state.playerX = -3.6
    state.side = 0
    for _, name in ipairs({"sparks", "dust", "flash"}) do
        self:reference(name):clear_particles()
    end
    active(self, "cross", false)
    active(self, "pushRight", false)
    active(self, "pushLeft", false)
    self:reference("readout"):set_text("支点を基準に回転を計算")
    self:reference("status"):set_text("柱のどちら側で爆発させるか選ぼう。")
    pose(self, state)
end

local function blast(self, state, side)
    if state.phase ~= "ready" then return end
    local sourceX = state.blastOffset * side
    local dx = -sourceX
    local dy = state.hitHeight - state.blastY
    local distance = math.sqrt(dx * dx + dy * dy)
    local strength = state.impulse * math.max(0, 1 - distance / state.radius)
    local horizontal = strength * dx / distance
    local torque = -state.hitHeight * horizontal
    for _, layer in ipairs({{"flash", 1}, {"sparks", 105}, {"dust", 32}}) do
        local emitter = self:reference(layer[1])
        emitter:set_local_position(sourceX, state.pivotY + state.blastY, 0)
        emitter:emit_particles(layer[2])
    end
    local direction = torque < 0 and 1 or -1
    active(self, "pushRight", state.debug and direction == 1)
    active(self, "pushLeft", state.debug and direction == -1)
    state.side = direction
    self:reference("readout"):set_text(string.format("横向きの衝撃 %+.2f    支点まわりの回転力 %+.2f", horizontal, torque))
    if math.abs(torque) < state.threshold then
        self:reference("status"):set_text("回転力が足りず、柱は動かなかった。")
        return
    end
    state.target = torque < 0 and -HALF_PI or HALF_PI
    state.duration = math.max(0.46, 1.15 - math.abs(torque) * 0.065)
    state.time = 0
    state.phase = "falling"
    self:reference("status"):set_text("爆心から押される方向を計算し、支点を中心に回転")
end

return {
    start = function(self, state)
        state.debug = false
        reset(self, state)
    end,
    message = function(self, state, name)
        if name == "back" then
            self:load_scene("select")
        elseif name == "reset" then
            reset(self, state)
        elseif name == "left" or name == "right" then
            blast(self, state, name == "left" and -1 or 1)
        elseif name == "cross" and state.phase == "bridge" then
            state.phase = "crossing"
            active(self, "cross", false)
        elseif name == "debug" then
            state.debug = not state.debug
            active(self, "pivotMark", state.debug)
            active(self, "readout", state.debug)
            active(self, "pushRight", state.debug and state.side == 1)
            active(self, "pushLeft", state.debug and state.side == -1)
        end
    end,
    update = function(self, state, dt, input)
        local cancel = input.actions.Cancel
        local restart = input.actions.Restart
        if cancel and cancel.pressed then
            self:load_scene("select")
        elseif restart and restart.pressed then
            reset(self, state)
        elseif state.phase == "falling" then
            state.time = state.time + dt
            local t = math.min(1, state.time / state.duration)
            state.angle = state.target * t * t * (3 - 2 * t)
            pose(self, state)
            if t == 1 then
                local tipX = -math.sin(state.angle) * state.pillarLength
                local bridge = tipX >= state.farEdge
                state.phase = bridge and "bridge" or "miss"
                active(self, "cross", bridge)
                self:reference("status"):set_text(bridge and "柱が対岸に届いた。橋を渡ろう！" or "手前に倒れた。やり直して反対側を試そう。")
            end
        elseif state.phase == "crossing" then
            state.playerX = math.min(6.2, state.playerX + dt * 4.4)
            pose(self, state)
            if state.playerX == 6.2 then
                state.phase = "clear"
                self:reference("status"):set_text("対岸に到着！")
            end
        end
    end,
}
