// Gas + steel + coolant: half a cooling channel, with symmetry on both sides.
// The section in nozzle.geo is turned about the axis in two steps:
// first across the channel, then across the steel rib.
DefineConstant[
  nGas       = {80,      Name "Gas: cells from wall to axis"}
  growGas    = {1.111,   Name "Gas: each cell is this much thicker than the one before it"}
  sizeEnds   = {0.87e-3, Name "Cell length along the nozzle, at both ends"}
  sizeThroat = {0.33e-3, Name "Cell length along the nozzle, at the throat"}
  nPipe      = {50,      Name "Cells along the inlet pipe"}
  nChannels  = {40,      Name "Cooling channels around the nozzle"}
  share      = {0.55,    Name "Channel share of the pitch, the rest is steel rib"}
  nLiner     = {7,       Name "Cells through the liner"}
  nJacket    = {5,       Name "Cells through the jacket"}
  nHeight    = {22,      Name "Coolant: cells over half the channel height"}
  growHeight = {1.295,   Name "Coolant: growth away from the channel bottom and top"}
  nWidth     = {20,      Name "Coolant: cells across half the channel"}
  growWidth  = {1.312,   Name "Coolant: growth away from the rib"}
  nRib       = {8,       Name "Cells across half the rib"}
  growRib    = {1.15,    Name "Growth of the rib cells away from the coolant"}
];
Levels = 5;
Include "nozzle.geo";

Transfinite Curve{2100 + iCool:2100 + nS - 1} = Round(nLiner*Refine) + 1;
Transfinite Curve{2200 + iCool:2200 + nS - 1} = Round(nHeight*Refine) + 1 Using Progression growHeight^(1/Refine);
Transfinite Curve{2300 + iCool:2300 + nS - 1} = Round(nHeight*Refine) + 1 Using Progression growHeight^(-1/Refine);
Transfinite Curve{2400 + iCool:2400 + nS - 1} = Round(nJacket*Refine) + 1;

// cells around the axis, as lists for Layers{ }: how many, and where each one ends (0 to 1)
nW = Round(nWidth*Refine); gW = growWidth^(1/Refine);
nR = Round(nRib*Refine);   gR = growRib^(1/Refine);
one1[] = {}; end1[] = {}; one2[] = {}; end2[] = {};
For j In {1:nW}
  one1[] += 1; end1[] += (j == nW) ? 1 : 1 - (gW^(nW - j) - 1)/(gW^nW - 1);   // thin cells at the rib
EndFor
For j In {1:nR}
  one2[] += 1; end2[] += (j == nR) ? 1 : (gR^j - 1)/(gR^nR - 1);
EndFor
half = Pi/nChannels;               // half a channel pitch
turn[] = { share*half, (1 - share)*half };

inlet[] = {}; outlet[] = {}; approach[] = {}; jacketOuter[] = {}; steelEnds[] = {}; cin[] = {}; cout[] = {};
gas[] = {}; steel[] = {}; coolant[] = {};
symGas0[] = {}; symSteel0[] = {}; symCool0[] = {}; symGas1[] = {}; symSteel1[] = {};

For k In {0:Levels-1}
  first = (k < 1) ? 0 : iCool;
  For i In {first:nS-2}
    face = 3000 + 100*k + i;
    isCool = (k == 2 || k == 3);
    If (k == 0)
      symGas0[] += face;
    ElseIf (isCool)
      symCool0[] += face;
    Else
      symSteel0[] += face;
    EndIf
    For m In {0:1}                 // m = 0 across the channel, m = 1 across the rib
      If (m == 0)
        e[] = Extrude { {1, 0, 0}, {0, 0, 0}, turn[0] } { Surface{face}; Layers{ one1[], end1[] }; Recombine; };
      Else
        e[] = Extrude { {1, 0, 0}, {0, 0, 0}, turn[1] } { Surface{face}; Layers{ one2[], end2[] }; Recombine; };
      EndIf
      // e[0] = the turned section, e[1] = volume, e[2] = outer side, e[3] = exit side, e[#e[]-1] = inlet side
      face = e[0]; up = e[#e[]-1]; down = e[3];
      If (k == 0)
        gas[] += e[1];
        If (i == 0)
          inlet[] += up;
        EndIf
        If (i == nS-2)
          outlet[] += down;
        EndIf
        If (i < iCool)
          approach[] += e[2];
        EndIf
      ElseIf (isCool && m == 0)
        coolant[] += e[1];
        If (i == iCool)
          cout[] += up;            // the coolant leaves at x = 0
        EndIf
        If (i == nS-2)
          cin[] += down;           // and enters at the nozzle exit
        EndIf
      Else
        steel[] += e[1];
        If (i == iCool)
          steelEnds[] += up;
        EndIf
        If (i == nS-2)
          steelEnds[] += down;
        EndIf
        If (k == Levels-1)
          jacketOuter[] += e[2];
        EndIf
      EndIf
    EndFor
    If (k == 0)
      symGas1[] += face;
    Else
      symSteel1[] += face;
    EndIf
  EndFor
EndFor

// Names. The walls between two regions need none: splitMeshRegions finds them and makes them mappedWall.
Physical Surface("inlet")          = { inlet[] };
Physical Surface("outlet")         = { outlet[] };
Physical Surface("approach")       = { approach[] };
Physical Surface("coolantInlet")   = { cin[] };
Physical Surface("coolantOutlet")  = { cout[] };
Physical Surface("steelEnds")      = { steelEnds[] };
Physical Surface("jacket")         = { jacketOuter[] };
Physical Surface("symmetryGas0")     = { symGas0[] };
Physical Surface("symmetryGas1")     = { symGas1[] };
Physical Surface("symmetrySteel0")   = { symSteel0[] };
Physical Surface("symmetrySteel1")   = { symSteel1[] };
Physical Surface("symmetryCoolant")  = { symCool0[] };
Physical Volume("gas")     = { gas[] };
Physical Volume("steel")   = { steel[] };
Physical Volume("coolant") = { coolant[] };
