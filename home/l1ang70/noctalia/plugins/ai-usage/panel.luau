--!nonstrict
-- Noctalia panel entry. The UI module owns the shell and provider cards.

local panelUi = require("./ui/panel.luau")

function closePanel()
  panelUi.closePanel()
end

function openSettings()
  panelUi.openSettings()
end

function refresh()
  panelUi.refresh()
end

function onOpen(context)
  panelUi.onOpen(context)
end

panelUi.start()
