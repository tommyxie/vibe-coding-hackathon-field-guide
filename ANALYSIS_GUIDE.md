# Vibe Coding Hackathon: Analysis Pipeline

This guide explains the R analysis code for processing and analyzing the pre/post survey data.

> **No response data is included.** The raw Qualtrics exports contain student PII (names, emails, IP/geolocation) and are withheld for privacy. What *is* provided is the **survey instrument itself** — the blank questionnaire in [`SURVEY_INSTRUMENT.md`](SURVEY_INSTRUMENT.md) (human-readable) and [`R/codebook.csv`](R/codebook.csv) (machine-readable). Recreate the survey in your own Qualtrics account, collect your own (consented) responses, and run the pipeline below on those exports.

## Files

**`clean_data.R`** — Data import and cleaning
- Loads raw Qualtrics survey exports (pre and post)
- Handles Qualtrics' 3-header-row format
- Performs name-matching to join pre and post responses
- Normalizes names for matching (trim/lowercase, plus optional patches for known spelling typos between the two surveys)
- Outputs two CSV files:
  - `vibe_coding_merged_wide.csv` — one row per participant, all columns
  - `vibe_coding_merged_long.csv` — long format for paired items

**`recode_likert.R`** — Survey recoding and factor creation
- Reads `vibe_coding_merged_wide.csv`
- Converts text labels (e.g., "Strongly Agree") to ordered factors
- Creates R data object: `vibe_coding_merged_recoded.rds`
- Exports numeric version: `vibe_coding_merged_numeric.csv`
- Uses a `SCALE_LEVELS` list to classify items by response type (Likert 5-point, NPS 0–10, etc.)

**`talk_setup.R`** — Analysis and plotting functions
- Loads the recoded `.rds` file
- Computes descriptive statistics and Wilcoxon signed-rank tests
- Stores results in `w_*` objects (e.g., `w_se`, `w_kn`, `w_br`)
- Provides `plot_baseline()`, `plot_barriers()`, `plot_overview()`, `plot_alluvial()` functions for the figures
- Used by `field-guide.qmd` (the PDF field guide)

## The Codebook

**`codebook.csv`** — Variable definitions and scale mappings
- Columns: `merged_variable`, `source_variable`, `survey`, `scale`, `question_text`
- The `scale` column categorizes items (e.g., `likert5`, `confidence5`, `nps_0to10`)
- Used by `recode_likert.R` to apply the correct recoding to each variable
- Serves as the single source of truth for what each question measures

If you add new questions or change scales, edit `codebook.csv` and re-run `recode_likert.R`.

## How to Run

```bash
# 1. Clean raw Qualtrics exports and join pre/post
Rscript clean_data.R

# 2. Recode text responses to ordered factors
Rscript recode_likert.R

# 3. Generate the field guide (uses talk_setup.R)
quarto render field-guide.qmd
```

## Adapting for Your Data

1. Replace the raw Qualtrics CSVs with your own exports in the same format.
2. Update `codebook.csv` to match your question set (add/remove rows, adjust `scale` column).
3. If you added new scales (e.g., a 3-point frequency question), add a new entry to the `SCALE_LEVELS` list in `recode_likert.R`.
4. Re-run the pipeline: `Rscript clean_data.R && Rscript recode_likert.R`.

## Sample Size and Statistical Notes

The original analysis is based on **n = 9 paired participants** (pre- and post-survey). Due to the small sample size, we used non-parametric tests (use parametrics tests for larger sample size):
- **Wilcoxon signed-rank test** for paired pre/post differences (robust, no normality assumption)
- Report effect size (rank-biserial *r*; |*r*| ≥ 0.50 = large effect)
- Treat all inference as **exploratory** at this sample size

## Output Files

After running the pipeline:

- **`vibe_coding_merged_wide.csv`** — Ready for Excel or other tools; all text labels preserved
- **`vibe_coding_merged_numeric.csv`** — Ordinal columns as 1–5 integers; for JASP, SPSS, or other analysis software
- **`vibe_coding_merged_recoded.rds`** — R object with ordered factors; used by `talk_setup.R` for plots and stats

Use `.rds` for R-based analysis; use `.csv` files to share data with collaborators using other tools. Always pair the numeric CSV with `codebook.csv` so others know what the numbers mean.

---

**Base R only** — no packages required to run these scripts. If you add new analysis, consider using `tidyverse` for reproducibility.
