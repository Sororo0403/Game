local function emit(self, effect)
    for _, layer in ipairs(effect.layers) do
        self:reference(layer.emitter):emit_particles(layer.count)
    end
    self:reference("lastEffect"):set_text(effect.label)
end

return {
    message = function(self, state, name)
        if name == "back" then
            self:load_scene("select")
        elseif name == "clear" then
            for _, effect in pairs(state.effects) do
                for _, layer in ipairs(effect.layers) do
                    self:reference(layer.emitter):clear_particles()
                end
            end
            self:reference("lastEffect"):set_text("下のボタンからエフェクトを選ぶ")
        elseif state.effects[name] then
            emit(self, state.effects[name])
        end
    end,

    update = function(self, _, _, input)
        local cancel = input.actions.Cancel
        if cancel and cancel.pressed then
            self:load_scene("select")
        end
    end
}
