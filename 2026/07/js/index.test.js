import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import test from "node:test";
import { solvePart1, solvePart2 } from "./index.js";
import { solvePosition } from "./part2.js";

const part1Sample = readFileSync(
  new URL("./samples/part1.txt", import.meta.url),
  "utf8",
);

const input = readFileSync(
  new URL("./samples/input.txt", import.meta.url),
  "utf8",
);

test("Part 2 solves a target from linear position rules", () => {
  const position = solvePosition(
    [
      "A is at 10,20",
      "B is +4,-6 from A",
      "X is between A and B",
    ].join("\n"),
    "X",
  );

  assert.deepEqual(
    { y: position.y, x: position.x },
    { y: 12, x: 17 },
  );
});

test("Part 2 solves X from the input constraints", () => {
  const position = solvePosition(input, "X");

  assert.deepEqual(
    { y: position.y, x: position.x },
    { y: 14150, x: 13947 },
  );
});

test("Part 2 reports an underdetermined target", () => {
  assert.throws(
    () => solvePosition("X is +1,+2 from A", "X"),
    /underdetermined/,
  );
});

test("Part 2 reports inconsistent constraints", () => {
  assert.throws(
    () => solvePosition(["A is at 0,0", "A is at 1,0"].join("\n"), "A"),
    /inconsistent/,
  );
});

test("Part 1 solves its sample", () => {
  assert.equal(solvePart1(part1Sample), "10185,13797");
});

test("Part 1 solves its input", () => {
  assert.equal(solvePart1(input), "14260,19169");
});

test("Part 2 solves its input", () => {
  assert.equal(solvePart2(input), "14150,13947");
});
