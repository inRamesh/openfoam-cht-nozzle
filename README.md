# Cooled nozzle in OpenFOAM 14: hot gas, steel and coolant solved together

By Ramesh M, CFD engineer. [rameshmg.com](https://rameshmg.com) | [LinkedIn](https://linkedin.com/in/inramesh) | DOI: [10.5281/zenodo.25780581](https://doi.org/10.5281/zenodo.25780581)

Hot air speeds up to supersonic through a nozzle, heats a steel wall, and water or kerosene in small channels carries the heat away. All three are solved in one steady calculation (`foamMultiRun`), and the wall temperature is a result, not an input.

The hot gas side, the steel wall and a heated kerosene tube are each compared with published measurements. The water channels and the complete cooled nozzle are not: those results are predictions, and nobody has tested them.

![Cutaway of the nozzle: air speeding up inside, kerosene flowing back through the open channels, and slices of the wall with water and with kerosene](results/0-overview.gif)

*Cases 3 and 4. Steady result: the arrows follow the computed velocity, slowed down, the air much more than the coolant. Half of one channel is simulated; the full ring is that result repeated by symmetry.*

## Operating conditions

| What | Value |
|---|---|
| Hot air before the nozzle | 10.4 bar and 824 K (cases 1, 3 and 4), 5.2 bar and 843 K (cases 1 and 2), 13.9 bar and 837 K (case 1) |
| Throat | 45.8 mm diameter, Reynolds number about 2.0 million at 10.4 bar (from the calculated mass flow, the throat diameter and the air viscosity at the throat) |
| Coolant, cases 3 and 4 | Water or kerosene, 6 m/s and 300 K at the inlet, 40 channels, against the air flow |

## The five cases

Ordinary OpenFOAM case folders. Gmsh makes the mesh, `./Allrun` does the rest.

| Case | What it is | Compared with | Average error |
|---|---|---|---|
| `1-hot-gas` | Hot air only, measured wall temperature given | JPL nozzle, heat flux at 10.4 / 13.9 / 5.2 bar | 12 / 11 / 20 % |
| `2-jpl-steel-wall` | Hot air and JPL's own steel wall | JPL nozzle at 5.2 bar | wall temperature 2.6 %, heat flux 15 % |
| `3-water-cooled` | Hot air, steel, water channels, 3D | nothing | unknown |
| `4-kerosene-cooled` | The same with kerosene | nothing | unknown |
| `5-kerosene-tube` | Electrically heated kerosene tube | wall temperature at 300 / 400 kW/m² | 2.9 / 4.2 % |

Average error is the mean absolute percentage error over the measured points. Temperatures are in kelvin, which makes their percentages look small, so do not compare them with the heat flux percentages.

## Run it

You need OpenFOAM 14 (openfoam.org), Gmsh, and Python 3 with NumPy and Matplotlib for the plots only. Tested on Ubuntu 24.04 in WSL 2.

```bash
sudo apt install gmsh python3-numpy python3-matplotlib
. /opt/openfoam14/etc/bashrc            # load OpenFOAM, in every new terminal
cd cases/1-hot-gas
./Allrun
python3 ../../plot/compare.py .        # prints the errors, writes compare.png
```

| Case | Cells | Time on a laptop, 8 cores unless noted |
|---|---|---|
| 1 | 48,400 | about 2.5 minutes |
| 2 | 57,184 | about 2.5 minutes |
| 3 and 4 | 1,085,952 | about 45 minutes on 16 cores |
| 5 | 21,000 | about 1.5 minutes on 4 cores |

- `TEST=262 ./Allrun` (5.2 bar) or `TEST=273 ./Allrun` (13.9 bar) in case 1. `Q=4e5 ./Allrun` for the second heat flux in case 5. Run `./Allclean` first.
- "cannot open /bin/tools/RunFunctions" means OpenFOAM is not loaded in that terminal.
- If a run stops partway, run `./Allclean` before starting again.
- `REFINE=0.75 ./Allrun` gives the coarser mesh in cases 3 and 4.
- Number of cores: `system/decomposeParDict`. For the 3D cases change both numbers there.
- The first start compiles a little code for the fluid properties, so a C++ compiler is needed and the first minute is slow.
- Open the mesh with `gmsh gas2d.geo` or `gmsh cht3d.geo`. The numbers you may want to change are at the top.

## Results

The calculated curves are in [results/data](results/data) as CSV files, the measurements in [data](data).

### Hot gas side

![Heat flux at three pressures](results/1-heat-flux.png)

| Step | 10.4 bar | 13.9 bar | 5.2 bar |
|---|---|---|---|
| 1. k-omega SST, usual inlet setting (eddy viscosity ratio 10) | 27 % | 32 % | 28 % |
| 2. Inlet turbulence with a realistic eddy size | 21 % | 25 % | 26 % |
| 3. BSL k-omega instead of SST | **12 %** | **11 %** | **20 %** |

BSL is Menter's baseline model: SST without the shear stress limiter and with one other constant changed. It is set through OpenFOAM's `kOmegaSST`, so small differences from the 1994 paper remain, such as a cap on turbulence production. Both are published models and no constant was fitted here. The 10.4 bar test was used to choose; the other two use the same settings.

To go back a step, delete the `kOmegaSSTCoeffs` line in `constant/momentumTransport` (step 2), and also fix omega at the inlet to 7.8e4 1/s for the 10.4 bar test (step 1).

k-epsilon with wall functions was tried too: 28 % at 10.4 bar.

Mesh check at 10.4 bar, final settings:

| Cells | Average error | Heat flux at the throat |
|---|---|---|
| 21,462 | 11.9 % | 532 kW/m² |
| 48,400 (used here) | 12.2 % | 542 kW/m² |
| 108,735 | 12.5 % | 551 kW/m² |

The mesh used here is within 2 % of the finest one all along the nozzle. That is small next to the 12 % error, but the heat flux still rises by nearly 2 % with each finer mesh, so it is not fully independent of the mesh. To repeat it, change `Refine` at the top of `nozzle.geo` to 0.667 or 1.5.

**What is still wrong:** the first part of the cone is too hot, by up to 38 % at 10.4 bar and 81 % at 5.2 bar. At 13.9 bar the peak before the throat is 21 % too low.

### Wall temperature, where it can be checked

![Wall temperatures](results/2-wall-temperature.png)

- **JPL's steel wall (left).** The outside is held at the temperature JPL measured, so the inside cannot drift far. Wall temperature is an easier target than heat flux, so read the 2.6 % together with the 15 %.
- **Kerosene tube (right).** Calculated walls are 15 to 24 K too cold, about 14 % of the difference between wall and fuel at the lower heat flux. The miss is largest near the start of heating. SST gives the same within 1 K.

### Water against kerosene

Same nozzle, same hot air, same 6 m/s at the coolant inlet. Kerosene is lighter, so less mass flows. Pumping power was not compared.

![Water and kerosene cooling side by side](results/3-water-kerosene.png)

| | Water | Kerosene |
|---|---|---|
| Heat taken out, whole nozzle (kerosene 13 % less) | 18.9 kW | 16.4 kW |
| Coolant flow, whole nozzle | 2.47 kg/s | 1.97 kg/s |
| Hottest wall, air side | 394 K | 434 K |
| Hottest wall, coolant side | 334 K | 387 K |
| Air side wall and heat on a mesh with 42 % of the cells | 394 K, 18.7 kW | 434 K, 16.3 kW |

The tube suggests that the kerosene side cools a little too well, so the real wall would probably be somewhat hotter.

## Limits

- The channels, the 1 mm liner and the coolant speed are generic choices, not from any engine. The coolant flow is large for the heat load, so the kerosene as a whole warms by only about 4 K. A real engine has far less fuel per unit of heat.
- The gas is hot air at 824 to 843 K. No combustion, radiation, boiling or fuel deposits.
- Inlet turbulence (5 %, eddies of 7 % of the pipe diameter) is assumed. JPL measured the incoming boundary layer; at 10.4 bar the calculated one is about 35 % thicker.
- JPL gives its largest error as 8 % at the throat at high pressure and 21 % near the inlet at low pressure.
- Case 2: four of the ten outer wall temperatures are estimates, because no isotherm in the report reaches the surface there. With 27 instead of 33.9 W/m K for the steel, the wall temperature error is 4.7 %.
- Case 5: the fuel in the experiment was RP-3 at 50 bar, the properties here are RP-1 near 10 bar. The measured points were read from a plot. The source gives 3 g/s for these runs; a related paper uses 4 g/s for others.
- Kerosene viscosity is measured only up to about 400 K and extrapolated above. In case 4 the fuel stays below that; in case 5 the wall does not.
- `checkMesh` fails one check, high aspect ratio, in the gas (all nozzle cases) and in the kerosene tube. Everything else passes. The largest values are 17,331 for the 2D gas, 2,325 for the tube and 134,886 for the 3D gas. In 2D these are the thin cells at the wall. In 3D about a third are away from the wall, and the worst are near the centreline at the inlet, where the thin slices needed at the channel edge get squeezed together.
- In the 3D cases a small core around the centreline leaves at about Mach 2.7, where the 2D case gives 2.5. The rest of the exit agrees. The squeezed cells may be the cause; this was not studied.
- Two meshes show how sensitive the 3D result is to the mesh. They do not prove that it is independent of it.
- The density term in the pressure equation is first order. Sharper schemes did not settle.

[docs/settings.md](docs/settings.md) explains the settings.

## Cite

Ramesh M (2026). *Cooled nozzle in OpenFOAM 14: hot gas, steel and coolant solved together*. Zenodo. https://doi.org/10.5281/zenodo.25780581

This DOI always leads to the newest version. Version 1.0 is [10.5281/zenodo.25780582](https://doi.org/10.5281/zenodo.25780582).

## Sources

- Nozzle: Back, Massier and Gier, *Convective Heat Transfer in a Convergent-Divergent Nozzle*, JPL Technical Report 32-415 (1965), [NTRS 19650010083](https://ntrs.nasa.gov/citations/19650010083). Tests 262, 268 and 273.
- Steel: Robinson and Watson, NBS Report 5788 (1958), type 502 steel, specimen supplied by JPL.
- Kerosene: [NISTIR 6646](https://nvlpubs.nist.gov/nistpubs/Legacy/IR/nistir6646.pdf) (density, conductivity, viscosity) and [NASA CR-168277](https://ntrs.nasa.gov/citations/19840004157), Table IV (heat capacity).
- Tube: experiment by C. B. Zhang, as reported by Cheng, Tao, Zhu and Wu, *Applied Thermal Engineering* 134 (2018), Fig. 8.
- BSL model: Menter, *AIAA Journal* 32 (1994). Others also found it better than SST on this nozzle: [arXiv 2411.19792](https://arxiv.org/abs/2411.19792).
- Method: solving hot gas, wall and coolant together is established for rocket cooling. Examples: Negishi, Daimon, Kawashima and Yamanishi, AIAA 2013-3997 (2013), [doi:10.2514/6.2013-3997](https://doi.org/10.2514/6.2013-3997), a 3D model of the LE-5B thrust chamber with combustion; and Haeri, Farshi Fasih and Rafee, *Journal of Heat and Mass Transfer Research* 13 (2026), [doi:10.22075/JHMTR.2026.40123.1914](https://doi.org/10.22075/JHMTR.2026.40123.1914), a 2D axisymmetric model. No files or data from either are used here.

The reports are linked, not copied. Code: MIT licence. OpenFOAM is a trademark of OpenCFD Ltd. This project is not affiliated with OpenCFD, the OpenFOAM Foundation, NASA or JPL.
