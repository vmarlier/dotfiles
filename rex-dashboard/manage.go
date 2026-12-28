package main

import (
	"strings"

	tea "github.com/charmbracelet/bubbletea"
	"github.com/charmbracelet/lipgloss"
)

// prompt collects one or more text values before running done.
type prompt struct {
	title  string
	labels []string
	values []string
	idx    int
	done   func(values []string) tea.Cmd
}

func newPrompt(title string, labels, defaults []string, done func([]string) tea.Cmd) *prompt {
	return &prompt{title: title, labels: labels, values: append([]string{}, defaults...), done: done}
}

func (m model) promptKey(msg tea.KeyMsg) (tea.Model, tea.Cmd) {
	p := m.prompt
	switch msg.Type {
	case tea.KeyEsc:
		m.prompt = nil
	case tea.KeyEnter:
		if strings.TrimSpace(p.values[p.idx]) == "" {
			return m, nil
		}
		if p.idx < len(p.values)-1 {
			p.idx++
			return m, nil
		}
		m.prompt = nil
		return m, p.done(p.values)
	case tea.KeyBackspace:
		if r := []rune(p.values[p.idx]); len(r) > 0 {
			p.values[p.idx] = string(r[:len(r)-1])
		}
	case tea.KeyRunes, tea.KeySpace:
		p.values[p.idx] += string(msg.Runes)
	}
	return m, nil
}

func (m model) ask(text string, cmd tea.Cmd) model {
	m.confirm, m.confirmText, m.confirmCmd = true, text, cmd
	return m
}

func (m model) currentWindow() (hereWindow, bool) {
	if m.hcursor < 0 || m.hcursor >= len(m.here.Windows) {
		return hereWindow{}, false
	}
	return m.here.Windows[m.hcursor], true
}

// sessionDir is the project directory of a session, or the home directory.
func (m model) sessionDir(label string) string {
	for _, p := range m.projects {
		if p.Name == label {
			return p.Path
		}
	}
	return homeDir()
}

func result(text string, err error, reload bool) tea.Msg {
	return actionMsg{text: text, err: err, reload: reload}
}

// windowsManage handles the management keys of the windows view.
func (m model) windowsManage(k string) (model, tea.Cmd, bool) {
	w, ok := m.currentWindow()
	switch {
	case k == "r" && ok:
		m.prompt = newPrompt("Rename tab", []string{"name"}, []string{w.Label}, func(v []string) tea.Cmd {
			return func() tea.Msg { return result("renamed tab", renameWindow(w.SessionID, w.ID, v[0]), false) }
		})
	case k == "R" && ok:
		m.prompt = newPrompt("Rename session", []string{"name"}, []string{w.Session}, func(v []string) tea.Cmd {
			return func() tea.Msg { return result("renamed session", renameSession(w.SessionID, v[0]), false) }
		})
	case k == "x" && ok:
		m = m.ask("close tab "+w.Label+"?", func() tea.Msg {
			return result("closed tab", closeWindow(w.SessionID, w.ID), false)
		})
	case k == "X" && ok:
		m = m.ask("close session "+w.Session+" and all its tabs?", func() tea.Msg {
			return result("closed session", killSession(w.SessionID), false)
		})
	case k == "a" && ok:
		dir := m.sessionDir(w.Session)
		return m, func() tea.Msg { return result("added tab to "+w.Session, addTab(w.SessionID, dir), false) }, true
	case k == "A":
		m.prompt = newPrompt("New session", []string{"name", "directory"}, []string{"", "~"}, func(v []string) tea.Cmd {
			return func() tea.Msg {
				_, err := createSession(v[0], expand(v[1]))
				return result("created session "+v[0], err, false)
			}
		})
	default:
		return m, nil, false
	}
	return m, nil, true
}

// projectsManage handles the management keys of the projects view.
func (m model) projectsManage(k string) (model, tea.Cmd, bool) {
	p, ok := m.selected()
	switch {
	case k == "a":
		sec := "vmarlier"
		if ok {
			sec = p.Section
		}
		m.prompt = newPrompt("Add project", []string{"name", "path", "section"}, []string{"", "~/Git/", sec}, func(v []string) tea.Cmd {
			return func() tea.Msg {
				return result("added project "+v[0], addProject(Project{Name: v[0], Path: v[1], Section: v[2]}), true)
			}
		})
	case k == "R" && ok:
		m.prompt = newPrompt("Rename project", []string{"name"}, []string{p.Name}, func(v []string) tea.Cmd {
			return func() tea.Msg {
				if err := renameProject(p.Name, v[0]); err != nil {
					return result("", err, false)
				}
				if s := m.sessions[p.Name]; s != nil {
					if err := renameSession(s.ID, v[0]); err != nil {
						return result("", err, true)
					}
				}
				return result("renamed project to "+v[0], nil, true)
			}
		})
	case k == "X" && ok:
		m = m.ask("remove project "+p.Name+" from the list? (its session stays)", func() tea.Msg {
			return result("removed project "+p.Name, removeProject(p.Name), true)
		})
	default:
		return m, nil, false
	}
	return m, nil, true
}

func reloadConfig() tea.Msg {
	cfg, err := loadConfig(configPath())
	return cfgMsg{cfg, err}
}

// overlay renders the active prompt or confirmation, if any.
func (m model) overlay() string {
	if m.prompt != nil {
		p := m.prompt
		var parts []string
		for i, l := range p.labels {
			v := p.values[i]
			if i == p.idx {
				v += "▏"
			}
			parts = append(parts, dim.Render(l+": ")+v)
		}
		return title.Render(p.title+"  ") + strings.Join(parts, "  ") + dim.Render("   enter next/confirm · esc cancel")
	}
	if m.confirm {
		return lipgloss.NewStyle().Foreground(bad).Render(m.confirmText + " y/N")
	}
	return ""
}
