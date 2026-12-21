-- what this game has that the shared mock doesn't
do
  local remotes, rs = NewInstance("Folder", "Remotes"), NewInstance("Folder", "RS")
  rs:Add(remotes)
  ButtonFires = 0
  local press = NewInstance("BindableEvent", "ParryButtonPress")
  rawset(press, "Fire", function() ButtonFires = ButtonFires + 1 end)
  remotes:Add(press)
  local ok = NewInstance("RemoteEvent", "ParrySuccess")
  MockParrySuccess = Signal()
  rawset(ok, "OnClientEvent", MockParrySuccess)
  remotes:Add(ok)
  local real = game.GetService
  function game:GetService(n) if n == "ReplicatedStorage" then return rs end return real(self, n) end
end
