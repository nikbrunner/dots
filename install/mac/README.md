# macOS Setup

Fresh-machine setup in numbered steps.

---

## 1. Xcode

Install Xcode Command Line Tools

```sh
xcode-select --install
```

## 2. Homebrew

```sh
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"

# Make sure Homebrew is in your $PATH
eval "$(/opt/homebrew/bin/brew shellenv)"
```

## 3. Clone dots

```sh
mkdir -p ~/repos/nikbrunner
git clone https://github.com/nikbrunner/dots.git ~/repos/nikbrunner/dots
cd ~/repos/nikbrunner/dots
```

## 4. Prepare Mac Security (Gatekeeper / Developer Tools)

Do this **before** installing runtimes and running dev servers.

**The problem:** Vite/Storybook (and other JS tooling) execute ad-hoc, linker-signed binaries —
`esbuild`, native `.node` addons like `lightningcss`, `swc`, `rollup`. On every first exec, macOS
Gatekeeper assesses them: `syspolicyd` (policy/signature check) and `trustd` (trust chain) fire.
Because these assessments are serialized, a cold Storybook start pins `syspolicyd` near 100% and
**the whole terminal grinds** — every subsequent command queues behind the backlog.

Measured on this repo: `syspolicyd` idle ≈ 5% → **≈ 78%** during Storybook cold start, with `trustd`
≈ 24% alongside. `node` itself is fine (properly Developer ID signed); the culprit is the ad-hoc
`node_modules` binaries.

**The fix:** grant your terminal the Developer Tools entitlement so `syspolicyd` skips assessment
for software run under it.

> System Settings → Privacy & Security → **Developer Tools** → **+** → add your terminal app
> (Ghostty) → enable.

- One-time. Persists across reboots.
- **Reboot afterwards** — `syspolicyd` caches policy in memory and only re-reads the grant cleanly
  after a restart. Restarting only the terminal app is **not** enough (learned the hard way).
- `sudo killall syspolicyd` just restarts the daemon (launchd respawns it); it does **not** disable
  Gatekeeper.
- Avoid `sudo spctl --global-disable` — it drops Gatekeeper for the whole system, not just dev
  tooling. The Developer Tools grant is the surgical fix.

**Verify** after reboot — start Storybook, then in another shell:

```sh
# Should stay near idle (single digits), NOT spike to ~78%
ps -Ao pcpu,comm | grep -E 'syspolicyd|/usr/libexec/trustd$' | sort -rn | head -3
```

Background reading:

- https://sigpipe.macromates.com/2020/macos-catalina-slow-by-design/
- https://github.com/drduh/macOS-Security-and-Privacy-Guide

## 5. Dependencies & Runtimes

Install the curated Homebrew package set. Homebrew Bundle does not provide portable exact-version
locking for formulae or casks.

```sh
brew bundle install --no-upgrade --file=install/mac/Brewfile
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

Mac apps without a Homebrew cask, such as MacAmp, are declared under `[bootstrap.packages]` in the
same config. `mise bootstrap packages apply` installs them into `/Applications`, and `dots pull`
runs it too:

```sh
mise bootstrap packages apply --cd home/shared/.config/mise
```

`dots chores` refreshes the lock metadata and stages `config.toml` with `mise.lock`. It does not
bump fuzzy version selectors. After bootstrap, `dots pull` installs missing declared packages
without upgrading existing ones. Use `dots pull --upgrade` when upgrades are intended.

## 6. ProtonPass + SSH

Run the setup script — it handles login and starts the agent (no PAT needed on macOS):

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

## 7. Switch git remote to SSH

```sh
git remote set-url origin git@github.com:nikbrunner/dots.git
```

## 8. Symlinks

```sh
./home/shared/.local/bin/dots link
./scripts/install-skills.sh
```

`dots link` links the dotfiles and agent setup into `~` with Stow. `scripts/install-skills.sh`
restores the third-party skills from `skills-lock.json`; `dots pull` runs both steps together with
package installation and repository refreshes.

After that, the dot binaries from `~/.local/bin` will be available in your `$PATH`.

## 9. Secrets

Secrets stay in Proton Pass (vault `Nik`, item `.env`) and are referenced as
`pass://Nik/.env/<FIELD>`. Nothing exports them globally; each consumer resolves its own reference
(see "Secrets" in [`home/shared/.agents/AGENTS.md`](../../home/shared/.agents/AGENTS.md)). Log in
once, then set up the tools that keep their own credentials:

```sh
pass-cli login
```

pi (`~/.pi/agent/auth.json`), the Claude and Pi MCP configs and `things` resolve their `pass://`
references on their own.

## 10. Repos

Clone the repositories declared in `~/.config/lager/config.toml`. Lager builds with Cargo from the
mise Rust toolchain, the config comes from the symlinks step. Post-clone hooks install the tools
built from those repos (helm among them). `dots link` links the dotfiles and agent setup into `~`:

```sh
cargo install --git https://github.com/nikbrunner/lager --locked
lager ensure
```

Seed zoxide with all cloned repo paths (also runs hourly via LaunchAgent):

```sh
zoxide-seed-sync
```

## 11. Neovim

Install neovim plugins via [lazy.nvim](https://github.com/folke/lazy.nvim).

```sh
nvim --headless "+Lazy! sync" +qa
```

Enter Neovim to see if plugins are installed.

> [!NOTE]
> On entering Neovim, the Mason plugins configured in `home/shared/.config/nvim/lua/specs/mason.lua`
> will be installed.

## 12. Claude Code MCP Servers

Configure MCP servers for Claude Code (requires the Pass login from Step 9).

```sh
claude mcp add --scope user exa -- sh -c 'EXA_API_KEY=$(pass-cli item view pass://Nik/.env/EXA_API_KEY) || exit 1; export EXA_API_KEY; exec npx -y exa-mcp-server'
claude mcp add --scope user --transport http atlassian-rovo-mcp https://mcp.atlassian.com/v1/mcp/authv2
claude mcp add --scope user fff -- "$HOME/.local/bin/fff-mcp"
claude mcp add --scope user chrome-devtools -- npx chrome-devtools-mcp@latest --isolated
claude mcp add --scope user --transport http superlogical https://www.superlogical.com/rex/community-mcp
pipx install applemusic-mcp
claude mcp add --scope user apple-music -- "$HOME/.local/bin/applemusic-mcp" serve --level api
claude mcp add --scope user --transport http FLUX https://mcp.bfl.ai
```

> [!NOTE]
> **Apple Music:** sign in at music.apple.com in Safari, enable Develop → Allow JavaScript from
> Apple Events, then run `applemusic-mcp login` and check it with `applemusic-mcp status`.

> [!NOTE]
> `claude mcp add --scope user` writes to whichever config `CLAUDE_CONFIG_DIR` points at (default
> `~/.claude`). If you also use the `claude-work` identity (see `.zshrc`), re-run the same commands
> with `CLAUDE_CONFIG_DIR=~/.claude-work` set — it's a separate config dir and won't inherit these
> automatically.

> [!NOTE]
> **Pi MCP:** Pi includes `pi-mcp-adapter`. Its MCP config imports the Claude Code configuration, so
> Chrome DevTools is available in Pi without a second registration. The `--isolated` setting is
> retained. Start Pi and run `/mcp` to verify the server.

### Claude Desktop

[`claude-desktop-mcp.json`](claude-desktop-mcp.json) holds the MCP servers for Claude Desktop. Quit
the app, then merge them into its config from the root of this repo:

```sh
config="$HOME/Library/Application Support/Claude/claude_desktop_config.json"
merged=$(jq -s '.[0] * .[1]' "$config" install/mac/claude-desktop-mcp.json) &&
  printf '%s\n' "$merged" > "$config"
```

Run it again after changing a server in the file. Basic Memory also needs the one-time setup in the
README of `nikbrunner/memory`.

## 13. Git Hooks (contributing to dots)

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

## Post-Install Checklist

### App Logins

- [ ] **Vicinae** - Open
- [ ] **Claude** - Open, sign in
- [ ] **Obsidian** - Open, sign in and setup sync
- [ ] **Readwise Reader** - Open, sign in
- [ ] **Zed** - Open, sign in
- [ ] **Atuin** - Run `atuin login`
- [ ] **Signal** - Open, link device via phone
- [ ] **WhatsApp** - Open, link device via phone
- [ ] **Browser** - and Login into various services

### License Keys

- [ ] **Superwhisper** - Open, enter license key
- [ ] **Shottr** - Open, enter license key (or use free tier)
- [ ] **Homerow** - Open, grant accessibility permissions and add license key

### System Settings

- [ ] **Hostname** - Give the Mac a fixed hostname, so the shell prompt shows it instead of a name
      the router assigns:

  ```sh
  sudo scutil --set HostName <name>
  ```

- [ ] **Tailscale next to a work VPN** - Turn off "Use Tailscale DNS" in Tailscale and send only the
      tailnet's names to it, so Rex still finds its remote hosts. `tailscale dns status` shows the
      tailnet name as the suffix:

  ```sh
  sudo mkdir -p /etc/resolver
  echo "nameserver 100.100.100.100" | sudo tee /etc/resolver/<tailnet>.ts.net
  ```

- [ ] **Neovim** - Run `bob install stable && bob use stable`
- [ ] **Karabiner-Elements** - Grant permissions, import rules
- [ ] **Keyboard** - Set key repeat rate / delay in System Settings
- [ ] **Keyboard** - Disable Hypr and Meh Keybings from Mac System Settings
- [ ] **ProtonPass** - Enable browser extension
- [ ] **rekordbox** - Open once and quit, then run `rekordbox-automix` for longer Automix crossfades

### Verify

- [ ] `dots status` — shows clean state
- [ ] `ssh -T git@github.com` — authenticated
- [ ] `gh auth status` — authenticated
- [ ] `pass-cli test` — authenticated
- [ ] Open a tmux session, test `helm` keybinding
