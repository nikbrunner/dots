---
name: repo-manage-dots
description: Add or remove a config file from the dots home tree
argument-hint: "add <path> | remove <path>"
---

# Manage dots

Add or remove a config file from the dotfiles repository. For agent capabilities such as MCP
servers, hooks, plugins, extensions or skills, use `repo-agent-tooling` instead.

## Usage

```
add <path>     Add an existing config file to dots
remove <path>  Remove a config from dots management
```

`<path>` can be an absolute path, a symlink path, or a dots repo-relative path.

---

## Add

### 1. Validate Input

- Expand `~` to `$HOME` if present
- Verify the file exists
- Check it's not already a symlink pointing to dots

### 2. Determine Target Location

Ask which folder this belongs to: `home/shared/` (default), `home/linux/`, or `home/macos/`.

The folder mirrors the home directory:

- `~/.config/foo/bar.conf` → `<folder>/.config/foo/bar.conf`
- `~/.zshrc` → `<folder>/.zshrc`

### 3. Copy File to Dots

```bash
mkdir -p "$(dirname "$DOTS_DIR/<folder>/<relative-path>")"
cp "<source-file>" "$DOTS_DIR/<folder>/<relative-path>"
```

### 4. Ask About Dependencies

If this config is for a specific tool/package, ask whether to add it as a dependency.

### 5. Replace the File With the Link

```bash
rm "<source-file>"
dots link
```

### 6. Verify

```bash
ls -la "<source-file>"
```

---

## Remove

### 1. Identify the Config

Read `readlink` on the home path, or take the repo-relative path you were given.

### 2. Confirm Removal

Ask for confirmation on deleting the file from the repo and on removing related dependencies.

### 3. Handle the Link

```bash
rm "<home-path>"
```

If the user wants to keep using the config (just unmanaged):

```bash
cp "$DOTS_DIR/<folder>/<path>" "<home-path>"
```

### 4. Delete From the Repo

```bash
rm "$DOTS_DIR/<folder>/<path>"
```

### 5. Clean Up

```bash
dots link
```

---

## Output

Report what was done and which steps were skipped. After a successful add or removal, offer
`/dots-sync` once for Nik’s other machines.

## Maintenance Note

`dots link --dry-run` lists what Stow would change. A conflict stops the run and names the path, so
nothing moves until it is resolved.
