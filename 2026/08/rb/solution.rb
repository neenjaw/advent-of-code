module Solution
  def self.part1(input)
    seed, pw_start, pw_length = parse(input)

    (pw_start - 1...pw_start - 1 + pw_length)
      .map { |i| char_at(seed, i) }
      .join
  end

  def self.part2(input)
    seed, pw_start, pw_length = parse(input)

    pw_start += 100000000000000

    (pw_start - 1...pw_start - 1 + pw_length)
      .map { |i| char_at(seed, i) }
      .join
  end

  def self.parse(input)
    # Seed: abcde
    # Password start: 60
    # Password length: 8
    seed, pw_start, pw_length = input.lines.map do
      val = it.chomp.split(": ").last
      val.match?(/\A[+-]?\d+\z/) ? val.to_i : val
    end

    [seed, pw_start, pw_length]
  end

  def self.char_at(seed, index)
    while index >= seed.length
      x = index - seed.length

      # Smallest n such that x < n(n + 1) / 2
      n = (Integer.sqrt(1 + 8 * x) - 1) / 2 + 1
      previous_length = seed.length + n * (n - 1) / 2

      index = previous_length + 2 * n - 2 - index
    end

    seed[index]
  end
end
