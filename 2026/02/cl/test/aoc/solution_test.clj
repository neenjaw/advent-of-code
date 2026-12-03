(ns aoc.solution-test
  (:require [clojure.java.io :as io]
            [clojure.test :refer [deftest is are]]
            [aoc.solution :as solution]
            [clojure.string :as str]))

(defn- sample
  [filename]
  (slurp (io/resource filename)))

(deftest part-1-sample
  (is (= 16 (solution/part-1 (sample "samples/part1.txt")))))

(deftest part-1-examples
  (are [program distance]
       (= distance (solution/part-1 program))

    "roygbv" 11
    "vbgyor" 30
    "vvvvvv" 35))

#_(deftest part-2-sample
    (is (= nil (solution/part-2 (sample "samples/part2.txt")))))

(deftest part-1
  (is (= 3963 (solution/part-1 (sample "samples/input.txt")))))

(deftest part-2
  (is (= 6427 (solution/part-2 (sample "samples/input.txt")))))
