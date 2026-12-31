#!/bin/bash
# runs the script with bash

set -euo pipefail # exits on error


# FPOCKET INSTALLATION
# skip installation if conda is installed and initialized 
if command -v conda >/dev/null 2>&1; then
	echo "conda is already installed"
	source "$(conda info --base)/etc/profile.d/conda.sh"

	# Initialize conda if it is installed but not initialized
elif [[ -x "$HOME/miniconda/bin/conda" ]]; then
	"$HOME/miniconda/bin/conda" init "$(basename "$SHELL")"
	source "$HOME/miniconda/etc/profile.d/conda.sh"

	# accept conda TOS
	"$HOME/miniconda/bin/conda" tos accept --override-channels --channel "https://repo.anaconda.com/pkgs/main"
	"$HOME/miniconda/bin/conda" tos accept --override-channels --channel "https://repo.anaconda.com/pkgs/r"

	echo "Conda is installed! Please close and reopen the terminal."

else # install conda if not installed
	
	echo "Installing conda..."

	# check macos architecture
	ARCH=$(uname -m)
	if [[ "$ARCH" = *arm* ]]; then 
		INSTALLER="Miniconda3-latest-MacOSX-arm64.sh"
	else
		INSTALLER="Miniconda3-latest-MacOSX-x86_64.sh"
	fi

	# curl downloads miniconda installer.  -s runs the command silently, -S shows errors. -O saves the file using its original name. -f fails on http errors while accessing the repo 
	curl -sSOf "https://repo.anaconda.com/miniconda/$INSTALLER"

	#  -p specifies the path to save it at, -b accepts license agreement
	bash "$INSTALLER" -b -p "$HOME/miniconda"
	rm "$INSTALLER"
	"$HOME/miniconda/bin/conda" init "$(basename "$SHELL")"
	
	# make conda available within the script environment
	source "$HOME/miniconda/etc/profile.d/conda.sh"
	
	# accept conda TOS
	"$HOME/miniconda/bin/conda" tos accept --override-channels --channel "https://repo.anaconda.com/pkgs/main"
	"$HOME/miniconda/bin/conda" tos accept --override-channels --channel "https://repo.anaconda.com/pkgs/r"

	echo "conda installation complete!"
fi

# install fpocket
if command -v fpocket >/dev/null 2>&1; then
	echo "fpocket is already installed"
else
	echo "Installing fpocket..."
	# installs fpocket from conda-forge (a channel where fpocket is hosted). 
	# -y prevents user confirmation to install, -c specifies the channel to search
	# -n base adds fpocket to the base environment 
	conda install -y -n base -c conda-forge fpocket
	echo 
	echo "fpocket installation complete! Please close and reopen the terminal."
fi



# GNINA INSTALLATION


# install softwares needed to find the binding site centroid coordinates - pymol?
# ? can you just pass the results of centroidofmass ligand from pymol into GNINA
# install software needed to find te binding site closest to the centroid, unless there is it must be done mannually 
# install Gnina
