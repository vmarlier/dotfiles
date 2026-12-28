package main

import (
	"fmt"
	"os"
	"os/exec"
	"strings"

	tea "github.com/charmbracelet/bubbletea"
	"github.com/charmbracelet/lipgloss"
)

var (
	accent  = lipgloss.Color("#7aa2f7")
	muted   = lipgloss.Color("#6b7089")
	good    = lipgloss.Color("#9ece6a")
	warn    = lipgloss.Color("#e0af68")
	bad     = lipgloss.Color("#f7768e")
	title   = lipgloss.NewStyle().Bold(true).Foreground(accent)
	section = lipgloss.NewStyle().Bold(true).Foreground(muted)
	dim     = lipgloss.NewStyle().Foreground(muted)
	sel     = lipgloss.NewStyle().Bold(true).Foreground(lipgloss.Color("#1a1b26")).Background(accent)
	panel   = lipgloss.NewStyle().Border(lipgloss.RoundedBorder()).BorderForeground(muted).Padding(0, 1)
)

const (
	viewProjects = iota
	viewHere
)

type gitInfo struct {
	branch string
	dirty  int
}

type (
	sessionsMsg struct {
		sessions map[string]*Session
		err      error
	}
	gitMsg struct {
		path string
		info gitInfo
	}
	actionMsg struct {
		text string
		err  error
		quit bool
		// reload re-reads the config file after an edit.
		reload bool
	}
	cfgMsg struct {
		cfg *Config
		err error
	}
)

type model struct {
	cfg         *Config
	projects    []Project
	sessions    map[string]*Session
	git         map[string]gitInfo
	cursor      int
	view        int
	here        hereInfo
	hcursor     int
	hereErr     string
	gPending    bool
	confirm     bool
	confirmText string
	confirmCmd  tea.Cmd
	prompt      *prompt
	status      string
	statusErr   bool
	width       int
	height      int
}

func newModel(cfg *Config) model {
	mm := model{cfg: cfg, projects: cfg.AllProjects(), git: map[string]gitInfo{}}
	if os.Getenv("REXDASH_VIEW") == "windows" {
		mm.view = viewHere
	}
	return mm
}

func (m model) Init() tea.Cmd {
	cmds := []tea.Cmd{refreshSessions, loadHere}
	for _, p := range m.projects {
		cmds = append(cmds, loadGit(p.Path))
	}
	return tea.Batch(cmds...)
}

func refreshSessions() tea.Msg {
	s, err := listSessions()
	return sessionsMsg{s, err}
}

func loadGit(path string) tea.Cmd {
	return func() tea.Msg {
		out, err := exec.Command("git", "-C", path, "rev-parse", "--abbrev-ref", "HEAD").Output()
		if err != nil {
			return gitMsg{path: path}
		}
		info := gitInfo{branch: strings.TrimSpace(string(out))}
		if st, err := exec.Command("git", "-C", path, "status", "--porcelain").Output(); err == nil {
			info.dirty = strings.Count(string(st), "\n")
		}
		return gitMsg{path: path, info: info}
	}
}

func (m model) visible() []int {
	idx := make([]int, len(m.projects))
	for i := range idx {
		idx[i] = i
	}
	return idx
}

func (m model) selected() (Project, bool) {
	v := m.visible()
	if len(v) == 0 {
		return Project{}, false
	}
	if m.cursor >= len(v) {
		return Project{}, false
	}
	return m.projects[v[m.cursor]], true
}

func (m model) Update(msg tea.Msg) (tea.Model, tea.Cmd) {
	switch msg := msg.(type) {
	case tea.WindowSizeMsg:
		m.width, m.height = msg.Width, msg.Height
	case sessionsMsg:
		if msg.err != nil {
			m.status, m.statusErr = "rex: "+msg.err.Error(), true
		} else {
			m.sessions = msg.sessions
		}
	case hereMsg:
		m.here = msg.info
		m.hereErr = ""
		if msg.err != nil {
			m.hereErr = msg.err.Error()
		}
		for i, w := range m.here.Windows {
			if w.Active && w.Origin {
				m.hcursor = i
			}
		}
	case gitMsg:
		m.git[msg.path] = msg.info
	case actionMsg:
		m.status, m.statusErr = msg.text, msg.err != nil
		if msg.err != nil {
			m.status = msg.err.Error()
			return m, refreshSessions
		}
		if msg.quit {
			return m, tea.Quit
		}
		cmds := []tea.Cmd{refreshSessions, loadHere}
		if msg.reload {
			cmds = append(cmds, reloadConfig)
		}
		return m, tea.Batch(cmds...)
	case cfgMsg:
		if msg.err != nil {
			m.status, m.statusErr = msg.err.Error(), true
		} else {
			m.cfg, m.projects = msg.cfg, msg.cfg.AllProjects()
			if m.cursor >= len(m.projects) {
				m.cursor = len(m.projects) - 1
			}
			for _, p := range m.projects {
				if _, ok := m.git[p.Path]; !ok {
					return m, loadGit(p.Path)
				}
			}
		}
	case tea.KeyMsg:
		return m.key(msg)
	}
	return m, nil
}

func (m model) key(msg tea.KeyMsg) (tea.Model, tea.Cmd) {
	k := msg.String()
	if k == "ctrl+c" {
		return m, tea.Quit
	}
	if m.prompt != nil {
		return m.promptKey(msg)
	}
	if m.confirm {
		cmd := m.confirmCmd
		m.confirm, m.confirmCmd = false, nil
		if k == "y" {
			return m, cmd
		}
		return m, nil
	}
	if k == "tab" && m.view == viewProjects {
		m.view = viewHere
		m.gPending = false
		return m, loadHere
	}
	if m.view == viewHere {
		if nm, cmd, ok := m.windowsManage(k); ok {
			return nm, cmd
		}
		return m.hereKey(k)
	}
	if nm, cmd, ok := m.projectsManage(k); ok {
		return nm, cmd
	}

	switch k {
	case "q", "esc":
		return m, tea.Quit
	case "up", "k", "ctrl+p":
		return m.move("up")
	case "down", "j", "ctrl+n":
		return m.move("down")
	case "G":
		m.cursor = len(m.visible()) - 1
	case "g":
		if m.gPending {
			m.cursor, m.gPending = 0, false
			return m, nil
		}
		m.gPending = true
		return m, nil
	case "r":
		return m, refreshSessions
	case "x":
		if p, ok := m.selected(); ok && m.sessions[p.Name] != nil {
			s := m.sessions[p.Name]
			m = m.ask("close session "+p.Name+"?", func() tea.Msg {
				return result("closed session "+p.Name, killSession(s.ID), false)
			})
		}
	case "enter":
		if p, ok := m.selected(); ok {
			return m, openProject(p, nil)
		}
	default:
		for i := range m.cfg.Tools {
			t := m.cfg.Tools[i]
			if t.Key == k {
				if p, ok := m.selected(); ok {
					return m, openProject(p, &t)
				}
			}
		}
	}
	m.gPending = false
	return m, nil
}

func (m model) move(k string) (tea.Model, tea.Cmd) {
	m.gPending = false
	if m.view == viewHere {
		if k == "up" && m.hcursor > 0 {
			m.hcursor--
		} else if k == "down" && m.hcursor < len(m.here.Windows)-1 {
			m.hcursor++
		}
		return m, nil
	}
	n := len(m.visible())
	if k == "up" || k == "k" {
		if m.cursor > 0 {
			m.cursor--
		}
	} else if m.cursor < n-1 {
		m.cursor++
	}
	return m, nil
}

// openProject makes sure the project's session exists, optionally opens a tool
// tab in it, then asks the app to show it.
func openProject(p Project, t *Tool) tea.Cmd {
	return func() tea.Msg {
		sessions, err := listSessions()
		if err != nil {
			return actionMsg{err: err}
		}
		id := ""
		if s := sessions[p.Name]; s != nil {
			id = s.ID
		} else if id, err = createSession(p.Name, p.Path); err != nil {
			return actionMsg{err: err}
		}
		windowID := ""
		if t != nil {
			if windowID, err = openTool(id, *t, p.Path); err != nil {
				return actionMsg{err: err}
			}
		}
		if err := selectSession(id, windowID); err != nil {
			return actionMsg{err: err}
		}
		return actionMsg{text: "opened " + p.Name, quit: true}
	}
}

func (m model) View() string {
	if m.width == 0 {
		return ""
	}
	if m.view == viewHere {
		return m.hereView()
	}
	listW := m.width * 45 / 100
	if listW < 30 {
		listW = 30
	}
	detailW := m.width - listW - 6
	if detailW < 20 {
		detailW = 20
	}
	body := lipgloss.JoinHorizontal(lipgloss.Top, m.listView(listW), " ", m.detailView(detailW))
	return lipgloss.JoinVertical(lipgloss.Left, title.Render(" Projects")+dim.Render("   (tab: windows)"), "", body, "", m.footer())
}

func (m model) listView(w int) string {
	v := m.visible()
	rows := []string{}
	cursorRow := 0
	last := ""
	for pos, i := range v {
		p := m.projects[i]
		if p.Section != last {
			if last != "" {
				rows = append(rows, "")
			}
			rows = append(rows, section.Render(strings.ToUpper(p.Section)))
			last = p.Section
		}
		plain := "  "
		dot := plain
		if m.sessions[p.Name] != nil {
			plain = "● "
			dot = lipgloss.NewStyle().Foreground(good).Render(plain)
		}
		line := dot + truncate(p.Name, w-4)
		if pos == m.cursor {
			cursorRow = len(rows)
			line = sel.Render(padRight(plain+truncate(p.Name, w-4), w-2))
		}
		rows = append(rows, line)
	}
	if len(v) == 0 {
		rows = append(rows, dim.Render("no match"))
	}
	height := m.height - 8
	if height < 5 {
		height = 5
	}
	start := 0
	if cursorRow >= height {
		start = cursorRow - height + 1
	}
	end := start + height
	if end > len(rows) {
		end = len(rows)
	}
	return panel.Width(w).Height(height).Render(strings.Join(rows[start:end], "\n"))
}

func (m model) detailView(w int) string {
	height := m.height - 8
	if height < 5 {
		height = 5
	}
	p, ok := m.selected()
	if !ok {
		return panel.Width(w).Height(height).Render(dim.Render("nothing selected"))
	}
	lines := []string{title.Render(p.Name), dim.Render(strings.Replace(p.Path, homeDir(), "~", 1)), ""}
	if g, ok := m.git[p.Path]; ok && g.branch != "" {
		state := lipgloss.NewStyle().Foreground(good).Render("clean")
		if g.dirty > 0 {
			state = lipgloss.NewStyle().Foreground(warn).Render(fmt.Sprintf("%d changed", g.dirty))
		}
		lines = append(lines, "branch  "+g.branch+"  "+state)
	}
	if s := m.sessions[p.Name]; s != nil {
		lines = append(lines, "session "+lipgloss.NewStyle().Foreground(good).Render("open"))
		for _, w := range s.Windows {
			lines = append(lines, dim.Render("  tab ")+w)
		}
	} else {
		lines = append(lines, "session "+dim.Render("not started"))
	}
	lines = append(lines, "", section.Render("OPEN"))
	for _, t := range m.cfg.Tools {
		lines = append(lines, fmt.Sprintf("  %s  %s", title.Render(t.Key), t.Title))
	}
	return panel.Width(w).Height(height).Render(strings.Join(lines, "\n"))
}

func (m model) footer() string {
	if o := m.overlay(); o != "" {
		return o
	}
	help := dim.Render("↑↓/jk g/G move · tab windows · enter open · s/c/p/o/n tool · a add · R rename · X remove · x close session · r refresh · q quit")
	if m.status != "" {
		c := good
		if m.statusErr {
			c = bad
		}
		return lipgloss.NewStyle().Foreground(c).Render(m.status) + "\n" + help
	}
	return help
}

func homeDir() string {
	h, _ := os.UserHomeDir()
	return h
}

func truncate(s string, n int) string {
	r := []rune(s)
	if n > 1 && len(r) > n {
		return string(r[:n-1]) + "…"
	}
	return s
}

func padRight(s string, n int) string {
	if d := n - lipgloss.Width(s); d > 0 {
		return s + strings.Repeat(" ", d)
	}
	return s
}
