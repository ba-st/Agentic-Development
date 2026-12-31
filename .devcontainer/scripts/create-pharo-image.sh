#!/usr/bin/env bash
#
# Create the working Pharo image this devcontainer develops against.
#
# The container carries a pristine Pharo image under /opt/pharo/pristine. That
# copy is effectively read-only: it lives in the container filesystem, and a
# rebuild replaces it. The working copy lives in the repository instead, so it
# survives rebuilds and volume pruning, stays visible from the host, and can be
# thrown away and recreated without rebuilding anything.

set -euo pipefail

readonly PRISTINE_DIR=/opt/pharo/pristine
readonly DEFAULT_IMAGE_DIR=/workspace/pharo

usage() {
  cat <<'USAGE'
Usage: create-pharo-image.sh [--force]

Copy the pristine Pharo image into the working image directory, unless a
working image is already there.

  --force   Discard the working image and its changes file first, then copy a
            fresh one. Whatever is saved in that image and not committed to git
            is lost.
  --help    Show this message.

The working image directory is /workspace/pharo, or $PHARO_IMAGE_DIR
when that variable is set.
USAGE
}

# A working image survives rebuilds, so it can be from an older Pharo than the
# one the container now ships, whose command line is the one documented.
warn_if_outdated() {
  local image_dir=$1
  local working pristine

  # An image that did not come from here may have no pharo.version.
  [[ -f "$image_dir/pharo.version" ]] || return 0
  working=$(<"$image_dir/pharo.version")
  pristine=$(<"$PRISTINE_DIR/pharo.version")
  [[ $working != "$pristine" ]] || return 0

  cat >&2 <<WARNING

  WARNING: The working image is Pharo ${working%0}, and this container ships
  Pharo ${pristine%0}. To move to it, commit whatever is only in the image, and run

      create-pharo-image.sh --force

WARNING
}

main() {
  local force=false

  while (("$#" > 0)); do
    case "$1" in
      --force) force=true ;;
      --help | -h)
        usage
        return 0
        ;;
      *)
        printf 'Unknown argument: %s\n\n' "$1" >&2
        usage >&2
        return 2
        ;;
    esac
    shift
  done

  if [[ ! -d $PRISTINE_DIR ]]; then
    printf 'No pristine image under %s. Is this running inside the devcontainer?\n' \
      "$PRISTINE_DIR" >&2
    return 1
  fi

  local image_dir="${PHARO_IMAGE_DIR:-$DEFAULT_IMAGE_DIR}"

  if [[ -f "$image_dir/Pharo.image" ]]; then
    if [[ $force == false ]]; then
      printf 'A working image is already in %s; leaving it alone.\n' "$image_dir"
      warn_if_outdated "$image_dir"
      return 0
    fi
    printf 'Discarding the working image in %s.\n' "$image_dir"
    rm --force "$image_dir/Pharo.image" "$image_dir/Pharo.changes" \
      "$image_dir"/Pharo*.sources
  fi

  mkdir --parents "$image_dir"
  cp --archive "$PRISTINE_DIR/." "$image_dir/"
  chmod u+w "$image_dir/Pharo.image" "$image_dir/Pharo.changes"

  # pharo.version holds the image family, "140". The sources file name carries
  # the version and the build it was cut from, which is the useful thing.
  printf 'Created a working %s image in %s.\n' \
    "$(basename "$PRISTINE_DIR"/Pharo*.sources .sources)" "$image_dir"
}

main "$@"
