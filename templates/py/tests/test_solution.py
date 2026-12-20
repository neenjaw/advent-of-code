import unittest
from pathlib import Path

from solution import part1, part2


SAMPLES = Path(__file__).parents[1] / "samples"
INPUT = Path(__file__).parents[1] / "input.txt"


class SolutionTests(unittest.TestCase):
    def test_input_file_exists(self) -> None:
        self.assertTrue(INPUT.is_file(), f"Missing puzzle input: {INPUT}")

    def test_part1(self) -> None:
        input_text = (SAMPLES / "part1.txt").read_text()
        self.assertEqual(part1(input_text), 6)

    def test_part2(self) -> None:
        input_text = (SAMPLES / "part2.txt").read_text()
        self.assertEqual(part2(input_text), 24)

    @unittest.skip("Set the expected answer to enable this test")
    def test_part1_input(self) -> None:
        input_text = INPUT.read_text()
        self.assertEqual(part1(input_text), "TODO")

    @unittest.skip("Set the expected answer to enable this test")
    def test_part2_input(self) -> None:
        input_text = INPUT.read_text()
        self.assertEqual(part2(input_text), "TODO")


if __name__ == "__main__":
    unittest.main()
