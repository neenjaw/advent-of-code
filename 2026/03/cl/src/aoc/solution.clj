(ns aoc.solution
  "Puzzle logic for this day. Functions accept the complete raw input string."
  (:require [clojure.string :as str]))

(defn parse-grid->set [grid]
  (into #{}
        (for [[y row] (map-indexed vector (str/split-lines grid))
              [x char] (map-indexed vector row)
              :when (= char \#)]
          [y x])))

(defn build-square [[y x] d]
  [[y x]
   [y (+ x d)]
   [(+ y d) x]
   [(+ y d) (+ x d)]])

(defn valid-square? [grid-set corner dimension]
  (every? grid-set (build-square corner dimension)))

(defn part-1
  "Count the number of squares in the grid"
  [input]
  (let [grid-set (parse-grid->set input)
        max-y (apply max (map first grid-set))
        max-x (apply max (map second grid-set))
        max-d (fn [[y x]] (min (- max-y y) (- max-x x)))]
    (count (for [corner grid-set
                 dimension (range 1 (inc (max-d corner)))
                 :when (valid-square? grid-set corner dimension)]
             1))))

#_(defn part-2
    "Scaffolding example: find the largest number in the input."
    [input]
    (apply max (parse-numbers input)))
