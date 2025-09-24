import os
import MDAnalysis as mda
from MDAnalysis.analysis import rms, align
import numpy as np

def AB_bonds(TOPOLOGY, TRAJECTORY, top_n_bonds, bond_length=3.5):
    
    u = mda.Universe(TOPOLOGY, TRAJECTORY)

    chainA = u.select_atoms("segid A or chainID A")
    chainB = u.select_atoms("segid B or chainID B")

    n_frames = len(u.trajectory)
    n_A = len(chainA)
    n_B = len(chainB)

    # Allocate array: (frames, atomsA, atomsB)
    distances = np.zeros((n_frames, n_A, n_B), dtype=np.float32)

    for frame_i, ts in enumerate(u.trajectory):
        # Coordinates for this frame
        coords_A = chainA.positions  # shape (n_A, 3)
        coords_B = chainB.positions  # shape (n_B, 3)

        # Compute pairwise distances (broadcasting)
        diff = coords_A[:, None, :] - coords_B[None, :, :]   # shape (n_A, n_B, 3)
        dists = np.linalg.norm(diff, axis=2)                 # shape (n_A, n_B)

        distances[frame_i] = dists
    
    #bond length occilations
    normed_distance = distances - np.mean(distances, axis=0)
    occilations = np.fft.fft(normed_distance, axis=0)
    mask = normed_distance < bond_length
    filtered = np.where(mask)

    return distances, occilations

def analyze_xtc(ref, xtc_path, target_length=410):
    # Unique prefix for output files
    print(f"Processing: {xtc_path}")

    # Load system
    u = mda.Universe(ref, xtc_path)

    # Selections
    chainA = u.select_atoms(f"resid 1:{target_length} and not resname SOL")
    chainB = u.select_atoms(f"resid {target_length}:{u.atoms.resids.max()} and not resname SOL and not resname CL")

    # Align all frames to chain A
    aligner = align.AlignTraj(u, u, select=f"resid 1:{target_length} and not resname SOL",
                              in_memory=True).run()

    rmsd = []
    first_pos = chainB.positions.copy()
    for i, ts in enumerate(u.trajectory):
        rmsd.append(rms.rmsd(first_pos, chainB.positions))

    rmsd = np.array(rmsd)

    # -------------------
    # RMSF of chain B
    # -------------------
    avg_pos = chainB.positions.copy()
    ref = chainB.positions.copy()

    rmsf = rms.RMSF(chainB).run().rmsf

    return rmsd

def get_rmsds(path='', prefix='', output='rmsd.csv', target_length=410):
    import glob 
    import pandas as pd

    dirs=glob.glob(path+'/'+prefix)
    data = {}
    for run in dirs:
        try:
            rmsd = analyze_xtc(f"{run}/md_0_1.gro",f"{run}/md_0_1.xtc", target_length)
            data[run] = {
                'rmsd' : rmsd.mean()
            }
        except:
            print(f'skipping {run}')    
            
    df = pd.DataFrame.from_dict(data)
    df.to_csv(output)


if __name__ == "__main__":
    get_rmsds('gC1qFcX_V1_pdbs_batch', '/gC1qFc*/', 'rmsd.csv', 410)