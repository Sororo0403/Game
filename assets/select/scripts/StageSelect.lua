local function show_course(self, state, course)
    for _, item in ipairs(state.previews) do
        local selected = item.name == course.preview
        local preview = self:reference(item.object)
        local x, _, z = preview:get_local_position()
        preview:set_local_position(x, state.standHeight + (selected and state.selectedLift or 0), z)
        local tint = selected and state.cardTint.selected or state.cardTint.normal
        self:reference(item.card):set_image_color(table.unpack(tint))
    end
    self:reference("details"):set_text(course.description)
end

local function show_unlocked_courses(self, state)
    for _, course in pairs(state.courses) do
        if course.button then
            local button = self:reference(course.button)
            local cleared = game[course.saveKey] == true
            local unlocked = game[course.unlockKey] == true
            button:set_active(unlocked or cleared)
            button:set_text(cleared and course.title .. state.labels.clearedSuffix or course.title)
        end
    end
end

return {
    start = function(self, state)
        state.selected = state.initialCourse
        show_unlocked_courses(self, state)
        show_course(self, state, state.courses[state.selected])
    end,

    message = function(self, state, name)
        if name == "return_to_title" then
            game.returningToTitle = true
            self:load_scene("title")
            return
        end
        if name == "open_particle_test" then
            self:load_scene("particle_test")
            return
        end
        if name == "open_blast_bridge" then
            self:load_scene("blast_bridge")
            return
        end
        if name == "open_canal_towers" then
            self:load_scene("canal_towers")
            return
        end
        if name == "open_haunted_manor" then
            self:load_scene("haunted_manor")
            return
        end
        local play = name:sub(1, 5) == "play_" and name:sub(6)
        local chosen = state.courses[play]
        if chosen and chosen.saveKey then
            self:load_scene(play)
            return
        end
        local course = state.courses[name]
        if course and state.selected ~= name then
            state.selected = name
            show_course(self, state, course)
        end
    end
}
