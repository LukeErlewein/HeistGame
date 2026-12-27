import sys
from kit import *
import ozmo_shell, ozmo_dress, ozmo_out, ozmo_play

m = Map("Shell")
m.skin = SKINS["ozmo"]
ozmo_shell.build(m)
ozmo_dress.furnish(m)
m.s.save("levels/pawn_shop/shell.tscn")
m.check()
o = Map("Outside")
ozmo_out.outside(o)
o.walls = m.walls
o.s.save("levels/pawn_shop/outside.tscn")
o.check()
p = ozmo_play.play(m.tops)
p.s.save("levels/pawn_shop/pawn_shop.tscn")
