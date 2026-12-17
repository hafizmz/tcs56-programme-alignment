# TCS-56 Programme Alignment Tool: supplementary software

Supplementary software for: **Auditing Medical Physics Education against IAEA TCS-56: A Course-Level Framework and Open-Source Tool** (Mohd Zin H, et al.).

The tool assesses **one programme** against the IAEA TCS-56 curriculum standard. It is meant for a programme team checking its curriculum or a student checking their degree.

The input is a course list or a list of topics. The tool maps each entry to the 15 TCS-56 undergraduate physics/mathematics prerequisite items and to the 12 postgraduate professional/clinical items. It then reports how well the programme aligns. Every finding carries a confidence level, a remark and the caveats that apply. The courses already classified in Appendix A of the manuscript (its Online Resource 1) serve as reference data.

## Folder structure
```
TCS56_Toolkit_Publication/
  README.md
  run_examples.m               runs the six worked examples
  code/
    tcs56_assess.m             single-programme assessment (main function)
    tcs56_tool.m               reads the Appendix A reference data (called by tcs56_assess)
    tcs56_config.m             rules: TCS-56 items, keywords, credit conversion
  data/
    Appendix_A_Anonymized_v14_submission.md   reference course classifications (Appendix A)
  examples/
    input/                     six example course lists and two blank templates
    output/
      EXAMPLES_OVERVIEW.md     summary of the six examples
      ex1 ... ex6/             report (.md), workbook (.xlsx), coverage chart (.png)
```

## Requirements and use
MATLAB R2019b or later; no toolboxes are needed. In MATLAB, change to this folder and run the worked examples:
```matlab
run_examples             % writes examples/output/ex1 ... ex6
```
To assess your own programme, copy `examples/input/templates/course_list_template.csv` and fill in your courses. The columns are Course, CU, Type (Core/Elective) and Synopsis; only Course is required. Then run:
```matlab
addpath('code')
A = tcs56_assess('my_programme.csv', 'Programme', 'My programme', 'CreditRequirement', 120);
```
A student can give topic names only, either as a `.txt` file with one per line or as a list:
```matlab
A = tcs56_assess({'Calculus','Quantum mechanics','Optics'}, 'Programme', 'My degree');
```

| Option | Meaning |
|---|---|
| `Level` | `'Bachelor'` (default) or `'Master'` |
| `CreditRequirement` | credits needed to graduate (C) |
| `CompulsoryCredit` | official compulsory credits (K), if known |
| `CreditFactor` | converts credits to Malaysian CU (0.25 for UK credits, about 0.6 for Australian credit points) |
| `CompareWith` | an Appendix A programme to compare with, e.g. `'A.1'` |
| `OutDir` | output folder |

## What is reported
* **Item alignment.** Each of the 27 TCS-56 items is classed as Dedicated, Split, Part of broader or Not covered. The report gives the courses that cover each item, a confidence level, whether the item is reached only through electives, and a remark.
* **Credit measures** (when credits are supplied):
  * CorePM% = P/C, the compulsory physics/mathematics share of the credit requirement.
  * AchPM% = (P + min(C − K, E))/C, the share reachable by also choosing physics/mathematics electives.
  * The CU counted on the 15 prerequisite items (Eq. 3 of the manuscript), compared with the 60 CU (two-year) benchmark. The rule is given below.
* **Gaps**, by severity:
  * High: an item not covered, or more than 15 CU short of the benchmark.
  * Medium: an item reached only through electives, or CorePM% below 50%.
  * Low: an item covered only inside a broader course, or supported by title evidence only.
* **Caveats**, added according to the input. Examples: titles only, no credits, course type not given, an assumed credit requirement, converted credits, or professional items counted as undergraduate exposure only.

## How a course is mapped
1. **Synopsis.** At least two distinct keywords of a TCS-56 item appear in the synopsis.
2. **Appendix A.** A course with the same or a similar title is already classified in Appendix A. An item is used only if most programmes listing that title map it there.
3. **Title.** A keyword of the item appears in the course title.

When a synopsis is supplied, an item suggested only by the title is dropped if the synopsis does not support it. A few title words are blocked for an item where they name something else, e.g. "nuclear medicine" is not counted as atomic/nuclear physics and "magnetic resonance" is not counted as electricity and magnetism. **Confidence** is High when the synopsis and another source agree, Medium for the synopsis alone or an identical Appendix A title, and Low for title evidence only.

## The 60 CU benchmark and reinforcing courses
The manuscript and the tool count credit on the 15 prerequisite items with one rule (Eq. 3 of the manuscript):

1. **Every compulsory course mapped to at least one of the 15 items is counted**, once, however many items it covers.
2. **An elective course is counted only for an item that no compulsory course covers**, and then one elective per item: the one with the most credits (the first listed if equal).

Any other elective mapped to an item is *reinforcing*. A reinforcing course

* is listed in the remark of the item ("Reinforced by elective course(s): ..."),
* does not change the coverage level of the item (one compulsory course plus one reinforcing elective is Dedicated, not Split),
* is not counted in the 60 CU benchmark,
* still counts in E of AchPM% (Eq. 2 of the manuscript), because a student can choose it.

The rule needs the course type. If Type is not supplied, every course is treated as compulsory and no course is reinforcing. The reference data in `data/` state the value of Eq. 3 for each bachelor's programme in its credit-unit summary, and `tcs56_tool.m` recomputes it from the course list as a check.

## Testing
`validate_tool.m` runs the tool on the 19 course lists of Appendix A and writes its result beside the manual classification (CSV files), with the programme's own institution left out of the reference data.

## Limitations
The result is an automated, indicative mapping based on course titles, synopses and keyword rules. It cannot judge the depth or quality of teaching, and it is **not** an accreditation, MQA or MAHPC registration decision. For bachelor's programmes, professional/clinical items show undergraduate exposure only, because TCS-56 places that content at postgraduate level. Institutions in Appendix A are anonymised as University A–H, and the two comparator institutions as University X (United Kingdom) and University Y (Australia). The keyword rules in `code/tcs56_config.m` can be adjusted.

## Licence and citation
Released under the MIT Licence (see `LICENSE`). You are free to use, modify and share the tool, provided the copyright and licence notice is kept. If you use it in your work, please acknowledge it by citing:

Mohd Zin H, et al. Auditing Medical Physics Education against IAEA TCS-56: A Course-Level Framework and Open-Source Tool. Manuscript in preparation.

GitHub's **"Cite this repository"** button gives this citation in APA and BibTeX formats.
