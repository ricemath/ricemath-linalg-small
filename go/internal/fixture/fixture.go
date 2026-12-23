// Package fixture reads the shared tab-separated reference tables.
package fixture

import (
	"fmt"
	"os"
	"strconv"
	"strings"
)

// Table holds column names and rows in file order.
type Table struct {
	Columns []string
	Rows    [][]string
}

// Read skips comment lines and reads a header and rows separated by tabs.
// It returns file errors and errors for absent headers or wrong row widths.
// For example, Read("../tests/fixtures/values.tsv") reads the shared table.
func Read(path string) (*Table, error) {
	//nolint:gosec // Tests select the fixture path; it is not external input.
	data, err := os.ReadFile(path)
	if err != nil {
		return nil, fmt.Errorf("read fixture: %w", err)
	}
	table := &Table{}
	text := strings.TrimSuffix(string(data), "\n")
	if text == "" {
		return nil, fmt.Errorf("fixture %s: missing header", path)
	}
	for number, line := range strings.Split(text, "\n") {
		line = strings.TrimSuffix(line, "\r")
		if strings.HasPrefix(line, "#") {
			continue
		}
		fields := strings.Split(line, "\t")
		if table.Columns == nil {
			table.Columns = fields
			continue
		}
		if len(fields) != len(table.Columns) {
			return nil, fmt.Errorf("fixture %s: line %d has %d fields, expected %d", path, number+1, len(fields), len(table.Columns))
		}
		table.Rows = append(table.Rows, fields)
	}
	if table.Columns == nil {
		return nil, fmt.Errorf("fixture %s: missing header", path)
	}
	return table, nil
}

// Col returns the index of name, or -1 if absent. It cannot fail.
// For example, table.Col("function") is 0 for the shared table.
func (t *Table) Col(name string) int {
	for i, column := range t.Columns {
		if column == name {
			return i
		}
	}
	return -1
}

// Float parses a float, including nan, inf, and -inf; "-" returns ok false.
// Invalid numbers return an error. For example, Float("1.25") returns 1.25, true, nil.
func Float(field string) (v float64, ok bool, err error) {
	if field == "-" {
		return 0, false, nil
	}
	v, err = strconv.ParseFloat(field, 64)
	if err != nil {
		return 0, false, fmt.Errorf("fixture float %q: %w", field, err)
	}
	return v, true, nil
}

// Floats parses a list with separator sep; "-" returns no values.
// Invalid or absent list items return an error.
// For example, Floats("1,2", ",") returns []float64{1, 2}, nil.
func Floats(field, sep string) ([]float64, error) {
	if field == "-" {
		return nil, nil
	}
	fields := strings.Split(field, sep)
	values := make([]float64, 0, len(fields))
	for _, item := range fields {
		value, ok, err := Float(item)
		if err != nil {
			return nil, err
		}
		if !ok {
			return nil, fmt.Errorf("fixture list: missing item")
		}
		values = append(values, value)
	}
	return values, nil
}
