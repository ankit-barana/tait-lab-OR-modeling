#!/bin/bash 
#interpret using bash interpreter at given directory

set -euo pipefail # same as set -e but detects errors within a pipeline 
shopt -s nullglob # prevents a crash if no files found

# load homebrew into current shell
if [[ -x "/opt/homebrew/bin/brew" ]]; then
  eval "$(/opt/homebrew/bin/brew shellenv)"
elif [[ -x "/usr/local/bin/brew" ]]; then
  eval "$(/usr/local/bin/brew shellenv)"
fi

# install or update meeko 
python3.11 -m pip install --upgrade --quiet --break-system-packages meeko 

# make directories to store the protonated structures and pdbqt files
mkdir -p receptors/{pdbqts,pdbs} # option p creates directory if it does not exist
mkdir -p ligands/{pdbqts,protonated_sdfs}

# iterate over ligands sdf files to convert them into sdfs with hydrogens and then converts them to pdbqts
for ligand in ligands/sdfs/*.sdf; do
    ligand_name=$(basename "$ligand" .sdf)
    echo "🚚... converting $ligand_name into pdbqt"

    obabel "$ligand" -O "ligands/protonated_sdfs/${ligand_name}_H.sdf" -p 7.4 --gen3d

    mk_prepare_ligand.py \
        -i "ligands/protonated_sdfs/${ligand_name}_H.sdf" \
        -o "ligands/pdbqts/${ligand_name}.pdbqt" \
        2>&1 | tee "ligands/pdbqts/${ligand_name}_pdbqt_conversion.log" # saves errors and std output
done

# iterate over receptor cif files to convert them into pdbs with hydrogens and then converts them to pdbqts
for receptor in receptors/cifs/*.cif; do
    receptor_name=$(basename "$receptor" .cif)
    echo "🚚... converting $receptor_name into pdbqt"

    obabel "$receptor" -O "receptors/pdbs/${receptor_name}_H.pdb" -p 7.4 --errorlevel 0

    # -p specifies pdbqt conversion, also appends .pdbqt; -j keeps the json file
    mk_prepare_receptor.py \
        -i "receptors/pdbs/${receptor_name}_H.pdb" \
        -o "receptors/pdbqts/${receptor_name}" \
        -p \
        -j \
        2>&1 | tee "receptors/pdbqts/${receptor_name}_pdbqt_conversion.log" # saves errors and std output
done

echo "🚀 Finished! PDBQT files are in ligands/pdbqts and receptors/pdbqts"