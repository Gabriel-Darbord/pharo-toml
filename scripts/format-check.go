// Compare documents before and after formatting, without any code of the
// formatter. The decoder is github.com/BurntSushi/toml; the lexer is below.
//
// scripts/check copies this file into its checkout of toml-test, whose go.mod
// pins the decoder. Usage: format-check cases tests-directory
package main

import (
	"bufio"
	"bytes"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"math"
	"os"
	"path/filepath"
	"slices"
	"strconv"
	"strings"
	"time"

	"github.com/BurntSushi/toml"
	tomltest "github.com/toml-lang/toml-test/v2"
)

type record struct {
	name                 string
	prefix, suffix       int // bytes before and after the selection
	before, after, again []byte
}

// The decoder loses one level of an array in an array when an inline table has
// an empty key: it reads a = [[{"" = 2}]] like a = [{"" = 2}]. It does so
// before and after formatting. The other checks still apply to these documents.
var decoderDefects = map[string]bool{"valid/key/empty-04.toml": true, "valid/key/empty-05.toml": true}

// A comment belongs to the place between two tokens. Commas do not count: the
// formatter can move, add or remove one next to a comment.
type comment struct {
	text  string
	after int    // number of tokens before it, without commas
	place string // "own line", "trailing", or "comma" after nothing but commas
}

func isBare(c byte) bool {
	return c >= 'a' && c <= 'z' || c >= 'A' && c <= 'Z' || c >= '0' && c <= '9' || strings.IndexByte("_-+:", c) >= 0
}

// stringEnd answers the position after the string that starts at i.
func stringEnd(s string, i int) (int, error) {
	quote := s[i]
	if long := strings.Repeat(string(quote), 3); strings.HasPrefix(s[i:], long) {
		for j := i + 3; j < len(s); j++ {
			if quote == '"' && s[j] == '\\' {
				j++
			} else if strings.HasPrefix(s[j:], long) {
				j += 3
				for n := 0; n < 2 && j < len(s) && s[j] == quote; n++ {
					j++
				}
				return j, nil
			}
		}
		return 0, errors.New("open string")
	}
	for j := i + 1; j < len(s) && s[j] != '\n'; j++ {
		if quote == '"' && s[j] == '\\' {
			j++
		} else if s[j] == quote {
			return j + 1, nil
		}
	}
	return 0, errors.New("open string")
}

// lex answers the tokens and the comments. It leaves out an optional comma
// before a closing bracket.
func lex(source []byte) (tokens []string, comments []comment, err error) {
	s := strings.TrimPrefix(string(source), "\ufeff")
	count, place := 0, "own line"
	for i := 0; i < len(s); {
		c, end := s[i], i+1
		switch {
		case c == '\n':
			place = "own line"
			i++
			continue
		case c == ' ' || c == '\t' || c == '\r' && i+1 < len(s) && s[i+1] == '\n':
			i++
			continue
		case c == '#':
			if n := strings.IndexByte(s[i:], '\n'); n < 0 {
				end = len(s)
			} else {
				end = i + n
				if s[end-1] == '\r' {
					end--
				}
			}
			comments = append(comments, comment{s[i:end], count, place})
			i = end
			continue
		case c == '"' || c == '\'':
			if end, err = stringEnd(s, i); err != nil {
				return
			}
		case isBare(c):
			for end < len(s) && isBare(s[end]) {
				end++
			}
		case strings.IndexByte("[]{}=.,", c) < 0:
			return nil, nil, fmt.Errorf("unexpected %q", c)
		}
		if (c == ']' || c == '}') && len(tokens) > 0 && tokens[len(tokens)-1] == "," {
			tokens = tokens[:len(tokens)-1]
		}
		tokens = append(tokens, s[i:end])
		if c != ',' {
			count++
			place = "trailing"
		} else if place == "own line" {
			place = "comma"
		}
		i = end
	}
	return
}

func tag(kind string, value any) any {
	return map[string]any{"type": kind, "value": fmt.Sprint(value)}
}

// tagged turns a decoded value into the JSON form of toml-test.
func tagged(value any) any {
	switch v := value.(type) {
	case map[string]any:
		result := map[string]any{}
		for key, each := range v {
			result[key] = tagged(each)
		}
		return result
	case []map[string]any:
		result := []any{}
		for _, each := range v {
			result = append(result, tagged(each))
		}
		return result
	case []any:
		result := []any{}
		for _, each := range v {
			result = append(result, tagged(each))
		}
		return result
	case time.Time:
		// The decoder names its local times this way.
		switch v.Location().String() {
		case "datetime-local":
			return tag("datetime-local", v.Format("2006-01-02T15:04:05.999999999"))
		case "date-local":
			return tag("date-local", v.Format("2006-01-02"))
		case "time-local":
			return tag("time-local", v.Format("15:04:05.999999999"))
		}
		return tag("datetime", v.Format("2006-01-02T15:04:05.999999999Z07:00"))
	case bool:
		return tag("bool", v)
	case string:
		return tag("string", v)
	case int64:
		return tag("integer", v)
	case float64:
		switch {
		case math.IsNaN(v):
			return tag("float", "nan")
		case math.IsInf(v, 1):
			return tag("float", "inf")
		case math.IsInf(v, -1):
			return tag("float", "-inf")
		}
		return tag("float", strconv.FormatFloat(v, 'g', -1, 64))
	}
	panic(fmt.Sprintf("unknown type %T", value))
}

func decode(source []byte) (any, error) {
	var value map[string]any
	if _, err := toml.Decode(string(source), &value); err != nil {
		return nil, err
	}
	if value == nil {
		value = map[string]any{}
	}
	return tagged(value), nil
}

func sameJSON(a, b any) bool {
	x, errA := json.Marshal(a)
	y, errB := json.Marshal(b)
	return errA == nil && errB == nil && bytes.Equal(x, y)
}

func (r record) check(tests string) error {
	before, err := decode(r.before)
	if err != nil {
		return fmt.Errorf("before formatting: %w", err)
	}
	after, err := decode(r.after)
	if err != nil {
		return fmt.Errorf("after formatting: %w", err)
	}
	if !sameJSON(before, after) {
		return errors.New("a value changed")
	}
	if strings.HasPrefix(r.name, "valid/") {
		text, err := os.ReadFile(filepath.Join(tests, strings.TrimSuffix(r.name, ".toml")+".json"))
		if err != nil {
			return err
		}
		var want any
		if err := json.Unmarshal(text, &want); err != nil {
			return err
		}
		result := (tomltest.Test{}).CompareJSON(want, after)
		if result.Failed() != decoderDefects[r.name] {
			return fmt.Errorf("not the expected JSON, or a known defect is gone: %s", result.Failure)
		}
	}
	if r.prefix+r.suffix > min(len(r.before), len(r.after)) ||
		!bytes.Equal(r.before[:r.prefix], r.after[:r.prefix]) ||
		!bytes.Equal(r.before[len(r.before)-r.suffix:], r.after[len(r.after)-r.suffix:]) {
		return errors.New("a byte outside the selection changed")
	}
	if !bytes.Equal(r.after, r.again) {
		return errors.New("the second format changed the result")
	}
	oldTokens, oldComments, err := lex(r.before)
	if err != nil {
		return err
	}
	newTokens, newComments, err := lex(r.after)
	if err != nil {
		return err
	}
	if !slices.Equal(oldTokens, newTokens) {
		return errors.New("a token changed or moved")
	}
	if !slices.EqualFunc(oldComments, newComments, func(old, new comment) bool {
		return old.text == new.text && old.after == new.after && (old.place == new.place || old.place == "comma")
	}) {
		return errors.New("a comment changed or moved")
	}
	return nil
}

// selfTest proves that check finds each kind of damage.
func selfTest() error {
	before := "# head\na=[1, 2, 2] # list\nb = 1 # one\n"
	good := "# head\na = [1, 2, 2] # list\nb = 1 # one\n"
	for _, each := range []struct{ after, again, want string }{
		{good, good, ""},
		{"# head\na = [2, 1, 2] # list\nb = 1 # one\n", "", "a value changed"},
		{"# head\na = [1, 2, 2]\n# list\nb = 1 # one\n", "", "a comment changed or moved"},
		{"# head\na = [1, 2, 2] # one\nb = 1 # list\n", "", "a comment changed or moved"},
		{"# head\na = [1, 2, 2]\nb = 1 # list\n# one\n", "", "a comment changed or moved"},
		{"# head\na = [1, 2, 2] # list\nb = 1\n", "", "a comment changed or moved"},
		{"# head\na = [1, 2, 0x2] # list\nb = 1 # one\n", "", "a token changed or moved"},
		{"# head\na = [1, 2, 2.0] # list\nb = 1 # one\n", "", "a value changed"},
		{"# head\na = [1, 2, 2 # list\nb = 1 # one\n", "", "after formatting"},
		{"# Head\na = [1, 2, 2] # list\nb = 1 # one\n", "", "a byte outside the selection changed"},
		{"# head\na = [1, 2, 2] # list\nb = 1  # one\n", "", "a byte outside the selection changed"},
		{good, before, "the second format changed the result"},
	} {
		if each.again == "" {
			each.again = each.after
		}
		suffix := len("\nb = 1 # one\n")
		if strings.HasPrefix(each.want, "a comment") {
			suffix = 0
		}
		err := record{"self-test", len("# head\n"), suffix, []byte(before), []byte(each.after), []byte(each.again)}.check("")
		if each.want == "" && err != nil || each.want != "" && (err == nil || !strings.HasPrefix(err.Error(), each.want)) {
			return fmt.Errorf("self-test: want %q, got %v for\n%s", each.want, err, each.after)
		}
	}
	return nil
}

func read(in *bufio.Reader) (r record, err error) {
	header, err := in.ReadString('\n')
	if err != nil {
		return r, err
	}
	var sizes [3]int
	if _, err = fmt.Sscanf(header, "case %s %d %d %d %d %d\n", &r.name, &r.prefix, &r.suffix, &sizes[0], &sizes[1], &sizes[2]); err != nil {
		return r, fmt.Errorf("wrong header %q: %w", header, err)
	}
	for i, part := range []*[]byte{&r.before, &r.after, &r.again} {
		*part = make([]byte, sizes[i])
		if _, err = io.ReadFull(in, *part); err != nil {
			return r, fmt.Errorf("%s is cut", r.name)
		}
	}
	return r, nil
}

func main() {
	if err := selfTest(); err != nil {
		fmt.Fprintln(os.Stderr, err)
		os.Exit(1)
	}
	file, err := os.Open(os.Args[1])
	if err != nil {
		fmt.Fprintln(os.Stderr, err)
		os.Exit(1)
	}
	in, total, changed, comments, defects, failures := bufio.NewReader(file), 0, 0, 0, 0, 0
	for {
		r, err := read(in)
		if err == io.EOF {
			break
		}
		if err != nil {
			fmt.Fprintln(os.Stderr, err)
			os.Exit(1)
		}
		total++
		if !bytes.Equal(r.before, r.after) {
			changed++
		}
		if decoderDefects[r.name] {
			defects++
		}
		if _, found, err := lex(r.before); err == nil {
			comments += len(found)
		}
		if err := r.check(os.Args[2]); err != nil {
			failures++
			if failures <= 10 {
				fmt.Fprintf(os.Stderr, "%s: %v\n--- before\n%s\n--- after\n%s\n", r.name, err, r.before, r.after)
			}
		}
	}
	fmt.Printf("%d cases, %d changed by the format, %d comments, %d failures\n", total, changed, comments, failures)
	if defects > 0 {
		fmt.Printf("%d documents show a known defect of the decoder; their JSON is not compared\n", defects)
	}
	if failures > 0 || total == 0 {
		os.Exit(1)
	}
}
