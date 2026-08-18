local Signpost = require("mods.location_signposts.signpost")

return function(mod)
  mod.options:define(Signpost.OPTIONS)
  Signpost.install(mod)
end
