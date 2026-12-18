// Void Linux OS dependency map — pure vanilla JS

const LAYERS = [
  { id: "init",     num: "00", label: "init & daemons" },
  { id: "display",  num: "01", label: "wayland & sway" },
  { id: "desktop",  num: "02", label: "desktop tools" },
  { id: "terminal", num: "03", label: "terminal & shell" },
  { id: "cli",      num: "04", label: "cli & editors" },
  { id: "dotfiles", num: "05", label: "dotfiles & sync" }
];

const NODES = [
  // Layer 0: init & daemons
  {
    id: "runit", layer: "init", name: "runit", role: "init & supervisor",
    desc: "Void Linux PID 1 init and service supervisor. Links /etc/sv/<svc> into /var/service/.",
    config: "~/os/runit/services.txt",
    keys: ["sudo sv status /var/service/*", "sudo sv restart <name>"],
    deps: []
  },
  {
    id: "dbus", layer: "init", name: "dbus + elogind", role: "session & seat bus",
    desc: "System IPC message bus and login session manager required by Sway, PipeWire, Bluetooth, and NetworkManager.",
    config: "~/os/runit/services.txt",
    keys: ["sv status dbus elogind"],
    deps: ["runit"]
  },
  {
    id: "networkmanager", layer: "init", name: "NetworkManager", role: "wifi & ethernet",
    desc: "Manages network connections (replaces dhcpcd/wpa_supplicant).",
    config: "~/os/runit/services.txt",
    keys: ["nmtui", "nmcli dev wifi"],
    deps: ["runit", "dbus"]
  },
  {
    id: "bluetooth", layer: "init", name: "bluez (bluetoothd)", role: "bluetooth daemon",
    desc: "BlueZ Bluetooth stack supervised by runit and controlled from the CLI with os bt and bluetoothctl.",
    config: "~/os/runit/services.txt & ~/os/scripts/os.sh",
    keys: ["os bt", "os bt on", "os bt scan", "os bt off"],
    deps: ["runit", "dbus"],
    pkg: "bluez"
  },
  {
    id: "pipewire", layer: "init", name: "pipewire + wireplumber", role: "audio & alsa router",
    desc: "Audio server started by Sway; spawns wireplumber and pipewire-pulse via /etc/pipewire/pipewire.conf.d/ with ALSA routed through /etc/alsa/conf.d/.",
    config: "/etc/pipewire/pipewire.conf.d/ & /etc/alsa/conf.d/",
    keys: ["wpctl status", "pamixer -i 5", "pamixer -t"],
    deps: ["dbus"],
    pkg: "pipewire"
  },
  {
    id: "power", layer: "init", name: "tlp + thermald + zramen", role: "zero-lag power & zram",
    desc: "Tuned laptop power stack: zero-lag TLP (CPU_BOOST_ON_BAT=1, balance_performance on AC and battery), Intel thermald, and zramen compressed swap.",
    config: "~/os/system/tlp/99-void-minimal.conf -> /etc/tlp.d/99-void-minimal.conf",
    keys: ["os apply power", "sudo tlp-stat -b", "swapon --show"],
    deps: ["runit"],
    pkg: "tlp"
  },
  {
    id: "docker", layer: "init", name: "docker", role: "containers",
    desc: "Container engine managed by runit; user kdiffin is in the docker group.",
    config: "~/os/runit/services.txt",
    keys: ["docker ps", "docker-compose up"],
    deps: ["runit"]
  },

  // Layer 1: wayland & sway
  {
    id: "greetd", layer: "display", name: "greetd + tuigreet", role: "boot login (VT7)",
    desc: "Minimal TUI boot login on VT7 (keeps TTY1-TTY6 as rescue consoles); launches os-sway-session on login.",
    config: "~/os/system/greetd/config.toml -> /etc/greetd/config.toml",
    keys: ["os apply login", "Ctrl+Alt+F7 (greeter)", "Ctrl+Alt+F1..F6 (TTY)"],
    deps: ["runit", "dbus"],
    pkg: "greetd"
  },
  {
    id: "swaysession", layer: "display", name: "os-sway-session", role: "wayland session entry",
    desc: "Exports Wayland environment variables (XDG_CURRENT_DESKTOP=sway, Ozone, SDL, Mozilla) and runs dbus-run-session sway.",
    config: "~/os/scripts/os-sway-session.sh (bin/os-sway-session)",
    keys: ["os-sway-session"],
    deps: ["greetd", "dbus"]
  },
  {
    id: "sway", layer: "display", name: "sway (wayland)", role: "tiling compositor",
    desc: "Native Wayland tiling compositor with 1px borders, libinput touchpad tap-to-click, swaybg wallpaper, XWayland, XDG portals, and theme.conf switched by os theme.",
    config: "~/os/config/sway/config -> ~/.config/sway/config",
    keys: ["Super+Return ghostty", "Super+d wmenu-run", "Ctrl+Shift+b chromium", "Super+Shift+r reload"],
    deps: ["swaysession", "pipewire"],
    pkg: "sway"
  },
  {
    id: "i3fallback", layer: "display", name: "xorg + i3 (fallback)", role: "x11 fallback session",
    desc: "Minimal Xorg and i3 configs retained as a rescue fallback via startx, .xinitrc, and 30-touchpad.conf.",
    config: "~/os/config/i3/config & ~/os/config/xinit/.xinitrc",
    keys: ["startx", "xrandr"],
    deps: ["dbus"],
    pkg: "i3"
  },

  // Layer 2: desktop utilities attached to sway
  {
    id: "ostheme", layer: "desktop", name: "os theme", role: "Void dark / Plan 9 light",
    desc: "Switches Void dark (#242424) and Plan 9 light (#efefea) live across Sway, i3, i3status, Ghostty, dunst, tmux, Neovim, Doom Emacs, GTK 3/4, gsettings, and bash.",
    config: "~/os/scripts/os-theme.sh, ~/os/config/theme/current & ~/os/config/gtk-{3,4}.0/",
    keys: ["os theme toggle", "os theme dark", "os theme light", "os theme status"],
    deps: ["sway"]
  },
  {
    id: "wmenu", layer: "desktop", name: "wmenu-run", role: "wayland launcher",
    desc: "Minimal Wayland command launcher styled in sway/theme.conf (Void dark or Plan 9 light).",
    config: "~/os/config/sway/theme.conf",
    keys: ["Super+d"],
    deps: ["sway", "ostheme"],
    pkg: "wmenu"
  },
  {
    id: "i3status", layer: "desktop", name: "i3status", role: "bottom status bar",
    desc: "Minimal bottom bar showing Wi-Fi, volume, battery, memory, and clock (dark/light via os theme).",
    config: "~/os/config/i3status/config -> ~/.config/i3status/config",
    keys: ["Super+Shift+r (reload bar)"],
    deps: ["sway", "networkmanager", "pipewire", "ostheme"],
    pkg: "i3status"
  },
  {
    id: "dunst", layer: "desktop", name: "dunst", role: "notifications",
    desc: "Sharp-cornered notification daemon for notify-send alerts (reloaded live by os theme).",
    config: "~/os/config/dunst/dunstrc -> ~/.config/dunst/dunstrc",
    keys: ["notify-send 'Title' 'Body'"],
    deps: ["sway", "dbus", "ostheme"],
    pkg: "dunst"
  },
  {
    id: "oslock", layer: "desktop", name: "swaylock + swayidle", role: "lock & idle power",
    desc: "Theme-aware os lock wrapper using swaylock (Wayland) or i3lock (X11) with Void dark/light images, plus swayidle auto-lock (5m), display off (10m), and before-sleep lock.",
    config: "~/os/scripts/os-lock.sh & ~/os/config/sway/config",
    keys: ["Super+Shift+x", "os lock"],
    deps: ["sway", "ostheme"],
    pkg: "swaylock"
  },
  {
    id: "screenshots", layer: "desktop", name: "grim + slurp + wl-clip", role: "screenshots & clipboard",
    desc: "Captures Wayland selection or full screen into wl-clipboard with wl-clip-persist keeping clipboard data alive after app exit.",
    config: "~/os/config/sway/config",
    keys: ["Super+Shift+s (select)", "Print (full screen)", "wl-copy / wl-paste"],
    deps: ["sway", "dunst"],
    pkg: "grim"
  },
  {
    id: "gammastep", layer: "desktop", name: "gammastep", role: "wayland night light",
    desc: "On-demand 4000K Wayland color temperature toggle with dunst status notification.",
    config: "~/os/config/sway/config",
    keys: ["Super+Shift+n (toggle 4000K)"],
    deps: ["sway", "dunst"],
    pkg: "gammastep"
  },
  {
    id: "hwkeys", layer: "desktop", name: "pamixer + brightnessctl", role: "audio & backlight",
    desc: "Laptop volume and intel_backlight brightness key handlers (active even while locked).",
    config: "~/os/config/sway/config",
    keys: ["XF86Audio*", "XF86MonBrightness*"],
    deps: ["sway", "pipewire"],
    pkg: "brightnessctl"
  },

  // Layer 3: terminal & shell
  {
    id: "ghostty", layer: "terminal", name: "ghostty", role: "gpu terminal",
    desc: "Minimal GPU terminal with Void dark / Plan 9 light theme.conf, no titlebar, and live reload via os theme.",
    config: "~/os/config/ghostty/config -> ~/.config/ghostty/config",
    keys: ["Super+Return", "Ctrl+Shift+, (reload)"],
    deps: ["sway", "ostheme"],
    pkg: "ghostty"
  },
  {
    id: "tmux", layer: "terminal", name: "tmux", role: "multiplexer",
    desc: "Persistent sessions (screen-256color, transparent top bar, vim pane nav, fzf switcher, live theme.conf).",
    config: "~/os/config/tmux/tmux.conf -> ~/.config/tmux/tmux.conf",
    keys: ["prefix+|", "prefix+-", "prefix+h/j/k/l", "prefix+f (sessions)"],
    deps: ["ghostty", "ostheme"],
    pkg: "tmux"
  },
  {
    id: "bash", layer: "terminal", name: "bash", role: "interactive shell",
    desc: "Minimal Void PS1 (trimmed path, git branch, dirty *, exit color), stty -ixon for Ctrl+S, aliases, and live theme-aware fzf/bat.",
    config: "~/os/config/bash/.bashrc -> ~/.bashrc",
    keys: ["source ~/.bashrc", "ll / lt / catp / lg", "ff / frg"],
    deps: ["ghostty", "tmux", "ostheme"],
    pkg: "bash-completion"
  },

  // Layer 4: CLI & editors
  {
    id: "fzf", layer: "cli", name: "fzf + fd + bat", role: "fuzzy search & preview",
    desc: "Fuzzy history/file/cd finder backed by fd with Void-themed bat syntax previews.",
    config: "~/os/config/bash/.bashrc",
    keys: ["Ctrl+R history", "Ctrl+T files", "Alt+C cd", "ff (open in nvim)"],
    deps: ["bash"],
    pkg: "fzf"
  },
  {
    id: "zoxide", layer: "cli", name: "zoxide", role: "smart directory jump",
    desc: "Frecency-based directory jumper hooked cleanly after PS1 in PROMPT_COMMAND.",
    config: "~/os/config/bash/.bashrc",
    keys: ["z <dir>", "zi (interactive)"],
    deps: ["bash", "fzf"],
    pkg: "zoxide"
  },
  {
    id: "rg", layer: "cli", name: "ripgrep (rg)", role: "fast text search",
    desc: "Fast recursive code search wired into frg, Neovim live grep, and Doom Emacs project search.",
    config: "~/os/config/bash/.bashrc",
    keys: ["rg <pattern>", "frg <pattern>"],
    deps: ["bash", "fzf"],
    pkg: "ripgrep"
  },
  {
    id: "lsp", layer: "cli", name: "native LSP servers", role: "xbps language servers",
    desc: "Void xbps LSP binaries shared by Neovim 0.13 and Doom Emacs Eglot: gopls, clangd, pyright, yaml-language-server, markdown-oxide, bash-language-server, lua-language-server.",
    config: "~/os/config/nvim/lua/lsp.lua & ~/os/config/doom/config.el",
    keys: ["gopls (Go + fmt on save)", "clangd (C/C++)", "pyright (Python)", "yamlls / markdown-oxide / bashls / lua_ls"],
    deps: ["bash"],
    pkg: "gopls"
  },
  {
    id: "nvim", layer: "cli", name: "neovim 0.13", role: "stock zero-plugin editor",
    desc: "Stock zero-plugin Neovim 0.13 with native LSP, floating fzf/rg pickers, toggle terminal, Ctrl+S save, Wayland/X11 clipboard, and Void dark/light themes.",
    config: "~/os/config/nvim/init.lua & lua/lsp.lua -> ~/.config/nvim/",
    keys: ["Space Space (files)", "Space / (grep)", "Ctrl+/ (term)", "Ctrl+s (save)", "gd / K / Space ca / Space cr"],
    deps: ["bash", "rg", "fzf", "lsp", "ostheme"],
    pkg: "neovim"
  },
  {
    id: "emacs", layer: "cli", name: "doom emacs (pgtk)", role: "native wayland gui editor",
    desc: "Native Wayland GUI Doom Emacs (emacs-pgtk) with Void dark/light themes synced by os theme, Eglot LSP, Org-babel, Magit, and vterm.",
    config: "~/os/config/doom/ -> ~/.config/doom/ & ~/.config/emacs/",
    keys: ["os apply emacs", "SPC . (files)", "SPC / (rg)", "SPC g g (magit)", "SPC o t (vterm)"],
    deps: ["sway", "rg", "lsp", "ostheme"],
    pkg: "emacs-pgtk"
  },
  {
    id: "git", layer: "cli", name: "git + lazygit", role: "version control",
    desc: "Git with rebase-on-pull, histogram diffs, rerere, plus lazygit TUI.",
    config: "~/os/config/git/config -> ~/.config/git/config",
    keys: ["lg (lazygit)", "git st / co / br"],
    deps: ["bash"],
    pkg: "lazygit"
  },
  {
    id: "k3d", layer: "cli", name: "k3d + kubectl + k9s", role: "local k8s cluster",
    desc: "Local Kubernetes in Docker with k3d, kubectl, k9s TUI, helm, stern, kustomize, and k/kgp/kgs/kga bash aliases.",
    config: "~/os/scripts/os-sys-apply.sh & ~/os/packages/xbps.txt",
    keys: ["k3d cluster create dev --agents 1 --wait", "k9s", "k / kgp / kgs / kga"],
    deps: ["docker", "bash"],
    pkg: "k3d"
  },
  {
    id: "ebpf", layer: "cli", name: "bpftrace + perf", role: "eBPF & systems tracing",
    desc: "Kernel and systems observability stack: bpftrace, bpftool, perf, valgrind, wireshark, vegeta, hey, hyperfine, iperf3, fio, grpcurl, buf.",
    config: "~/os/scripts/os-sys-apply.sh & ~/os/packages/xbps.txt",
    keys: ["sudo bpftrace -e '...'", "perf top", "hyperfine <cmd>"],
    deps: ["bash"],
    pkg: "bpftrace"
  },
  {
    id: "obsidian", layer: "cli", name: "obsidian (flatpak)", role: "notes vault",
    desc: "User-scoped Flatpak install launched via ~/os/scripts/obsidian.sh (bin/obsidian) with native Wayland Ozone flags on Sway.",
    config: "~/os/scripts/obsidian.sh (md.obsidian.Obsidian)",
    keys: ["obsidian"],
    deps: ["sway", "dbus"],
    pkg: "flatpak"
  },

  // Layer 5: dotfiles & reconciliation
  {
    id: "oscli", layer: "dotfiles", name: "os CLI", role: "unified command hub",
    desc: "Unified CLI wrapper for status, fastfetch (os fetch), Bluetooth (os bt), themes, screen lock, system map, reconcile, and apply targets with bash completion.",
    config: "~/os/scripts/os.sh & ~/os/config/bash/.bashrc",
    keys: ["os help", "os status", "os fetch", "os bt", "os theme toggle", "os apply links"],
    deps: ["bash", "bluetooth", "ostheme", "reconcile", "osmap"]
  },
  {
    id: "bootstrap", layer: "dotfiles", name: "bootstrap.sh", role: "full os reproducer",
    desc: "Installs xbps packages, PipeWire/ALSA, /etc/ configs, runit services, Flatpak Obsidian, dotfile symlinks, and Doom Emacs in one command.",
    config: "~/os/bootstrap.sh",
    keys: ["./bootstrap.sh", "./bootstrap.sh --links"],
    deps: ["git", "runit"]
  },
  {
    id: "osswayapply", layer: "dotfiles", name: "os apply sway", role: "sway migration script",
    desc: "Installs Sway/Wayland, PipeWire+ALSA, Bluetooth, portals, emoji, VA-API, emacs-pgtk, greetd, and tuned TLP on an existing install.",
    config: "~/os/scripts/os-sway-apply.sh",
    keys: ["os apply sway", "sudo reboot"],
    deps: ["bootstrap", "bash"]
  },
  {
    id: "reconcile", layer: "dotfiles", name: "os reconcile", role: "drift & sync loop",
    desc: "Checks symlinks, detects package/service drift, and commits dotfiles safely to ~/os.",
    config: "~/os/scripts/os-reconcile.sh",
    keys: ["os reconcile --status", "os reconcile --sync", "os reconcile --watch"],
    deps: ["bootstrap", "git", "bash"]
  },
  {
    id: "osmap", layer: "dotfiles", name: "os map", role: "Go system-map app",
    desc: "Zero-dependency Go stdlib web app showing live xbps, runit, symlink, and /etc config state.",
    config: "~/os/scripts/os-map.sh & ~/os/web/",
    keys: ["os map", "http://127.0.0.1:8080"],
    deps: ["bash"],
    pkg: "go"
  },
  {
    id: "rclone", layer: "dotfiles", name: "rclone + private/", role: "encrypted/private sync",
    desc: "Syncs git-ignored ~/os/private and Google Drive backups without leaking secrets to GitHub.",
    config: "~/os/private/rclone.conf -> ~/.config/rclone/rclone.conf",
    keys: ["rclone copy gdrive:os-private ~/os/private", "rclone sync ~/os/private gdrive:os-private"],
    deps: ["networkmanager"],
    pkg: "rclone"
  }
];

const SERVICE_ROLES = {
  dbus: "IPC message bus for Sway, PipeWire, and Bluetooth",
  elogind: "seat & login session management",
  NetworkManager: "Wi-Fi and ethernet management",
  chronyd: "NTP system clock synchronization",
  "socklog-unix": "local system log daemon",
  nanoklogd: "kernel log reader",
  sshd: "OpenSSH server",
  docker: "container runtime daemon",
  tlp: "tuned zero-lag laptop AC/battery power daemon",
  thermald: "Intel CPU thermal management daemon",
  zramen: "compressed RAM swap initialization",
  greetd: "minimal VT7 boot login manager (tuigreet -> os-sway-session)",
  bluetoothd: "BlueZ Bluetooth daemon (os bt / bluetoothctl)"
};

const SCRIPT_ROLES = {
  os: "unified CLI dispatcher (status, fetch, bt, theme, lock, map, reconcile, apply) — linked at bin/os",
  obsidian: "launch Flatpak Obsidian with native Wayland flags on Sway — linked at bin/obsidian",
  "os-emacs-apply": "install native Wayland emacs-pgtk + libvterm-devel and sync Doom Emacs (os apply emacs)",
  "os-lock": "theme-aware swaylock (Wayland) / i3lock (X11) lockscreen wrapper (os lock)",
  "os-login-apply": "install and enable greetd + tuigreet boot login on VT7 (os apply login)",
  "os-map": "launch this Go system-map web app on 127.0.0.1:8080 (os map)",
  "os-power-apply": "install and activate tuned TLP, thermald, and zramen power stack (os apply power)",
  "os-reconcile": "verify symlinks, detect drift, and sync dotfiles to git (os reconcile)",
  "os-sway-apply": "install Sway/Wayland, PipeWire, Bluetooth, portals, emoji, VA-API, emacs-pgtk, greetd, and TLP (os apply sway)",
  "os-sway-session": "Wayland session wrapper launched by greetd (dbus-run-session sway) — linked at bin/os-sway-session",
  "os-sys-apply": "install systems/k8s/eBPF stack and verify docker (os apply sys)",
  "os-theme": "switch Void dark / Plan 9 light live across Sway, i3, Ghostty, dunst, tmux, Neovim, Doom Emacs, GTK 3/4, gsettings, and bash (os theme)"
};

const nodeById = Object.fromEntries(NODES.map(n => [n.id, n]));
const usedByMap = Object.fromEntries(NODES.map(n => [n.id, []]));
for (const n of NODES) {
  for (const dep of n.deps) {
    if (usedByMap[dep]) usedByMap[dep].push(n.id);
  }
}

let liveState = null;
let selectedId = null;
let activeCategory = "all";

async function init() {
  try {
    const res = await fetch("/api/state");
    if (res.ok) liveState = await res.json();
  } catch (_) {
    liveState = null;
  }

  renderDiagram();
  renderSummary();
  renderLinks();
  renderServicesAndScripts();
  renderPackages();

  window.addEventListener("resize", () => requestAnimationFrame(drawEdges));
  document.getElementById("reset-btn").addEventListener("click", () => selectNode(null));
  document.getElementById("theme-btn").addEventListener("click", toggleTheme);

  const search = document.getElementById("pkg-search");
  search.addEventListener("input", renderPackages);

  document.addEventListener("keydown", (e) => {
    if (e.key === "Escape") {
      selectNode(null);
      search.blur();
    } else if (e.key === "/" && document.activeElement !== search) {
      e.preventDefault();
      search.focus();
    }
  });

  // Default highlight sway so the user immediately sees edges working
  selectNode("sway");
}

function toggleTheme() {
  const isLight = document.body.classList.toggle("light");
  document.getElementById("theme-btn").textContent = isLight ? "[dark]" : "[light]";
}

function pkgInstalled(pkgName) {
  if (!liveState || !pkgName) return null;
  const hit = (liveState.packages || []).find(p => p.name === pkgName);
  return hit ? hit.installed : null;
}

function renderDiagram() {
  const grid = document.getElementById("diagram-grid");
  grid.innerHTML = "";

  for (const layer of LAYERS) {
    const row = document.createElement("div");
    row.className = "layer-row";

    const lbl = document.createElement("div");
    lbl.className = "layer-label";
    lbl.innerHTML = `<strong>layer ${layer.num}</strong>${layer.label}`;

    const nodesWrap = document.createElement("div");
    nodesWrap.className = "layer-nodes";

    for (const node of NODES.filter(n => n.layer === layer.id)) {
      const btn = document.createElement("button");
      btn.type = "button";
      btn.className = "node-box";
      btn.dataset.id = node.id;

      const inst = pkgInstalled(node.pkg);
      const badge = inst === null ? "" :
        inst ? `<span class="node-dot st-ok">[ok]</span>` : `<span class="node-dot st-miss">[!]</span>`;

      btn.innerHTML = `
        <div class="node-title"><span>${node.name}</span>${badge}</div>
        <div class="node-role">${node.role}</div>
      `;
      btn.addEventListener("click", () => selectNode(selectedId === node.id ? null : node.id));
      nodesWrap.appendChild(btn);
    }

    row.appendChild(lbl);
    row.appendChild(nodesWrap);
    grid.appendChild(row);
  }

  requestAnimationFrame(drawEdges);
}

function drawEdges() {
  const wrap = document.getElementById("diagram-wrap");
  const svg = document.getElementById("edge-layer");
  const wrapRect = wrap.getBoundingClientRect();

  const width = Math.max(wrap.scrollWidth, wrapRect.width);
  const height = Math.max(wrap.scrollHeight, wrapRect.height);
  svg.setAttribute("width", width);
  svg.setAttribute("height", height);
  svg.setAttribute("viewBox", `0 0 ${width} ${height}`);
  svg.innerHTML = "";

  const boxes = {};
  for (const el of wrap.querySelectorAll(".node-box")) {
    const r = el.getBoundingClientRect();
    boxes[el.dataset.id] = {
      cx: r.left - wrapRect.left + wrap.scrollLeft + r.width / 2,
      top: r.top - wrapRect.top + wrap.scrollTop,
      bottom: r.bottom - wrapRect.top + wrap.scrollTop,
      cy: r.top - wrapRect.top + wrap.scrollTop + r.height / 2,
      left: r.left - wrapRect.left + wrap.scrollLeft,
      right: r.right - wrapRect.left + wrap.scrollLeft
    };
  }

  const selNode = selectedId ? nodeById[selectedId] : null;
  const selDeps = new Set(selNode ? selNode.deps : []);
  const selUses = new Set(selectedId ? (usedByMap[selectedId] || []) : []);

  for (const node of NODES) {
    const to = boxes[node.id];
    if (!to) continue;
    for (const depId of node.deps) {
      const from = boxes[depId];
      if (!from) continue;

      let d;
      if (Math.abs(from.cy - to.cy) < 28) {
        // Same layer horizontal connector
        const x1 = from.cx < to.cx ? from.right : from.left;
        const x2 = from.cx < to.cx ? to.left : to.right;
        const midX = (x1 + x2) / 2;
        d = `M ${x1} ${from.cy} L ${midX} ${from.cy} L ${midX} ${to.cy} L ${x2} ${to.cy}`;
      } else {
        // Cross-layer orthogonal step connector
        const y1 = from.cy < to.cy ? from.bottom : from.top;
        const y2 = from.cy < to.cy ? to.top : to.bottom;
        const midY = (y1 + y2) / 2;
        d = `M ${from.cx} ${y1} L ${from.cx} ${midY} L ${to.cx} ${midY} L ${to.cx} ${y2}`;
      }

      const path = document.createElementNS("http://www.w3.org/2000/svg", "path");
      path.setAttribute("d", d);
      let cls = "edge-path";
      if (selectedId) {
        if (node.id === selectedId && selDeps.has(depId)) {
          cls += " hl-dep";
        } else if (depId === selectedId && selUses.has(node.id)) {
          cls += " hl-use";
        } else {
          cls += " dim";
        }
      }
      path.setAttribute("class", cls);
      svg.appendChild(path);
    }
  }
}

function selectNode(id) {
  selectedId = id;
  const node = id ? nodeById[id] : null;
  const deps = new Set(node ? node.deps : []);
  const uses = new Set(id ? (usedByMap[id] || []) : []);

  for (const el of document.querySelectorAll(".node-box")) {
    const nid = el.dataset.id;
    el.classList.remove("is-selected", "is-dep", "is-use", "is-dim");
    if (!id) continue;
    if (nid === id) el.classList.add("is-selected");
    else if (deps.has(nid)) el.classList.add("is-dep");
    else if (uses.has(nid)) el.classList.add("is-use");
    else el.classList.add("is-dim");
  }

  renderInspector(node);
  drawEdges();
}

function renderInspector(node) {
  const box = document.getElementById("inspector");
  if (!node) {
    box.innerHTML = `<div class="inspector-empty">select any box above to inspect its role, config path, keybindings, upstream dependencies, and downstream consumers.</div>`;
    return;
  }

  const deps = node.deps.map(id => nodeById[id]).filter(Boolean);
  const uses = (usedByMap[node.id] || []).map(id => nodeById[id]).filter(Boolean);
  const inst = pkgInstalled(node.pkg);
  const statusHtml = inst === null ? "" :
    inst ? `<span class="st-ok">[installed]</span>` : `<span class="st-miss">[not installed — run xbps-install]</span>`;

  box.innerHTML = `
    <div class="insp-grid">
      <div>
        <div class="insp-title">${node.name} <span class="muted">// ${node.role}</span> ${statusHtml}</div>
        <p class="insp-desc">${node.desc}</p>
        <div class="insp-meta">
          <div>config: <code>${node.config}</code></div>
        </div>
      </div>
      <div class="insp-col">
        <h3>commands / keys</h3>
        <ul class="keys-list">
          ${node.keys.map(k => `<li><code>${k}</code></li>`).join("")}
        </ul>
      </div>
      <div class="insp-col">
        <h3>depends on (${deps.length})</h3>
        <div class="chip-list">
          ${deps.length ? deps.map(d => `<button type="button" class="chip dep" data-jump="${d.id}">${d.name}</button>`).join("") : `<span class="muted">none (base layer)</span>`}
        </div>
        <h3 style="margin-top:10px">used by (${uses.length})</h3>
        <div class="chip-list">
          ${uses.length ? uses.map(u => `<button type="button" class="chip use" data-jump="${u.id}">${u.name}</button>`).join("") : `<span class="muted">leaf tool</span>`}
        </div>
      </div>
    </div>
  `;

  for (const chip of box.querySelectorAll("[data-jump]")) {
    chip.addEventListener("click", () => selectNode(chip.dataset.jump));
  }
}

function renderSummary() {
  const el = document.getElementById("summary-stats");
  if (!liveState) {
    el.textContent = "[static mode]";
    return;
  }
  const pkgs = liveState.packages || [];
  const okPkgs = pkgs.filter(p => p.installed).length;
  const svcs = liveState.services || [];
  const okSvcs = svcs.filter(s => s.enabled).length;
  const links = liveState.links || [];
  const okLinks = links.filter(l => l.linked).length;
  const sysCfgs = liveState.systemConfigs || [];
  const okSys = sysCfgs.filter(c => c.synced).length;
  el.textContent = `[pkgs ${okPkgs}/${pkgs.length}] [svcs ${okSvcs}/${svcs.length}] [links ${okLinks}/${links.length}] [etc ${okSys}/${sysCfgs.length}]`;
}

function renderLinks() {
  const tbody = document.querySelector("#links-table tbody");
  const links = (liveState && liveState.links) || [];
  tbody.innerHTML = links.map(l => `
    <tr>
      <td><strong>${l.name}</strong></td>
      <td><code>${l.source}</code></td>
      <td><code>${l.target}</code></td>
      <td class="${l.linked ? "st-ok" : "st-miss"}">${l.linked ? "[linked]" : "[drift]"}</td>
    </tr>
  `).join("");

  const sysBody = document.querySelector("#sysconfigs-table tbody");
  const sysCfgs = (liveState && liveState.systemConfigs) || [];
  if (sysBody) {
    sysBody.innerHTML = sysCfgs.map(c => {
      const label = c.synced ? "[synced]" : (c.installed ? "[drift]" : "[missing]");
      return `
        <tr>
          <td><strong>${c.name}</strong></td>
          <td><code>${c.source}</code></td>
          <td><code>${c.target}</code></td>
          <td class="${c.synced ? "st-ok" : "st-miss"}">${label}</td>
        </tr>
      `;
    }).join("");
  }
}

function renderServicesAndScripts() {
  const tbody = document.querySelector("#services-table tbody");
  const svcs = (liveState && liveState.services) || [];
  tbody.innerHTML = svcs.map(s => `
    <tr>
      <td><strong>${s.name}</strong></td>
      <td class="muted">${SERVICE_ROLES[s.name] || "system service"}</td>
      <td class="${s.enabled ? "st-ok" : "st-miss"}">${s.enabled ? "[enabled]" : "[off]"}</td>
    </tr>
  `).join("");

  const list = document.getElementById("scripts-list");
  const scripts = (liveState && liveState.scripts) || [];
  list.innerHTML = scripts.map(name => {
    const key = name.replace(/\.sh$/, "");
    return `<li><code>scripts/${name}</code> &mdash; <span class="muted">${SCRIPT_ROLES[key] || SCRIPT_ROLES[name] || "personal script"}</span></li>`;
  }).join("");
}

function renderPackages() {
  const pkgs = (liveState && liveState.packages) || [];
  const cats = ["all", ...new Set(pkgs.map(p => p.category))];

  const catWrap = document.getElementById("pkg-cats");
  catWrap.innerHTML = cats.map(c => `
    <button type="button" class="cat-tab ${c === activeCategory ? "active" : ""}" data-cat="${c}">[${c.toLowerCase()}]</button>
  `).join("");
  for (const btn of catWrap.querySelectorAll("[data-cat]")) {
    btn.addEventListener("click", () => {
      activeCategory = btn.dataset.cat;
      renderPackages();
    });
  }

  const q = document.getElementById("pkg-search").value.trim().toLowerCase();
  const filtered = pkgs.filter(p => {
    if (activeCategory !== "all" && p.category !== activeCategory) return false;
    if (q && !p.name.toLowerCase().includes(q) && !p.category.toLowerCase().includes(q)) return false;
    return true;
  });

  const grid = document.getElementById("pkg-grid");
  grid.innerHTML = filtered.map(p => `
    <div class="pkg-card">
      <div>
        <span class="pkg-name">${p.name}</span>
        <span class="pkg-cat">${p.category}</span>
      </div>
      <span class="${p.installed ? "st-ok" : "st-miss"}">${p.installed ? "[ok]" : "[missing]"}</span>
    </div>
  `).join("");
}

init();
