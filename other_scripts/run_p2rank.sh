#!/bin/bash 
#interpret using bash interpreter at given directory

set -e #exit on error

# 1. Run p2rank on alphafold models

# p2rank does not work with java27 which is what i had. if so install java21 and set it up current terminal session
# brew install --cask temurin@21
# export JAVA_HOME=$(/usr/libexec/java_home -v 21) 
# export PATH="$JAVA_HOME/bin:$PATH"
# echo "Using $(java -version 2>&1)"

chmod +x p2rank/prank # grants execute permission 

# ask for the directory with alphafold output, -r reads backslashes as characters, -p provides the input prompt
read -r -p "alphafold output directory: " alphafold_output

if [[ ! -d "$alphafold_output" ]]; then # -d checks if it is a directory, ! reverses it to see if it is not
    echo "Directory "$alphafold_output" not found"
    exit 1 # non zero indicates failure
fi

mkdir -p p2rank_results # option p creates directory if it does not exist

for f in "$alphafold_output"/*0.cif; do
    name=$(basename "$f" .cif)
    echo "Running P2Rank on $name"

    ./p2rank/prank predict \
        -f "$f" \
        -c alphafold \
        -o "p2rank_results/$name"
        # file, configuration, and output directory

done

echo "check p2rank_results for output"
