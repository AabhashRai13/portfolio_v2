#!/bin/sh
# Turns the hunters' SVG walk sheets into the PNG sheets the game loads.
# Each <name>_sheet.svg in the given folder becomes <name>_side.png.
set -eu

svg_folder=$(cd "$1" && pwd)
png_folder=$(cd "$(dirname "$0")/.." && pwd)/assets/images/neon_protocol
chrome="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
width=768
height=864

page=$(mktemp -d)/sheet.html
for sheet in "$svg_folder"/*_sheet.svg; do
  name=$(basename "$sheet" _sheet.svg)
  cat > "$page" <<HTML
<!doctype html>
<body style="margin:0;background:transparent">
<img src="file://$sheet" style="display:block;width:${width}px;height:${height}px">
</body>
HTML
  "$chrome" --headless=new --disable-gpu --hide-scrollbars \
    --allow-file-access-from-files --force-device-scale-factor=1 \
    --default-background-color=00000000 --window-size=$width,$height \
    --screenshot="$png_folder/${name}_side.png" "file://$page" > /dev/null 2>&1
  echo "$name"
done
