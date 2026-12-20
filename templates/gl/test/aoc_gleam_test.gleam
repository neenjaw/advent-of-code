import aoc_gleam/solution
import gleam/option.{Some}
import gleeunit
import simplifile

pub fn main() -> Nil {
  gleeunit.main()
}

pub fn input_file_exists_test() {
  let assert Ok(_) = simplifile.read(from: "input.txt")
}

pub fn part1_sample_test() {
  let assert Ok(input) = simplifile.read(from: "samples/part1.txt")
  assert solution.part1(input) == "3"
}

pub fn part2_sample_test() {
  let assert Ok(input) = simplifile.read(from: "samples/part2.txt")
  assert solution.part2(input) == Some("10")
}

// Uncomment these tests and replace TODO with the expected answers.
// pub fn part1_input_test() {
//   let assert Ok(input) = simplifile.read(from: "input.txt")
//   assert solution.part1(input) == "TODO"
// }
//
// pub fn part2_input_test() {
//   let assert Ok(input) = simplifile.read(from: "input.txt")
//   assert solution.part2(input) == Some("TODO")
// }
