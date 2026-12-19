// @ts-check

import { dependenciesOf, parsePositions } from "./common.js";

/**
 * @typedef {import("./common.js").Answer} Answer
 * @typedef {import("./common.js").Position} Position
 * @typedef {import("./common.js").PositionRule} PositionRule
 * @typedef {{ y: number, x: number }} Coordinate
 * @typedef {{ coefficients: Map<number, number>, rhs: Coordinate }} EquationRow
 * @typedef {{ rows: EquationRow[], pivotRows: Map<number, number> }} ReducedSystem
 * @typedef {{
 *   variableById: Map<string, number>,
 *   equations: EquationRow[]
 * }} LinearSystem
 */

const EPSILON = 1e-9;

/**
 * @param {string} input
 * @returns {Answer}
 */
export function solvePart2(input) {
  const position = solvePosition(input, "X");
  return `${position.y},${position.x}`;
}

/**
 * @param {string} input
 * @param {string} targetId
 * @returns {Position}
 */
export function solvePosition(input, targetId) {
  const rules = parsePositions(input);
  const system = buildLinearSystem(rules);
  const reduced = reduceToRref(system.equations, system.variableById.size);
  const targetVariable = system.variableById.get(targetId);

  if (targetVariable === undefined) {
    throw new Error(`No position rules mention ${targetId}`);
  }

  return {
    type: "absolute",
    id: targetId,
    y: getUniqueCoordinate(reduced, targetVariable, "y", targetId),
    x: getUniqueCoordinate(reduced, targetVariable, "x", targetId),
  };
}

/**
 * @param {PositionRule[]} rules
 * @returns {LinearSystem}
 */
function buildLinearSystem(rules) {
  const ids = new Set();
  rules.forEach((rule) => {
    ids.add(rule.id);
    dependenciesOf(rule).forEach((dependencyId) => ids.add(dependencyId));
  });

  const variableById = new Map(
    [...ids].sort().map((id, index) => [id, index]),
  );
  const equations = rules.map((rule) => equationForRule(rule, variableById));

  return { variableById, equations };
}

/**
 * Convert one position rule into a pair of coordinate equations.
 *
 * @param {PositionRule} rule
 * @param {Map<string, number>} variableById
 * @returns {EquationRow}
 */
function equationForRule(rule, variableById) {
  /** @type {Map<number, number>} */
  const coefficients = new Map();
  /**
   * @param {string} id
   * @param {number} value
   */
  const add = (id, value) => {
    const column = variableById.get(id);
    if (column === undefined) throw new Error(`Unknown position ID: ${id}`);
    addCoefficient(coefficients, column, value);
  };

  if (rule.type === "absolute") {
    add(rule.id, 1);
    return { coefficients, rhs: { y: rule.y, x: rule.x } };
  }

  if (rule.type === "relative") {
    // A = B + offset, so A - B = offset.
    add(rule.id, 1);
    add(rule.baseId, -1);
    return {
      coefficients,
      rhs: { y: rule.dy, x: rule.dx },
    };
  }

  // A is the midpoint of B and C, so 2A - B - C = 0.
  add(rule.id, 2);
  add(rule.firstId, -1);
  add(rule.secondId, -1);
  return { coefficients, rhs: { y: 0, x: 0 } };
}

/**
 * @param {Map<number, number>} coefficients
 * @param {number} column
 * @param {number} value
 */
function addCoefficient(coefficients, column, value) {
  const sum = (coefficients.get(column) ?? 0) + value;
  if (Math.abs(sum) < EPSILON) {
    coefficients.delete(column);
  } else {
    coefficients.set(column, sum);
  }
}

/**
 * @param {EquationRow[]} equations
 * @param {number} variableCount
 * @returns {ReducedSystem}
 */
function reduceToRref(equations, variableCount) {
  const rows = equations.map((equation) => ({
    coefficients: new Map(equation.coefficients),
    rhs: { ...equation.rhs },
  }));
  /** @type {Map<number, number>} */
  const pivotRows = new Map();
  let nextPivotRow = 0;

  for (
    let column = 0;
    column < variableCount && nextPivotRow < rows.length;
    column++
  ) {
    const selectedRow = findPivotRow(rows, nextPivotRow, column);
    if (selectedRow === -1) continue;

    [rows[nextPivotRow], rows[selectedRow]] = [
      rows[selectedRow],
      rows[nextPivotRow],
    ];

    const pivot = rows[nextPivotRow];
    if (!pivot) throw new Error("Missing pivot row");
    normalizePivotRow(pivot, column);

    rows.forEach((row, rowIndex) => {
      if (rowIndex === nextPivotRow) return;
      eliminatePivotFromRow(row, pivot, column);
    });

    pivotRows.set(column, nextPivotRow);
    nextPivotRow++;
  }

  assertConsistent(rows);
  return { rows, pivotRows };
}

/**
 * @param {EquationRow[]} rows
 * @param {number} startIndex
 * @param {number} column
 * @returns {number}
 */
function findPivotRow(rows, startIndex, column) {
  for (let index = startIndex; index < rows.length; index++) {
    if (Math.abs(rows[index]?.coefficients.get(column) ?? 0) >= EPSILON) {
      return index;
    }
  }
  return -1;
}

/**
 * @param {EquationRow} row
 * @param {number} pivotColumn
 */
function normalizePivotRow(row, pivotColumn) {
  const pivot = row.coefficients.get(pivotColumn);
  if (pivot === undefined || Math.abs(pivot) < EPSILON) {
    throw new Error("Cannot normalize a zero pivot");
  }

  const normalized = new Map();
  row.coefficients.forEach((value, column) => {
    const result = value / pivot;
    if (Math.abs(result) >= EPSILON) normalized.set(column, result);
  });
  row.coefficients = normalized;
  row.rhs.y /= pivot;
  row.rhs.x /= pivot;
}

/**
 * @param {EquationRow} row
 * @param {EquationRow} pivot
 * @param {number} pivotColumn
 */
function eliminatePivotFromRow(row, pivot, pivotColumn) {
  const factor = row.coefficients.get(pivotColumn) ?? 0;
  if (Math.abs(factor) < EPSILON) return;

  pivot.coefficients.forEach((value, column) => {
    addCoefficient(row.coefficients, column, -factor * value);
  });
  row.rhs.y -= factor * pivot.rhs.y;
  row.rhs.x -= factor * pivot.rhs.x;
}

/**
 * @param {EquationRow[]} rows
 */
function assertConsistent(rows) {
  const inconsistent = rows.some(
    (row) =>
      row.coefficients.size === 0 &&
      (Math.abs(row.rhs.y) >= EPSILON || Math.abs(row.rhs.x) >= EPSILON),
  );
  if (inconsistent) throw new Error("The position rules are inconsistent");
}

/**
 * @param {ReducedSystem} system
 * @param {number} targetVariable
 * @param {"x" | "y"} axis
 * @param {string} targetId
 * @returns {number}
 */
function getUniqueCoordinate(system, targetVariable, axis, targetId) {
  const rowIndex = system.pivotRows.get(targetVariable);
  if (rowIndex === undefined) {
    throw new Error(`Position ${targetId} is underdetermined on ${axis}`);
  }

  const row = system.rows[rowIndex];
  if (!row) throw new Error(`Missing reduced row for ${targetId}`);

  const dependsOnFreeVariable = [...row.coefficients].some(
    ([column, coefficient]) =>
      column !== targetVariable &&
      !system.pivotRows.has(column) &&
      Math.abs(coefficient) >= EPSILON,
  );
  if (dependsOnFreeVariable) {
    throw new Error(`Position ${targetId} is underdetermined on ${axis}`);
  }

  return row.rhs[axis];
}
