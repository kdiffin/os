// Void Linux OS dependency map — pure vanilla JS

const LAYERS = [
  { id: "init",     num: "00", label: "init & daemons" },
  { id: "display",  num: "01", label: "xorg & i3 wm" },
  { id: "desktop",  num: "02", label: "desktop tools" },
  { id: "terminal", num: "03", label: "terminal & shell" },
  { id: "cli",      num: "04", label: "cli & dev tools" },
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
    desc: "System IPC message bus and login session manager required by PipeWire, NetworkManager, and desktop tools.",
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
    id: "pipewire", layer: "init", name: "pipewire", role: "audio router",
    desc: "Modern audio stack started by i3 alongside wireplumber session manager.",
    config: "~/os/config/i3/config",
    keys: ["pamixer -i 5", "pamixer -t"],
    deps: ["dbus"]
  },
  {
    id: "docker", layer: "init", name: "docker", role: "containers",
    desc: "Container engine managed by runit; user kdiffin is in the docker group.",
    config: "~/os/runit/services.txt",
    keys: ["docker ps", "docker-compose up"],
    deps: ["runit"]
  },

  // Layer 1: xorg & i3
  {
    id: "xinit", layer: "display", name: "xinit / .xinitrc", role: "x11 session entry",
    desc: "Launched by startx; sets solid #2e2e2e background via xsetroot and execs i3.",
    config: "~/os/config/xinit/.xinitrc -> ~/.xinitrc",
    keys: ["startx"],
    deps: ["dbus"]
  },
  {
    id: "xorg", layer: "display", name: "xorg-minimal", role: "x11 display server",
    desc: "Minimal X11 graphics server with xrandr and xsetroot.",
    config: "~/os/config/xinit/.xinitrc",
    keys: ["xrandr", "xsetroot -solid #2e2e2e"],
    deps: ["xinit"]
  },
  {
    id: "i3", layer: "display", name: "i3", role: "tiling window mgr",
    desc: "Keyboard-driven tiling WM with 1px gray borders and Super (Mod4) bindings.",
    config: "~/os/config/i3/config -> ~/.config/i3/config",
    keys: ["Super+Return terminal", "Super+d dmenu", "Super+b/v split", "Super+Shift+q kill", "Super+Shift+r restart"],
    deps: ["xorg", "pipewire"]
  },

  // Layer 2: desktop utilities attached to i3
  {
    id: "dmenu", layer: "desktop", name: "dmenu", role: "app launcher",
    desc: "Minimal gray/white command launcher spawned from i3.",
    config: "~/os/config/i3/config",
    keys: ["Super+d"],
    deps: ["i3"]
  },
  {
    id: "i3status", layer: "desktop", name: "i3status", role: "bottom status bar",
    desc: "Minimal bottom bar showing Wi-Fi, volume, battery, memory, and clock.",
    config: "~/os/config/i3status/config -> ~/.config/i3status/config",
    keys: ["Super+Shift+r (reload bar)"],
    deps: ["i3", "networkmanager", "pipewire"]
  },
  {
    id: "dunst", layer: "desktop", name: "dunst", role: "notifications",
    desc: "Sharp-cornered gray/white notification daemon for notify-send alerts.",
    config: "~/os/config/dunst/dunstrc -> ~/.config/dunst/dunstrc",
    keys: ["notify-send 'Title' 'Body'"],
    deps: ["i3", "dbus"],
    pkg: "dunst"
  },
  {
    id: "i3lock", layer: "desktop", name: "i3lock", role: "screen locker",
    desc: "Minimal solid #2e2e2e screen lock.",
    config: "~/os/config/i3/config",
    keys: ["Super+Shift+x"],
    deps: ["i3"],
    pkg: "i3lock"
  },
  {
    id: "maim", layer: "desktop", name: "maim + xclip", role: "screenshots",
    desc: "Captures screen or drag-selection directly into X11 clipboard.",
    config: "~/os/config/i3/config",
    keys: ["Super+Shift+s (select)", "Print (full screen)"],
    deps: ["i3", "dunst"],
    pkg: "maim"
  },
  {
    id: "hwkeys", layer: "desktop", name: "pamixer + brightnessctl", role: "audio & backlight",
    desc: "Laptop volume and intel_backlight brightness key handlers.",
    config: "~/os/config/i3/config",
    keys: ["XF86Audio*", "XF86MonBrightness*"],
    deps: ["i3", "pipewire"],
    pkg: "brightnessctl"
  },

  // Layer 3: terminal & shell
  {
    id: "ghostty", layer: "terminal", name: "ghostty", role: "gpu terminal",
    desc: "Minimal Void gray/white terminal (#242424/#e6e6e6) with no titlebar and hidden tabs.",
    config: "~/os/config/ghostty/config -> ~/.config/ghostty/config",
    keys: ["Super+Return", "Ctrl+Shift+, (reload)"],
    deps: ["i3"],
    pkg: "ghostty"
  },
  {
    id: "tmux", layer: "terminal", name: "tmux", role: "multiplexer",
    desc: "Persistent terminal sessions with Void gray/white bar, vim pane nav, and fzf session switcher.",
    config: "~/os/config/tmux/tmux.conf -> ~/.config/tmux/tmux.conf",
    keys: ["prefix+|", "prefix+-", "prefix+h/j/k/l", "prefix+f (sessions)"],
    deps: ["ghostty"],
    pkg: "tmux"
  },
  {
    id: "bash", layer: "terminal", name: "bash", role: "interactive shell",
    desc: "Minimal Void PS1 (trimmed path, git branch, dirty *, exit color), aliases, and tool hooks.",
    config: "~/os/config/bash/.bashrc -> ~/.bashrc",
    keys: ["source ~/.bashrc", "ll / lt / catp / lg", "ff / frg"],
    deps: ["ghostty", "tmux"],
    pkg: "bash-completion"
  },

  // Layer 4: CLI & dev tools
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
    desc: "Fast recursive code search wired into frg for live grep -> nvim jump.",
    config: "~/os/config/bash/.bashrc",
    keys: ["rg <pattern>", "frg <pattern>"],
    deps: ["bash", "fzf"],
    pkg: "ripgrep"
  },
  {
    id: "nvim", layer: "cli", name: "neovim", role: "code editor",
    desc: "LazyVim-based editor set as default EDITOR and VISUAL.",
    config: "~/os/config/nvim/ -> ~/.config/nvim/",
    keys: ["nvim", "ff", "frg"],
    deps: ["bash", "rg", "fzf"],
    pkg: "neovim"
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
    id: "obsidian", layer: "cli", name: "obsidian (flatpak)", role: "notes vault",
    desc: "User-scoped Flatpak install from Flathub.",
    config: "flatpak --user (md.obsidian.Obsidian)",
    keys: ["flatpak run md.obsidian.Obsidian"],
    deps: ["i3", "dbus"],
    pkg: "flatpak"
  },

  // Layer 5: dotfiles & reconciliation
  {
    id: "bootstrap", layer: "dotfiles", name: "bootstrap.sh", role: "installer & linker",
    desc: "Installs xbps packages, enables runit services, installs Flatpak Obsidian, and symlinks ~/os/config/*.",
    config: "~/os/bootstrap.sh",
    keys: ["./bootstrap.sh", "./bootstrap.sh --links"],
    deps: ["git", "runit"]
  },
  {
    id: "reconcile", layer: "dotfiles", name: "os-reconcile", role: "drift & sync loop",
    desc: "Checks symlinks, detects package/service drift, and commits dotfiles safely to ~/os.",
    config: "~/os/bin/os-reconcile",
    keys: ["os-reconcile --status", "os-reconcile --sync", "os-reconcile --watch"],
    deps: ["bootstrap", "git", "bash"]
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
  dbus: "IPC message bus for desktop & PipeWire",
  elogind: "seat & login session management",
  NetworkManager: "Wi-Fi and ethernet management",
  chronyd: "NTP system clock synchronization",
  "socklog-unix": "local system log daemon",
  nanoklogd: "kernel log reader",
  sshd: "OpenSSH server",
  docker: "container runtime daemon"
};

const SCRIPT_ROLES = {
  "os-reconcile": "verify symlinks, detect drift, and sync dotfiles to git",
  "os-map": "launch this Go system-map web app on 127.0.0.1:8080"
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

  // Default highlight i3 so the user immediately sees edges working
  selectNode("i3");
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
  el.textContent = `[pkgs ${okPkgs}/${pkgs.length}] [svcs ${okSvcs}/${svcs.length}] [links ${okLinks}/${links.length}]`;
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
  list.innerHTML = scripts.map(name => `
    <li><code>${name}</code> &mdash; <span class="muted">${SCRIPT_ROLES[name] || "personal script"}</span></li>
  `).join("");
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
