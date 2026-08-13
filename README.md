# prompt-backup

Prompt directories get rewritten constantly and there is no undo once a
new version lands. This keeps timestamped copies of a prompt tree, trims
old ones, and stays out of the way. Plain bash, no package installs.

## What it does

- copies `<source>` to `<dest>/<name>/<UTC stamp>/`
- drops a `.backup-meta` file with source, stamp, and file count
- keeps the newest `--keep` snapshots per source, removes the rest
- `--dry-run` prints the plan and writes nothing
- defaults come from `conf/prompt-backup.json`, flags win over it

## Usage

```sh
bin/prompt-backup --dest ~/backups --keep 5 prompts/
bin/prompt-backup -n prompts/
```

Real output looks like this:

```
created /home/me/backups/prompts/20250114T093012Z
would remove /home/me/backups/prompts/20241201T101500Z
```

## Config

```json
{"dest": "backups", "keep": 7}
```

If python3 is missing the config file is skipped and the built-in
defaults (`./backups`, keep 7) apply.

## Caveats

- retention groups by source directory name, not full path
- snapshots are full copies, so big trees cost disk
- two runs in the same second share a stamp

## Tests

```sh
tests/run-tests.sh
```
