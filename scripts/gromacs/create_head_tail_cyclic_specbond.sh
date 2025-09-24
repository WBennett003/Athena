#!/bin/bash
# Usage: ./cyclize_peptide.sh peptide.pdb output_name

PDBFILE="$1"
OUTNAME="$2"
CHAIN="B"            # default chain to cyclize
CUTOFF=1.5           # Å cutoff for peptide bond

# 1. Extract only chains A and B (keep them together)
grep "^ATOM" "$PDBFILE" | awk '$5=="A" || $5=="B"' > chain_atoms.pdb

# 2. Identify N-terminal and C-terminal residues (only from B chain)
NTER_RES=$(awk -v chain="$CHAIN" '($5==chain){print $4; exit}' chain_atoms.pdb)
CTER_RES=$(awk -v chain="$CHAIN" '($5==chain){res=$4} END{print res}' chain_atoms.pdb)

# 3. Mask C-terminal OXT (rename to OT) but keep all other atoms
awk -v nres="$NTER_RES" -v cres="$CTER_RES" -v chain="$CHAIN" '
  /^ATOM/ {
    # Keep all chain A atoms unchanged
    if ($5=="A") {print; next}
    # Mask C-terminal OXT in chain B
    if ($5==chain && $4==cres && $3=="OXT") {$3="OT"}
    print
  }
' chain_atoms.pdb > "cleaned.pdb"

# 4. Get N-terminal N coordinates (chain B only)
read N_X N_Y N_Z <<< $(awk -v res="$NTER_RES" -v chain="$CHAIN" \
  '($5==chain && $4==res && $3=="N"){print $7,$8,$9}' cleaned.pdb)

# 5. Get C-terminal C coordinates (chain B only)
read C_X C_Y C_Z <<< $(awk -v res="$CTER_RES" -v chain="$CHAIN" \
  '($5==chain && $4==res && $3=="C"){print $7,$8,$9}' cleaned.pdb)

# 6. Calculate distance and convert to nm
DIST=$(awk -v nx="$N_X" -v ny="$N_Y" -v nz="$N_Z" \
           -v cx="$C_X" -v cy="$C_Y" -v cz="$C_Z" \
           'BEGIN {
              dx = nx - cx
              dy = ny - cy
              dz = nz - cz
              printf "%.4f", sqrt(dx*dx + dy*dy + dz*dz)
           }')
DIST_NM=$(awk "BEGIN {printf \"%.4f\", $DIST/10}")

# 7. Create specbond.dat
echo "# Head-to-tail cyclization bond" > specbond.dat
printf "%-6s N     %-6s C     %5.3f  %-8s %-6s %-6s\n" \
    "$NTER_RES" "$CTER_RES" "$DIST_NM" "NC_CYCL" "$NTER_RES" "$CTER_RES" >> specbond.dat
