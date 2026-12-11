#!/bin/bash
set -e
BASEDIR=$(dirname $0)/..
CWD=$(pwd)

if [ -d "$BASEDIR/venv" ]; then
    # activate the virtual environment used by install_meson.sh
    # on windows, assume gitbash
    if [[ "$OSTYPE" == "msys" ]]; then
        source $BASEDIR/venv/Scripts/activate
    else
        # mac / linux
        source $BASEDIR/venv/bin/activate
    fi
fi

# the folder scripts/install_android.sh reads
BUILDDIR=$BASEDIR/build/android/arm64-v8a
# the cross file: a local copy with the paths of your NDK (crossfile/android-arm64-v8a.local, see README) when there is one
CROSSFILE=$BASEDIR/crossfile/android-arm64-v8a
if [ -f "$CROSSFILE.local" ]; then
    CROSSFILE=$CROSSFILE.local
fi

rm -rf $BUILDDIR
mkdir -p $BUILDDIR

cd $BASEDIR
meson setup --wipe -Davpipeline=true -Davpipeline:avcodec_dir=external/avcodec/android/arm64-v8a -Ddebug=true $BUILDDIR --cross-file $CROSSFILE
meson compile -C $BUILDDIR
# the commit the libraries are built from, installed with them (see install_android.sh); written after meson setup, which
# needs an empty folder
git -C $BASEDIR describe --always --dirty > $BUILDDIR/rt-xr-maf-native.version
cd $CWD