(ns aoc.solution-test
  (:require [clojure.java.io :as io]
            [clojure.test :refer [deftest is]]
            [aoc.solution :as solution]
            [clojure.string :as str]))

(defn- sample
  [filename]
  (slurp (io/resource filename)))

(defn- square-samples
  ([n] (square-samples n "square.txt"))
  ([n suffix] (-> (str "samples/" n suffix)
                  sample
                  str/trim
                  (str/split #"\n\n"))))

(deftest part-1-sample-1
  (doseq [input (square-samples 1)]
    (is (= 1 (solution/part-1 input)))))

(deftest part-1-sample-2
  (doseq [input (square-samples 2)]
    (is (= 2 (solution/part-1 input)))))


(deftest part-1-sample-5
  (doseq [input (square-samples 5)]
    (is (= 5 (solution/part-1 input)))))

(deftest part-1-sample-30
  (doseq [input (square-samples 30)]
    (is (= 30 (solution/part-1 input)))))

(deftest part-1-input
  (is (= 352 (solution/part-1 (str/trim (sample "samples/input.txt"))))))


(deftest part-2-sample-1
  (doseq [input (square-samples 1 "rotated.txt")]
    (is (= 1 (solution/part-2 input)))))

#_(deftest part-2-input
    (is (= 352 (solution/part-2 (str/trim (sample "samples/input.txt"))))))

#_(deftest part-2-sample
    (is (= 9 (solution/part-2 (sample "samples/part2.txt")))))
