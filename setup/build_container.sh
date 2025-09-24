#!/bin/bash
#SBATCH --job-name=container_build
#SBATCH --output=log/%j.log
#SBATCH --gpus=1
#SBATCH --time=23:00:00         # Hours:Mins:Secs
singularity build $1 $2