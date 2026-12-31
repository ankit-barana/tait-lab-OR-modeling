#!/bin/bash
set -euo pipefail

echo "Installing Homebrew"
if command -v brew >/dev/null 2>&1; then
    echo "Homebrew is installed. Updating..."
    brew update
else # administrative permissions have a timer of 5 minutes. so we need to resent it until the scrip finishes 
    sudo -v
    while true; do sudo -n true; sleep 60; kill -0 "$$" || exit; done 2>/dev/null &
    NONINTERACTIVE=1 /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
    echo "Homebrew installation complete!"
fi

# load homebrew into current shell
if [[ -x "/opt/homebrew/bin/brew" ]]; then
  eval "$(/opt/homebrew/bin/brew shellenv)"
elif [[ -x "/usr/local/bin/brew" ]]; then
  eval "$(/usr/local/bin/brew shellenv)"
fi

BREW_BASE_DIR="$(brew --prefix)"
BREW_DIR="${BREW_BASE_DIR}/bin"

# add homebrew to PATH
for shell_config_file in "$HOME/.zshrc" "$HOME/.bash_profile"; do
    if ! grep -q "$BREW_DIR" "$shell_config_file" 2>/dev/null ;then
        echo "export PATH=\"${BREW_DIR}:\$PATH\"" >> "$shell_config_file"
    fi
done

# install python and obabel to convert files
brew list python@3.11 &> /dev/null || brew install python@3.11
brew list open-babel &> /dev/null || brew install open-babel

# install or update meeko 
python3.11 -m pip install --upgrade --quiet --break-system-packages meeko 

# colima provides linux VM and docker parses the mac commands to colima
brew install --quiet colima docker

#start colima if installed
# Install Rosetta 2 silently if not already installed
/usr/bin/pgrep -q oahd || softwareupdate --install-rosetta --agree-to-license >/dev/null 2>&1 || true
colima status >/dev/null 2>&1 || colima start --cpu 4 --memory 8 --disk 20 --vm-type=vz --vz-rosetta

WORKDIR="$(mktemp -d)"
# deletes the temp folder at the end of script
trap 'rm -rf "$WORKDIR"' EXIT # remove 

# GNINA is compiled for linux/amd64, napt-get update updates ubuntu, apt-get install installs the following packages while skipping optional packages.
# libgomp1 allows multi-threaded GPU doking as required by GNINA
# download gnina using curl and set gnina to always open with no_gpu
# get the URL for latest gnina release
URL=$(curl -fsSL https://api.github.com/repos/gnina/gnina/releases/latest |
  grep -o 'https://[^"]*/releases/download/[^"]*' | sed -n 1p)

# print error if not ablet to feetch GNINA
if [[ -z "$URL" ]]; then
  echo "Error: Failed to retrieve GNINA release URL from GitHub." >&2
  exit 1
fi

cat <<EOF > "$WORKDIR/Dockerfile"
FROM nvidia/cuda:12.8.0-cudnn-runtime-ubuntu24.04
RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates curl libgomp1 && rm -rf /var/lib/apt/lists/*
RUN curl -fsSL "$URL" -o /usr/local/bin/gnina && chmod +x /usr/local/bin/gnina
ENTRYPOINT ["gnina", "--no_gpu"]
EOF

# build the docker image for gnina
docker build --platform linux/amd64 -t gnina-mac:latest "$WORKDIR"

# adds GNINA launcher to homebrew, runs the script using bash, start colima if not started yet, run docker, 
# uns on linux/amd64 and removes the once the script finishes executing, set wokring directory to current,
# adds all the flags and arguments after gnina. # create "gnina" in homebrew bin
cat <<'EOF' > "$(brew --prefix)/bin/gnina" 
#!/usr/bin/env bash 
colima status >/dev/null 2>&1 || colima start --cpu 4 --memory 8 --disk 20 --vm-type=vz --vz-rosetta
exec docker run --rm --platform linux/amd64 -v "$HOME":"$HOME" -w "$PWD" gnina-mac:latest "$@"
EOF
chmod +x "$(brew --prefix)/bin/gnina"


gnina --version
echo "Gnina is ready to use"

