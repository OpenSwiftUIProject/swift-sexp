#!/bin/bash

# A `realpath` alternative using the default C implementation.
filepath() {
  [[ $1 = /* ]] && echo "$1" || echo "$PWD/${1#./}"
}

PACKAGE_ROOT="$(dirname $(dirname $(filepath $0)))"

UPSTREAM_REPO_URL="https://github.com/OpenSwiftUIProject/OpenSwiftUI"
UPSTREAM_COMMIT_HASH="3afd6642bb51500ea3edea03de744b1eb3942308"

REPO_DIR="$PACKAGE_ROOT/.repos/OpenSwiftUI"
PATCHES_DIR="$PACKAGE_ROOT/Patches"

SOURCE_DIR="$REPO_DIR/Sources/OpenSwiftUICore/Util"
SOURCE_DEST="$PACKAGE_ROOT/Sources/SExpPrinter"

TEST_DIR="$REPO_DIR/Tests/OpenSwiftUICoreTests/Util"
TEST_DEST="$PACKAGE_ROOT/Tests/SExpPrinterTests"

rm -rf $REPO_DIR

git clone $UPSTREAM_REPO_URL $REPO_DIR
cd $REPO_DIR
git -c advice.detachedHead=false checkout $UPSTREAM_COMMIT_HASH

cd $PACKAGE_ROOT

if [ -d "$PATCHES_DIR" ]; then
    for patch in $(ls $PATCHES_DIR/*.patch | sort); do
        [ -e "$patch" ] || continue
        echo "Applying patch $patch"
        git -C $REPO_DIR apply $patch -3
    done
fi

mkdir -p $SOURCE_DEST
cp $SOURCE_DIR/SExpPrinter.swift $SOURCE_DEST/

mkdir -p $TEST_DEST
cp $TEST_DIR/SExpPrinterTests.swift $TEST_DEST/
