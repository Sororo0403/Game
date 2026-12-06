local function progress(seconds, start, finish)
    return math.max(0, math.min(1, (seconds - start) / (finish - start)))
end

local function smooth(t)
    return t * t * (3 - 2 * t)
end

local function wave(seconds, interval)
    return math.sin(math.pi * progress(seconds, interval.begin, interval.endTime))
end

local function frame_player(self, state, player, seconds)
    local camera = self:reference("camera")
    local settings = state.celebration.camera
    local x, y, z = player:get_position()
    local main = wave(seconds, settings.jump)
    local left_step = wave(seconds, settings.leftStep)
    local right_step = wave(seconds, settings.rightStep)
    local rebound = left_step + right_step
    local sweep = settings.jumpSweep * main + settings.stepSweep * (right_step - left_step)
    local distance = settings.distance + settings.jumpDistance * main + settings.stepDistance * rebound
    local offset_x = state.cameraOffsetX or settings.x
    local offset_z = state.cameraOffsetZ or settings.z
    local horizontal_x = offset_x * math.cos(sweep) + offset_z * math.sin(sweep)
    local horizontal_z = offset_z * math.cos(sweep) - offset_x * math.sin(sweep)
    local landing = settings.jump.endTime
    local impact = math.sin(math.pi * progress(seconds, landing, landing + settings.impactSeconds))
    camera:set_position(x + horizontal_x * distance,
        y + settings.y + settings.jumpLift * main + settings.stepLift * rebound - settings.landingDip * impact,
        z + horizontal_z * distance)
    camera:look_at(x, y + settings.targetHeight + settings.jumpTargetLift * main +
        settings.stepTargetLift * rebound - settings.landingTargetDip * impact, z)
end

local function sample_pose(keys, seconds)
    for i = 2, #keys do
        local previous, next_key = keys[i - 1], keys[i]
        if seconds <= next_key.time then
            local t = progress(seconds, previous.time, next_key.time)
            local function blend(channel, amount)
                return previous[channel] + (next_key[channel] - previous[channel]) * amount
            end
            local pose_t = smooth(t)
            return blend("height", t), blend("sideways", pose_t), blend("stretch", pose_t),
                blend("roll", pose_t), blend("pitch", pose_t), blend("yaw", pose_t)
        end
    end
    local last = keys[#keys]
    return last.height, last.sideways, last.stretch, last.roll, last.pitch, last.yaw
end

local function celebrate(settings, visual, pose, seconds)
    local height, drift, stretch, roll, pitch, turn_offset = sample_pose(settings.poseKeys, seconds)
    local width = 1 / math.sqrt(stretch)
    local foot_adjustment = settings.heroFootOffset * pose.sy * (stretch - 1)

    visual:set_local_position(pose.x + drift * math.cos(pose.yaw) / pose.parentX,
        pose.y + height / pose.parentY + foot_adjustment,
        pose.z - drift * math.sin(pose.yaw) / pose.parentZ)
    visual:set_scale(pose.sx * width, pose.sy * stretch, pose.sz * width)

    local yaw = pose.yaw + pose.turn * (1 - smooth(progress(seconds, 0, settings.turnSeconds)))
        + turn_offset
    local sy, cy = math.sin(yaw / 2), math.cos(yaw / 2)
    local sr, cr = math.sin(roll / 2), math.cos(roll / 2)
    local sp, cp = math.sin(pitch / 2), math.cos(pitch / 2)
    visual:set_rotation(cy * sp * cr + sy * cp * sr, sy * cp * cr - cy * sp * sr,
        cy * cp * sr - sy * sp * cr, cy * cp * cr + sy * sp * sr)
end

local function fire_cracker(self, settings, player, yaw, burst)
    local x, y, z = player:get_position()
    local forward_x, forward_z = math.sin(yaw), math.cos(yaw)
    local direction = burst.side == "left" and -1 or 1
    local side_x, side_z = direction * forward_z, -direction * forward_x
    local style = settings.styles[burst.style]

    for _, particle in ipairs(style.particles or settings.particleCounts) do
        local emitter = self:reference(burst.side .. "_" .. particle.role)
        emitter:set_position(x + side_x * style.spread - forward_x * style.forward,
            y + style.height, z + side_z * style.spread - forward_z * style.forward)
        emitter:set_rotation(side_z * math.sin(style.halfAngle), 0,
            -side_x * math.sin(style.halfAngle), math.cos(style.halfAngle))
        emitter:emit_particles(math.floor(particle.count * burst.power))
    end
    if style.playSound then
        self:reference(burst.side == "left" and "cracker" or "cracker_right"):play_audio()
    end
end

local function clear_crackers(self, settings)
    for _, side in ipairs({ "left", "right" }) do
        for _, particle in ipairs(settings.particleCounts) do
            self:reference(side .. "_" .. particle.role):clear_particles()
        end
    end
    self:reference("cracker"):stop_audio()
    self:reference("cracker_right"):stop_audio()
end

return {
    message = function(self, state, name)
        if name ~= "begin" then
            return
        end

        local settings = assert(state.celebration, "Set celebration in the Script Initial State")
        assert(#settings.poseKeys >= 2, "Celebration needs at least two poses")
        for i = 2, #settings.poseKeys do
            assert(settings.poseKeys[i].time > settings.poseKeys[i - 1].time,
                "Celebration pose times must increase")
        end
        local player = self:reference("player")
        player:set_character_input_enabled(false)
        local yaw = math.atan(state.cameraOffsetX or settings.camera.x, state.cameraOffsetZ or settings.camera.z)
        self:reference("camera"):set_camera_fov(settings.camera.fov)
        frame_player(self, state, player, 0)

        local visual = self:reference("visual")
        local qx, qy, qz, qw = visual:get_rotation()
        local facing = math.atan(2 * (qw * qy + qx * qz), 1 - 2 * (qx * qx + qy * qy))
        local turn = (facing - yaw + math.pi) % (2 * math.pi) - math.pi
        local ex, ey, ez = self:reference("eyes"):get_scale()
        local x, y, z = visual:get_local_position()
        local sx, sy, sz = visual:get_scale()
        local parent_x, parent_y, parent_z = player:get_scale()
        state.jump = { x = x, y = y, z = z, sx = sx, sy = sy, sz = sz,
                       parentX = parent_x, parentY = parent_y, parentZ = parent_z, yaw = yaw, turn = turn, ex = ex, ey = ey, ez = ez, elapsed = 0 }
        state.cleared = true

        local wind = self:reference("wind")
        if wind then
            state.fadeElapsed = 0
            state.windVolume = wind:get_audio_volume()
        end
    end,

    update = function(self, state, seconds, input)
        if not state.cleared then
            return
        end
        local settings = state.celebration
        local finish = settings.poseKeys[#settings.poseKeys].time
        local confirm = input.actions.Confirm
        local skipping = confirm and confirm.pressed
        if skipping and not state.effectsCleared then
            clear_crackers(self, settings)
            state.effectsCleared = true
        end

        local pose = state.jump
        if pose then
            local elapsed = skipping and finish or math.min(pose.elapsed + seconds * settings.motionRate, finish)
            local visual = self:reference("visual")
            celebrate(settings, visual, pose, elapsed)
            local player = self:reference("player")
            frame_player(self, state, player, elapsed)
            if not state.effectsCleared then
                for _, burst in ipairs(settings.bursts) do
                    if pose.elapsed < burst.time and elapsed >= burst.time then
                        fire_cracker(self, settings, player, pose.yaw, burst)
                    end
                end
            end
            local eyes = self:reference("eyes")
            if not state.smiling then
                local blink = wave(elapsed, settings.blink)
                eyes:set_scale(pose.ex, pose.ey * (1 - settings.blink.squeeze * blink), pose.ez)
            end
            if not state.smiling and elapsed >= settings.smileTime then
                visual:set_mesh_visible(false)
                eyes:set_scale(pose.ex, pose.ey, pose.ez)
                eyes:set_mesh_visible(false)
                self:reference("smile"):set_mesh_visible(true)
                state.smiling = true
            end
            if elapsed >= finish then
                state.jump = nil
            else
                pose.elapsed = elapsed
            end
        else
            frame_player(self, state, self:reference("player"), finish)
        end

        if state.fadeElapsed == nil then
            return
        end

        local elapsed = math.min(state.fadeElapsed + seconds, settings.windFadeSeconds)
        self:reference("wind"):set_audio_volume(
            state.windVolume * (1 - elapsed / settings.windFadeSeconds))
        if elapsed == settings.windFadeSeconds then
            state.fadeElapsed = nil
        else
            state.fadeElapsed = elapsed
        end
    end
}
