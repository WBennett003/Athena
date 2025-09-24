#!/bin/bash

# =============================
# Usage: ./submit_jobs.sh <input_dir> <output_dir>
# =============================

if [ "$#" -ne 2 ]; then
    echo "Usage: $0 <input_dir> <output_dir>"
    exit 1
fi

INPUT_DIR=$1
OUTPUT_DIR=$2
mkdir -p "$OUTPUT_DIR"

FILES=($(ls "$INPUT_DIR"))
NUM_FILES=${#FILES[@]}
BATCH_SIZE=4

# Split files into batches of 4
BATCH_INDEX=0
for ((i=0; i<NUM_FILES; i+=BATCH_SIZE)); do
    BATCH_DIR="${OUTPUT_DIR}/job_${BATCH_INDEX}"
    mkdir -p "$BATCH_DIR"

    # Copy 4 files into this batch folder
    for j in {0..3}; do
        FILE_INDEX=$((i+j))
        if [ $FILE_INDEX -lt $NUM_FILES ]; then
            cp "${INPUT_DIR}/${FILES[$FILE_INDEX]}" "$BATCH_DIR/"
        fi
    done

    # Submit one job per batch
    sbatch single_node_batch_gromacs.sh $BATCH_DIR $OUTPUT_DIR

    BATCH_INDEX=$((BATCH_INDEX+1))
done