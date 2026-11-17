local courses = {
    ring = { preview = "ring", description = "体当たりで敵を押し出す。" },
    outlet = { preview = "outlet", description = "スタンプを集め、時計台へ。" },
    wind = { preview = "wind", description = "風に乗って、雲の上へ。" },
    canal = { preview = "outlet", description = "運河沿いの店を巡り、三つのスタンプを届ける。" },
    relay = { preview = "wind", description = "上昇風に乗り、ふたつの横風を渡る。" },
}

local function show_course(self, state, course)
    for _, key in ipairs({ "ring", "outlet", "wind" }) do
        local selected = key == course.preview
        local preview = self:reference(key)
        local x, _, z = preview:get_local_position()
        preview:set_local_position(x, state.standHeight + (selected and state.selectedLift or 0), z)
        self:reference("card_" .. key):set_image_color(1, selected and 0.92 or 1,
            selected and 0.73 or 1, 1)
    end
    self:reference("details"):set_text(course.description)
end

local function show_extra(self, key, unlocked, cleared, title)
    local button = self:reference("extra_" .. key)
    button:set_active(unlocked == true or cleared == true)
    button:set_text(cleared == true and title .. "　クリア" or title)
end

return {
    start = function(self, state)
        show_extra(self, "canal", game.courseClearOutlet, game.courseClearCanal, "運河の商店街")
        show_extra(self, "relay", game.courseClearWind, game.courseClearRelay, "ふたつの横風")
        state.selected = "ring"
        show_course(self, state, courses.ring)
    end,

    message = function(self, state, name)
        if name == "return_to_title" then
            game.returningToTitle = true
            self:load_scene("title")
            return
        end
        local course = courses[name]
        if course and state.selected ~= name then
            state.selected = name
            show_course(self, state, course)
        end
    end
}
