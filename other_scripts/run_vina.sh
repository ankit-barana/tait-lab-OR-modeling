#!/bin/bash 
#interpret using bash interpreter at given directory

set -e #exit on error

mkdir -p vina_results # prevents error if file already present

# iterate through each configuration
for site_config_path in results/*/*_site_configs/*.txt; do
    site_config=$(basename "$site_config_path" .txt)
    echo "⛵... docking ${site_config}"

    ./vina \
        --config results/*/*_site_configs/"${site_config}".txt \
        --out vina_results/"${site_config}".pdbqt \
        > vina_results/"${site_config}".log 2>&1

    echo "⚓... Finished duocking ${site_config}!"
done