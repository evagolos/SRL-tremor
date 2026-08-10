SPECFEM3D README

This directory contains all necessary components for running forward seismic wave simulations using SPECFEM3D-Cartesian. The simulation is based on a user-defined source (CMTSOLUTION), station list, and mesh configuration. A batch script is also included to automate multiple simulation runs varying the source magnitude and attenuation.

https://hub.docker.com/r/eryckochoa/specfem3d
- For docker access issues, email e.ocho036@gmail.com. For other questions, email golos@wisc.edu

------------------------------------------------------------

Directory Structure

.
├── DATA/
│   ├── STATIONS               # Station list (Network, Location, Lat/Lon, Elevation, Burial)
│   ├── CMTSOLUTION            # Source time function and moment tensor information
│   ├── Par_file               # Main control file for simulation settings
│   └── meshfem3D_files/
│       └── Mesh_Par_file      # Mesh and material region definitions
│       └── interfaces_ak_scak # Shouldn't need to be modified unless you are changing the layer structure
├── run_specfem_batchv3.sh     # Batch script to automate runs inside Docker
└── SPECFEM3d_README.txt

------------------------------------------------------------

1. STATIONS File (DATA/STATIONS)

Each row defines one station used in the simulation with the format:

STATION NETWORK LAT LON ELEVATION BURIAL

Example:
CNP   AK   59.6572  -151.6515    0.0    0.0

- LAT, LON: Degrees
- ELEVATION: Surface elevation in meters
- BURIAL: Sensor depth below ground in meters

------------------------------------------------------------

2. Source Parameters (DATA/CMTSOLUTION)

This file defines the source time and moment tensor for the seismic event.

Example:
XXXX 2025  5  12 00 00 00.00   59.056886, -150.533479  30.0 -0.4 -0.4 Ochoa2025  <- Line for event info, not used to calculate anything
event name: tremorexample
time shift:        0.0000 <- Adjusts time of event, first event should be 0 (seconds)
half duration:     0.0000 <- If you know half duration of event change this, else ran like a point source (seconds)
latitude:        59.0568
longitude:     -150.5335
depth:          30.0000
Mrr: -6.3e+12             <- For this moment tensor example e_m=14 for all components  
Mtt: -2.38e+14	   
Mpp: 2.44e+14
Mrt: 1.2e+14
Mrp: 4.2e+13
Mtp: 8.2e+13

Edit this file to update:
- Source location and depth
- Moment tensor components
- Event name and timing
- Repeat this in the same file for multiple events, with different time shifts (example below)


....
Mrp: 4.2e+13
Mtp: 8.2e+13									   <- Notice that there is no line gap from here
XXXX 2025  5  12 00 00 01.00   59.056886, -150.533479  30.0 -0.4 -0.4 Ochoa2025    <- to here, you will get an error if you do
event name: tremorexample2
time shift:        1.0000
....



------------------------------------------------------------

3. Main Parameters (DATA/Par_file)

This file controls runtime settings. Common user-editable parameters include:

- ATTENUATION: true or false — enables/disables attenuation <- enabling attenuation takes ~twice as long to run
- NPROC: Number of MPI processes
- NSTEP: Number of time steps
- DT: Time step in seconds

Make sure NPROC matches your core count and is compatible with the mesh resolution (see next section).

------------------------------------------------------------

4. Mesh Settings (DATA/meshfem3D_files/Mesh_Par_file)

This file defines the 3D mesh and material regions. Key fields:

- NPROC_XI, NPROC_ETA: Number of MPI processes in the XI and ETA directions. These should multiply to NPROC in Par_file.
- Regions and properties: define material zones, including:
  - Velocity
  - Density
  - Quality factors Q_mu and Q_kappa
- Default: NEX_XI = 120 NEX_ETA = 96
  - NEX_XI and NEX_ETA must be divisible by 8 and by NPROC

Adjust region properties to test different physical scenarios (e.g., attenuation).
- I only changed Q_mu for the basin layer.

------------------------------------------------------------

5. Running the Simulation

If running manually, simply execute:

./run_this_example.sh <- found within specFEM3D in the examples folder

This script:
1. Meshing
2. Database setup
3. Forward simulation

All results will be stored in OUTPUT_FILES.

------------------------------------------------------------

6. Batch Script (run_specfem_batchv3.sh)

This script automates multiple simulations using Docker.

Key Features:
- Loops over Q values. Replaces Q_mu and Q_kappa in Material 10.
- Ability to modify CMTSOLUTION and Mesh_Par_file dynamically
- Runs simulation using Docker container
- Copies OUTPUT_FILES to uniquely named output folders on the host
- Cleans container output between runs

How to Use:
1. Update CONTAINER_ID with your Docker container ID.
2. Adjust WORKDIR if your SPECFEM path differs.
3. Modify BASE_MRR, BASE_MTT, etc., to change the base moment tensor.
4. Add/remove values in Q_VALUES and EXPONENT_OFFSETS to control experiment scope.

Run the script:
./run_specfem_batchv3.sh <- ran outside of Docker 

Each run is saved in:
specfem_outputs/run##_Q{value}_E+{offset}/

- NOTE: Output contains velocity/acceleration/displacement for each station (without instrument response of course)
- saved as .sema (accel) .semv (vel) .semd (disp)
- I read these using obspy.


7. Editing directly within the Docker. You can also make changes to files from the Docker container. 
- Once downloaded, to get Docker initiated, run: > docker start <container ID>
- To enter edit mode in Docker, run: > docker exec -it <container ID> /bin/bash

------------------------------------------------------------

Suggestions and Notes

- Use compatible core settings: The number of cores (NPROC) must match NPROC_XI * NPROC_ETA exactly.
- Attenuation values (Q_mu, Q_kappa) must be set >0 if ATTENUATION=true.
- For testing, you can reduce NSTEP and/or increase DT (within stability limits) to shorten run time.
- All modifications are done inside the Docker container — make sure your container is running and accessible.

------------------------------------------------------------



