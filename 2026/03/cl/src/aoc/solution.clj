(ns aoc.solution
  "Puzzle logic for this day. Functions accept the complete raw input string."
  (:require [clojure.string :as str]))

(defn parse-grid->set [grid]
  (into #{}
        (for [[y row] (map-indexed vector (str/split-lines grid))
              [x char] (map-indexed vector row)
              :when (= char \#)]
          [y x])))

(defn part-1
  "Count the number of squares in the grid"
  [input]
  (let [grid-set (parse-grid->set input)
        max-y (apply max (map first grid-set))
        max-x (apply max (map second grid-set))
        max-d (fn [y x] (min (- max-y y) (- max-x x)))]
    (reduce (fn [acc [y x]]
              (let [d (max-d y x)]
                (if (zero? d)
                  acc
                  (reduce (fn [acc d]
                            (let [top-right [y (+ x d)]
                                  bottom-left [(+ y d) x]
                                  bottom-right [(+ y d) (+ x d)]
                                  corners [top-right bottom-left bottom-right]
                                  found? (every? #(contains? grid-set %) corners)]
                              #_(prn {:at (entry)
                                      :d d
                                      :corners corners
                                      :found? found?})
                              (if found?
                                (+ acc 1)
                                acc)))
                          acc
                          (range 1 (inc d))))))
            0
            grid-set)))

#_(defn part-2
    "Scaffolding example: find the largest number in the input."
    [input]
    (apply max (parse-numbers input)))
