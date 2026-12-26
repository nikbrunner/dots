# Arch Linux Setup

Fresh-machine setup in numbered steps.

> [!NOTE]
> This guide assumes EndeavourOS or vanilla Arch with a working internet connection.

---

## 0. Update System

```sh
sudo pacman -Syu --noconfirm
sudo pacman -S --needed --noconfirm base-devel git
```

## 1. Clone dots

```sh
mkdir -p ~/repos/nikbrunner
git clone https://github.com/nikbrunner/dots.git ~/repos/nikbrunner/dots
cd ~/repos/nikbrunner/dots
```

## 2. Install paru (AUR helper)

On EndeavourOS, paru may already be installed. If not:

```sh
TMP_DIR="$(mktemp -d)"
git clone https://aur.archlinux.org/paru.git "$TMP_DIR/paru"
(cd "$TMP_DIR/paru" && makepkg -si --noconfirm)
rm -rf "$TMP_DIR"
```

## 3. Dependencies & Runtimes

Install system packages from the curated `pkglist.txt` via paru. It contains packages mise cannot
provide, such as system dependencies and desktop applications.

```sh
paru -S --needed --noconfirm $(grep -v '^\s*#\|^\s*$' install/linux/pkglist.txt)
```

Install [mise](https://mise.jdx.dev/) (runtime + CLI tool manager):

```sh
curl https://mise.run | sh
```

Trust the checked-out config, generate the committed lockfile when tool declarations change, then
install from it:

```sh
mise trust
mise lock --global
mise install --cd home/shared/.config/mise --locked
```

`dots chores` refreshes the lock metadata and stages `config.toml` with `mise.lock`. It does not
bump fuzzy version selectors. After bootstrap, `dots pull` installs missing declared packages
without upgrading existing ones. Use `dots pull --upgrade` when upgrades are intended.

## 4. ProtonPass + SSH

Run the setup script — it handles login, PAT creation, vault access, and starts the agent:

```sh
./install/proton-pass-setup.sh
```

Then verify and log into GitHub CLI:

```sh
# Verify GitHub SSH (should show: "Hi $USER! You've successfully authenticated...")
ssh -T git@github.com

# Log into GitHub CLI
gh auth login
```

If SSH fails, fix it before continuing — nothing downstream works without GitHub SSH.

## 5. Switch git remote to SSH

```sh
git remote set-url origin git@github.com:nikbrunner/dots.git
```

## 6. Symlinks

```sh
./home/shared/.local/bin/dots link
./scripts/install-skills.sh
```

`dots link` links the dotfiles and agent setup into `~` with Stow. `scripts/install-skills.sh`
restores the third-party skills from `skills-lock.json`; `dots pull` runs both steps together with
package installation and repository refreshes.

After that, the dot binaries from `~/.local/bin` will be available in your `$PATH`.

### GPU power limit and fan curve

Two files under `install/linux/etc/` belong in `/etc`, which `dots link` leaves alone. Link them
once and start the unit:

```sh
sudo ln -sf ~/repos/nikbrunner/dots/install/linux/etc/systemd/system/nvidia-power-limit.service /etc/systemd/system/
sudo ln -sf ~/repos/nikbrunner/dots/install/linux/etc/wlnfancurve.conf /etc/wlnfancurve.conf
sudo systemctl daemon-reload
sudo systemctl enable --now nvidia-power-limit.service
```

### Keyboards

[kanata](https://github.com/jtroo/kanata/blob/main/docs/setup-linux.md) remaps every keyboard that
does not run koyo, with one file per keyboard in `home/shared/.config/kanata`. Let your user read
the keyboards and type through kanata, then restart:

```sh
sudo groupadd --system uinput
sudo usermod -aG input,uinput "$USER"
sudo install -m 644 install/linux/etc/udev/rules.d/99-uinput.rules /etc/udev/rules.d/
```

Look up the name Linux gives the keyboard:

```sh
grep Name /proc/bus/input/devices
```

Add it to the `defcfg` of the keyboard's file. Without a name, kanata takes over every connected
keyboard, the koyo boards included:

```lisp
linux-dev-names-include ("Name from the list")
```

Then start the service for that keyboard, such as `q10`:

```sh
systemctl --user enable --now kanata@q10.service
```

## 7. Secrets

Secrets stay in Proton Pass (vault `Nik`, item `.env`) and are referenced as
`pass://Nik/.env/<FIELD>`. Nothing exports them globally; each consumer resolves its own reference
(see "Secrets" in [`home/shared/.agents/AGENTS.md`](../../home/shared/.agents/AGENTS.md)). Log in
once, then set up the tools that keep their own credentials:

```sh
pass-cli login
```

pi (`~/.pi/agent/auth.json`), the Claude and Pi MCP configs and `things` resolve their `pass://`
references on their own.

## 8. Repos

Clone the repositories declared in `~/.config/lager/config.toml`. Lager builds with Cargo from the
mise Rust toolchain, the config comes from the symlinks step. Post-clone hooks install the tools
built from those repos (helm among them). `dots link` links the dotfiles and agent setup into `~`:

```sh
cargo install --git https://github.com/nikbrunner/lager --locked
lager ensure
```

Seed zoxide with all cloned repo paths (also runs hourly via systemd timer):

```sh
zoxide-seed-sync
systemctl --user enable --now zoxide-seed-sync.timer
```

## 9. Neovim

Install neovim plugins via [lazy.nvim](https://github.com/folke/lazy.nvim).

```sh
nvim --headless "+Lazy! sync" +qa
```

Enter Neovim to see if plugins are installed.

> [!NOTE]
> On entering Neovim, the Mason plugins configured in `home/shared/.config/nvim/lua/specs/mason.lua`
> will be installed.

## 10. Claude Code MCP Servers

Configure MCP servers for Claude Code (requires the Pass login from Step 7).

```sh
claude mcp add --scope user exa -- sh -c 'EXA_API_KEY=$(pass-cli item view pass://Nik/.env/EXA_API_KEY) || exit 1; export EXA_API_KEY; exec npx -y exa-mcp-server'
claude mcp add --scope user Ref -- sh -c 'REF_API_KEY=$(pass-cli item view pass://Nik/.env/REF_API_KEY) || exit 1; export REF_API_KEY; exec npx -y ref-tools-mcp@latest'
claude mcp add --scope user chrome-devtools -- npx chrome-devtools-mcp@latest --isolated
```

> [!NOTE]
> **Pi MCP:** Pi includes `pi-mcp-adapter`. Its MCP config imports the Claude Code configuration, so
> Chrome DevTools is available in Pi without a second registration. The `--isolated` setting is
> retained. Start Pi and run `/mcp` to verify the server.

## 11. Fonts

Install Nerd Fonts from the AUR. Check what's available — common ones:

```sh
paru -S --needed --noconfirm \
  ttf-fira-code-nerd \
  ttf-jetbrains-mono-nerd \
  ttf-iosevka-nerd \
  ttf-maple-mono-nf \
  ttf-space-mono-nerd \
  ttf-recursive-mono-nerd
```

> [!NOTE]
> If your preferred font isn't in the AUR, search `paru -Ss ttf-<fontname>` or install manually.

## 12. Bluetooth

```sh
sudo systemctl enable bluetooth --now
bluetui
```

## 13. Docker

Enable the Docker daemon:

```sh
sudo systemctl enable docker --now
sudo usermod -aG docker "$USER"
```

Log out and back in for the group change to take effect.

## 14. Git Hooks (contributing to dots)

Install the Node dependencies and the repository's Lefthook hooks once per clone, after
`mise install`. Pre-commit checks the formatting of staged files. Pre-push runs
`npm run verify:full` and checks the shell files in the outgoing changes:

```sh
npm ci
lefthook install
```

Only relevant if you'll be committing changes to this repo. Format with `npm run format`, and shell
files with `shfmt -w <files>`. Run checks across tracked files with
`lefthook run pre-push --all-files`. `vite.config.ts` lists what formatting ignores. Shell checks
exclude symlinks and installed skills.

---

## Gaming

`gamemode`, `lib32-gamemode`, `steam`, and `protonup-rs-bin` are tracked in `pkglist.txt`.

Install latest GE-Proton (community Proton fork — better game compat than stock Proton
Experimental):

```sh
# Quit Steam first — it scans compatibility tools only on startup
pkill -9 -f steam

# Non-interactive: install/update latest GE-Proton
protonup-rs --quick-download
```

Tarballs land in `~/.local/share/Steam/compatibilitytools.d/` (Steam-managed, outside dots).

Restart Steam → Settings → Compatibility → set default to `GE-Proton-X-Y`, or per-game via
Properties → Compatibility.

Per-game launch options pattern (use `gamemoderun` for CPU/IO tuning, skip launcher splashes):

```
DXVK_NVAPI_DISABLE_LOW_LATENCY=1 VKD3D_CONFIG=nodxr gamemoderun %command% --launcher-skip
```

---

## Post-Install Checklist

### App Logins

- [ ] **Claude** - Open, sign in
- [ ] **Obsidian** - Open, sign in and setup sync
- [ ] **Zed** - Open, sign in
- [ ] **Atuin** - Run `atuin login`
- [ ] **Signal** - Open, link device via phone
- [ ] **Browser** - and Login into various services

### System Settings

- [ ] **Neovim** - Run `bob install stable && bob use stable`
- [ ] **Docker** - Test with `docker run hello-world`
- [ ] **Keyboard** - Set repeat rate / delay if needed
- [ ] **ProtonPass** - Enable browser extension
- [ ] **Desktop compositor** - Pick Niri or Hyprland at login

### Verify

- [ ] `dots status` — shows clean state
- [ ] `ssh -T git@github.com` — authenticated
- [ ] `gh auth status` — authenticated
- [ ] `pass-cli test` — authenticated
- [ ] Open a tmux session, test `helm` keybinding
