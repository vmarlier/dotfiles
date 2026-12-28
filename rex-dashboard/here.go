package main

import (
	"encoding/json"
	"errors"
	"fmt"
	"net/url"
	"os"
	"strings"

	tea "github.com/charmbracelet/bubbletea"
	"github.com/charmbracelet/lipgloss"
)

// hereWindow is a tab of the session the dashboard was opened from.
type hereWindow struct {
	ID, Label, Focused string
	Active             bool
	SessionID, Session string
	Origin             bool
}

// hereInfo holds every window of every session, flattened in session order
// with the session of the current pane first. SessionID is that session.
type hereInfo struct {
	SessionID, Label string
	Windows          []hereWindow
}

type hereMsg struct {
	info hereInfo
	err  error
}

// loadHere finds the session and window of the block the dashboard floats over.
func loadHere() tea.Msg {
	anchor := os.Getenv("REXDASH_ANCHOR")
	if anchor == "" {
		return hereMsg{err: errors.New("not launched from Rex (Cmd+Shift+O): no anchor pane")}
	}
	out, err := run("ls", "--json")
	if err != nil {
		return hereMsg{err: err}
	}
	var ls struct {
		Sessions []struct {
			ID    string `json:"session_id"`
			Label string `json:"label"`
		} `json:"sessions"`
	}
	if err := json.Unmarshal(out, &ls); err != nil {
		return hereMsg{err: err}
	}
	var info hereInfo
	var rest []hereWindow
	for _, s := range ls.Sessions {
		raw, err := run("session", "inspect", s.ID, "--json")
		if err != nil {
			continue
		}
		var v struct {
			Active  string `json:"active_window_id"`
			Windows []struct {
				ID      string `json:"window_id"`
				Label   string `json:"label"`
				Focused string `json:"focused_block_id"`
			} `json:"windows"`
		}
		if err := json.Unmarshal(raw, &v); err != nil {
			return hereMsg{err: err}
		}
		origin := strings.Contains(string(raw), anchor)
		if origin {
			info.SessionID, info.Label = s.ID, s.Label
		}
		for _, w := range v.Windows {
			hw := hereWindow{w.ID, w.Label, w.Focused, w.ID == v.Active, s.ID, s.Label, origin}
			if origin {
				info.Windows = append(info.Windows, hw)
			} else {
				rest = append(rest, hw)
			}
		}
	}
	if info.SessionID == "" {
		return hereMsg{err: errors.New("session of the current pane not found")}
	}
	info.Windows = append(info.Windows, rest...)
	return hereMsg{info: info}
}

// splitTool opens the tool in a new pane next to the anchor pane.
func splitTool(sessionID, anchor, direction string, t Tool) error {
	args := []string{"split", "-s", sessionID, "-b", anchor, "--split", direction, "--label", t.Title}
	if dir := blockDir(sessionID, anchor); dir != "" {
		args = append(args, "-c", dir)
	}
	if len(t.Command) > 0 {
		args = append(args, "--")
		args = append(args, t.Command...)
	}
	_, err := run(args...)
	return err
}

func (m model) hereKey(k string) (tea.Model, tea.Cmd) {
	h := m.here
	switch k {
	case "tab", "esc", "q":
		if k == "tab" {
			m.view = viewProjects
			return m, nil
		}
		return m, tea.Quit
	case "up", "k", "ctrl+p":
		return m.move("up")
	case "down", "j", "ctrl+n":
		return m.move("down")
	case "G":
		m.hcursor = len(h.Windows) - 1
	case "g":
		if m.gPending {
			m.hcursor, m.gPending = 0, false
			return m, nil
		}
		m.gPending = true
		return m, nil
	case "enter":
		if m.hcursor < len(h.Windows) {
			w := h.Windows[m.hcursor]
			return m, func() tea.Msg {
				if err := selectSession(w.SessionID, w.ID); err != nil {
					return actionMsg{err: err}
				}
				return actionMsg{text: "switched", quit: true}
			}
		}
	default:
		// Lowercase tool key splits right, uppercase splits below.
		for i := range m.cfg.Tools {
			t := m.cfg.Tools[i]
			dir := ""
			switch k {
			case t.Key:
				dir = "right"
			case strings.ToUpper(t.Key):
				dir = "below"
			}
			if dir == "" {
				continue
			}
			anchor := os.Getenv("REXDASH_ANCHOR")
			winID := ""
			for _, w := range h.Windows {
				if w.Origin && (strings.Contains(w.Focused, anchor) || w.Active) {
					winID = w.ID
				}
			}
			return m, func() tea.Msg {
				if err := splitTool(h.SessionID, anchor, dir, t); err != nil {
					return actionMsg{err: err}
				}
				if err := selectSession(h.SessionID, winID); err != nil {
					return actionMsg{err: err}
				}
				return actionMsg{text: "opened " + t.Title, quit: true}
			}
		}
	}
	m.gPending = false
	return m, nil
}

func (m model) hereView() string {
	h := m.here
	var rows []string
	last := ""
	for i, w := range h.Windows {
		if w.Session != last {
			if last != "" {
				rows = append(rows, "")
			}
			head := strings.ToUpper(w.Session)
			if w.Origin {
				head += " · CURRENT"
			}
			rows = append(rows, section.Render(head))
			last = w.Session
		}
		mark := "  "
		if w.Active {
			mark = "● "
		}
		line := fmt.Sprintf("%s%s", mark, truncate(w.Label, 34))
		if i == m.hcursor {
			line = sel.Render(padRight(line, 38))
		}
		rows = append(rows, line)
	}
	if len(rows) == 0 {
		rows = []string{dim.Render("no windows")}
	}
	tabs := panel.Width(40).Render(section.Render("SESSIONS & WINDOWS") + "\n\n" + strings.Join(rows, "\n"))
	var tl []string
	tl = append(tl, section.Render("OPEN IN CURRENT WINDOW"), "", dim.Render("key → pane right · SHIFT+key → pane below"), "")
	for _, t := range m.cfg.Tools {
		tl = append(tl, fmt.Sprintf("  %s  %s", title.Render(t.Key), t.Title))
	}
	tools := panel.Width(40).Render(strings.Join(tl, "\n"))
	body := lipgloss.JoinHorizontal(lipgloss.Top, tabs, " ", tools)
	help := dim.Render("↑↓/jk g/G move · enter go · key split here · a add tab · A new session · r/R rename tab/session · x/X close tab/session · tab projects · q quit")
	if o := m.overlay(); o != "" {
		help = o
	}
	if m.hereErr != "" {
		help = lipgloss.NewStyle().Foreground(bad).Render(m.hereErr) + "\n" + help
	}
	return lipgloss.JoinVertical(lipgloss.Left, title.Render(" Windows")+dim.Render("   (tab: projects)"), "", body, "", help)
}

// blockDir is the working directory of a terminal block, or "" if unknown.
func blockDir(sessionID, block string) string {
	out, err := run("do", "-s", sessionID, "com.superlogical.terminal.pwd", "-b", block, "--json")
	if err != nil {
		return ""
	}
	var v struct {
		Pwd string `json:"pwd"`
	}
	if json.Unmarshal(out, &v) != nil {
		return ""
	}
	u, err := url.Parse(v.Pwd)
	if err != nil || u.Scheme != "file" {
		return ""
	}
	return u.Path
}
