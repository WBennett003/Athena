#### Gromacs_md.sh### 
base_dir=$PWD
INPUT=$base_dir/$1
OUTPUT=$base_dir/$2
MDP=$base_dir/mdp
script_path=$base_dir/create_head_tail_cyclic_specbond.sh

mkdir -p $OUTPUT
cd $OUTPUT

echo "container path : $base_dir"
echo "inputs $INPUT"
echo "outputs $OUTPUT"
echo "MDP : $MDP"

#Creating cyclic specbond
# bash $script_path $INPUT specbond.dat

#process file
. /usr/local/gromacs/bin/GMXRC
gmx check -f "$INPUT" 
gmx pdb2gmx -f "$INPUT" -o "$OUTPUT/processed.gro" -water spce -ignh -ter no -ff amber99sb-ildn

# perl ../cyclise_peptide.pl topol.top
# mv topol_cyc.top topol.top
 
# cd $OUTPUT
 
gmx editconf -f processed.gro -o processed_box.gro -c -d 1.0 -bt cubic
 
#solvate the box
gmx solvate -cp processed_box.gro -cs spc216.gro -o processed_solvated.gro -p topol.top
 
#Adding ions
gmx grompp -f "${MDP}/ions.mdp" -c processed_solvated.gro -p topol.top -o ions.tpr
yes 13 | gmx genion -s ions.tpr -o processed_ions.gro -p topol.top -pname NA -nname CL -neutral #when prompted gives 13
 
# #running a minimisation
gmx grompp -f "${MDP}/minim.mdp" -c processed_ions.gro -p topol.top -o em.tpr
gmx mdrun -v -deffnm em
 
#plot EM
yes 10 0 | gmx energy -f em.edr -o potential.xvg
 
#equilibrate the system
gmx grompp -f "${MDP}/nvt.mdp" -c em.gro -r em.gro -p topol.top -o nvt.tpr
gmx mdrun -deffnm nvt
#plot equilibration
yes 16 0 | gmx energy -f nvt.edr -o temperature.xvg
 
#run second equilibration
gmx grompp -f "${MDP}/npt.mdp" -c nvt.gro -r nvt.gro -t nvt.cpt -p topol.top -o npt.tpr
gmx mdrun -deffnm npt
 
yes 18 0 | gmx energy -f npt.edr -o pressure.xvg
yes 24 0 | gmx energy -f npt.edr -o density.xvg
 
#run MD
gmx grompp -f "${MDP}/md.mdp" -c npt.gro -t npt.cpt -p topol.top -o md_0_1.tpr
# ${SINGULARITY} gmx mdrun -deffnm md_0_1 -ntmpi 8 -ntomp 16 -nb gpu -pme gpu -npme 1 -update gpu -bonded gpu -nsteps 100000 -resetstep 90000 -noconfout -dlb no -nstlist 300 -pin on -v -gpu_id 0123
gmx mdrun -deffnm md_0_1 -nb gpu
 
#Analysis
echo -e "chain A\nchain A | chain B\nname 2 BothChains\nq" | gmx made_ndx -f "${INPUT}" -o index.ndx 
echo -e "1\n0" | gmx trjconv -s md_0_1.tpr -f md_0_1.xtc -o md_0_1_noPBC.xtc -pbc mol -center -n index.ndx -fit rot+trans
yes 4 | gmx rms -s md_0_1.tpr -f md_0_1_noPBC.xtc -o rmsd.xvg -tu ns
gmx rms -s em.tpr -f md_0_1_noPBC.xtc -o rmsd_xtal.xvg -tu ns

