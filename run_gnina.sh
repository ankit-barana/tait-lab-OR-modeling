#!/bin/bash 
#interpret using bash interpreter at given directory

chmod +x "$0" # add execute permission

set -euo pipefail #exit on error
shopt -s nullglob # expeands unmatched globs (*, ?, etc) to nothing intesad of a literal string if nothing is found. 

cd "$(dirname "$0")"
# bash other_scripts/convert2pdbqt.sh

# define path to the receptors and ligands
receptors=(receptors/pdbs/*.pdb)
ligands=(ligands/protonated_sdfs/*.sdf)

if [[ ${#receptors[@]} -eq 0 ]]; then echo "Error: No receptors found in receptors/pdbs/"; exit 1; fi
if [[ ${#ligands[@]} -eq 0 ]]; then echo "Error: No ligands found in ligands/protonated_sdfs/"; exit 1; fi

# dock all ligands 
for receptor in "${receptors[@]}"; do
  receptor_name=$(basename "$receptor" _H.pdb)
  mkdir -p results/$receptor_name/${receptor_name}_gnina_output

  # check if the binding pocket file exits for the given ligand
  # =() converts csv text into an array, [[ exp ]] evaluates conditonals, $(cmd) runs the commands and provides the output only, ${#arr[@]} outputs the number (#) of elenebts within (@ - without it, it only looks at the number of elements at the first index
  pocket_files=("results/${receptor_name}/${receptor_name}_fpocket_output/or_only_pockets/"*vert.pqr)

  if [[ ${#pocket_files[@]} -eq 0 ]]; then
    echo "Error: No binding pocket found at results/${receptor_name}/${receptor_name}_fpocket_output/or_only_pockets/"
    exit 1
  fi
    
  pocket_file=$(ls "results/${receptor_name}/${receptor_name}_fpocket_output/or_only_pockets/"*vert.pqr | sort -V | head -n 1)


  for ligand in "${ligands[@]}"; do
    ligand_name=$(basename "$ligand" _H.sdf)

    echo "⛵ Docking $ligand_name into $receptor_name..."
    
    # binding pocket closest to the MhOR5 binding pocket centroid is the target, " " keeps the spaces if there are any in the path
    gnina \
      -r "$receptor" \
      -l "$ligand" \
      --autobox_ligand "$pocket_file" \
      --cpu 4 \
      -o "results/$receptor_name/${receptor_name}_gnina_output/${receptor_name}_${ligand_name}.sdf.gz" \
      --log "results/$receptor_name/${receptor_name}_gnina_output/${receptor_name}_${ligand_name}.log"
  done

done




