#!/bin/bash 
#interpret using bash interpreter at given directory

set -e #exit on error
shopt -s nullglob # prevets a crash if no files found

# add section to choose to run on all or provide path to single OR
# have the results be saved as results/{recepter_name}_fpocket_output/{the models and pockets folder should be here}
# the scrupt below only looks at pockets in chain A.

while true; do
    echo "Please select which ORs you want to run FPocket on: " 
    echo "1). Run All"
    echo "2). Run on a Single OR"
    echo "3). Quit"
    read -rp "Enter choice: " choice

    if [[ "$choice" == "1" ]]; then # run fpocket on all receptors
        files=(receptors/cifs/*.cif)
        break
    elif [[ "$choice" == "2" ]]; then # run fpocket on the single specified receptor
        read -rep "Enter path to the .cif file: " single_file
        if [[ ! -f "$single_file" ]]; then # throw error if file not found 
            echo "Error: File '$single_file' not found. Please try again."
            continue
        fi
        files=("$single_file")
        break
    elif [[ "$choice" == "3" ]]; then
        echo "Exiting..."
        exit 0
    else
        echo "Please make a valid selection"
    fi
done

# give error if no receptor found
if [[ ${#files[@]} -eq 0 ]]; then
    echo "Error: no receptor found in the given directory. Please check the receptors/cifs folder or the path you provided";
    exit 1;
fi

# run fpocket on the file(s); fpocket does not need protonation
for file in "${files[@]}"; do
    fpocket -f "$file"

    receptor_name=$(basename "$file" .cif)
    fpocket_output="${file%.cif}_out"
    target_directory="results/${receptor_name}/${receptor_name}_fpocket_output/"

    mkdir -p "results/${receptor_name}"
    rm -rf "$target_directory"
    mv "$fpocket_output" "$target_directory"

done

chain_label="A" # OR chain label for each model

# look for bindings pockets on chain A
for f in results/*/*fpocket_output/pockets/pocket*_atm.cif; do
    # find chain label (label_asym_id). eg, A, B, C, or D
    # check columns starting with "_atom_site." where the variable names are stored
    # if column name contains "label_asym_id" (as it does in "_atom_site.auth_asym_id"), save the column number
    column=$(awk '
        /^_atom_site\./ {
            n++;
            if ($1 ~ /label_asym_id/) {
                print n
                exit
            }
        } 
    ' "$f")
    
    # extract chain ids
    chains=$(awk -v c="$column" '
        /^(ATOM)/ {
            print $c
        }
    ' "$f" | sort -u | tr -d '\n')

    # extract number of alpha spheres
    alpha_spheres=$(awk -F':' '
        /Number of alpha spheres/ {
            gsub(/ /, "", $2)
            print $2
            exit
        }
    ' "$f")

    # extract volume #volume
    volume=$(awk -F':' '
        /Pocket volume \(Monte Carlo\)/ {
            gsub(/ /, "", $2)
            print $2
            exit
        }
    ' "$f")
    
    if [ "$chains" = "$chain_label" ] && awk -v alpha_spheres="$alpha_spheres" -v volume="$volume" 'BEGIN {exit !(alpha_spheres < 140 && volume < 800)}'; then
        output_directory="$(dirname "$(dirname "$f")")/or_only_pockets"
        mkdir -p "$output_directory"
        cp "$f" "${f%_atm.cif}_vert.pqr" "$output_directory/"
        echo "Saved $f into $output_directory"
    fi
done


