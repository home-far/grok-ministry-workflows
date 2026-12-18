#!/bin/zsh
# Source footage for weekly youth-group announcement shorts (built as Final Cut Pro timelines).
#   grok_media.sh img   <workdir> <name> <portrait|landscape> "<scene (English)>"   new illustration
#   grok_media.sh wide  <workdir> <name> <portrait image path>                    recompose a 9:16 image into 16:9
#   grok_media.sh video <workdir> <name> <portrait|landscape> <6|10> "<motion>"   animate <workdir>/source/<name>_<dir>.jpg
# Output: <workdir>/source/<name>_<portrait|landscape>.<jpg|mp4>
#
# Several jobs can run in parallel with & and wait (four at once was fine). One video takes 1-2 minutes.
# Gotchas we hit:
#   - image_to_video defaults to 480p and 6 s. Put resolution_name and duration in the prompt.
#   - The video comes back with an audio track; the timeline builder places it as video only.
#   - Text in generated images is never used. Titles are added later as editable text layers.
MODE=$1; WORK=$2; NAME=$3
GK=${GROK_BIN:-grok}
# GROK_STYLE can override the house style (e.g. adults and families for church-wide announcements).
STYLE="${GROK_STYLE:-Contemporary hand-painted anime editorial illustration, cinematic, restrained deep navy and warm amber gold palette with soft atmospheric light. Upper area calm and low-detail for titles added later. Korean teenagers, no identifiable real people. Absolutely no text, letters, numbers, logos or watermark.}"
mkdir -p "$WORK/work/grok" "$WORK/source"; cd "$WORK/work/grok" || exit 1
# The CLI saves generated media under ~/.grok/sessions/<sessionId>/; find the file by session id.
pick() { SID=$(python3 -c "import json;print(json.load(open('$1.json'))['sessionId'])" 2>/dev/null); find ~/.grok/sessions -path "*$SID/$2/*" -type f 2>/dev/null | head -1; }
case $MODE in
img)
  [[ $4 == landscape ]] && R="Horizontal 16:9 landscape image, 1920x1080 framing." || R="Vertical 9:16 portrait image, 1080x1920 framing."
  $GK -m grok-4.7 --tools image_gen --allow image_gen --disable-web-search --output-format json \
    -p "Generate exactly one image with the tool and stop. Do not ask questions. Prompt: $5 $R $STYLE" < /dev/null > "${NAME}_$4.json" 2>/dev/null
  F=$(pick "${NAME}_$4" images); OUT="$WORK/source/${NAME}_$4.jpg" ;;
wide)
  $GK -m grok-4.7 --tools image_edit,read_file --allow image_edit --allow read_file --disable-web-search --output-format json \
    -p "Make exactly one image with image_edit and stop. Do not ask questions. Input image: $4 . Edit: Recompose this vertical illustration into a wide horizontal 16:9 landscape image (1920x1080). Extend the scene naturally to the left and right, keep the same subjects, painting style, colors and lighting. Keep the upper area calm for titles. No text, no letters, no logos." < /dev/null > "${NAME}_landscape.json" 2>/dev/null
  F=$(pick "${NAME}_landscape" images); OUT="$WORK/source/${NAME}_landscape.jpg" ;;
video)
  IMG="$WORK/source/${NAME}_$4.jpg"
  $GK -m grok-4.7 --tools image_to_video,read_file --allow image_to_video --allow read_file --disable-web-search --output-format json \
    -p "Call image_to_video exactly once and stop. Do not ask questions. image: $IMG , resolution_name: 720p , duration: $5 , prompt: $6 Keep the illustration style, no text, no new people, no cuts." < /dev/null > "${NAME}_$4_video.json" 2>/dev/null
  F=$(pick "${NAME}_$4_video" videos); OUT="$WORK/source/${NAME}_$4.mp4" ;;
*) echo "mode: img | wide | video"; exit 1 ;;
esac
[[ -z "$F" ]] && { echo "$NAME $MODE failed (see work/grok/*.json)"; exit 1; }
if [[ $OUT == *.jpg ]]; then
  [[ $OUT == *_landscape.jpg ]] && WH="1920 1080" || WH="1080 1920"
  python3 -c "from PIL import Image,ImageOps;w,h=map(int,'$WH'.split());ImageOps.fit(Image.open('$F').convert('RGB'),(w,h),Image.LANCZOS).save('$OUT',quality=92)"
else
  cp "$F" "$OUT"
fi
chmod 644 "$OUT"; echo "$NAME -> ${OUT#$WORK/}"
