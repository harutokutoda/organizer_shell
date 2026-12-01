#!/usr/bin/env bash
# Organize files into folders by extension (macOS, works with the default bash 3.2).
# Usage: organize_linux.sh [directory] [--dry-run] [--yes] [--no-backup] [--quiet]
#   no directory  -> organizes the current folder
#   --dry-run     -> preview only, nothing is changed
#   --yes, -y     -> skip the confirmation question
#   --no-backup   -> don't save a backup copy first
set -u

category_for() {
  case "$1" in
    jpg|jpeg|png|gif|bmp|svg|webp|tiff|ico) echo "Images" ;;
    pdf|doc|docx|txt|odt|rtf|md)            echo "Documents" ;;
    xls|xlsx|csv|ods)                       echo "Spreadsheets" ;;
    ppt|pptx|odp)                           echo "Presentations" ;;
    mp3|wav|flac|aac|ogg|m4a)               echo "Audio" ;;
    mp4|mkv|mov|avi|wmv|flv|webm)           echo "Video" ;;
    zip|rar|7z|tar|gz|bz2)                  echo "Archives" ;;
    py|js|ts|java|c|cpp|h|html|css|json|sh|go|rb) echo "Code" ;;
    exe|msi|apk|dmg|app)                    echo "Executables" ;;
    *)                                      echo "Other" ;;
  esac
}

dir="" dry=0 quiet=0 yes=0 backup=1
for arg in "$@"; do
  case "$arg" in
    --dry-run)   dry=1 ;;
    --quiet)     quiet=1 ;;
    --yes|-y)    yes=1 ;;
    --no-backup) backup=0 ;;
    -*)          echo "Unknown option: $arg" >&2; exit 1 ;;
    *)           dir="$arg" ;;
  esac
done

[ -z "$dir" ] && dir="$PWD"
if [ ! -d "$dir" ]; then
  echo "Error: '$dir' is not a valid directory" >&2
  exit 1
fi
dir="$(cd "$dir" && pwd)"

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
if [ "$dir" = "$script_dir" ]; then
  echo "Refusing to organize the tool's own folder ($dir)." >&2
  exit 1
fi

folder_for() {
  local name="$1" ext=""
  case "$name" in *.*) ext="$(printf "%s" "${name##*.}" | tr "[:upper:]" "[:lower:]")" ;; esac
  if [ -n "$ext" ]; then category_for "$ext"; else echo "Other"; fi
}

files=()
for f in "$dir"/*; do [ -f "$f" ] && files+=("$f"); done
total=${#files[@]}

if [ "$total" -eq 0 ]; then
  echo "Nothing to organize in $dir"
  exit 0
fi

# Preview (always shown for dry-run, and before asking for confirmation)
if [ "$dry" -eq 1 ] || [ "$yes" -eq 0 ]; then
  echo "Folder: $dir"
  for f in "${files[@]}"; do
    name="$(basename "$f")"
    echo "  $name -> $(folder_for "$name")/"
  done
fi
[ "$dry" -eq 1 ] && { echo "[DRY RUN] $total file(s) would be organized."; exit 0; }

# Confirmation
if [ "$yes" -eq 0 ]; then
  msg="Organize $total file(s)?"
  [ "$backup" -eq 1 ] && msg="$msg A backup will be saved first."
  printf "%s [y/N] " "$msg"
  read -r answer
  case "$answer" in y|Y|yes|YES) ;; *) echo "Cancelled. Nothing was changed."; exit 0 ;; esac
fi

# Backup (hidden folder inside the target, so it is never re-organized)
if [ "$backup" -eq 1 ]; then
  bdir="$dir/.organizer_backup_$(date +%Y%m%d_%H%M%S)"
  mkdir -p "$bdir" || { echo "Could not create backup folder. Aborting." >&2; exit 1; }
  for f in "${files[@]}"; do
    { cp -p -- "$f" "$bdir/" 2>/dev/null || cp -- "$f" "$bdir/"; } || { echo "Backup failed for $f. Aborting, nothing moved." >&2; exit 1; }
  done
  echo "Backup saved: $bdir"
fi

count=0
for file in "${files[@]}"; do
  name="$(basename "$file")"
  folder="$(folder_for "$name")"
  dest="$dir/$folder"
  mkdir -p "$dest"
  target="$dest/$name"

  # Never overwrite: photo.jpg -> photo_1.jpg, photo_2.jpg, ...
  if [ -e "$target" ]; then
    case "$name" in *.*) base="${name%.*}"; suffix=".${name##*.}" ;; *) base="$name"; suffix="" ;; esac
    n=1
    while [ -e "$dest/${base}_${n}${suffix}" ]; do n=$((n + 1)); done
    target="$dest/${base}_${n}${suffix}"
  fi

  mv -- "$file" "$target"
  [ "$quiet" -eq 0 ] && echo "Moved: $name -> $folder/$(basename "$target")"
  count=$((count + 1))
done

echo "Done. $count file(s) organized."
