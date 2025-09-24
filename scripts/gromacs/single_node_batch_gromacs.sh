#!/bin/bash
 
#SBATCH --job-name=gromacs
#SBATCH --gpus=4
#SBATCH --time=3:00:00         # Hours:Mins:Secs
#SBATCH --output=log/%j.out

hostname
nvidia-smi --list-gpus
 
export GMX_ENABLE_DIRECT_GPU_COMM=1
 
WORKDIR=$PWD
input_dir=$1
output_dir=$2
mkdir -p $output_dir
gromacs_container_path="gromacs.sif"
GROMACS_TAG='2023.2'
SINGULARITY="singularity run -B $WORKDIR --nv $gromacs_container_path"
gromacs_script='gromacs_md_cyclic.sh'

gpu_ids=(0 1 2 3)   # available GPUs
max_jobs=4
i=0


for file in $input_dir/*.pdb; do
    gpu=${gpu_ids[$((i % max_jobs))]}
    filename=$(basename $file)
    output_path=$output_dir/${filename%%.*}

    echo "GPU $gpu running MD on $file to output path $output_path"

    CUDA_VISIBLE_DEVICES=$gpu && \
        $SINGULARITY bash $gromacs_script $file $output_path &

    ((i++))
    
    # If we already have max_jobs running, wait for one to finish
    while (( $(jobs -rp | wc -l) >= max_jobs )); do
        sleep 0.5
    done
done

wait

# collate all RMSD files into a single file to give


