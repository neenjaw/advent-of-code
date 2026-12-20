import assert from "node:assert/strict";
import { readFileSync, statSync } from "node:fs";
import test from "node:test";
import { solvePart1, solvePart2 } from "./index.js";

const part1Sample = readFileSync(
  new URL("./samples/part1.txt", import.meta.url),
  "utf8",
);
const part2Sample = readFileSync(
  new URL("./samples/part2.txt", import.meta.url),
  "utf8",
);

test("input.txt exists", () => {
  const inputPath = new URL("./input.txt", import.meta.url);
  assert.ok(statSync(inputPath).isFile(), "Missing puzzle input: input.txt");
});

test("Part 1 solves its sample", () => {
  assert.equal(solvePart1(part1Sample), 6);
});

test("Part 2 solves its sample", () => {
  assert.equal(solvePart2(part2Sample), 24);
});

test(
  "Part 1 solves input",
  { skip: "Set the expected answer to enable this test" },
  () => {
    const input = readFileSync(new URL("./input.txt", import.meta.url), "utf8");
    assert.equal(solvePart1(input), "TODO");
  },
);

test(
  "Part 2 solves input",
  { skip: "Set the expected answer to enable this test" },
  () => {
    const input = readFileSync(new URL("./input.txt", import.meta.url), "utf8");
    assert.equal(solvePart2(input), "TODO");
  },
);
