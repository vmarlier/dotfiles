package main

import (
	"os"
	"path/filepath"
	"strings"
	"testing"
)

func TestScansSplitProjectsAndWorktrees(t *testing.T) {
	dir := t.TempDir()
	for _, d := range []string{"api", "web", "worktree__api__fix-bug"} {
		if err := os.Mkdir(filepath.Join(dir, d), 0o755); err != nil {
			t.Fatal(err)
		}
	}
	if err := os.WriteFile(filepath.Join(dir, "file"), nil, 0o644); err != nil {
		t.Fatal(err)
	}
	c := &Config{Scans: []Scan{
		{Dir: dir, Section: "Repos", ExcludePrefix: "worktree__"},
		{Dir: dir, Section: "Worktrees", Prefix: "worktree__"},
	}}
	got := c.AllProjects()
	want := []string{"api", "web", "api/fix-bug"}
	if len(got) != len(want) {
		t.Fatalf("got %d projects, want %d: %+v", len(got), len(want), got)
	}
	for i, w := range want {
		if got[i].Name != w {
			t.Errorf("project %d = %q, want %q", i, got[i].Name, w)
		}
	}
}

func TestShippedConfigParses(t *testing.T) {
	c, err := loadConfig("projects.toml")
	if err != nil {
		t.Fatal(err)
	}
	if len(c.Projects) == 0 || len(c.Tools) == 0 {
		t.Fatalf("expected projects and tools, got %d and %d", len(c.Projects), len(c.Tools))
	}
}

func TestEditProjects(t *testing.T) {
	path := filepath.Join(t.TempDir(), "projects.toml")
	src := "# keep me\nsection_order = [\"A\"]\n\n[[project]]\nname = \"one\"\npath = \"/tmp/one\"\nsection = \"A\"\n\n[[project]]\nname = \"two\"\npath = \"/tmp/two\"\nsection = \"A\"\n\n[[tool]]\nkey = \"s\"\ntitle = \"Shell\"\n"
	if err := os.WriteFile(path, []byte(src), 0o644); err != nil {
		t.Fatal(err)
	}
	t.Setenv("REXDASH_CONFIG", path)
	if err := addProject(Project{Name: "three", Path: "/tmp/three", Section: "A"}); err != nil {
		t.Fatal(err)
	}
	if err := renameProject("one", "uno"); err != nil {
		t.Fatal(err)
	}
	if err := removeProject("two"); err != nil {
		t.Fatal(err)
	}
	cfg, err := loadConfig(path)
	if err != nil {
		t.Fatal(err)
	}
	var names []string
	for _, p := range cfg.Projects {
		names = append(names, p.Name)
	}
	if strings.Join(names, ",") != "uno,three" || len(cfg.Tools) != 1 {
		t.Fatalf("got projects %v, tools %d", names, len(cfg.Tools))
	}
	if data, _ := os.ReadFile(path); !strings.HasPrefix(string(data), "# keep me") {
		t.Fatal("comment lost")
	}
	if data, _ := os.ReadFile(path); !strings.Contains(string(data), "section = \"A\"\n\n[[tool]]") {
		t.Fatalf("expected a blank line before [[tool]]:\n%s", data)
	}
	if err := removeProject("missing"); err == nil {
		t.Fatal("expected error for unknown project")
	}
}
