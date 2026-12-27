import sys
from level import *
import bank_shell, bank_dress, bank_out, bank_play

m = Map("Shell")
m.skin = SKINS["bank"]
bank_shell.build(m)
bank_dress.furnish(m)
m.s.save("levels/bank/shell.tscn")
m.check()
o = Map("Outside")
bank_out.outside(o)
o.walls = m.walls
o.s.save("levels/bank/outside.tscn")
o.check()
bank_play.play(m.tops).s.save("levels/bank/bank.tscn")
