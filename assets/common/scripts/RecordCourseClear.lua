return {
    message = function(_, state, name)
        if name == "course_clear" then
            game[state.saveKey] = true
        end
    end
}
