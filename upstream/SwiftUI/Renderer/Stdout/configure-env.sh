#!/usr/bin/env bash

# Sourced by the stdout run and test entry points.
case "$(uname -s)" in
Darwin)
    export SWIFTUI_OPENATTRIBUTESHIMS_ATTRIBUTEGRAPH="${SWIFTUI_OPENATTRIBUTESHIMS_ATTRIBUTEGRAPH:-1}"
    export SWIFTUI_OPENATTRIBUTESHIMS_COMPUTE="${SWIFTUI_OPENATTRIBUTESHIMS_COMPUTE:-0}"
    ;;
*)
    export SWIFTUI_OPENATTRIBUTESHIMS_ATTRIBUTEGRAPH="${SWIFTUI_OPENATTRIBUTESHIMS_ATTRIBUTEGRAPH:-0}"
    export SWIFTUI_OPENATTRIBUTESHIMS_COMPUTE="${SWIFTUI_OPENATTRIBUTESHIMS_COMPUTE:-1}"
    export SWIFTUI_OPENATTRIBUTESHIMS_COMPUTE_SOURCE_VERSION="${SWIFTUI_OPENATTRIBUTESHIMS_COMPUTE_SOURCE_VERSION:-0.6.4-bugfix.2}"
    if [[ -z "${SWIFTUI_LIB_SWIFT_PATH:-}" ]]; then
        swift_binary="$(readlink -f "$(command -v swift)")"
        if [[ "$(basename "$swift_binary")" == "swiftly" ]]; then
            SWIFTUI_LIB_SWIFT_PATH="$(swiftly use --print-location)/usr/lib/swift"
        else
            SWIFTUI_LIB_SWIFT_PATH="$(dirname "$(dirname "$swift_binary")")/lib/swift"
        fi
    fi
    export SWIFTUI_LIB_SWIFT_PATH
    swift_library_path="$(dirname "$SWIFTUI_LIB_SWIFT_PATH")"
    export LIBRARY_PATH="$swift_library_path${LIBRARY_PATH:+:$LIBRARY_PATH}"
    export LD_LIBRARY_PATH="$swift_library_path${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
    ;;
esac
