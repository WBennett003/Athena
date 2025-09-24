#Create containers
base_path=$PWD

#RfDiffusion
git clone https://github.com/RosettaCommons/RFdiffusion.git $base_path/tools/RFdiffusion


#Ligandmpnn
git clone https://github.com/dauparas/LigandMPNN.git $base_path/tools/LigandMPNN
bash $base_path/tools/LigandMPNN/get_model_params.sh "$base_path/tools/LigandMPNN/model_params"


#Mpnn_fr

#Fampnn

#PepMLM

#ColabDesign

#Affinity Protein-Protein Transformer

#PESTO

#Gromacs

#Utils_container Pyrosetta, Gemmi, Biopython, hmmer, etc
