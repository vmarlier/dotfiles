package main

import (
	"encoding/json"
	"errors"
	"fmt"
	"os"
	"os/exec"
	"strings"
)

type Session struct {
	ID      string `json:"session_id"`
	Label   string `json:"label"`
	Windows []string
}

// run executes the rex CLI and returns its stdout. Errors carry stderr.
func run(args ...string) ([]byte, error) {
	cmd := exec.Command("rex", args...)
	var stderr strings.Builder
	cmd.Stderr = &stderr
	out, err := cmd.Output()
	if err != nil {
		msg := strings.TrimSpace(stderr.String())
		if msg == "" {
			msg = err.Error()
		}
		return nil, errors.New(msg)
	}
	return out, nil
}

func listSessions() (map[string]*Session, error) {
	out, err := run("ls", "--json")
	if err != nil {
		return nil, err
	}
	var res struct {
		Sessions []*Session `json:"sessions"`
	}
	if err := json.Unmarshal(out, &res); err != nil {
		return nil, err
	}
	byLabel := map[string]*Session{}
	for _, s := range res.Sessions {
		byLabel[s.Label] = s
		if out, err := run("session", "inspect", s.ID, "--json"); err == nil {
			var v struct {
				Windows []struct {
					Label string `json:"label"`
				} `json:"windows"`
			}
			if json.Unmarshal(out, &v) == nil {
				for _, w := range v.Windows {
					s.Windows = append(s.Windows, w.Label)
				}
			}
		}
	}
	return byLabel, nil
}

func createSession(name, dir string) (string, error) {
	out, err := run("new", name, "-c", dir, "--window", "Shell", "--json")
	if err != nil {
		return "", err
	}
	var res struct {
		ID string `json:"session_id"`
	}
	if err := json.Unmarshal(out, &res); err != nil {
		return "", err
	}
	return res.ID, nil
}

// openTool creates a window for the tool and returns its window ID.
func openTool(sessionID string, t Tool, dir string) (string, error) {
	args := []string{"window", "new", t.Title, "-s", sessionID, "-c", dir, "--json"}
	if len(t.Command) > 0 {
		args = append(args, "--")
		args = append(args, t.Command...)
	}
	out, err := run(args...)
	if err != nil {
		return "", err
	}
	var w struct {
		WindowID string `json:"window_id"`
	}
	if err := json.Unmarshal([]byte(out), &w); err != nil {
		return "", err
	}
	return w.WindowID, nil
}

func killSession(id string) error {
	_, err := run("kill", id)
	return err
}

// appClient finds the Rex app showing this terminal's session.
func appClient() (string, error) {
	if c := os.Getenv("REX_CLIENT"); c != "" {
		return c, nil
	}
	args := []string{"client", "ls", "--json"}
	if b := os.Getenv("REX_BLOCK"); b != "" {
		args = []string{"client", "ls", "-s", b, "--json"}
	}
	out, err := run(args...)
	if err != nil {
		return "", err
	}
	var res struct {
		Clients []struct {
			ID   string `json:"client_id"`
			Info struct {
				Kind string `json:"kind"`
			} `json:"info"`
		} `json:"clients"`
	}
	if err := json.Unmarshal(out, &res); err != nil {
		return "", err
	}
	for _, c := range res.Clients {
		if c.Info.Kind == "app" {
			return c.ID, nil
		}
	}
	return "", errors.New("no Rex app attached")
}

// selectSession shows the session in the app. It needs Remote Control.
func selectSession(id, windowID string) error {
	client, err := appClient()
	if err != nil {
		return err
	}
	args := []string{"-C", client, "do", "session.select", "session_id=" + id}
	if windowID != "" {
		args = append(args, "window_id="+windowID)
	}
	_, err = run(args...)
	if err != nil && strings.Contains(err.Error(), "Remote Control") {
		return fmt.Errorf("session ready; turn on Remote Control in Rex Settings > General to switch to it from here, or use Cmd+K")
	}
	return err
}

func renameSession(id, label string) error {
	_, err := run("session", "rename", id, label)
	return err
}

func renameWindow(sessionID, windowID, label string) error {
	_, err := run("window", "rename", "-s", sessionID, windowID, label)
	return err
}

func closeWindow(sessionID, windowID string) error {
	_, err := run("window", "close", "-s", sessionID, windowID)
	return err
}

// addTab opens a window without switching the app to it.
func addTab(sessionID, dir string) error {
	_, err := run("window", "new", "Shell", "-s", sessionID, "-c", dir, "--focus=false")
	return err
}
