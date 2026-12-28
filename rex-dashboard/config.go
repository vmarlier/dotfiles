package main

import (
	"fmt"
	"os"
	"path/filepath"
	"sort"
	"strings"

	"github.com/BurntSushi/toml"
)

type Project struct {
	Name    string `toml:"name"`
	Path    string `toml:"path"`
	Section string `toml:"section"`
}

// Scan lists the sub-directories of Dir. With Prefix, only matching names are
// kept and shown without it ("__" becomes "/"); without it, names starting
// with ExcludePrefix are skipped.
type Scan struct {
	Dir           string `toml:"dir"`
	Section       string `toml:"section"`
	Prefix        string `toml:"prefix"`
	ExcludePrefix string `toml:"exclude_prefix"`
}

type Tool struct {
	ID      string   `toml:"id"`
	Key     string   `toml:"key"`
	Title   string   `toml:"title"`
	Command []string `toml:"command"`
}

type Config struct {
	SectionOrder []string  `toml:"section_order"`
	Projects     []Project `toml:"project"`
	Scans        []Scan    `toml:"scan"`
	Tools        []Tool    `toml:"tool"`
}

func expand(p string) string {
	if p == "~" || strings.HasPrefix(p, "~/") {
		home, _ := os.UserHomeDir()
		return filepath.Join(home, strings.TrimPrefix(p, "~"))
	}
	return p
}

func configPath() string {
	if p := os.Getenv("REXDASH_CONFIG"); p != "" {
		return p
	}
	home, _ := os.UserHomeDir()
	return filepath.Join(home, ".config", "rexdash", "projects.toml")
}

func loadConfig(path string) (*Config, error) {
	var c Config
	if _, err := toml.DecodeFile(path, &c); err != nil {
		return nil, fmt.Errorf("read %s: %w", path, err)
	}
	return &c, nil
}

// AllProjects returns the static projects followed by the scanned ones, keeping
// the configured section order and sorting each scan alphabetically.
func (c *Config) AllProjects() []Project {
	var out []Project
	for _, p := range c.Projects {
		p.Path = expand(p.Path)
		out = append(out, p)
	}
	for _, s := range c.Scans {
		entries, err := os.ReadDir(expand(s.Dir))
		if err != nil {
			continue
		}
		var found []Project
		for _, e := range entries {
			path := filepath.Join(expand(s.Dir), e.Name())
			if info, err := os.Stat(path); err != nil || !info.IsDir() {
				continue
			}
			name := e.Name()
			switch {
			case s.Prefix != "":
				if !strings.HasPrefix(name, s.Prefix) {
					continue
				}
				name = strings.ReplaceAll(strings.TrimPrefix(name, s.Prefix), "__", "/")
			case s.ExcludePrefix != "" && strings.HasPrefix(name, s.ExcludePrefix):
				continue
			}
			found = append(found, Project{Name: name, Path: path, Section: s.Section})
		}
		sort.Slice(found, func(i, j int) bool { return found[i].Path < found[j].Path })
		out = append(out, found...)
	}
	rank := func(section string) int {
		for i, s := range c.SectionOrder {
			if s == section {
				return i
			}
		}
		return len(c.SectionOrder)
	}
	sort.SliceStable(out, func(i, j int) bool { return rank(out[i].Section) < rank(out[j].Section) })
	return out
}
