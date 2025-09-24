#!/bin/bash
 
#SBATCH --job-name=md_analysis
#SBATCH --gpus=1
#SBATCH --time=3:00:00         # Hours:Mins:Secs
#SBATCH --output=log/%j.out
. /home/u5aq/wbennett.u5aq/.bashrc
conda init
conda activate
conda activate bioinfo
python analysis_md.py 