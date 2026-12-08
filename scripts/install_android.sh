set -e
BASEDIR=$(readlink -f $(dirname $0)/..)
DESTDIR=$(echo $1 | tr -d '\r')
BUILDDIR="$BASEDIR/build/android/arm64-v8a"

# check the inputs before anything is deleted at the destination
if [ -z "$DESTDIR" ]; then
    echo "usage: $0 <rt.xr.maf package folder of the Unity project>" >&2
    exit 1
fi
if ! ls $BUILDDIR/subprojects/*/*.so >/dev/null 2>&1; then
    echo "error: no libraries in $BUILDDIR: build them first (scripts/build_android.sh)" >&2
    exit 1
fi
if ! ls $BASEDIR/subprojects/avpipeline/external/avcodec/android/arm64-v8a/lib/*.so >/dev/null 2>&1; then
    echo "error: no FFmpeg libraries in subprojects/avpipeline/external/avcodec/android/arm64-v8a/lib (see README)" >&2
    exit 1
fi

if [ -d "$DESTDIR/bin/android/arm64" ]
then
    rm -f $DESTDIR/bin/android/arm64/*.so
else
    mkdir -p $DESTDIR/bin/android/arm64
fi

cp $BUILDDIR/subprojects/**/*.so $DESTDIR/bin/android/arm64

if [ -d "$DESTDIR/maf/swig" ]
then
    rm -f $DESTDIR/maf/swig/*.cs
else
    mkdir -p $DESTDIR/maf/swig
fi

cp $BASEDIR/subprojects/maf_csharp/swig/*.cs $DESTDIR/maf/swig/

# the rt-xr-maf-native commit the libraries and bindings are built from
if [ -f "$BUILDDIR/rt-xr-maf-native.version" ]
then
    cp $BUILDDIR/rt-xr-maf-native.version $DESTDIR/
else
    echo "warning: $BUILDDIR/rt-xr-maf-native.version not found, $DESTDIR/rt-xr-maf-native.version is not updated" >&2
fi

# copy FFmpeg dependency to Unity project
if [ -d "$DESTDIR/dependencies/ffmpeg/7.1/android/arm64" ]
then
    rm -f $DESTDIR/dependencies/ffmpeg/7.1/android/arm64/*.so
else
    mkdir -p $DESTDIR/dependencies/ffmpeg/7.1/android/arm64
fi

cp $BASEDIR/subprojects/avpipeline/external/avcodec/android/arm64-v8a/lib/*.so $DESTDIR/dependencies/ffmpeg/7.1/android/arm64
# LICENSE (FFmpeg) and, in a build with the DASH demuxer, LICENSE.libxml2
cp $BASEDIR/subprojects/avpipeline/external/avcodec/android/arm64-v8a/LICENSE* $DESTDIR/dependencies/ffmpeg/7.1/android/arm64

if [ -d "$DESTDIR/dependencies/libc++/android/arm64" ]
then
    rm -f $DESTDIR/dependencies/libc++/android/arm64/*.so
else
    mkdir -p $DESTDIR/dependencies/libc++/android/arm64
fi

# libc++_shared.so comes from the Android NDK: ANDROID_NDK_HOME, else ANDROID_NDK_ROOT, names the NDK the libraries were built with
NDK_DIR="${ANDROID_NDK_HOME:-${ANDROID_NDK_ROOT:-}}"
if [ -z "$NDK_DIR" ]; then
    echo "error: set ANDROID_NDK_HOME (or ANDROID_NDK_ROOT) to the Android NDK to copy libc++_shared.so" >&2
    exit 1
fi
llvm_prebuilt="$NDK_DIR/toolchains/llvm/prebuilt"
libcpp_shared="sysroot/usr/lib/aarch64-linux-android/libc++_shared.so"
copied=0
for host in linux-x86_64 darwin-x86_64 windows-x86_64; do
    if [ -f "$llvm_prebuilt/$host/$libcpp_shared" ]; then
        cp "$llvm_prebuilt/$host/$libcpp_shared" $DESTDIR/dependencies/libc++/android/arm64
        copied=1
        break
    fi
done
if [ "$copied" -ne 1 ]; then
    echo "error: libc++_shared.so not found under $llvm_prebuilt/<host>/$libcpp_shared" >&2
    exit 1
fi
