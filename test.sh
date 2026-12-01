#!/usr/bin/env bash
# Self-contained test suite. Uses temp folders and a fake $HOME, so it never
# touches your real files or shell setup.   Run:  bash test.sh

SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
TOOL="$WORK/tool"; mkdir -p "$TOOL"
cp "$SRC"/launcher.sh "$SRC"/organize_linux.sh "$SRC"/organize_mac.sh "$TOOL"/
chmod +x "$TOOL"/*.sh

pass=0; fail=0
ok()    { pass=$((pass + 1)); echo "  PASS: $1"; }
bad()   { fail=$((fail + 1)); echo "  FAIL: $1"; }
check() { local d="$1"; shift; if "$@" >/dev/null 2>&1; then ok "$d"; else bad "$d"; fi; }
new_dir() { D="$(mktemp -d "$WORK/d.XXXXXX")"; cd "$D" || exit 1; }

for variant in linux mac; do
  S="$TOOL/organize_$variant.sh"
  echo "[organize_$variant.sh]"

  new_dir
  touch "my photo.JPG" d.weirdext noext "x y.txt" song.MP3
  echo keep > b.pdf
  bash "$S" --dry-run >/dev/null
  check "dry-run changes nothing"            test -f b.pdf -a ! -d Documents
  echo n | bash "$S" >/dev/null
  check "answering 'n' changes nothing"      test -f b.pdf -a ! -d Documents
  echo y | bash "$S" >/dev/null
  check "pdf -> Documents"                   test -f Documents/b.pdf
  check "uppercase .JPG + spaces -> Images"  test -f "Images/my photo.JPG"
  check "uppercase .MP3 -> Audio"            test -f Audio/song.MP3
  check "txt with space -> Documents"        test -f "Documents/x y.txt"
  check "unknown extension -> Other"         test -f Other/d.weirdext
  check "no extension -> Other"              test -f Other/noext
  check "backup folder created"              bash -c 'ls -d .organizer_backup_* '
  check "backup holds original content"      grep -q keep .organizer_backup_*/b.pdf
  check "backup holds every file"            test "$(ls .organizer_backup_* | wc -l)" -eq 6
  out="$(bash "$S")"
  check "second run finds nothing to do"     test "$out" = "Nothing to organize in $(pwd)"

  new_dir
  mkdir Images; echo old > Images/p.jpg; echo new > p.jpg
  bash "$S" --yes --no-backup >/dev/null
  check "collision keeps original"           grep -q old Images/p.jpg
  check "collision renames new to p_1.jpg"   grep -q new Images/p_1.jpg
  check "--no-backup makes no backup"        bash -c '! ls -d .organizer_backup_* >/dev/null 2>&1'

  new_dir
  bash "$S" /no/such/dir >/dev/null 2>&1; rc=$?
  [ "$rc" -eq 1 ] && ok "invalid directory exits 1" || bad "invalid directory exits 1"
  bash "$S" --bogus >/dev/null 2>&1; rc=$?
  [ "$rc" -eq 1 ] && ok "unknown option exits 1" || bad "unknown option exits 1"

  # Safety: must refuse to organize its own folder (copy so a bug can't wreck $TOOL)
  SELF="$WORK/self_$variant"; mkdir -p "$SELF"; cp "$TOOL"/*.sh "$SELF"/
  ( cd "$SELF" && bash "./organize_$variant.sh" --yes >/dev/null 2>&1 ); rc=$?
  [ "$rc" -eq 1 ] && ok "refuses its own folder" || bad "refuses its own folder"
  check "tool files left untouched"          test -f "$SELF/launcher.sh" -a ! -d "$SELF/Code"
done

echo "[launcher.sh]"
export HOME="$WORK/home"; mkdir -p "$HOME"
BIN="$HOME/.local/bin"
NAME="orgtest42"

echo "$NAME" | bash "$TOOL/launcher.sh" --install >/dev/null
check "install asks for and creates custom command" test -L "$BIN/$NAME"
check "command name remembered"            grep -q "$NAME" "$HOME/.organizer_command"

new_dir; touch a.png b.csv
( cd "$D" && echo y | PATH="$BIN:$PATH" "$NAME" >/dev/null )
check "shortcut organizes current folder"  test -f Images/a.png -a -f Spreadsheets/b.csv

echo "sortit42" | bash "$TOOL/launcher.sh" --install >/dev/null
check "reinstall replaces old command"     test ! -e "$BIN/$NAME" -a -L "$BIN/sortit42"

echo 'bad name!' | bash "$TOOL/launcher.sh" --install >/dev/null 2>&1; rc=$?
[ "$rc" -ne 0 ] && ok "invalid command name rejected" || bad "invalid command name rejected"

bash "$TOOL/launcher.sh" --uninstall >/dev/null
check "uninstall removes shortcut + config" test ! -e "$BIN/sortit42" -a ! -e "$HOME/.organizer_command"

echo
echo "Result: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
