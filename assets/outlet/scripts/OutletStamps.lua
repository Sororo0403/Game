return {
    message = function(self, state, name, data)
        if name == "rush_retry" then
            self:set_text(state.labels.retry)
        elseif name == "rush_cleared" and data and data.boss then
            self:set_text(state.labels.bossCleared)
        elseif name == "rush_cleared" then
            self:set_text(state.labels.rushCleared:format(state.collected or 0, state.total))
        elseif name == "stamp_collected" then
            state.collected = (state.collected or 0) + 1
            if state.collected == state.total then
                self:set_text(state.labels.complete:format(state.collected, state.total))
            else
                self:set_text(state.labels.progress:format(state.collected, state.total))
            end
        end
    end
}
