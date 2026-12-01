# File Organizer

Got a Downloads folder full of random stuff? This tool sorts it for you. Run one
command and your files get moved into folders by type: images with images, PDFs
with documents, and anything it doesn't recognize goes into `Other`.

It asks before it touches anything, and it saves a backup first, so you can't
really lose files by running it.

```
~/Downloads $ organize
Folder: /home/user/Downloads
  report.pdf -> Documents/
  holiday.JPG -> Images/
  notes.xyz -> Other/
Organize 3 file(s)? A backup will be saved first. [y/N] y
Backup saved: /home/user/Downloads/.organizer_backup_20261201_071710
Moved: report.pdf -> Documents/report.pdf
Moved: holiday.JPG -> Images/holiday.JPG
Moved: notes.xyz -> Other/notes.xyz
Done. 3 file(s) organized.
```

## What it does

- Sorts the current folder by default, or any folder you point it at
- Shows a preview and waits for a yes before moving anything
- Copies every file to a backup folder first
- Never overwrites anything. If a name is already taken, `photo.jpg` becomes `photo_1.jpg`
- Has a dry-run mode if you just want to see what would happen
- Doesn't care about case, so `.JPG` and `.jpg` are treated the same
- Lets you pick the command name yourself when you install it
- Works on Linux, macOS, Windows and Termux (Android)

## What's in the folder

```
organizer_shell/
├── launcher.sh           # figures out your OS, runs the right script, sets up the shortcut
├── organize_linux.sh     # Linux (bash 4+), also what Termux uses
├── organize_mac.sh       # macOS (works with the default bash 3.2)
├── organize_windows.ps1  # Windows (PowerShell)
├── test.sh               # automated tests
├── LICENSE               # MIT
└── README.md
```

The Linux and Mac scripts are nearly identical. The only difference is how they
lowercase file extensions, because the bash that ships with macOS is too old for
the shortcut Linux uses. Windows gets a PowerShell script since plain cmd can't
run bash.

## Installing

Keep all the files together in one folder, because the shortcut points back to
it. Then run:

```bash
chmod +x *.sh
./launcher.sh --install
```

It asks what you'd like to type to run the tool. Press Enter for the default
(`organize`) or pick your own name. After that, go to any folder and run it:

```bash
cd ~/Downloads
organize
```

To remove it later: `./launcher.sh --uninstall`

If your shell says the command isn't found, add `~/.local/bin` to your PATH:

```bash
echo 'export PATH="$HOME/.local/bin:$PATH"' >> ~/.bashrc   # ~/.zshrc on macOS
source ~/.bashrc
```

### Platform notes

**Linux and macOS:** nothing special, the steps above are all you need.

**Windows:** run `launcher.sh` from Git Bash or WSL. The install step also makes
a `.cmd` shortcut so the command works from cmd and PowerShell too (just make
sure `~/bin` is on your Windows PATH). You can also skip the launcher and run the
PowerShell script directly:

```
powershell -File organize_windows.ps1 C:\path\to\folder
```

**Termux (Android):** copy the folder into Termux's home before running `chmod`,
for example `cp -r ~/storage/downloads/organizer_shell ~/`. Android's shared
storage ignores `chmod`, so it won't work from there. Run `termux-setup-storage`
once so Termux can reach `~/storage/downloads`, and don't delete the folder
afterwards, since the shortcut points to it.

## Using it

```
organize [folder] [options]
```

| Option        | What it does                                          |
|---------------|-------------------------------------------------------|
| *(no folder)* | Organizes the folder you're currently in              |
| `--dry-run`   | Preview only. Nothing is moved and no backup is made  |
| `--yes`, `-y` | Skip the "are you sure?" question                     |
| `--no-backup` | Don't make a backup first                             |
| `--quiet`     | Don't print a line for every file                     |

A few examples:

```bash
organize                         # current folder, asks first, makes a backup
organize ~/Downloads --dry-run   # just look, don't touch
organize ~/Downloads -y          # no question, but still makes a backup
```

## Where files go

| Folder         | Extensions                                                |
|----------------|-----------------------------------------------------------|
| Images         | jpg, jpeg, png, gif, bmp, svg, webp, tiff, ico            |
| Documents      | pdf, doc, docx, txt, odt, rtf, md                         |
| Spreadsheets   | xls, xlsx, csv, ods                                       |
| Presentations  | ppt, pptx, odp                                            |
| Audio          | mp3, wav, flac, aac, ogg, m4a                             |
| Video          | mp4, mkv, mov, avi, wmv, flv, webm                        |
| Archives       | zip, rar, 7z, tar, gz, bz2                                |
| Code           | py, js, ts, java, c, cpp, h, html, css, json, sh, go, rb  |
| Executables    | exe, msi, apk, dmg, app                                   |
| Other          | everything else, plus files with no extension             |

Want different categories? Edit `category_for()` in `organize_linux.sh` and
`organize_mac.sh` (it's the same list in both), and the `$map` table in
`organize_windows.ps1`.

## Staying safe

- Nothing happens until you say yes (or pass `--yes`).
- The backup is a plain copy of every file, kept in a hidden folder called
  `.organizer_backup_<date>_<time>` inside the folder you organized. If the
  backup fails for any reason, nothing gets moved. To undo a run, just copy the
  files back out of it. Backups take up space, so delete old ones once you're
  happy with the result.
- Only the files sitting directly in the folder are touched. Subfolders and
  hidden files are left alone, which also means running it twice is harmless.
- It refuses to run on its own folder, so it can't accidentally sort its own
  scripts away.

## Tests

```bash
bash test.sh
```

There are 44 checks. They cover sorting, uppercase extensions, spaces in
filenames, dry-run, cancelling, backup contents, name clashes, error handling,
the own-folder guard, and installing, renaming and removing the shortcut. The
tests run in temporary folders with a fake home directory, so they never touch
your real files.

The Linux and Mac scripts and the launcher are covered by these tests (I ran
them on Linux). The Windows PowerShell script hasn't been tested on a real
Windows machine yet, so treat it as unverified for now.

## How it works

1. `launcher.sh` checks `uname -s` to see whether you're on Linux, macOS or
   Windows (Git Bash), then hands your arguments to the matching script.
2. The organizer lists the files in the folder and matches each extension to a
   category.
3. Once you confirm, it copies everything to the backup folder, then moves each
   file into its category folder, picking a free name if there's a clash.

## License

MIT. See [LICENSE](LICENSE).
