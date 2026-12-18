#!/bin/zsh
# One logo symbol (no lettering) for a church department, from logo_specs.py.
#   logo_symbol.sh <key> <take>        e.g. logo_symbol.sh youth 1
# We ran 2 takes per department for 6 departments and compared them with GPT
# image outputs from the same spec. Lettering is never generated; it is set as text later.
K=$1; N=$2; G=${0:A:h}
P=$(python3 -c "
import sys;sys.path.insert(0,'$G');from logo_specs import SPECS;s=SPECS['$K']
print(f'''Logo symbol (emblem only) for the {s['aud']} of a Korean church. {s['concept']}. Colors: {s['color']}. Professional brand-identity quality, flat vector logo mark, crisp clean edges, simple memorable silhouette that works small, centered on a pure flat white background with generous margin, square 1:1. Absolutely no text, letters, numbers or watermark. No gradients, no 3D, no shadows, no texture, no mockup.''')
")
mkdir -p "$G/log" "$G/out"; cd "$G/log"
${GROK_BIN:-grok} -m grok-4.7 --tools image_gen --allow image_gen --disable-web-search --max-turns 3 --output-format json \
  -p "Generate exactly one image with the tool and stop. Do not ask questions. Prompt: $P" < /dev/null > "${K}_$N.json" 2> "${K}_$N.err"
SID=$(python3 -c "import json;print(json.load(open('${K}_$N.json'))['sessionId'])" 2>/dev/null)
IMG=$(find ~/.grok/sessions -path "*$SID/images/*" -type f 2>/dev/null | head -1)
[[ -n "$IMG" ]] && cp "$IMG" "$G/out/${K}_$N.jpg" && echo "done ${K}_$N" || echo "failed ${K}_$N"
