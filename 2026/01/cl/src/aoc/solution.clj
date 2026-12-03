(ns aoc.solution
  "Puzzle logic for this day. Functions accept the complete raw input string."
  (:require [clojure.string :as str]))

(defn- parse-numbers
  [input]
  (map parse-long (str/split-lines input)))

(defn part-1
  "Given an input, parse to a list of longs, then get the 3 most frequent longs, and determine their product"
  [input]
  (->> input
       parse-numbers
       frequencies
       (sort-by val >)
       (take 3)
       (map key)
       (reduce *)))

(defn part-2
  "Scaffolding example: find the largest number in the input."
  [input]
  (->> input
       parse-numbers
       frequencies
       (sort-by val <)
       (take 3)
       (map key)
       (reduce *)))
