--!nonstrict
-- Noctalia bar widget entry. The UI module owns provider selection and dispatch.

local bar = require("./ui/bar.luau")

function update()
  bar.render()
end

function onClick()
  noctalia.togglePanel("l1ang70/ai-usage:panel", bar.selected())
end

bar.start()
