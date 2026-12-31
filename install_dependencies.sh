#!/bin/bash
# runs the script with bash

set -e # exits on error
shopt -s nullglob

cd "$(dirname "$0")"

chmod +x installation_scripts/*.sh other_scripts/*.sh *.sh

bash installation_scripts/install_fpocket.sh
bash installation_scripts/install_obabel_gnina.sh