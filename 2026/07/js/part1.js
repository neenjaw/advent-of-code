// @ts-check

import { dependenciesOf, parsePositions } from "./common.js";

/**
 * @typedef {import("./common.js").Answer} Answer
 * @typedef {import("./common.js").Position} Position
 * @typedef {import("./common.js").PositionRule} PositionRule
 */

/**
 * @param {string} input
 * @returns {Answer}
 */
export function solvePart1(input) {
  const rules = parsePositions(input);
  const requiredRules = collectRequiredRules(rules, "SHOVEL");
  const sortedRules = topologicalSort(requiredRules);

  return evaluateSortedRules(sortedRules);
}

/**
 * Collect rules reachable from a target by following their dependencies.
 *
 * @param {PositionRule[]} rules
 * @param {string} targetId
 * @returns {PositionRule[]}
 */
function collectRequiredRules(rules, targetId) {
  const ruleById = new Map(rules.map((rule) => [rule.id, rule]));
  const requiredIds = new Set();
  const pending = [targetId];

  while (pending.length > 0) {
    const id = pending.pop();
    if (id === undefined || requiredIds.has(id)) continue;

    const rule = ruleById.get(id);
    if (!rule) throw new Error(`Missing position rule for ${id}`);

    requiredIds.add(id);
    pending.push(...dependenciesOf(rule));
  }

  return rules.filter((rule) => requiredIds.has(rule.id));
}

/**
 * @param {PositionRule[]} rules
 * @returns {PositionRule[]}
 */
function topologicalSort(rules) {
  const ruleById = new Map(rules.map((rule) => [rule.id, rule]));
  /** @type {Map<string, string[]>} */
  const dependents = new Map(rules.map((rule) => [rule.id, []]));
  /** @type {Map<string, number>} */
  const remainingDependencies = new Map();

  rules.forEach((rule) => {
    const dependencies = dependenciesOf(rule);
    remainingDependencies.set(rule.id, dependencies.length);

    dependencies.forEach((dependencyId) => {
      const positions = dependents.get(dependencyId);
      if (!positions) {
        throw new Error(`Missing position rule for dependency ${dependencyId}`);
      }
      positions.push(rule.id);
    });
  });

  const ready = [...ruleById.keys()].filter(
    (id) => remainingDependencies.get(id) === 0,
  );
  /** @type {PositionRule[]} */
  const sortedRules = [];

  for (let index = 0; index < ready.length; index++) {
    const id = ready[index];
    const rule = ruleById.get(id);
    if (!rule) throw new Error(`Unknown position rule: ${id}`);

    sortedRules.push(rule);

    dependents.get(id)?.forEach((dependentId) => {
      const remaining = remainingDependencies.get(dependentId);
      if (remaining === undefined) {
        throw new Error(`Unknown dependency count for ${dependentId}`);
      }

      const nextCount = remaining - 1;
      remainingDependencies.set(dependentId, nextCount);
      if (nextCount === 0) ready.push(dependentId);
    });
  }

  if (sortedRules.length !== ruleById.size) {
    throw new Error("Circular position dependency");
  }

  return sortedRules;
}

/**
 * @param {PositionRule[]} sortedRules
 * @returns {Answer}
 */
function evaluateSortedRules(sortedRules) {
  const positions = new Map(
    sortedRules
      .filter((rule) => rule.type === "absolute")
      .map((rule) => [rule.id, rule]),
  );

  sortedRules.forEach((rule) => {
    if (rule.type === "absolute") return;

    if (rule.type === "relative") {
      const base = positions.get(rule.baseId);
      if (!base) throw new Error(`Position not resolved: ${rule.baseId}`);

      positions.set(rule.id, {
        type: "absolute",
        id: rule.id,
        y: base.y + rule.dy,
        x: base.x + rule.dx,
      });
      return;
    }

    const first = positions.get(rule.firstId);
    const second = positions.get(rule.secondId);
    if (!first) throw new Error(`Position not resolved: ${rule.firstId}`);
    if (!second) throw new Error(`Position not resolved: ${rule.secondId}`);

    positions.set(rule.id, {
      type: "absolute",
      id: rule.id,
      y: (first.y + second.y) / 2,
      x: (first.x + second.x) / 2,
    });
  });

  const answer = positions.get("SHOVEL");
  if (!answer) throw new Error("SHOVEL position was not resolved");
  return `${answer.y},${answer.x}`;
}
