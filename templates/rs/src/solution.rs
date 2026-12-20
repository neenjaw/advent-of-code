pub fn part1(input: &str) -> String {
    input.lines().count().to_string()
}

pub fn part2(input: &str) -> Option<String> {
    Some(input.len().to_string())
}

#[cfg(test)]
mod tests {
    use super::{part1, part2};

    #[test]
    fn input_file_exists() {
        let input_path = std::path::Path::new(env!("CARGO_MANIFEST_DIR")).join("input.txt");
        assert!(
            input_path.is_file(),
            "Missing puzzle input: {}",
            input_path.display()
        );
    }

    #[test]
    fn part1_sample() {
        let input = include_str!("../samples/part1.txt");
        assert_eq!(part1(input), "3");
    }

    #[test]
    fn part2_sample() {
        let input = include_str!("../samples/part2.txt");
        assert_eq!(part2(input), Some("10".to_string()));
    }

    #[test]
    #[ignore = "Set the expected answer to enable this test"]
    fn part1_input() {
        let input_path = std::path::Path::new(env!("CARGO_MANIFEST_DIR")).join("input.txt");
        let input = std::fs::read_to_string(input_path).expect("read input.txt");
        assert_eq!(part1(&input), "TODO");
    }

    #[test]
    #[ignore = "Set the expected answer to enable this test"]
    fn part2_input() {
        let input_path = std::path::Path::new(env!("CARGO_MANIFEST_DIR")).join("input.txt");
        let input = std::fs::read_to_string(input_path).expect("read input.txt");
        assert_eq!(part2(&input), Some("TODO".to_string()));
    }
}
