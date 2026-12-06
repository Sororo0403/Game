return {
    message = function(self, state, name)
        local text = state.messages[name]
        if text then
            self:set_text(text)
        end
    end
}
