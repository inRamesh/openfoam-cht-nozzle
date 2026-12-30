// JPL TR 32-415 nozzle: the section of the hot gas, the steel wall and one cooling channel.
// Used by gas2d.geo and cht3d.geo. All lengths in metres.
// Open it with "gmsh gas2d.geo" to see the shape. Change a number, press 0 to reload, 2 or 3 to mesh.

inch = 0.0254;

// ---- numbers you may want to change -------------------------------------------------
DefineConstant[
  Refine     = {1,      Name "Refine: 1 = normal, 1.5 = finer everywhere"}
  nGas       = {110,    Name "Gas: cells from wall to axis"}
  growGas    = {1.077,  Name "Gas: each cell is this much thicker than the one before it"}
  sizeEnds   = {0.60e-3, Name "Cell length along the nozzle, at both ends"}
  sizeThroat = {0.23e-3, Name "Cell length along the nozzle, at the throat"}
  nPipe      = {70,     Name "Cells along the inlet pipe"}
];

// ---- nozzle shape, from the report ---------------------------------------------------
Pipe     = 18*inch;                 // straight pipe in front of the nozzle
L        = 5.925*inch;              // nozzle length
rThroat  = 1.803/2*inch;
rPipe    = rThroat*Sqrt(7.75);      // inlet area is 7.75 throat areas
xThroat  = 0.603*L;
arcT     = 1.800*inch;              // radius of the throat arc
arcI     = 1.420*inch;              // radius of the inlet arc
angIn    = 30*Pi/180;               // converging half angle
angOut   = 15*Pi/180;               // diverging half angle

// ---- cooled wall, own generic choice ---------------------------------------------------
liner   = 1.0e-3;                   // steel between gas and coolant
channel = 3.0e-3;                   // channel height
jacket  = 1.5e-3;                   // steel outside the channel

// ---- points where the wall changes from line to arc ---------------------------------
xC = xThroat - arcT*Sin(angIn);     rC = rThroat + arcT*(1 - Cos(angIn));   // cone meets throat arc
rB = rPipe - arcI*(1 - Cos(angIn)); xB = xC - (rB - rC)/Tan(angIn);         // inlet arc meets cone
xA = xB - arcI*Sin(angIn);                                                  // pipe meets inlet arc
xD = xThroat + arcT*Sin(angOut);    rD = rThroat + arcT*(1 - Cos(angOut));  // throat arc meets exit cone
r0 = rPipe - arcI + Sqrt(arcI^2 - xA^2);                                    // wall radius at x = 0

//        pipe inlet  arc   x = 0  cone  arc   throat    cone  exit
x[] = {   -Pipe,      xA,   0,     xB,   xC,   xThroat,  xD,   L };
r[] = {   rPipe,      rPipe, r0,   rB,   rC,   rThroat,  rD,   rD + (L - xD)*Tan(angOut) };
nS = #x[];                          // number of stations
iCool = 2;                          // the cooled wall starts at station 2, x = 0

// cell length wanted at each station
s[] = { 0, sizeEnds, sizeEnds, sizeEnds, 1.5*sizeThroat, sizeThroat, 1.5*sizeThroat, sizeEnds };

// ---- points and curves -----------------------------------------------------------------
// Level 0 = axis, 1 = hot wall, 2 = bottom of channel, 3 = middle of channel, 4 = top of channel, 5 = outside.
// Numbers: point 100*level + station, axial curve 1000 + ..., radial curve 2000 + ..., surface 3000 + ...
off[] = { 0, 0, liner, liner + channel/2, liner + channel, liner + channel + jacket };

nSeg[] = {}; gSeg[] = {};        // cells and growth along each piece, kept for other files
For i In {0:nS-2}
  nSeg[] += 0; gSeg[] += 1;
EndFor
For k In {0:Levels}
  first = (k < 2) ? 0 : iCool;
  Point(9000 + k) = { xA,      rPipe - arcI + off[k], 0 };    // arc centres
  Point(9100 + k) = { xThroat, rThroat + arcT + off[k], 0 };
  For i In {first:nS-1}
    Point(100*k + i) = { x[i], (k == 0) ? 0 : r[i] + off[k], 0 };
  EndFor
  For i In {first:nS-2}
    c = 1000 + 100*k + i; a = 100*k + i; b = a + 1;
    If (k > 0 && (i == 1 || i == 2))
      Circle(c) = { a, 9000 + k, b };
    ElseIf (k > 0 && (i == 4 || i == 5))
      Circle(c) = { a, 9100 + k, b };
    Else
      Line(c) = { a, b };
    EndIf
    // cells along the curve: grow smoothly from size s[i] to size s[i+1]
    If (i == 0)                     // the pipe: small cells at the nozzle, long ones at the inlet
      Transfinite Curve{c} = Round(nPipe*Refine) + 1 Using Progression 1/1.055^(1/Refine);
    Else
      len = x[i+1] - x[i]; u = s[i]/Refine; v = s[i+1]/Refine;
      If (Fabs(u - v) < 1e-9)
        nSeg[i] = Ceil(len/u); gSeg[i] = 1;
        Transfinite Curve{c} = nSeg[i] + 1;
      Else
        g = (len - u)/(len - v);
        nSeg[i] = Round(Log(v/u)/Log(g)) + 1; gSeg[i] = g;
        Transfinite Curve{c} = nSeg[i] + 1 Using Progression g;
      EndIf
    EndIf
  EndFor
EndFor
For k In {0:Levels-1}
  first = (k < 1) ? 0 : iCool;
  For i In {first:nS-1}
    Line(2000 + 100*k + i) = { 100*k + i, 100*(k+1) + i };
  EndFor
  For i In {first:nS-2}
    Curve Loop(3000 + 100*k + i) = { 1000 + 100*(k+1) + i, -(2000 + 100*k + i + 1), -(1000 + 100*k + i), 2000 + 100*k + i };
    Plane Surface(3000 + 100*k + i) = { 3000 + 100*k + i };
    Transfinite Surface{3000 + 100*k + i};
    Recombine Surface{3000 + 100*k + i};
  EndFor
EndFor

// gas: thin cells at the wall, the same growth everywhere
Transfinite Curve{2000:2000 + nS - 1} = Round(nGas*Refine) + 1 Using Progression 1/growGas^(1/Refine);
Printf("First gas cell at the throat: %g micron", 1e6*rThroat*(growGas^(1/Refine) - 1)/(growGas^(Round(nGas*Refine)/Refine) - 1));

Mesh.MshFileVersion = 2.2;          // the version gmshToFoam reads
Mesh.Binary = 0;
