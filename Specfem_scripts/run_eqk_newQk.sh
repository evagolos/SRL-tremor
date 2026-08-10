#!/bin/bash

# This script runs all simulations for true earthquakes.

CONTAINER_ID="2cb99ccd9274" # Replace with your own instance
WORKDIR="/opt/specfem3d/EXAMPLES/applications/meshfem3D_examples/simple_model_CIB_outline"
CMTSOLUTION_PATH="$WORKDIR/DATA/CMTSOLUTION"
MESH_PAR_PATH="$WORKDIR/DATA/meshfem3D_files/Mesh_Par_file"
OUTPUT_BASE="./specfem_outputs"

# The goal here: recreate synth seismograms.
Q_VALUES=(10 50 100)
Q_VALUE_Kappa=(437 874 2620)
EXPONENT_OFFSETS=(0)

 
# Uncomment to replace base moment tensor values if needed
BASE_MRR="-1.22e24"
BASE_MTT="-3.09e24"
BASE_MPP="1.87e24"
BASE_MRT="-3.98e23"
BASE_MRP="1.56e24"
BASE_MTP="-2.94e23"

mkdir -p "$OUTPUT_BASE"

RUN_INDEX=1
kQ=-1 # Start at -1 to get incrementing to work properly.
  for Q in "${Q_VALUES[@]}"; do
    ((kQ++))
  # OFFSET can also be looped through if you want to scale moment tensor components.
  for OFFSET in "${EXPONENT_OFFSETS[@]}"; do

    echo "=== Run $RUN_INDEX: Q = $Q, Exponent Offset = +$OFFSET ==="
    echo "$CONTAINER_ID"
    echo "$CMTSOLUTION_PATH"

    Q_k=${Q_VALUE_Kappa[$kQ]}
    echo ${Q_k}

    # Scale each base moment tensor value by 10^OFFSET
    MRR=$(awk -v base="$BASE_MRR" -v e="$OFFSET" 'BEGIN { printf "%.1e", base * (10^e) }')
    MTT=$(awk -v base="$BASE_MTT" -v e="$OFFSET" 'BEGIN { printf "%.2e", base * (10^e) }')
    MPP=$(awk -v base="$BASE_MPP" -v e="$OFFSET" 'BEGIN { printf "%.2e", base * (10^e) }')
    MRT=$(awk -v base="$BASE_MRT" -v e="$OFFSET" 'BEGIN { printf "%.1e", base * (10^e) }')
    MRP=$(awk -v base="$BASE_MRP" -v e="$OFFSET" 'BEGIN { printf "%.1e", base * (10^e) }')
    MTP=$(awk -v base="$BASE_MTP" -v e="$OFFSET" 'BEGIN { printf "%.1e", base * (10^e) }')


# Uncomment this block to update moment tensor. Alternatively, update CMTSOLUTION within docker.
    ## Step 1: Update CMTSOLUTION ###
    #echo "→ Updating CMTSOLUTION..."
    #echo "MRR =${MRR}"
    #docker exec "${CONTAINER_ID}" bash -c "
    #    awk '
    #        /^Mrr:/ { \$2 = \"$MRR\" }
    #        /^Mtt:/ { \$2 = \"$MTT\" }
    #        /^Mpp:/ { \$2 = \"$MPP\" }
    #        /^Mrt:/ { \$2 = \"$MRT\" }
    #        /^Mrp:/ { \$2 = \"$MRP\" }
    #        /^Mtp:/ { \$2 = \"$MTP\" }
    #        { print }
    #    ' $CMTSOLUTION_PATH > $CMTSOLUTION_PATH.tmp &&
    #    mv $CMTSOLUTION_PATH.tmp $CMTSOLUTION_PATH
  #  "


    ### Step 2: Update Mesh_Par_file for material 10 ###
    echo "→ Updating Mesh_Par_file..."
    docker exec "$CONTAINER_ID" bash -c "
        awk -v qval=\"$Q\" -v qval2=\"$Q_k\" '{
            if (\$1 == \"10\") {
                    \$5 = qval2; 
                    \$6 = qval;
                }
            print;
        }' $MESH_PAR_PATH > $MESH_PAR_PATH.tmp &&
        mv $MESH_PAR_PATH.tmp $MESH_PAR_PATH
    "

    ### Step 3: Run SPECFEM3D ###
    echo "→ Running simulation..."
    docker exec "$CONTAINER_ID" bash -c "cd $WORKDIR && ./run_this_example.sh"

    ### Step 4: Copy output to host ###
    RUN_ID=$(printf "run_Case1c_CIB_%02d_Q%s_E%d" "$RUN_INDEX" "$Q" "$OFFSET")
    OUTPUT_DIR="$OUTPUT_BASE/$RUN_ID"
    echo "→ Copying output to host as $RUN_ID..."
    mkdir -p "$OUTPUT_DIR"
    docker cp "$CONTAINER_ID:$WORKDIR/OUTPUT_FILES/." "$OUTPUT_DIR"


    ### Step 5: Clean container's OUTPUT_FILES ###
    docker exec "$CONTAINER_ID" bash -c "rm -rf $WORKDIR/OUTPUT_FILES"

    echo "✅ Completed Run $RUN_INDEX: $RUN_ID"
    ((RUN_INDEX++))

  done

done


