# Vibe Coding Hackathon — Facilitator's Kit

A complete, adaptable toolkit for running a **liberal-arts-oriented "vibe coding" hackathon**: a program that moves liberal-arts students from passive AI consumers to creators who build working software prototypes in a single day, guided by an AI agent in plain language.

This kit accompanies the inaugural Vibe Coding Hackathon at the Meditz College of Arts and Sciences, Fairfield University. Everything here is meant to be **forked, adapted, and re-run on your own campus.**

> **Evidence it works (n = 9 paired participants):** large, statistically significant gains in technology self-efficacy and AI/coding knowledge, a drop in perceived barriers, and two-thirds of participants rethinking tech-adjacent careers — after a single six-hour event. Treat all inference as exploratory at this sample size.

## What's in here

| Path | What it is |
|---|---|
| [`field-guide/`](field-guide/) | **The Facilitator's Field Guide** — the full blueprint: phases, run-of-show, judging rubric, campus-coalition strategy, recruitment, and the assessment kit. Start here. (`.qmd` source + compiled `.pdf`) |
| [`HACKATHON_THEME.md`](HACKATHON_THEME.md) | **The Kaizen theme guide** handed to participants — the pedagogy and the day's challenge framing. |
| [`NEWSLETTER_SAMPLE.md`](NEWSLETTER_SAMPLE.md) | **A sample clinic newsletter** sent to participants between the workshop and the event — models the encouraging, practical tone that sustains momentum. |
| [`SURVEY_INSTRUMENT.md`](SURVEY_INSTRUMENT.md) | **The pre/post survey instrument** — the blank questionnaire (questions + response scales) you can recreate in your own Qualtrics. No response data, just the instrument. |
| [`R/`](R/) | **The analysis pipeline** — base-R scripts to clean survey exports, recode Likert items, and produce the figures, plus the `codebook.csv` that drives the recoding. |
| [`ANALYSIS_GUIDE.md`](ANALYSIS_GUIDE.md) | How the R code works and how to point it at your own survey data. |
| [`images/`](images/) | Figures referenced by the documents. |

## How to use it

1. **Read the Field Guide** (`field-guide/field-guide.pdf`) for the complete model.
2. **Adapt the theme** in `HACKATHON_THEME.md` to your event (or keep Kaizen).
3. **Build the assessment in from day one.** The full questionnaire is in [`SURVEY_INSTRUMENT.md`](SURVEY_INSTRUMENT.md) (also reproduced in the Field Guide's appendix); the analysis pipeline in `R/` shows how to score it.
4. **Run a variation, measure it, and share what you learned.**

## Rendering the documents

The `.qmd` sources are built with [Quarto](https://quarto.org/) and R:

```bash
quarto render field-guide/field-guide.qmd
```

> **Note on data:** the R scripts and figures depend on participant survey data, which is **not included** in this repository to protect student privacy (see below). The compiled `field-guide.pdf` is provided so you can read everything as-is. To regenerate the figures, supply your own survey exports in the format described in `ANALYSIS_GUIDE.md` and re-run the pipeline.

## A note on privacy

This kit intentionally **excludes all participant data** — raw survey exports, merged datasets, name rosters, and event photos of students. The analysis scripts are provided as a reusable template; plug in your own (appropriately consented and de-identified) data. If you collect survey data, follow your institution's IRB/FERPA guidance and store identifiers separately from responses.

## Attribution

- Created by Tommy Xie, Ph.D., Fredrickson Family Innovation Lab, Meditz College of Arts and Sciences, Fairfield University.
- The "skateboard → car" MVP diagram in `images/` is by **Henrik Kniberg** (source: blog.crisp.se) and is included for illustration; it is not covered by this repository's license.

## License

_Add a license of your choice (e.g., CC BY 4.0 for the documents, MIT for the code) before publishing._
