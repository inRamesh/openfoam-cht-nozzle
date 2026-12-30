# Settings, and why they are what they are

| Setting | Value | Why | Where |
|---|---|---|---|
| Solver | `foamRun` with module `fluid` (cases 1, 5), `foamMultiRun` with `fluid` and `solid` (cases 2 to 4) | Steady, pressure based. The regions are solved in turn and exchange heat at the shared walls | `system/controlDict` |
| Shared walls | `mappedWall` patches, `coupledTemperature` | Temperature and heat flux match on both sides. `splitMeshRegions` makes the patches | `0.orig/*/T` |
| Transonic option | on for the gas, off for liquids | The flow goes from about Mach 0.08 to 2.5 | `fvSolution` |
| Turbulence | BSL k-omega: `kOmegaSST` with `alphaK1 0.5` and `a1 1000` | The large `a1` in effect switches the shear stress limiter off. OpenFOAM's cap on turbulence production stays on. Without the two numbers it is the usual SST | `momentumTransport` |
| Near the wall | y+ about 1 or less, no wall function for heat | The thin layer that controls the heat is solved, not guessed | the `.geo` files |
| Turbulent Prandtl number | 0.85 | Standard value, not tuned | `thermophysicalTransport` |
| Viscous heating | `viscousHeating` | The `fluid` module leaves it out. Without it the heat flux after the throat is far too low | `constant/fvModels` |
| Gas inlet | total pressure and temperature of the test, 5 % turbulence, 8.9 mm eddies | Pressure and temperature are JPL's. The turbulence is assumed | `0.orig` |
| Gas outlet | zero gradient | Supersonic, so nothing travels back upstream | `0.orig` |
| Coolant inlet | 300 K, 6 m/s, at the nozzle exit | Flows against the gas. Faster than strictly needed, so that kerosene is clearly turbulent | `0.orig/coolant/U` |
| Coolant outlet | 10 bar | The inlet pressure is a result | `0.orig/coolant/p` |
| Outside of the steel | no heat loss (cases 3, 4), JPL's measured temperature (case 2) | | `0.orig/steel/T` |
| Start field | a table of ideal nozzle flow against position | Lets the run start by itself, without another solution | `0.orig/p`, `T`, `U` |
| Schemes | first order to start, then second order | The `.first` and `.second` files. `Allrun` switches between them | `system` |
| `div(phid,p)` | upwind in both stages | Sharper choices never settled | `fvSchemes` |

## When is a run finished?

- The heat into the wall changes by less than 0.5 % over the last 500 iterations. `plot/compare.py` prints this.
- In cases 3 and 4 the heat into the steel equals the heat into the coolant.

This is a check on the numerics. It does not mean the answer matches an experiment.
