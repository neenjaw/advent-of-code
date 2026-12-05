(ns aoc.solution
  "Puzzle logic for this day. Functions accept the complete raw input string."
  (:require [clojure.string :as str]
            [clojure.math.combinatorics :as combo]))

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

(defn build-square-from-side [[[y1 x1 :as c1] [y2 x2 :as c2]]]
  (let [dy (- y2 y1)
        dx (- x2 x1)]
    #{c1, c2, [(+ y2 dx) (- x2 dy)], [(+ y1 dx) (- x1 dy)]}))

;;
;;   [y1 x1]
;;                        [y2 x2]
;;
;;
;;  [(+ y1 dx) (- x1 dx)]
;;                       [(+ y2 dx) (- x2 yx)]

(defn valid-square-in-grid? [grid-set square]
  (every? grid-set square))

(defn part-2
  "Count the number of squares in any rotation.
     Plan: take a pair, find the slope/distance, do a search for the other 3 sides
     if it exists, store it as a set of coordinates, then go the next pair"
  [input]
  (let [grid-set (parse-grid->set input)
        pairs (combo/combinations grid-set 2)]
    (count (into #{} (for [side pairs
                           :let [square (build-square-from-side side)]
                           :when (valid-square-in-grid? grid-set square)]
                       square)))))
