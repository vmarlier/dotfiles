package main

import (
	"errors"
	"fmt"
	"os"
	"regexp"
	"strconv"
	"strings"
)

var nameLine = regexp.MustCompile(`^name\s*=\s*"(.*)"\s*$`)

// projectBlock returns the line range [start, end) of the [[project]] table
// named name, with trailing blank lines excluded.
func projectBlock(lines []string, name string) (int, int, bool) {
	for i := 0; i < len(lines); i++ {
		if strings.TrimSpace(lines[i]) != "[[project]]" {
			continue
		}
		end := i + 1
		for end < len(lines) && !strings.HasPrefix(strings.TrimSpace(lines[end]), "[") {
			end++
		}
		stop := end
		for stop > i+1 && strings.TrimSpace(lines[stop-1]) == "" {
			stop--
		}
		for j := i + 1; j < stop; j++ {
			if m := nameLine.FindStringSubmatch(lines[j]); m != nil && m[1] == name {
				return i, stop, true
			}
		}
		i = end - 1
	}
	return 0, 0, false
}

// editConfig applies fn to the config file's lines and writes the result back,
// keeping comments and untouched entries as they are.
func editConfig(fn func(lines []string) ([]string, error)) error {
	path := configPath()
	data, err := os.ReadFile(path)
	if err != nil {
		return err
	}
	lines, err := fn(strings.Split(strings.TrimRight(string(data), "\n"), "\n"))
	if err != nil {
		return err
	}
	return os.WriteFile(path, []byte(strings.Join(lines, "\n")+"\n"), 0o644)
}

func addProject(p Project) error {
	return editConfig(func(lines []string) ([]string, error) {
		if _, _, ok := projectBlock(lines, p.Name); ok {
			return nil, fmt.Errorf("project %q already exists", p.Name)
		}
		block := []string{"", "[[project]]",
			"name = " + strconv.Quote(p.Name),
			"path = " + strconv.Quote(p.Path),
			"section = " + strconv.Quote(p.Section)}
		at := len(lines)
		last := -1
		for i, l := range lines {
			if strings.TrimSpace(l) == "[[project]]" {
				last = i
			}
		}
		if last >= 0 {
			_, stop, _ := projectBlockAt(lines, last)
			at = stop
		} else {
			for i, l := range lines {
				if strings.HasPrefix(strings.TrimSpace(l), "[[") {
					at = i
					break
				}
			}
		}
		if at < len(lines) && strings.TrimSpace(lines[at]) != "" {
			block = append(block, "")
		}
		out := append([]string{}, lines[:at]...)
		out = append(out, block...)
		return append(out, lines[at:]...), nil
	})
}

// projectBlockAt is projectBlock for the table starting at line i.
func projectBlockAt(lines []string, i int) (int, int, bool) {
	end := i + 1
	for end < len(lines) && !strings.HasPrefix(strings.TrimSpace(lines[end]), "[") {
		end++
	}
	for end > i+1 && strings.TrimSpace(lines[end-1]) == "" {
		end--
	}
	return i, end, true
}

var errScanned = errors.New("only projects listed in projects.toml can be changed; scanned ones come from a directory")

func renameProject(old, name string) error {
	return editConfig(func(lines []string) ([]string, error) {
		start, stop, ok := projectBlock(lines, old)
		if !ok {
			return nil, errScanned
		}
		if _, _, dup := projectBlock(lines, name); dup {
			return nil, fmt.Errorf("project %q already exists", name)
		}
		for j := start + 1; j < stop; j++ {
			if nameLine.MatchString(lines[j]) {
				lines[j] = "name = " + strconv.Quote(name)
			}
		}
		return lines, nil
	})
}

func removeProject(name string) error {
	return editConfig(func(lines []string) ([]string, error) {
		start, stop, ok := projectBlock(lines, name)
		if !ok {
			return nil, errScanned
		}
		if start > 0 && strings.TrimSpace(lines[start-1]) == "" {
			start--
		}
		return append(lines[:start:start], lines[stop:]...), nil
	})
}
