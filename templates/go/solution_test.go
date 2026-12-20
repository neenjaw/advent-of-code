package main

import (
	"os"
	"testing"
)

func readSample(t *testing.T, path string) string {
	t.Helper()

	input, err := os.ReadFile(path)
	if err != nil {
		t.Fatalf("read sample %q: %v", path, err)
	}

	return string(input)
}

func TestInputFileExists(t *testing.T) {
	info, err := os.Stat("input.txt")
	if err != nil {
		t.Fatalf("missing puzzle input input.txt: %v", err)
	}
	if !info.Mode().IsRegular() {
		t.Fatal("puzzle input input.txt is not a regular file")
	}
}

func TestPart1Sample(t *testing.T) {
	input := readSample(t, "samples/part1.txt")
	if got, want := part1(input), "3"; got != want {
		t.Errorf("part1() = %q, want %q", got, want)
	}
}

func TestPart2Sample(t *testing.T) {
	input := readSample(t, "samples/part2.txt")
	if got, ok := part2(input); !ok || got != "10" {
		t.Errorf("part2() = (%q, %t), want (%q, true)", got, ok, "10")
	}
}

func TestPart1Input(t *testing.T) {
	t.Skip("Set the expected answer to enable this test")

	input := readSample(t, "input.txt")
	if got, want := part1(input), "TODO"; got != want {
		t.Errorf("part1() = %q, want %q", got, want)
	}
}

func TestPart2Input(t *testing.T) {
	t.Skip("Set the expected answer to enable this test")

	input := readSample(t, "input.txt")
	if got, ok := part2(input); !ok || got != "TODO" {
		t.Errorf("part2() = (%q, %t), want (%q, true)", got, ok, "TODO")
	}
}
