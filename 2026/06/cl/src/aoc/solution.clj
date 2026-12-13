(ns aoc.solution
  "Puzzle logic for this day. Functions accept the complete raw input string."

  (:require [clojure.string :as str] [clojure.java.io :as io] [clojure.set :as set]))

(defn- sample
  [filename]
  (slurp (io/resource filename)))

(defn- line->pairs [line]
  (let [[a neighbours] (str/split line #"-" 2)]
    (into #{}
          (map #(hash-set a %)
               (str/split neighbours #",")))))

(defn- input->edges
  [input]
  (into #{} (mapcat line->pairs
                    (str/split-lines input))))

(defn- add-neighbour [adj node neighbour]
  (update adj node (fnil conj #{}) neighbour))

(defn- edges->adjacency-map
  [edges]
  (reduce
   (fn [adj edge]
     (let [[a b] (seq edge)
           b (or b a)]
       (-> adj
           (add-neighbour a b)
           (add-neighbour b a))))
   {}
   edges))

(defn- reachable-nodes [adj start-node]
  (loop [pending [start-node]
         visited #{}]
    (if (empty? pending)
      visited
      (let [node (peek pending)
            pending (pop pending)]
        (if (contains? visited node)
          (recur pending visited)
          (recur (into pending (get adj node))
                 (conj visited node)))))))

(defn input-connected?
  "Return true if every node named in the input can be reached from one node."
  [input]
  (let [edges (input->edges input)
        adj (edges->adjacency-map edges)]
    (if (empty? adj)
      false
      (= (count adj)
         (count (reachable-nodes adj (first (keys adj))))))))

(defn- get-neighbour-positions [[y x]]
  [[(- y 1) x] [(+ y 1) x] [y (- x 1)]  [y (+ x 1)]])

(defn- distance [pos1 pos2]
  (let [[y1 x1] pos1
        [y2 x2] pos2]
    (+ (Math/abs (long (- y1 y2)))
       (Math/abs (long (- x1 x2))))))

(defn- distance-from-origin [pos]
  (distance pos [0 0]))

(defn- position-of [grid node]
  (loop [entries (seq grid)]
    (if (nil? entries)
      nil
      (let [[pos placed-node] (first entries)]
        (if (= node placed-node)
          pos
          (recur (next entries)))))))

(defn- placed-neighbour-count [node grid adj]
  (loop [neighbours (seq (get adj node))
         count 0]
    (if (nil? neighbours)
      count
      (if (some? (position-of grid (first neighbours)))
        (recur (next neighbours) (inc count))
        (recur (next neighbours) count)))))

(defn- touches-all-placed-neighbours? [pos node grid adj]
  (loop [neighbours (seq (get adj node))]
    (if (nil? neighbours)
      true
      (let [neighbour-pos (position-of grid (first neighbours))]
        (if (nil? neighbour-pos)
          (recur (next neighbours))
          (if (= 1 (distance pos neighbour-pos))
            (recur (next neighbours))
            false))))))

(defn- candidate-positions [node grid adj]
  ;; Find an already-placed neighbour and look at the cells beside it.
  (loop [neighbours (seq (get adj node))]
    (if (nil? neighbours)
      []
      (let [neighbour-pos (position-of grid (first neighbours))]
        (if (nil? neighbour-pos)
          (recur (next neighbours))
          (let [nearby-cells (get-neighbour-positions neighbour-pos)]
            ;; Keep empty cells that also touch every other placed neighbour.
            (let [result
                  (loop [cells (seq nearby-cells)
                         result []]
                    (if (nil? cells)
                      result
                      (let [pos (first cells)]
                        (if (and (not (contains? grid pos))
                                 (touches-all-placed-neighbours?
                                  pos node grid adj))
                          (recur (next cells) (conj result pos))
                          (recur (next cells) result)))))]
              (sort-by distance-from-origin result))))))))

(defn- next-node [grid adj]
  (loop [nodes (seq (keys adj))
         best-node nil
         best-count 0]
    (if (nil? nodes)
      best-node
      (let [node (first nodes)]
        (if (nil? (position-of grid node))
          (let [count (placed-neighbour-count node grid adj)]
            (if (> count best-count)
              (recur (next nodes) node count)
              (recur (next nodes) best-node best-count)))
          (recur (next nodes) best-node best-count))))))

(defn- bounds-for-position [[y x]]
  {:min-y y
   :max-y y
   :min-x x
   :max-x x})

(defn- add-position-to-bounds [bounds [y x]]
  {:min-y (min (:min-y bounds) y)
   :max-y (max (:max-y bounds) y)
   :min-x (min (:min-x bounds) x)
   :max-x (max (:max-x bounds) x)})

(defn- bounds-height [bounds]
  (inc (- (:max-y bounds) (:min-y bounds))))

(defn- bounds-width [bounds]
  (inc (- (:max-x bounds) (:min-x bounds))))

(defn- within-grid-size? [bounds max-height max-width]
  (and (<= (bounds-height bounds) max-height)
       (<= (bounds-width bounds) max-width)))

(defn- final-grid-size? [bounds max-height max-width]
  (and (= (bounds-height bounds) max-height)
       (= (bounds-width bounds) max-width)))

(defn search [grid adj max-height max-width bounds]
  (if (= (count grid) (count adj))
    (if (final-grid-size? bounds max-height max-width)
      grid
      nil)
    (let [node (next-node grid adj)]
      (if (nil? node)
        nil
        (let [positions (candidate-positions node grid adj)]
          ;; If a cell doesn't lead to a solution, try the next one.
          (loop [remaining (seq positions)]
            (if (nil? remaining)
              nil
              (let [pos (first remaining)
                    new-grid (assoc grid pos node)
                    new-bounds (add-position-to-bounds bounds pos)
                    result (if (within-grid-size?
                                new-bounds max-height max-width)
                             (search new-grid adj max-height max-width
                                     new-bounds)
                             nil)]
                (if (nil? result)
                  (recur (next remaining))
                  result)))))))))

(defn adj->grid [adj]
  (let [node-count (count adj)
        side-length (int (Math/sqrt node-count))]
    (if (not= (* side-length side-length) node-count)
      nil
      (if (= node-count 0)
        {}
        (let [start-pos [0 0]
              start-node (first (keys adj))
              grid {start-pos start-node}
              bounds (bounds-for-position start-pos)]
          (search grid adj side-length side-length bounds))))))

(defn draw-grid
  "Return a printable grid. Empty cells are shown as dots."
  [grid]
  (if (empty? grid)
    ""
    (let [positions (keys grid)
          min-y (apply min (map first positions))
          max-y (apply max (map first positions))
          min-x (apply min (map second positions))
          max-x (apply max (map second positions))
          cell-width (apply max (map count (map str (vals grid))))]
      (str/join
       "\n"
       (for [y (range min-y (inc max-y))]
         (str/join
          " "
          (for [x (range min-x (inc max-x))]
            (let [cell (str (get grid [y x] "."))]
              (str cell
                   (apply str (repeat (- cell-width (count cell)) " ")))))))))))

(defn center-value
  "Return the light at the exact center of the grid, or nil if there is no center cell."
  [grid]
  (when (seq grid)
    (let [positions (keys grid)
          min-y (apply min (map first positions))
          max-y (apply max (map first positions))
          min-x (apply min (map second positions))
          max-x (apply max (map second positions))
          height (- max-y min-y)
          width (- max-x min-x)]
      (when (and (even? height)
                 (even? width))
        (get grid [(quot (+ min-y max-y) 2)
                   (quot (+ min-x max-x) 2)])))))


(defn part-1
  "Return a complete grid placement for the input."
  [input]
  (let [edges (input->edges input)
        adj (edges->adjacency-map edges)
        grid (adj->grid adj)]
    grid))

(defn run-input []
  (let [input (sample "../test/samples/input.txt")]
    (println "Graph connected:" (input-connected? input))
    (let [grid (part-1 input)
          center (center-value grid)]
      (println "Input center:" center)
      (println (draw-grid grid))
      grid)))

(def grid-solution
  "1075 458  385  597  833  490  1483 341  879  852  897  329  1597 1539 108  270  1617 280  1443 1009 1060 1623 1585 584  1122 815  698  371  1270 263  522  474  678  931  1034 1303 648  1586 975  1068 758
  1552 1006 1187 132  48   536  419  468  1624 118  670  769  129  1403 1301 1642 158  595  224  564  1267 908  471  229  761  316  104  1003 1569 1201 697  1082 406  1240 56   1607 677  1283 114  1421 941
  1565 1125 249  313  735  753  1671 1162 1214 429  415  216  535  1262 1031 1387 297  223  1316 1259 481  958  62   1482 1678 842  668  42   1581 957  711  1019 1112 1108 896  434  1306 1109 805  1222 529
  1564 288  1675 1521 1224 1200 1568 1628 317  1512 1508 1393 513  456  387  862  903  109  568  618  1043 1177 1473 418  497  281  1311 1415 813  708  1629 1021 426  820  960  1065 1339 1033 1147 1458 912
  1376 1344 655  1520 1432 609  1601 1302 1497 219  82   844  1085 1163 1193 700  1562 1551 959  1377 10   1304 136  821  1630 1239 865  1    523  1506 514  53   1029 1343 407  803  246  379  1144 1451 1087
  1167 1413 616  918  46   117  1111 922  1611 906  876  582  1515 1227 1661 939  1361 1110 693  1217 1036 143  633  399  1526 1258 290  1494 1296 1363 1416 284  1098 789  1439 1589 998  274  701  427  323
  177  277  454  1467 436  1351 1545 1333 1293 404  1195 561  1284 743  722  688  361  868  733  80   1216 1457 580  1091 1627 227  1292 89   500  1379 776  1461 586  1329 1664 665  1011 1117 1372 465  723
  611  391  1238 551  929  258  1543 640  13   1192 1050 120  113  1666 893  256  702  550  362  382  695  1575 1373 720  1207 949  871  307  1354 251  383  1095 870  1592 839  1405 600  44   447  1410 806
  369  1128 1263 1659 684  372  1022 855  924  1041 175  1441 643  260  87   112  794  1100 1158 666  1633 792  927  402  1476 556  327  1418 566  303  86   905  174  278  795  717  45   1368 217  993  827
  51   1030 740  1298 1442 1138 610  484  1237 463  1223 325  370  272  358  94   496  378  99   1090 1205 448  1656 1524 992  1456 1663 764  932  159  1426 153  554  989  997  30   3    661  892  394  197
  649  834  1517 310  9    60   1680 1285 935  1051 1553 518  1191 1107 634  628  489  298  1052 1023 1554 1674 1324 1653 283  978  34   1411 1287 689  234  1254 1643 1337 1289 1106 726  253  1279 1164 1375
  1435 748  291  286  777  349  441  355  1634 706  994  1066 107  267  1598 916  1017 965  1558 164  1353 1582 1004 504  1013 1078 77   105  725  547  891  1305 1479 884  1331 85   1676 21   950  638  133
  440  887  836  92   466  6    967  898  381  755  1146 1477 1213 403  642  208  134  451  338  492  1380 624  1054 176  1610 1264 203  75   1533 1012 1650 1202 409  23   690  1281 1291 1310 1114 1102 1371
  1404 202  990  1274 899  479  973  1113 715  1278 293  1445 193  984  84   798  542  1608 691  1631 673  467  1218 848  405  78   502  261  398  123  647  100  1093 350  508  525  1273 1180 485  311  790
  630  1336 828  392  232  599  1197 1046 1672 453  742  339  199  1567 1251 1116 119  165  1596 432  1073 846  428  214  171  530  443  1605 784  54   450  1342 1544 1366 1018 464  472  1498 1496 1132 923
  1271 1535 713  540  1081 1318 375  1660 948  411  144  1365 1412 79   782  1677 141  1538 243  1089 694  343  1173 983  1268 400  335  850  1137 1208 319  857  480  856  1000 981  527  937  154  58   445
  692  1430 988  1523 1436 1015 455  1488 505  1667 963  1347 1649 999  1175 1573 1556 55   637  907  328  1378 728  739  17   1120 1499 121  493  1484 1226 437  230  1555 772  438  847  331  1242 1103 581
  345  1253 1509 854  563  562  572  1472 911  1392 1648 157  696  1438 516  532  213  1574 1559 864  944  524  1152 295  917  36   396  1407 741  1362 1026 1047 676  470  1537 189  1005 788  312  211  1505
  604  1422 1530 357  1511 1453 1136 1639 380  617  294  1644 938  459  1583 414  1348 664  878  236  348  125  1297 783  1431 714  1080 435  1557 1071 962  570  1145 252  1063 826  444  1286 106  365  680
  1346 413  890  321  210  1571 787  1234 598  359  111  646  1141 1460 1381 145  804  995  972  731  1518 780  93   971  657  184  966  808  421  221  1241 732  498  1211 130  340  1042 90   687  135  612
  951  1406 1668 1048 539  796  574  346  128  859  1514 626  538  1394 603  1165 32   1370 567  964  1330 83   734  1433 1295 151  904  1503 116  206  945  591  142  510  970  1084 718  578  506  1032 1632
  315  812  1542 837  1210 207  1131 200  1099 751  866  72   1359 231  183  1247 709  368  1466 1119 607  198  1587 802  74   61   300  996  1188 178  289  627  716  947  1635 1308 1480 495  1142 255  613
  1489 1077 254  601  268  756  353  65   195  901  894  442  1437 1040 1161 653  910  47   526  417  187  1016 644  845  1157 615  1527 1546 1349 952  28   1307 930  1504 305  900  579  920  588  1525 431
  1094 1272 393  1620 1599 416  1172 18   131  1485 658  63   12   239  88   423  1679 37   194  322  49   1123 841  1465 1079 14   1249 614  7    883  247  19   503  757  186  1053 265  1169 863  631  838
  1179 872  1447 685  169  20   1228 587  152  1332 384  1352 39   669  1328 521  619  333  1322 486  707  1183 1584 491  953  1219 1290 558  1395 1327 67   877  299  1541 1647 1446 851  880  816  1235 1478
  1168 759  276  1531 494  830  501  50   814  1319 301  861  1440 292  1529 763  1186 204  874  913  921  259  1417 1255 425  1178 1002 115  773  1159 940  167  1185 1280 1232 571  1181 1594 889  1096 1495
  68   29   1069 326  818  1020 1427 1355 1591 173  1008 8    1338 287  1276 1429 38   205  683  257  902  590  127  364  1501 1126 765  1450 986  22   1334 1261 262  895  1384 126  452  1206 1149 1595 237
  91   831  682  344  934  302  245  1646 977  66   150  1383 1151 730  101  482  215  544  1604 390  1490 1156 1074 188  282  1408 914  1492 244  1560 388  1189 1121 96   869  1007 1134 1487 1288 1637 985
  507  330  1312 337  843  585  1118 1244 69   744  1229 1245 476  1083 1025 2026 1092 386  367  376  1203 1027 817  1325 1638 1578 829  1400 621  1423 1590 797  881  1233 1563 767  222  681  25   1547 1160
  1425 1037 956  1360 449  766  583  511  422  606  1076 1277 1507 27   26   1115 179  1398 64   1294 1220 1014 768  374  710  1609 1282 746  1243 1572 886  1665 275  1469 760  201  240  342  160  1104 314
  102  1374 1409 11   266  182  1140 147  483  1097 919  1257 546  228  955  366  1669 1139 650  1369 457  840  781  770  520  97   1236 446  1491 1534 73   791  76   1231 1064 1045 1215 1566 1470 853  968
  1549 320  1522 148  1561 1386 936  31   1356 724  235  1641 543  1401 747  537  16   1174 41   420  241  519  1536 1493 499  557  1166 1024 589  1326 81   1579 1622 974  71   363  1056 1184 775  1367 122
  1448 602  573  531  430  608  961  1602 1199 233  1615 1059 1414 928  1072 95   576  552  334  220  139  549  1612 1462 1038 1428 336  809  1397 620  1055 969  1548 1626 1130 1486 149  1464 1424 1475 4
  509  660  360  408  639  1300 170  238  779  2    745  799  1196 1502 663  825  1176 1101 1155 1593 478  477  460  645  1345 849  1391 1468 1209 1190 163  1150 271  172  577  1662 786  675  1105 140  332
  296  1532 1314 351  1603 858  137  1619 942  752  1516 674  822  736  1670 1613 1340 1148 162  1500 555  671  592  166  250  1260 1606 1044 729  652  1230 1313 218  888  1088 1317 180  1265 622  565  867
  146  1299 569  356  43   545  248  1616 410  667  1396 548  512  124  347  226  1577 832  212  1614 1010 534  835  559  593  285  424  1225 1636 24   1028 1171 1246 1471 1124 1474 103  1399 943  1454 528
  40   686  273  737  1086 1039 1061 1645 389  1315 1357 1580 1576 1252 721  1194 306  1621 704  875  1385 1221 1570 712  1481 915  1618 269  473  1528 309  823  1640 1248 656  991  882  1170 778  750  719
  738  487  1673 1309 1434 181  1419 1463 324  762  727  35   980  1540 1135 1655 954  810  156  1067 629  191  1049 1341 1459 209  575  860  699  242  52   1652 461  395  1452 397  926  1651 800  651  635
  1321 785  1444 705  462  308  1323 5    1275 1600 819  1420 196  475  161  976  1182 1070 304  1510 1058 1204 1389 352  1588 1001 33   594  1129 533  1358 15   703  264  605  1154 433  168  982  110  946
  1350 1198 553  401  488  793  625  662  70   1658 1455 138  1212 190  517  1266 672  373  1513 318  807  1625 641  1250 1133 541  811  1143 1127 155  1657 1388 659  679  1335 1402 933  1035 412  1519 1449
  925  623  987  801  439  1153 754  1320 192  1550 469  654  774  771  749  636  1382 1269 979  824  225  57   59   185  560  1256 632  909  885  377  354  1654 1364 596  515  279  1057 1062 1390 873  98")

(def solution-grid-map
  (into {}  (for [[y row] (map-indexed
                           vector
                           (str/split-lines (str/trim grid-solution)))
                  [x node] (map-indexed
                            vector
                            (str/split (str/trim row) #"\s+"))]
              [node [y x]])))

(defn rotate-90-clockwise [grid [center-y center-x]]
  (into {}
        (for [[value [y x]] grid]
          (let [dy (- y center-y)
                dx (- x center-x)]
            [value [(+ center-y dx)
                    (- center-x dy)]]))))

;;The light with ID 1 goes at coordinates 47,30.
;;The light with ID 2 goes at coordinates 29,59.
;;The light with ID 3 goes at coordinates 56,35.
(def solve-orientation
  (let [[y x] (get solution-grid-map "1")
        center [47 30]
        [cy cx] center
        [dy dx] [(- cy y) (- cx x)]
        translated (update-vals solution-grid-map (fn [[y x]] [(+ y dy) (+ x dx)]))
        rotated (rotate-90-clockwise
                 (rotate-90-clockwise
                  (rotate-90-clockwise translated center) center) center)
        flipped (update-vals rotated (fn [[y x]] [(- (* 2 cy) y) x]))]
    (prn (get flipped "1")) (prn (get flipped "2")) (prn (get flipped "3"))
    (prn (get flipped "2026"))))



(get solution-grid-map "2")
(get solution-grid-map "3")
