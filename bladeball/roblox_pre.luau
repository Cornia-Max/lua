-- what this game has that the shared mock doesn't: its remotes, watched, so the
-- test can say that none of them is ever used
do
  local remotes, rs = NewInstance("Folder", "Remotes"), NewInstance("Folder", "RS")
  rs:Add(remotes)
  ButtonFires, RemoteUses = 0, 0
  local press = NewInstance("BindableEvent", "ParryButtonPress")
  rawset(press, "Fire", function() ButtonFires = ButtonFires + 1 end)
  remotes:Add(press)
  local real = game.GetService
  function game:GetService(n)
    if n == "ReplicatedStorage" then RemoteUses = RemoteUses + 1; return rs end
    return real(self, n)
  end
end
