# frozen_string_literal: true

require "minitest/autorun"
require_relative "../solution"

class SolutionTest < Minitest::Test
  def test_part1_sample
    input = File.read(File.join(__dir__, "../samples/part1.txt"))

    assert_equal "dceacbed", Solution.part1(input)
  end

  def test_part2_sample
    input = File.read(File.join(__dir__, "../samples/part1.txt"))

    assert_equal "edebcaac", Solution.part2(input)
  end

  def test_parse_input_fixture
    input = File.read(File.join(__dir__, "../samples/input.txt"))

    assert_equal ["hwsvcdtg", 1510, 16], Solution.parse(input)
  end

  def test_part1_input
    input = File.read(File.join(__dir__, "../samples/input.txt"))

    assert_equal "hgtdcwscvstdcvhg", Solution.part1(input)
  end



  def test_part2_input
    input = File.read(File.join(__dir__, "../samples/input.txt"))

    assert_equal "tsvcwshgcdcwshgt", Solution.part2(input)
  end
end
