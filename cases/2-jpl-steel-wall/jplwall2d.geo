// Hot gas and JPL's own steel wall: a 5 degree wedge, one cell thick.
// The wall is 0.292 inch thick everywhere, measured square to the surface (JPL TR 32-415, Fig. 3 and 5).
DefineConstant[ nWall = {24, Name "Cells through the steel wall"} ];
Levels = 1;
Include "nozzle.geo";

t = 0.292*inch;
// direction square to the wall at each station, as an angle from the vertical
turnBy[] = { 0, 0, Asin(-xA/arcI), angIn, angIn, 0, -angOut, -angOut };
For i In {iCool:nS-1}
  Point(500 + i) = { x[i] + t*Sin(turnBy[i]), r[i] + t*Cos(turnBy[i]), 0 };
  Line(4000 + i) = { 100 + i, 500 + i };
  Transfinite Curve{4000 + i} = Round(nWall*Refine) + 1;
EndFor
For i In {iCool:nS-2}
  c = 5000 + i;
  If (i == 2)
    Circle(c) = { 500 + i, 9001, 501 + i };
  ElseIf (i == 4 || i == 5)
    Circle(c) = { 500 + i, 9101, 501 + i };
  Else
    Line(c) = { 500 + i, 501 + i };
  EndIf
  Transfinite Curve{c} = nSeg[i] + 1 Using Progression gSeg[i];
  Curve Loop(6000 + i) = { c, -(4001 + i), -(1100 + i), 4000 + i };
  Plane Surface(6000 + i) = { 6000 + i };
  Transfinite Surface{6000 + i};
  Recombine Surface{6000 + i};
EndFor

wedge = 5*Pi/180;
sec[] = { 3000:3000 + nS - 2, 6000 + iCool:6000 + nS - 2 };
Rotate { {1, 0, 0}, {0, 0, 0}, -wedge/2 } { Surface{sec[]}; }
pipe[] = {}; front[] = {}; frontS[] = {}; vol[] = {}; steel[] = {}; outer[] = {}; ends[] = {};
For i In {0:nS-2}
  e[] = Extrude { {1, 0, 0}, {0, 0, 0}, wedge } { Surface{3000 + i}; Layers{1}; Recombine; };
  front[] += e[0]; vol[] += e[1];
  If (i < iCool)
    pipe[] += e[2];
  EndIf
  If (i == 0)
    in = e[4];
  EndIf
  out = e[3];
EndFor
For i In {iCool:nS-2}
  e[] = Extrude { {1, 0, 0}, {0, 0, 0}, wedge } { Surface{6000 + i}; Layers{1}; Recombine; };
  frontS[] += e[0]; steel[] += e[1]; outer[] += e[2];
  If (i == iCool)
    ends[] += e[5];
  EndIf
  If (i == nS-2)
    ends[] += e[3];
  EndIf
EndFor

Physical Surface("inlet")      = { in };
Physical Surface("outlet")     = { out };
Physical Surface("approach")   = { pipe[] };
Physical Surface("waterSide")  = { outer[] };
Physical Surface("steelEnds")  = { ends[] };
Physical Surface("backGas")    = { 3000:3000 + nS - 2 };
Physical Surface("frontGas")   = { front[] };
Physical Surface("backSteel")  = { 6000 + iCool:6000 + nS - 2 };
Physical Surface("frontSteel") = { frontS[] };
Physical Volume("gas")         = { vol[] };
Physical Volume("steel")       = { steel[] };
