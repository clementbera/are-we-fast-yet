#!/bin/bash
set -e # make script fail on first error
SCRIPT_PATH="$(dirname "$0")"
source "$SCRIPT_PATH/../script.inc"

if [[ "$1" = "style" ]]
then
  exit 0
elif [[ "$1" == "squeak" ]]
then
  pushd "$SCRIPT_PATH"
  if [[ ! -f "Squeak.image" ]]
  then
    ERR "Squeak.image is needed but not found."
    ERR "Please copy a Squeak.image, Squeak.changes and the corresponding *.sources file to this directory."
    exit 1
  fi
  cmd=~/.asdf/installs/awfy/squeak-6.1-23976/bin/squeak
  headless="-vm-sound-null -vm-display-null -noevents"
  if [[ ! -f "$cmd" ]]; then
    cmd=~/.asdf/installs/awfy/squeak-6.1-23976/Squeak.app/Contents/MacOS/Squeak
    headless="-headless"
  fi
  eval "$cmd" "$headless" Squeak.image build-image-squeak.st
elif [[ "$1" == "squeak-oil" ]]
then
  if [[ "$(uname -s)" != "Linux" || "$(uname -m)" != "x86_64" ]]
  then
    ERR "Prebuilt Squeak Oil VM is only supported on Linux x86_64 (detected $(uname -s) $(uname -m))."
    exit 1
  fi
  pushd "$SCRIPT_PATH"
  BUILD_DIR="$(pwd)"
  trap 'rm -f "$BUILD_DIR/AWFY_Squeak_Oil_Build.image" "$BUILD_DIR/AWFY_Squeak_Oil_Build.changes"' EXIT
  rm -rf oil-vm
  tar -xzf oil-vm-linux-x64.tar.gz
  cmd="./oil-vm/squeak"
  headless=(-vm-sound-null -vm-display-null -noevents)
  if [[ ! -f "AWFY_Squeak.image" || ! -f "AWFY_Squeak.changes" ]]
  then
    if [[ ! -f "Squeak.image" || ! -f "Squeak.changes" ]]
    then
      ERR "Squeak.image/Squeak.changes or AWFY_Squeak.image/AWFY_Squeak.changes are needed but not found."
      ERR "Please copy a Squeak.image, Squeak.changes and the corresponding *.sources file to this directory."
      exit 1
    fi
    "$cmd" "${headless[@]}" Squeak.image build-image-squeak.st
  fi
  for script in build-image-squeak-oil.st build-image-squeak-oil-closure-no-outercontext.st; do
    cp AWFY_Squeak.image AWFY_Squeak_Oil_Build.image
    cp AWFY_Squeak.changes AWFY_Squeak_Oil_Build.changes
    "$cmd" "${headless[@]}" AWFY_Squeak_Oil_Build.image "$script"
    rm -f AWFY_Squeak_Oil_Build.image AWFY_Squeak_Oil_Build.changes
  done
elif [[ "$1" == "pharo" ]]
then
  pushd "$SCRIPT_PATH"
  if [[ ! -f "Pharo.image" ]]
  then
    ERR "Pharo.image is needed but not found."
    ERR "Please copy a Pharo.image, Pharo.changes and the corresponding *.sources file to this directory."
    exit 1
  fi
  ~/.asdf/installs/awfy/pharo-120/pharo Pharo.image build-image-pharo.st
else
  exit 0
fi
