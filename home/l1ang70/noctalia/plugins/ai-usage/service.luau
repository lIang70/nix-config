--!nonstrict
-- Noctalia service entry. The poller owns scheduling, state publication and the
-- provider refresh lifecycle.

local poller = require("./core/poller.luau")

function update()
  poller.update()
end

function onConfigChanged()
  poller.onConfigChanged()
end

function onIpc(event)
  poller.onIpc(event)
end

poller.start()
