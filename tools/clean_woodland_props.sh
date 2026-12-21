#!/usr/bin/env bash
# Rebuild the props atlas matte from the original generated 1448x1086 source.
# Requires ImageMagick 7. Preserve the cell coordinates and sprite anchors.
set -euo pipefail
if [ "$#" -ne 2 ]; then
  echo "Usage: $0 source-atlas.png assets/woodland/props.webp" >&2
  exit 2
fi
source_atlas="$1"
output="$2"
[[ "$(magick identify -format '%wx%h' "$source_atlas")" == "1448x1086" ]] || {
  echo "Expected original 1448x1086 atlas." >&2; exit 1;
}
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

# A strict global key would punch holes in pale stone, banners and lanterns.
# Preserve the opaque interior of those sprites, while decontaminating the
# silhouette edges using a stronger white key.
magick "$source_atlas" -alpha off -fuzz 15% -transparent white -alpha extract "$tmp/mild.png"
magick "$source_atlas" -alpha off -fuzz 34% -transparent white -alpha extract "$tmp/strong.png"
magick "$tmp/mild.png" -morphology Erode Disk:6 "$tmp/interior.png"
magick "$tmp/strong.png" "$tmp/interior.png" -compose Lighten -composite "$tmp/mask.png"

# The first three cells are non-snowy pines and a leafy tree. Their many thin
# branches and leaf gaps need stronger background removal everywhere.
magick "$source_atlas" -alpha off -fuzz 39% -transparent white -alpha extract "$tmp/foliage.png"
magick "$tmp/foliage.png" -crop 1086x362+0+0 +repage "$tmp/trees.png"
magick "$tmp/mask.png" "$tmp/trees.png" -geometry +0+0 -compose Copy -composite "$tmp/final-mask.png"
magick "$source_atlas" -alpha off "$tmp/final-mask.png" -compose CopyAlpha -composite -quality 90 "$output"
