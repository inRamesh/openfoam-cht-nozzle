// Heated kerosene tube: 90 mm unheated, 300 mm heated, 60 mm unheated. A 5 degree wedge, one cell thick.
DefineConstant[
  Refine = {1,     Name "Refine: 1 = normal"}
  nR     = {50,    Name "Cells from wall to axis"}
  growR  = {1.105, Name "Growth of the cells away from the wall"}
];
ro = 0.9e-3;                        // inside radius
x[] = { -0.090, 0, 0.300, 0.360 };  // inlet, start of heating, end of heating, outlet
n[] = { 60, 300, 60 };
For i In {0:3}
  Point(i) = { x[i], 0, 0 };  Point(10 + i) = { x[i], ro, 0 };
  Line(20 + i) = { 10 + i, i };                     // wall to axis
  Transfinite Curve{20 + i} = Round(nR*Refine) + 1 Using Progression growR^(1/Refine);
EndFor
For i In {0:2}
  Line(30 + i) = { i, i + 1 };  Line(40 + i) = { 10 + i, 11 + i };
  Transfinite Curve{30 + i, 40 + i} = Round(n[i]*Refine) + 1;
  Curve Loop(50 + i) = { 40 + i, 21 + i, -(30 + i), -(20 + i) };
  Plane Surface(50 + i) = { 50 + i };
  Transfinite Surface{50 + i};  Recombine Surface{50 + i};
EndFor
wedge = 5*Pi/180;
Rotate { {1, 0, 0}, {0, 0, 0}, -wedge/2 } { Surface{50:52}; }
front[] = {}; vol[] = {}; w[] = {};
For i In {0:2}
  e[] = Extrude { {1, 0, 0}, {0, 0, 0}, wedge } { Surface{50 + i}; Layers{1}; Recombine; };
  front[] += e[0]; vol[] += e[1]; w[] += e[2];
  If (i == 0)
    in = e[4];
  EndIf
  out = e[3];
EndFor
Physical Surface("inlet")    = { in };
Physical Surface("outlet")   = { out };
Physical Surface("heated")   = { w[1] };
Physical Surface("unheated") = { w[0], w[2] };
Physical Surface("back")     = { 50:52 };
Physical Surface("front")    = { front[] };
Physical Volume("kerosene")  = { vol[] };
Mesh.MshFileVersion = 2.2;
Mesh.Binary = 0;
