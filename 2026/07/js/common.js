// @ts-check

/**
 * @typedef {string | number | bigint} Answer
 * @typedef {{ id: string }} PositionRuleBase
 * @typedef {PositionRuleBase & { type: "absolute", y: number, x: number }} AbsolutePositionRule
 * @typedef {PositionRuleBase & { type: "relative", dy: number, dx: number, baseId: string }} RelativePositionRule
 * @typedef {PositionRuleBase & { type: "between", firstId: string, secondId: string }} BetweenPositionRule
 * @typedef {AbsolutePositionRule | RelativePositionRule | BetweenPositionRule} PositionRule
 */

const ABSOLUTE_POSITION_REGEX =
  /^(?<id>\w+) is at (?<y>\d+),(?<x>\d+)$/;
const RELATIVE_POSITION_REGEX =
  /^(?<id>\w+) is (?<dy>[+-]\d+),(?<dx>[+-]\d+) from (?<baseId>\w+)$/;
const BETWEEN_POSITION_REGEX =
  /^(?<id>\w+) is between (?<firstId>\w+) and (?<secondId>\w+)$/;

/**
 * Parse each input statement into a position rule.
 *
 * @param {string} input
 * @returns {PositionRule[]}
 */
export function parsePositions(input) {
  return input
    .trim()
    .split("\n")
    .map((line) => {
      let match;
      if ((match = ABSOLUTE_POSITION_REGEX.exec(line)) !== null) {
        return parseAbsolutePosition(match);
      }
      if ((match = RELATIVE_POSITION_REGEX.exec(line)) !== null) {
        return parseRelativePosition(match);
      }
      if ((match = BETWEEN_POSITION_REGEX.exec(line)) !== null) {
        return parseBetweenPosition(match);
      }

      throw new Error(`Unrecognized position rule: ${line}`);
    });
}

/**
 * Return the IDs referenced by a rule.
 *
 * @param {PositionRule} rule
 * @returns {string[]}
 */
export function dependenciesOf(rule) {
  switch (rule.type) {
    case "absolute":
      return [];
    case "relative":
      return [rule.baseId];
    case "between":
      return [rule.firstId, rule.secondId];
  }
}

/**
 * @param {RegExpExecArray} match
 * @returns {AbsolutePositionRule}
 */
function parseAbsolutePosition(match) {
  if (!match.groups) throw new Error("Missing match groups");

  return {
    type: "absolute",
    id: match.groups.id,
    y: Number(match.groups.y),
    x: Number(match.groups.x),
  };
}

/**
 * @param {RegExpExecArray} match
 * @returns {RelativePositionRule}
 */
function parseRelativePosition(match) {
  if (!match.groups) throw new Error("Missing match groups");

  return {
    type: "relative",
    id: match.groups.id,
    dy: Number(match.groups.dy),
    dx: Number(match.groups.dx),
    baseId: match.groups.baseId,
  };
}

/**
 * @param {RegExpExecArray} match
 * @returns {BetweenPositionRule}
 */
function parseBetweenPosition(match) {
  if (!match.groups) throw new Error("Missing match groups");

  return {
    type: "between",
    id: match.groups.id,
    firstId: match.groups.firstId,
    secondId: match.groups.secondId,
  };
}
