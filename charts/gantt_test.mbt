///|
test "gantt task without start begins at the end of the task before" {
  let source =
    #|gantt
    #|  dateFormat YYYY-MM-DD
    #|  First : 2024-01-01, 5d
    #|  Second : 5d
  inspect(
    summary(source, lines=false),
    content=(
      #|title ""
      #|0 Text "Jan 1" at (0, -21, 0)
      #|3 Text "Jan 3" at (122, -21, 0)
      #|6 Text "Jan 5" at (244, -21, 0)
      #|9 Text "Jan 7" at (366, -21, 0)
      #|12 Text "Jan 9" at (488, -21, 0)
      #|15 Text "Jan 11" at (610, -21, 0)
      #|18 Rect "First" at (153, 17, 7) size 305 x 26 thick 13 tone 0
      #|19 Rect "Second" at (458, 51, 7) size 305 x 26 thick 13 tone 0
    ),
  )
}

///|
test "gantt leap day is counted in a leap year" {
  let source =
    #|gantt
    #|  February : a, 2024-02-28, 2d
    #|  March : b, 2024-03-01, 2024-03-02
  inspect(
    summary(source, lines=false),
    content=(
      #|title ""
      #|0 Text "Feb 28" at (0, -21, 0)
      #|3 Text "12:00" at (102, -21, 0)
      #|6 Text "Feb 29" at (203, -21, 0)
      #|9 Text "12:00" at (305, -21, 0)
      #|12 Text "Mar 1" at (407, -21, 0)
      #|15 Text "12:00" at (508, -21, 0)
      #|18 Text "Mar 2" at (610, -21, 0)
      #|21 Rect "February" at (203, 17, 7) size 407 x 26 thick 13 tone 0
      #|22 Rect "March" at (508, 51, 7) size 203 x 26 thick 13 tone 0
    ),
  )
}

///|
test "gantt february has 28 days in a common year" {
  let source =
    #|gantt
    #|  February : a, 2023-02-28, 1d
    #|  March : b, 2023-03-01, 2023-03-02
  inspect(
    summary(source, lines=false),
    content=(
      #|title ""
      #|0 Text "Feb 28" at (0, -21, 0)
      #|3 Text "12:00" at (153, -21, 0)
      #|6 Text "Mar 1" at (305, -21, 0)
      #|9 Text "12:00" at (458, -21, 0)
      #|12 Text "Mar 2" at (610, -21, 0)
      #|15 Rect "February" at (153, 17, 7) size 305 x 26 thick 13 tone 0
      #|16 Rect "March" at (458, 51, 7) size 305 x 26 thick 13 tone 0
    ),
  )
}

///|
test "gantt week, hour and decimal durations add to the start" {
  let source =
    #|gantt
    #|  dateFormat YYYY-MM-DD HH:mm
    #|  Week : w, 2024-12-30 00:00, 1w
    #|  Hours : h, after w, 36h
    #|  Half : after h, 1.5d
  inspect(
    summary(source, lines=false),
    content=(
      #|title ""
      #|0 Text "Dec 30" at (0, -21, 0)
      #|3 Text "Jan 1" at (122, -21, 0)
      #|6 Text "Jan 3" at (244, -21, 0)
      #|9 Text "Jan 5" at (366, -21, 0)
      #|12 Text "Jan 7" at (488, -21, 0)
      #|15 Text "Jan 9" at (610, -21, 0)
      #|18 Rect "Week" at (214, 17, 7) size 427 x 26 thick 13 tone 0
      #|19 Rect "Hours" at (473, 51, 7) size 92 x 26 thick 13 tone 0
      #|20 Rect "Half" at (564, 85, 7) size 92 x 26 thick 13 tone 0
    ),
  )
}

///|
test "gantt month duration ends on the same day of a later month" {
  let source =
    #|gantt
    #|  Quarter : q, 2024-11-15, 3M
    #|  Next : after q, 2025-02-16
  inspect(
    summary(source, lines=false),
    content=(
      #|title ""
      #|0 Text "Dec 2024" at (105, -21, 0)
      #|3 Text "Jan 2025" at (308, -21, 0)
      #|6 Text "Feb 2025" at (512, -21, 0)
      #|9 Rect "Quarter" at (302, 17, 7) size 603 x 26 thick 13 tone 0
      #|10 Rect "" at (607, 51, 7) size 7 x 26 thick 13 tone 0
      #|11 Text "Next" at (618, 51, 13)
    ),
  )
}

///|
test "gantt after starts at the latest end of the named tasks" {
  let source =
    #|gantt
    #|  Short : a, 2024-01-01, 2d
    #|  Long : b, 2024-01-01, 6d
    #|  Both : after a b, 2d
  inspect(
    summary(source, lines=false),
    content=(
      #|title ""
      #|0 Text "Jan 1" at (0, -21, 0)
      #|3 Text "Jan 3" at (153, -21, 0)
      #|6 Text "Jan 5" at (305, -21, 0)
      #|9 Text "Jan 7" at (458, -21, 0)
      #|12 Text "Jan 9" at (610, -21, 0)
      #|15 Rect "Short" at (76, 17, 7) size 153 x 26 thick 13 tone 0
      #|16 Rect "Long" at (229, 51, 7) size 458 x 26 thick 13 tone 0
      #|17 Rect "Both" at (534, 85, 7) size 153 x 26 thick 13 tone 0
    ),
  )
}

///|
test "gantt until ends where the named task starts" {
  let source =
    #|gantt
    #|  Prepare : 2024-01-01, until launch
    #|  Launch : launch, 2024-01-09, 1d
  inspect(
    summary(source, lines=false),
    content=(
      #|title ""
      #|0 Text "Jan 1" at (0, -21, 0)
      #|3 Text "Jan 3" at (136, -21, 0)
      #|6 Text "Jan 5" at (271, -21, 0)
      #|9 Text "Jan 7" at (407, -21, 0)
      #|12 Text "Jan 9" at (542, -21, 0)
      #|15 Rect "Prepare" at (271, 17, 7) size 542 x 26 thick 13 tone 0
      #|16 Rect "" at (576, 51, 7) size 68 x 26 thick 13 tone 0
      #|17 Text "Launch" at (618, 51, 13)
    ),
  )
}

///|
test "gantt task can refer to a task on a later line" {
  let source =
    #|gantt
    #|  Second : after first, 2d
    #|  First : first, 2024-05-01, 2d
  inspect(
    summary(source, lines=false),
    content=(
      #|title ""
      #|0 Text "May 1" at (0, -21, 0)
      #|3 Text "May 2" at (153, -21, 0)
      #|6 Text "May 3" at (305, -21, 0)
      #|9 Text "May 4" at (458, -21, 0)
      #|12 Text "May 5" at (610, -21, 0)
      #|15 Rect "Second" at (458, 17, 7) size 305 x 26 thick 13 tone 0
      #|16 Rect "First" at (153, 51, 7) size 305 x 26 thick 13 tone 0
    ),
  )
}

///|
test "gantt status tags set thickness and depth and a milestone is a diamond" {
  let source =
    #|gantt
    #|  Plain : a, 2024-01-01, 10d
    #|  Done : done, b, 2024-01-01, 10d
    #|  Active : active, c, 2024-01-01, 10d
    #|  Critical : crit, d, 2024-01-01, 10d
    #|  Both : crit, active, e, 2024-01-01, 10d
    #|  Gate : milestone, m, 2024-01-06, 0d
  inspect(
    summary(source, lines=false),
    content=(
      #|title ""
      #|0 Text "Jan 1" at (0, -21, 0)
      #|3 Text "Jan 3" at (122, -21, 0)
      #|6 Text "Jan 5" at (244, -21, 0)
      #|9 Text "Jan 7" at (366, -21, 0)
      #|12 Text "Jan 9" at (488, -21, 0)
      #|15 Text "Jan 11" at (610, -21, 0)
      #|18 Rect "Plain" at (305, 17, 7) size 610 x 26 thick 13 tone 0
      #|19 Rect "Done" at (305, 51, 4) size 610 x 26 thick 8 tone 0
      #|20 Rect "Active" at (305, 85, 24) size 610 x 26 thick 21 tone 0
      #|21 Rect "Critical" at (305, 119, 34) size 610 x 26 thick 26 tone 0
      #|22 Rect "Both" at (305, 153, 51) size 610 x 26 thick 34 tone 0
      #|23 Diamond "" at (305, 187, 62) size 26 x 26 thick 13 tone 0
      #|24 Text "Gate" at (326, 187, 55)
    ),
  )
}

///|
test "gantt time of day format gives hour ticks" {
  let source =
    #|gantt
    #|  dateFormat HH:mm
    #|  axisFormat %H:%M
    #|  Breakfast : 07:00, 30m
    #|  Work : 08:00, 4h
  inspect(
    summary(source),
    content=(
      #|title ""
      #|0 Text "07:00" at (0, -21, 0)
      #|1 Hidden at (0, 0, 0)
      #|2 Hidden at (0, 68, 0)
      #|3 Text "08:00" at (122, -21, 0)
      #|4 Hidden at (122, 0, 0)
      #|5 Hidden at (122, 68, 0)
      #|6 Text "09:00" at (244, -21, 0)
      #|7 Hidden at (244, 0, 0)
      #|8 Hidden at (244, 68, 0)
      #|9 Text "10:00" at (366, -21, 0)
      #|10 Hidden at (366, 0, 0)
      #|11 Hidden at (366, 68, 0)
      #|12 Text "11:00" at (488, -21, 0)
      #|13 Hidden at (488, 0, 0)
      #|14 Hidden at (488, 68, 0)
      #|15 Text "12:00" at (610, -21, 0)
      #|16 Hidden at (610, 0, 0)
      #|17 Hidden at (610, 68, 0)
      #|18 Rect "" at (31, 17, 7) size 61 x 26 thick 13 tone 0
      #|19 Text "Breakfast" at (69, 17, 13)
      #|20 Rect "Work" at (366, 51, 7) size 488 x 26 thick 13 tone 0
      #|link 1-2 Dotted NoEnd tone -1
      #|link 4-5 Dotted NoEnd tone -1
      #|link 7-8 Dotted NoEnd tone -1
      #|link 10-11 Dotted NoEnd tone -1
      #|link 13-14 Dotted NoEnd tone -1
      #|link 16-17 Dotted NoEnd tone -1
    ),
  )
}

///|
test "gantt section names stand left of their rows" {
  let source =
    #|gantt
    #|  section Alpha
    #|  A long enough task name : 2024-01-01, 30d
    #|  B : 2024-01-01, 2024-01-03
    #|  section Beta
    #|  C : 2024-01-10, 20d
  inspect(
    summary(source, lines=false),
    content=(
      #|title ""
      #|0 Text "Jan 1" at (0, -21, 0)
      #|3 Text "Jan 8" at (142, -21, 0)
      #|6 Text "Jan 15" at (285, -21, 0)
      #|9 Text "Jan 22" at (427, -21, 0)
      #|12 Text "Jan 29" at (569, -21, 0)
      #|15 Text "Alpha" at (-21, 34, 0)
      #|16 Text "Beta" at (-21, 85, 0)
      #|17 Rect "A long enough task name" at (305, 17, 7) size 610 x 26 thick 13 tone 1
      #|18 Rect "B" at (20, 51, 7) size 41 x 26 thick 13 tone 1
      #|19 Rect "C" at (386, 85, 7) size 407 x 26 thick 13 tone 2
    ),
  )
}

///|
test "gantt long chart has month ticks" {
  let source =
    #|gantt
    #|  Program : 2024-01-15, 2024-09-20
  inspect(
    summary(source, lines=false),
    content=(
      #|title ""
      #|0 Text "Mar 2024" at (113, -21, 0)
      #|3 Text "May 2024" at (262, -21, 0)
      #|6 Text "Jul 2024" at (412, -21, 0)
      #|9 Text "Sep 2024" at (563, -21, 0)
      #|12 Rect "Program" at (305, 17, 7) size 610 x 26 thick 13 tone 0
    ),
  )
}

///|
test "gantt end that is no date and no duration is an error" {
  let source =
    #|gantt
    #|  Task : 2024-01-01, soon
  inspect(
    summary(source),
    content=(
      #|error: Line 2: `soon` is not an end: use a date in the format `YYYY-MM-DD`, a duration such as `3d`, or `until <task id>`.
    ),
  )
}

///|
test "gantt start in another date format is an error" {
  let source =
    #|gantt
    #|  dateFormat YYYY-MM-DD
    #|  Task : t1, 01/02/2024, 3d
  inspect(
    summary(source),
    content=(
      #|error: Line 3: `01/02/2024` is not a start: use a date in the format `YYYY-MM-DD` or `after <task id>`.
    ),
  )
}

///|
test "gantt reference to an unknown task is an error" {
  let source =
    #|gantt
    #|  Task : after missing, 3d
  inspect(
    summary(source),
    content=(
      #|error: Line 2: Task `missing` is not defined.
    ),
  )
}

///|
test "gantt tasks that depend on each other are an error" {
  let source =
    #|gantt
    #|  A : a, after b, 1d
    #|  B : b, after a, 1d
  inspect(
    summary(source),
    content=(
      #|error: Line 2: The start or end of this task depends on a task that depends on it.
    ),
  )
}

///|
test "gantt first task without start is an error" {
  let source =
    #|gantt
    #|  Task : 3d
  inspect(
    summary(source),
    content=(
      #|error: Line 2: The first task needs a start date.
    ),
  )
}

///|
test "gantt sample lays out" {
  let source =
    #|gantt
    #|    title Website relaunch
    #|    dateFormat YYYY-MM-DD
    #|    excludes weekends
    #|    section Concept
    #|    Research            :done, research, 2025-03-03, 10d
    #|    Wireframes          :done, wire, after research, 8d
    #|    Design system       :active, design, after wire, 2w
    #|    section Build
    #|    Frontend            :crit, front, after design, 4w
    #|    Backend API         :back, after wire, 30d
    #|    Content migration   :content, after back, 12d
    #|    section Launch
    #|    Acceptance test     :crit, test, after front content, 10d
    #|    Go live             :milestone, live, after test, 0d
    #|    Support             :after live, 2w
  inspect(
    laid_out(source),
    content=(
      #|39 nodes, 805 x 450
    ),
  )
}

///|
test "gantt sample parses" {
  let source =
    #|gantt
    #|    title Website relaunch
    #|    dateFormat YYYY-MM-DD
    #|    excludes weekends
    #|    section Concept
    #|    Research            :done, research, 2025-03-03, 10d
    #|    Wireframes          :done, wire, after research, 8d
    #|    Design system       :active, design, after wire, 2w
    #|    section Build
    #|    Frontend            :crit, front, after design, 4w
    #|    Backend API         :back, after wire, 30d
    #|    Content migration   :content, after back, 12d
    #|    section Launch
    #|    Acceptance test     :crit, test, after front content, 10d
    #|    Go live             :milestone, live, after test, 0d
    #|    Support             :after live, 2w
  inspect(
    summary(source, lines=false),
    content=(
      #|title "Website relaunch"
      #|0 Text "Mar 3" at (0, -21, 0)
      #|3 Text "Mar 17" at (102, -21, 0)
      #|6 Text "Mar 31" at (203, -21, 0)
      #|9 Text "Apr 14" at (305, -21, 0)
      #|12 Text "Apr 28" at (407, -21, 0)
      #|15 Text "May 12" at (508, -21, 0)
      #|18 Text "May 26" at (610, -21, 0)
      #|21 Text "Concept" at (-21, 51, 0)
      #|22 Text "Build" at (-21, 153, 0)
      #|23 Text "Launch" at (-21, 255, 0)
      #|24 Rect "" at (36, 17, 4) size 73 x 26 thick 8 tone 1
      #|25 Text "Research" at (81, 17, 8)
      #|26 Rect "" at (102, 51, 4) size 58 x 26 thick 8 tone 1
      #|27 Text "Wireframes" at (139, 51, 8)
      #|28 Rect "" at (182, 85, 24) size 102 x 26 thick 21 tone 1
      #|29 Text "Design system" at (240, 85, 34)
      #|30 Rect "Frontend" at (334, 119, 34) size 203 x 26 thick 26 tone 2
      #|31 Rect "Backend API" at (240, 153, 7) size 218 x 26 thick 13 tone 2
      #|32 Rect "" at (392, 187, 7) size 87 x 26 thick 13 tone 2
      #|33 Text "Content migration" at (444, 187, 13)
      #|34 Rect "" at (472, 221, 34) size 73 x 26 thick 26 tone 3
      #|35 Text "Acceptance test" at (516, 221, 47)
      #|36 Diamond "" at (508, 255, 62) size 26 x 26 thick 13 tone 3
      #|37 Text "Go live" at (529, 255, 55)
      #|38 Rect "Support" at (559, 289, 7) size 102 x 26 thick 13 tone 3
    ),
  )
}

///|
test "gantt example of the Mermaid documentation parses" {
  let source =
    #|gantt
    #|    dateFormat  YYYY-MM-DD
    #|    title       Adding GANTT diagram functionality to mermaid
    #|    excludes    weekends
    #|    %% (`excludes` accepts specific dates in YYYY-MM-DD format)
    #|
    #|    section A section
    #|    Completed task            :done,    des1, 2014-01-06,2014-01-08
    #|    Active task               :active,  des2, 2014-01-09, 3d
    #|    Future task               :         des3, after des2, 5d
    #|    Future task2              :         des4, after des3, 5d
    #|
    #|    section Critical tasks
    #|    Completed task in the critical line :crit, done, 2014-01-06,24h
    #|    Implement parser and jison          :crit, done, after des1, 2d
    #|    Create tests for parser             :crit, active, 3d
    #|    Future task in critical line        :crit, 5d
    #|    Create tests for renderer           :2d
    #|    Add to mermaid                      :until isadded
    #|    Functionality added                 :milestone, isadded, 2014-01-25, 0d
    #|
    #|    section Documentation
    #|    Describe gantt syntax               :active, a1, after des1, 3d
    #|    Create docs for gantt               :after a1  , 20h
    #|    Describe gantt syntax               :doc1, after a1  , 48h
    #|
    #|    section Last section
    #|    Describe gantt syntax               :after doc1, 3d
    #|    Add gantt diagram to demo page      :20h
    #|    Add another diagram to demo page    :doc2, after doc1, 48h
  inspect(
    summary(source, lines=false),
    content=(
      #|title "Adding GANTT diagram functionality to mermaid"
      #|0 Text "Jan 6" at (0, -21, 0)
      #|3 Text "Jan 13" at (225, -21, 0)
      #|6 Text "Jan 20" at (449, -21, 0)
      #|9 Text "A section" at (-21, 68, 0)
      #|10 Text "Critical tasks" at (-21, 255, 0)
      #|11 Text "Documentation" at (-21, 425, 0)
      #|12 Text "Last section" at (-21, 527, 0)
      #|13 Rect "" at (32, 17, 4) size 64 x 26 thick 8 tone 1
      #|14 Text "Completed task" at (72, 17, 8)
      #|15 Rect "" at (144, 51, 24) size 96 x 26 thick 21 tone 1
      #|16 Text "Active task" at (201, 51, 34)
      #|17 Rect "Future task" at (273, 85, 7) size 161 x 26 thick 13 tone 1
      #|18 Rect "Future task2" at (433, 119, 7) size 161 x 26 thick 13 tone 1
      #|19 Rect "" at (16, 153, 32) size 32 x 26 thick 21 tone 2
      #|20 Text "Completed task in the critical line" at (40, 153, 42)
      #|21 Rect "" at (96, 187, 32) size 64 x 26 thick 21 tone 2
      #|22 Text "Implement parser and jison" at (136, 187, 42)
      #|23 Rect "" at (177, 221, 51) size 96 x 26 thick 34 tone 2
      #|24 Text "Create tests for parser" at (233, 221, 68)
      #|25 Rect "" at (305, 255, 34) size 161 x 26 thick 26 tone 2
      #|26 Text "Future task in critical line" at (393, 255, 47)
      #|27 Rect "" at (417, 289, 7) size 64 x 26 thick 13 tone 2
      #|28 Text "Create tests for renderer" at (457, 289, 13)
      #|29 Rect "Add to mermaid" at (530, 323, 7) size 161 x 26 thick 13 tone 2
      #|30 Diamond "" at (610, 357, 62) size 26 x 26 thick 13 tone 2
      #|31 Text "Functionality added" at (631, 357, 55)
      #|32 Rect "" at (112, 391, 24) size 96 x 26 thick 21 tone 3
      #|33 Text "Describe gantt syntax" at (169, 391, 34)
      #|34 Rect "" at (174, 425, 7) size 27 x 26 thick 13 tone 3
      #|35 Text "Create docs for gantt" at (195, 425, 13)
      #|36 Rect "" at (193, 459, 7) size 64 x 26 thick 13 tone 3
      #|37 Text "Describe gantt syntax" at (233, 459, 13)
      #|38 Rect "" at (273, 493, 7) size 96 x 26 thick 13 tone 4
      #|39 Text "Describe gantt syntax" at (329, 493, 13)
      #|40 Rect "" at (334, 527, 7) size 27 x 26 thick 13 tone 4
      #|41 Text "Add gantt diagram to demo page" at (356, 527, 13)
      #|42 Rect "" at (257, 561, 7) size 64 x 26 thick 13 tone 4
      #|43 Text "Add another diagram to demo page" at (297, 561, 13)
    ),
  )
}
