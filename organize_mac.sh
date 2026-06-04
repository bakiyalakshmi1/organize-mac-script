#!/bin/bash

# ─────────────────────────────────────────────
#  Mac Downloads & Desktop Organizer
#  Run: bash organize_mac.sh
#  A dry-run preview is shown first — no files
#  are moved until you confirm.
# ─────────────────────────────────────────────

DOWNLOADS="$HOME/Downloads"
DESKTOP="$HOME/Desktop"

# ── Folder names ──────────────────────────────
declare -A CATEGORIES=(
  ["Images"]="jpg jpeg png gif webp svg bmp tiff heic ico"
  ["Videos"]="mp4 mov avi mkv wmv flv m4v webm"
  ["Audio"]="mp3 m4a wav aac flac ogg aiff"
  ["Documents"]="pdf doc docx txt rtf odt pages md"
  ["Spreadsheets"]="xls xlsx csv numbers ods"
  ["Presentations"]="ppt pptx key odp"
  ["Archives"]="zip tar gz rar 7z dmg pkg iso"
  ["Code"]="py js ts html css json xml sh bash rb go rs java c cpp h swift"
  ["Fonts"]="ttf otf woff woff2"
  ["Executables"]="app exe msi"
  ["Screenshots"]=""  # handled by name pattern
)

MOVED=0
SKIPPED=0
declare -a PREVIEW=()

# ── Helper: get category for a file ──────────
get_category() {
  local file="$1"
  local name
  name=$(basename "$file")
  local ext="${name##*.}"
  ext=$(echo "$ext" | tr '[:upper:]' '[:lower:]')

  # Screenshot detection (macOS default names)
  if [[ "$name" =~ ^Screen\ Shot|^Screenshot ]]; then
    echo "Screenshots"
    return
  fi

  for cat in "${!CATEGORIES[@]}"; do
    for e in ${CATEGORIES[$cat]}; do
      if [[ "$ext" == "$e" ]]; then
        echo "$cat"
        return
      fi
    done
  done

  echo "Other"
}

# ── Process one directory ─────────────────────
process_dir() {
  local dir="$1"
  local label="$2"

  while IFS= read -r -d '' file; do
    local name
    name=$(basename "$file")

    # Skip hidden files, .DS_Store, and already-organised folders
    [[ "$name" == .* ]] && continue
    [[ -d "$file" ]] && continue

    local cat
    cat=$(get_category "$file")
    local dest="$dir/$cat/$name"

    if [[ -e "$dest" ]]; then
      PREVIEW+=("  SKIP  [$label] $name  (already exists in $cat/)")
      ((SKIPPED++))
    else
      PREVIEW+=("  MOVE  [$label] $name  →  $cat/")
      ((MOVED++))
    fi

  done < <(find "$dir" -maxdepth 1 -not -path "$dir" -print0)
}

# ── Dry run ───────────────────────────────────
echo ""
echo "────────────────────────────────────────────"
echo "  Mac Downloads & Desktop Organizer"
echo "────────────────────────────────────────────"
echo ""
echo "Scanning…"
echo ""

process_dir "$DOWNLOADS" "Downloads"
process_dir "$DESKTOP"   "Desktop"

if [[ ${#PREVIEW[@]} -eq 0 ]]; then
  echo "  Nothing to organise — both folders are already tidy!"
  echo ""
  exit 0
fi

# Print preview
for line in "${PREVIEW[@]}"; do
  echo "$line"
done

echo ""
echo "────────────────────────────────────────────"
echo "  $MOVED file(s) will be moved"
echo "  $SKIPPED file(s) will be skipped (name conflicts)"
echo "────────────────────────────────────────────"
echo ""
read -rp "  Proceed? [y/N] " confirm
echo ""

if [[ ! "$confirm" =~ ^[Yy]$ ]]; then
  echo "  Cancelled. Nothing was changed."
  echo ""
  exit 0
fi

# ── Actual move ───────────────────────────────
do_move() {
  local dir="$1"
  local label="$2"

  while IFS= read -r -d '' file; do
    local name
    name=$(basename "$file")
    [[ "$name" == .* ]] && continue
    [[ -d "$file" ]] && continue

    local cat
    cat=$(get_category "$file")
    local dest_dir="$dir/$cat"
    local dest="$dest_dir/$name"

    mkdir -p "$dest_dir"

    if [[ -e "$dest" ]]; then
      echo "  Skipped: $name (already in $cat/)"
    else
      mv "$file" "$dest"
      echo "  Moved:   $name  →  $cat/"
    fi

  done < <(find "$dir" -maxdepth 1 -not -path "$dir" -print0)
}

do_move "$DOWNLOADS" "Downloads"
do_move "$DESKTOP"   "Desktop"

echo ""
echo "  Done! Your Downloads and Desktop are organised."
echo ""
