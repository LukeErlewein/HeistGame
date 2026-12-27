from level import *
import club_shell, club_dress, club_out

m = Map("Shell")
m.skin = SKINS["club"]
club_shell.build(m)
club_dress.furnish(m)
m.s.save("levels/club/shell.tscn")
m.check()
o = Map("Outside")
club_out.outside(o)
o.walls = m.walls
o.s.save("levels/club/outside.tscn")
o.check()
import club_play
club_play.play(m.tops).s.save("levels/club/club.tscn")
