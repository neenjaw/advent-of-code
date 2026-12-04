(ns aoc.solution
  "Puzzle logic for this day. Functions accept the complete raw input string."
  (:require [clojure.string :as str]))

(defn parse-grid->map [grid]
  (reduce
   (fn [cells [y row]]
     (reduce
      (fn [cells [x char]]
        (assoc cells [y x] char))
      cells
      (map-indexed vector row)))
   {}
   (map-indexed vector (str/split-lines grid))))

(defn filter-grid-chars [grid char]
  (into {}
        (filter (fn [[_ value]] (= value char))
                grid)))

(defn part-1
  "Count the number of squares in the grid"
  [input]
  (let [full-grid-map (parse-grid->map input)
        grid-map (filter-grid-chars full-grid-map \#)
        max-y (first (key (apply max-key (comp first key) grid-map)))
        max-x (second (key (apply max-key (comp second key) grid-map)))
        max-d (fn [[y x]] (min (- max-y y) (- max-x x)))]
    (reduce (fn [acc entry]
              (let [d (max-d (key entry))]
                (if (zero? d)
                  acc
                  (reduce (fn [acc d]
                            (let [y (first (key entry))
                                  x (second (key entry))
                                  top-right [y (+ x d)]
                                  bottom-left [(+ y d) x]
                                  bottom-right [(+ y d) (+ x d)]
                                  corners [top-right bottom-left bottom-right]
                                  found? (every? #(contains? grid-map %) corners)]
                              #_(prn {:at (key entry)
                                      :d d
                                      :corners corners
                                      :found? found?})
                              (if found?
                                (+ acc 1)
                                acc)))
                          acc
                          (range 1 (inc d))))))
            0
            grid-map)))

#_(defn part-2
    "Scaffolding example: find the largest number in the input."
    [input]
    (apply max (parse-numbers input)))
