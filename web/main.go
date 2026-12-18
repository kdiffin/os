package main

import (
	"bufio"
	"bytes"
	"embed"
	"encoding/json"
	"flag"
	"fmt"
	"io/fs"
	"log"
	"net/http"
	"os"
	"os/exec"
	"path/filepath"
	"sort"
	"strings"
)

//go:embed static/*
var staticFiles embed.FS

type PackageInfo struct {
	Name      string `json:"name"`
	Category  string `json:"category"`
	Installed bool   `json:"installed"`
}

type ServiceInfo struct {
	Name    string `json:"name"`
	Enabled bool   `json:"enabled"`
}

type LinkInfo struct {
	Name   string `json:"name"`
	Source string `json:"source"`
	Target string `json:"target"`
	Linked bool   `json:"linked"`
}

type SystemConfigInfo struct {
	Name      string `json:"name"`
	Source    string `json:"source"`
	Target    string `json:"target"`
	Installed bool   `json:"installed"`
	Synced    bool   `json:"synced"`
}

type SystemState struct {
	RepoDir       string             `json:"repoDir"`
	Packages      []PackageInfo      `json:"packages"`
	Services      []ServiceInfo      `json:"services"`
	Links         []LinkInfo         `json:"links"`
	SystemConfigs []SystemConfigInfo `json:"systemConfigs"`
	Scripts       []string           `json:"scripts"`
}

func main() {
	home, _ := os.UserHomeDir()
	defaultRepo := filepath.Join(home, "os")

	addr := flag.String("addr", "127.0.0.1:8080", "HTTP listen address")
	repoDir := flag.String("repo", defaultRepo, "Path to ~/os repository")
	exportPath := flag.String("export", "", "Write system state JSON to file and exit")
	flag.Parse()

	if *exportPath != "" {
		state := collectState(*repoDir, home)
		data, err := json.MarshalIndent(state, "", "  ")
		if err != nil {
			log.Fatal(err)
		}
		if *exportPath == "-" {
			fmt.Println(string(data))
			return
		}
		if err := os.WriteFile(*exportPath, data, 0o644); err != nil {
			log.Fatal(err)
		}
		fmt.Printf("exported state to %s\n", *exportPath)
		return
	}

	sub, err := fs.Sub(staticFiles, "static")
	if err != nil {
		log.Fatal(err)
	}

	mux := http.NewServeMux()
	mux.HandleFunc("/api/state", func(w http.ResponseWriter, r *http.Request) {
		state := collectState(*repoDir, home)
		w.Header().Set("Content-Type", "application/json; charset=utf-8")
		w.Header().Set("Cache-Control", "no-store")
		_ = json.NewEncoder(w).Encode(state)
	})
	mux.Handle("/", http.FileServer(http.FS(sub)))

	log.Printf("void-os system map listening on http://%s (repo: %s)", *addr, *repoDir)
	log.Fatal(http.ListenAndServe(*addr, mux))
}

func collectState(repoDir, home string) SystemState {
	installed := getInstalledPackages()
	return SystemState{
		RepoDir:       repoDir,
		Packages:      parsePackages(filepath.Join(repoDir, "packages", "xbps.txt"), installed),
		Services:      parseServices(filepath.Join(repoDir, "runit", "services.txt")),
		Links:         inspectLinks(repoDir, home),
		SystemConfigs: inspectSystemConfigs(repoDir),
		Scripts:       listScripts(filepath.Join(repoDir, "scripts")),
	}
}

func getInstalledPackages() map[string]bool {
	out, err := exec.Command("xbps-query", "-l").Output()
	res := make(map[string]bool)
	if err != nil {
		return res
	}
	sc := bufio.NewScanner(strings.NewReader(string(out)))
	for sc.Scan() {
		fields := strings.Fields(sc.Text())
		if len(fields) < 2 {
			continue
		}
		pkgVer := fields[1]
		if idx := strings.LastIndex(pkgVer, "-"); idx > 0 {
			res[pkgVer[:idx]] = true
		}
	}
	return res
}

func parsePackages(path string, installed map[string]bool) []PackageInfo {
	f, err := os.Open(path)
	if err != nil {
		return nil
	}
	defer f.Close()

	var pkgs []PackageInfo
	category := "General"
	sc := bufio.NewScanner(f)
	for sc.Scan() {
		line := strings.TrimSpace(sc.Text())
		if line == "" {
			continue
		}
		if strings.HasPrefix(line, "#") {
			category = strings.TrimSpace(strings.TrimPrefix(line, "#"))
			continue
		}
		ok := installed[line]
		if !ok && line == "p7zip" && installed["7zip"] {
			ok = true
		}
		pkgs = append(pkgs, PackageInfo{
			Name:      line,
			Category:  category,
			Installed: ok,
		})
	}
	return pkgs
}

func parseServices(path string) []ServiceInfo {
	f, err := os.Open(path)
	if err != nil {
		return nil
	}
	defer f.Close()

	var svcs []ServiceInfo
	sc := bufio.NewScanner(f)
	for sc.Scan() {
		line := strings.TrimSpace(sc.Text())
		if line == "" || strings.HasPrefix(line, "#") {
			continue
		}
		_, err := os.Stat(filepath.Join("/var/service", line))
		svcs = append(svcs, ServiceInfo{
			Name:    line,
			Enabled: err == nil,
		})
	}
	return svcs
}

func inspectLinks(repoDir, home string) []LinkInfo {
	var links []LinkInfo
	configDir := filepath.Join(repoDir, "config")
	entries, err := os.ReadDir(configDir)
	if err == nil {
		for _, e := range entries {
			if !e.IsDir() {
				continue
			}
			name := e.Name()
			if name == "xinit" || name == "bash" {
				continue
			}
			src := filepath.Join(configDir, name)
			dst := filepath.Join(home, ".config", name)
			links = append(links, LinkInfo{
				Name:   name,
				Source: "~/os/config/" + name,
				Target: "~/.config/" + name,
				Linked: pointsTo(dst, src),
			})
		}
	}

	homePairs := []struct {
		name, relSrc, relDst string
	}{
		{"xinit", "config/xinit/.xinitrc", ".xinitrc"},
		{"bashrc", "config/bash/.bashrc", ".bashrc"},
		{"bash_profile", "config/bash/.bash_profile", ".bash_profile"},
	}
	for _, p := range homePairs {
		src := filepath.Join(repoDir, p.relSrc)
		dst := filepath.Join(home, p.relDst)
		links = append(links, LinkInfo{
			Name:   p.name,
			Source: "~/os/" + p.relSrc,
			Target: "~/" + p.relDst,
			Linked: pointsTo(dst, src),
		})
	}

	sort.Slice(links, func(i, j int) bool {
		return links[i].Name < links[j].Name
	})
	return links
}

func pointsTo(linkPath, expectedTarget string) bool {
	resolved, err := filepath.EvalSymlinks(linkPath)
	if err != nil {
		return false
	}
	expected, err := filepath.EvalSymlinks(expectedTarget)
	if err != nil {
		return false
	}
	return resolved == expected
}

func inspectSystemConfigs(repoDir string) []SystemConfigInfo {
	pairs := []struct {
		name, relSrc, dst string
	}{
		{"tlp", "system/tlp/99-void-minimal.conf", "/etc/tlp.d/99-void-minimal.conf"},
		{"greetd", "system/greetd/config.toml", "/etc/greetd/config.toml"},
		{"touchpad", "system/xorg/30-touchpad.conf", "/etc/X11/xorg.conf.d/30-touchpad.conf"},
	}

	var out []SystemConfigInfo
	for _, p := range pairs {
		srcPath := filepath.Join(repoDir, p.relSrc)
		srcData, srcErr := os.ReadFile(srcPath)
		dstData, dstErr := os.ReadFile(p.dst)
		installed := dstErr == nil
		synced := srcErr == nil && dstErr == nil && bytes.Equal(srcData, dstData)
		out = append(out, SystemConfigInfo{
			Name:      p.name,
			Source:    "~/os/" + p.relSrc,
			Target:    p.dst,
			Installed: installed,
			Synced:    synced,
		})
	}

	sysLinks := []struct {
		name, src, dst string
	}{
		{"pipewire-pulse", "/usr/share/examples/pipewire/20-pipewire-pulse.conf", "/etc/pipewire/pipewire.conf.d/20-pipewire-pulse.conf"},
		{"alsa-pipewire", "/usr/share/alsa/alsa.conf.d/99-pipewire-default.conf", "/etc/alsa/conf.d/99-pipewire-default.conf"},
	}
	for _, s := range sysLinks {
		_, dstErr := os.Stat(s.dst)
		installed := dstErr == nil
		synced := installed && pointsTo(s.dst, s.src)
		if !synced && installed {
			srcData, srcErr := os.ReadFile(s.src)
			dstData, err := os.ReadFile(s.dst)
			synced = srcErr == nil && err == nil && bytes.Equal(srcData, dstData)
		}
		out = append(out, SystemConfigInfo{
			Name:      s.name,
			Source:    s.src,
			Target:    s.dst,
			Installed: installed,
			Synced:    synced,
		})
	}
	return out
}

func listScripts(scriptsDir string) []string {
	entries, err := os.ReadDir(scriptsDir)
	if err != nil {
		return nil
	}
	var out []string
	for _, e := range entries {
		if e.IsDir() {
			continue
		}
		if strings.HasSuffix(e.Name(), ".sh") {
			out = append(out, e.Name())
		}
	}
	sort.Strings(out)
	return out
}
