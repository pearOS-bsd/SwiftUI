#!/bin/sh
# Build our x86_64 SwiftUI.framework on another Mac (an Apple silicon one cross-compiles) from this working tree and
# fetch the archive.  Needs on that Mac: ssh with a key, the Command Line Tools with the macOS 26 SDK, caffeinate, lockf.
# Nothing is installed there; all it writes stays in REMOTE_DIR.
# usage: REMOTE_HOST=<host> [REMOTE_USER=<user>] sh tools/remote-build.sh OUT-DIR      -> OUT-DIR/swiftui-x86_64.tar.gz
# REMOTE_DIR=pearos-build (relative to the remote home), REMOTE_PORT=22, NAME=<directory of this tree>, J=4, SDK=26.5
set -e
: "${REMOTE_HOST:?set REMOTE_HOST to the Mac that builds}"
root=$(cd "$(dirname "$0")/.." && pwd)
name=${NAME:-$(basename "$root")}
dir=${REMOTE_DIR:-pearos-build}
ssh="ssh -o BatchMode=yes -o ServerAliveInterval=30 -p ${REMOTE_PORT:-22}${REMOTE_USER:+ -l $REMOTE_USER}"
mkdir -p "$1"

start=$(date +%s)
$ssh "$REMOTE_HOST" "mkdir -p $dir/src/$name"
# the excluded files stay on the Mac: build products and the dependency versions SwiftPM resolved there
rsync -a --delete --exclude=/.git --exclude=.build --exclude=Package.resolved -e "$ssh" "$root/" "$REMOTE_HOST:$dir/src/$name/"
echo "sync: $(($(date +%s) - start)) s"
# one build at a time: a second one waits
$ssh "$REMOTE_HOST" "caffeinate -i lockf -k $dir/lock env J=${J:-4} SDK=${SDK:-26.5} sh $dir/src/$name/tools/remote-build-host.sh $dir $name"
rsync -a -e "$ssh" "$REMOTE_HOST:$dir/out/$name/swiftui-x86_64.tar.gz" "$1/"
echo "total: $(($(date +%s) - start)) s"
ls -l "$1/swiftui-x86_64.tar.gz"
