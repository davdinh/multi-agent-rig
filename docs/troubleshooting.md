# Troubleshooting

Every item here happened to a real person setting this up. Find your symptom, apply the fix.

## Install and network

### WSL install: "The connection with the server was reset" (`WININET_E_CONNECTION_RESET`)
The download was cut by your network. Try, in order, in PowerShell:
```
wsl --install -d Ubuntu-24.04 --web-download
wsl --install -d Ubuntu-24.04
```
Plain `Ubuntu` failed for us while `Ubuntu-24.04` worked. If all fail, ask IT: the Microsoft Store or
download host is probably blocked. Check you can see the catalog with `wsl --list --online`.

### `wsl -l -v` says "no installed distributions"
WSL itself is installed but the distro is not. Run `wsl --install -d Ubuntu-24.04`. After it installs, open
Ubuntu once and create a username and password (the password is for `sudo`).

### `E: Unable to locate package shellcheck.` (with a dot)
A trailing period was copied with the command. Run it without the dot: `sudo apt install -y shellcheck`.
If it still fails, `sudo apt update` first.

### TLS / proxy errors: `SSL certificate problem: unable to get local issuer certificate`
Your network inspects HTTPS and re-signs it with a company certificate that Windows trusts but Ubuntu
does not. **Do not use `curl -k`** (it switches verification off). Fix it properly:

1. See which certificate is presented (the last one in the chain is the root you need):
   ```bash
   echo | openssl s_client -connect github.com:443 -showcerts 2>/dev/null | grep -E " s:| i:"
   ```
2. In **PowerShell**, find that root in the Windows store and export the public certificate:
   ```powershell
   Get-ChildItem Cert:\LocalMachine\Root | Where-Object Subject -like "*<name from step 1>*"
   $c = Get-Item Cert:\LocalMachine\Root\<Thumbprint>
   $b = [Convert]::ToBase64String($c.RawData,'InsertLineBreaks')
   Set-Content -Path $env:USERPROFILE\company-root-ca.crt -Encoding ascii `
     -Value ("-----BEGIN CERTIFICATE-----`n$b`n-----END CERTIFICATE-----")
   ```
3. In **Ubuntu**, install it (asks for your password) and check:
   ```bash
   sudo cp /mnt/c/Users/<you>/company-root-ca.crt /usr/local/share/ca-certificates/
   sudo update-ca-certificates
   curl -sSI https://github.com | head -1
   ```
4. Bun and Node keep their own certificate list. Add this to `~/.bashrc`, then open a new terminal:
   ```bash
   export RIG_CA_CERT=/usr/local/share/ca-certificates/company-root-ca.crt
   ```
   uv is already set up to use the system certificates (`UV_SYSTEM_CERTS=1`, set by `env.sh`).
   Note `UV_NATIVE_TLS` is deprecated; do not use it.

### The installer stops: `Missing: tmux ...`
Run the `sudo apt install -y ...` line it prints, then run `./install.sh` again.

## Running the rig

### `rig: command not found`
Open a new terminal (so `~/.bashrc` is reloaded). If it persists: `bash ~/rig/fix-launchers.sh`.
Editing files through the Windows view of WSL (`\\wsl.localhost\...`) can remove the executable bit; the
same command repairs it.

### Dashboard does not come up in 30 seconds
`tmux attach -t obs` shows its output (detach with `Ctrl+B`, `D`). Usual causes: a port (4000 or 5173) is
in use (`ss -ltnp | grep -E '4000|5173'`), or `bun install` never finished (run `rig stop`, then
`cd ~/rig/observability && just install`).

### `rig test` passes but no events appear in the dashboard for my project
Did you run `rig add <folder>`? Is the Claude session started **in that folder**? The event's app name is
the folder name unless you passed one. `rig status` lists hooked projects. Hooks fail open: a wrong path in
`.claude/settings.json` silently means no events.

### Events disappeared after a restart
You probably stopped it with the dashboard's own `just stop`, which deletes the SQLite write-ahead log.
`rig stop` is built to avoid that.

### Teammates run invisibly instead of opening tmux panes
Start Claude **inside tmux** (`rig start` does). Check `teammateMode` in the project's `.claude/settings.json`
(`rig add` sets `"auto"`). If panes still do not open, set it to `"tmux"`.

### `--add-dir` swallowed my prompt
`--add-dir` takes every following argument as a folder. Put the prompt before it, or after `--`.
`rig work` already does this.

### Claude shows "API Usage Billing" and "ANTHROPIC_API_KEY overriding saved Console key"
An API key is set in your environment and is being used instead of your login. That may be intended
(company key) or not. Check where it comes from (`env | grep -c ANTHROPIC_API_KEY`; do not print it) and
decide on purpose, because API billing is per token.

### Trust prompt for a folder you do not recognize
Choose **No**. Only `~/rig/work/...`, `~/rig/reports` and `~/rig/practice` are expected.

### Claude ignores my `permissions.allow` rules
Project allow rules only apply once the folder is trusted. Open Claude interactively in it once and accept
the trust prompt. Deny rules apply either way.

### A hook seems to do nothing
Hooks fail open. Run `rig test`. Common causes: `uv` not on PATH in that shell, a typo in a path.

### The reviewer could not read `something.env.example`
The `.env` guard matches the text `.env` anywhere in a path and only exempts `.env.sample`. Rename the file,
or add a deliberate exception to the guard in `~/rig/observability/.claude/hooks/pre_tool_use.py`.

## Windows and WSL quirks

### From Git Bash, `wsl ... /home/...` is turned into `C:/Users/.../Git/home/...`
Git Bash rewrites paths that start with `/`. Prefix the command with `MSYS_NO_PATHCONV=1`.

### Shell variables inside `wsl ... bash -c '...'` come out empty
The command passes through another shell layer. Put the commands in a script file and run it:
`wsl -d Ubuntu-24.04 -e bash /path/to/script.sh`.

### A background `git push` hangs with no output
Git Credential Manager is waiting for a sign-in window (check behind other windows). Sign in, or cancel.
`tasklist`/Task Manager shows `git-credential-manager` while it waits.

### An admin (UAC) prompt for `diskpart.exe` keeps popping up
Something you ran started it; do not approve it blindly. In our case a hardware-check script
(`preflight`), run in a Windows shell, spawned `cmd /c diskpart /?`. Press Cancel, find the parent process
(Task Manager > Details, or `Get-CimInstance Win32_Process`), and run such scripts in WSL instead.

### Shell scripts fail with `^M` or `bad interpreter`
Windows line endings (CRLF). This repo pins LF with `.gitattributes`; if you edited a script in a Windows
editor, convert it with `dos2unix` or `sed -i 's/\r$//' <file>`.

## Still stuck?
Run `rig status` and `rig test`, then note the exact message and which step of `install.sh` or `rig` produced it.
