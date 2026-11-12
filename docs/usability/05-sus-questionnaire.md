# Musika — SUS questionnaire

Hand this to the participant at the end of the session.

---

## System Usability Scale

*Please answer the following questions about the Musika website you just
used. For each question, circle one number from 1 to 5.*

**1** is *"strongly disagree"*, **5** is *"strongly agree"*.

---

| # | Statement | 1 | 2 | 3 | 4 | 5 |
| --- | --- | :-: | :-: | :-: | :-: | :-: |
| 1 | I would like to use this system frequently | ○ | ○ | ○ | ○ | ○ |
| 2 | I found the system more complex than I expected | ○ | ○ | ○ | ○ | ○ |
| 3 | I thought the system was easy to use | ○ | ○ | ○ | ○ | ○ |
| 4 | I think I would need technical support to use this system | ○ | ○ | ○ | ○ | ○ |
| 5 | I found the various features well integrated | ○ | ○ | ○ | ○ | ○ |
| 6 | I thought there was too much inconsistency in this system | ○ | ○ | ○ | ○ | ○ |
| 7 | I would imagine most musicians would learn to use it quickly | ○ | ○ | ○ | ○ | ○ |
| 8 | I found the system awkward to use | ○ | ○ | ○ | ○ | ○ |
| 9 | I felt confident using the system | ○ | ○ | ○ | ○ | ○ |
| 10 | I would need to learn a lot before I could get the system right | ○ | ○ | ○ | ○ | ○ |

---

### Before you hand this over

Say:

> *"There are no right or wrong answers, and you don't have to finish it if
> you don't want to. Some of the questions are phrased backwards on purpose —
> just answer what you actually think."*

Do not explain which ones are backwards. That is the point of them.

---

## Scoring it

The raw score is **not** the sum of the ten answers. Half the statements are
negative, so those have to be reversed.

| Odd items (1, 3, 5, 7, 9) — positive | Even items (2, 4, 6, 8, 10) — negative |
| --- | --- |
| Score − 1 | 5 − Score |
| Range 0–4 each | Range 0–4 each |

**Formula:**

```
SUS = ( sum of the five odd items, each scored (answer − 1)
      + sum of the five even items, each scored (5 − answer) ) × 2.5
```

The result is **0 to 100**.

### Worked example

Suppose someone answers: 5, 2, 5, 1, 4, 2, 4, 1, 4, 2

**Odd items (positive)** — score = answer − 1

| Item | Answer | Score |
| --- | --- | --- |
| 1 | 5 | 4 |
| 3 | 5 | 4 |
| 5 | 4 | 3 |
| 7 | 4 | 3 |
| 9 | 4 | 3 |
| | **Total** | **17** |

**Even items (negative)** — score = 5 − answer

| Item | Answer | Score |
| --- | --- | --- |
| 2 | 2 | 3 |
| 4 | 1 | 4 |
| 6 | 2 | 3 |
| 8 | 1 | 4 |
| 10 | 2 | 3 |
| | **Total** | **17** |

```
SUS = (17 + 17) × 2.5 = 85
```

**85** — a good score. (The script `scripts/usability_report.py` does this
arithmetic for you, so you do not have to.)

Each item contributes between 0 and 4, so the ten items add up to at most 40,
and 40 × 2.5 = 100. That is why the formula has the 2.5 in it.

### What the score means

| SUS score | Reading |
| --- | --- |
| Below 68 | Below the accepted average — there is real work to do |
| 68 – 80 | Acceptable |
| Above 80 | Good |
| 90 and above | Excellent |

The **average across all participants** is what goes in the report. Report the
range too — a mean of 80 with scores from 45 to 100 is a very different
finding from five people clustered around 80.

### A note on reporting honestly

The SUS is a standardised instrument, so it is fine to report the number as
the number. But a SUS score alone tells you very little. Pair it with the
task results and at least two verbatim quotes, and be willing to say the
system was confusing for someone even when the average score looks fine.
