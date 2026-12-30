// Hot gas only: a 5 degree wedge, one cell thick.
Levels = 1;
Include "nozzle.geo";

wedge = 5*Pi/180;
gas[] = { 3000:3000 + nS - 2 };
Rotate { {1, 0, 0}, {0, 0, 0}, -wedge/2 } { Surface{gas[]}; }
wall[] = {}; pipe[] = {}; front[] = {}; vol[] = {};
For i In {0:nS-2}
  e[] = Extrude { {1, 0, 0}, {0, 0, 0}, wedge } { Surface{gas[i]}; Layers{1}; Recombine; };
  front[] += e[0]; vol[] += e[1];
  If (i < iCool)
    pipe[] += e[2];
  Else
    wall[] += e[2];
  EndIf
  If (i == 0)
    in = e[4];
  EndIf
  out = e[3];
EndFor

Physical Surface("inlet")    = { in };
Physical Surface("outlet")   = { out };
Physical Surface("approach") = { pipe[] };
Physical Surface("nozzle")   = { wall[] };
Physical Surface("back")     = { gas[] };
Physical Surface("front")    = { front[] };
Physical Volume("gas")       = { vol[] };
