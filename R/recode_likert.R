# Recode Likert / ordinal items using codebook.csv
#
# Reads:
#   - vibe_coding_merged_wide.csv  (text labels, from clean_data.R)
#   - codebook.csv                  (variable -> scale mapping, from clean_data.R)
#
# Provides:
#   - SCALE_LEVELS: the canonical level vectors for each ordinal scale.
#   - recode_with_codebook(d, cb): returns the wide df with ordinal columns
#     converted to ordered factors. Levels travel as an attribute, so labels
#     are always recoverable via levels(x).
#
# Outputs (when run as a script):
#   - vibe_coding_merged_recoded.rds   (R object — preserves factor levels)
#   - vibe_coding_merged_numeric.csv   (numeric codes only, for sharing /
#                                       importing into other tools)
#
# Usage from another R script:
#     source("recode_likert.R")
#     d  <- read.csv("vibe_coding_merged_wide.csv", check.names = FALSE,
#                    stringsAsFactors = FALSE, na.strings = c("", "NA"))
#     cb <- read.csv("codebook.csv", stringsAsFactors = FALSE)
#     d  <- recode_with_codebook(d, cb)
#     # Now: levels(d$pre_Q_SelfEfficacy_1) gives labels;
#     #      as.integer(d$pre_Q_SelfEfficacy_1) gives 1..5.

data_dir <- "/Users/lxie/Desktop/vibe_coding_report"

# ---------- canonical level vectors (lowest -> highest) ----------
SCALE_LEVELS <- list(
  likert5 = c("Strongly Disagree","Disagree","Neutral","Agree","Strongly Agree"),
  confidence5 = c("Not at all confident","Slightly confident","Moderately confident",
                  "Very confident","Extremely confident"),
  prep5 = c("Not at all prepared","Slightly prepared","Moderately prepared",
            "Well prepared","Very well prepared"),
  likely5 = c("Very unlikely","Unlikely","Neutral","Likely","Very likely"),
  satisfaction5 = c("Very dissatisfied","Dissatisfied","Neutral",
                    "Satisfied","Very satisfied"),
  ai_usage_freq = c("Never","Rarely (a few times a semester)",
                    "Sometimes (a few times a month)","Often (weekly or more)"),
  coding_experience3 = c("No experience at all",
                         "I have tried a tutorial or introductory lesson but did not continue",
                         "I have completed a course or self-taught project"),
  engagement3 = c("I was minimally engaged",
                  "I was actively engaged throughout",
                  "I went above and beyond (e.g., extra practice, self-directed learning)")
)

# ---------- core recoder ----------
# For each variable in the codebook whose scale matches one of SCALE_LEVELS,
# convert that column in d to an ordered factor with the canonical levels.
# Also handles NPS (numeric 0-10 extracted from strings like "10 — Extremely likely").
recode_with_codebook <- function(d, cb) {
  for (i in seq_len(nrow(cb))) {
    var   <- cb$merged_variable[i]
    scale <- cb$scale[i]
    if (!(var %in% names(d))) next
    raw <- trimws(as.character(d[[var]]))

    if (scale %in% names(SCALE_LEVELS)) {
      lev <- SCALE_LEVELS[[scale]]
      unknown <- setdiff(unique(raw[!is.na(raw) & raw != ""]), lev)
      if (length(unknown) > 0) {
        warning(sprintf("[%s] unrecognized values dropped to NA: %s",
                        var, paste(shQuote(unknown), collapse = ", ")))
      }
      d[[var]] <- factor(raw, levels = lev, ordered = TRUE)
    } else if (scale == "nps_0to10") {
      # Strings look like "10 — Extremely likely", "9", "5 — Neutral".
      d[[var]] <- suppressWarnings(as.integer(sub("^([0-9]+).*", "\\1", raw)))
    } else if (scale %in% c("participation","portfolio_pre","portfolio_post",
                            "career_change","multiselect","free_text")) {
      # Leave as character — these are categorical/nominal/text, no order.
      d[[var]] <- ifelse(raw == "", NA_character_, raw)
    }
    # "unclassified" or anything else: leave the column untouched.
  }
  d
}

# ---------- run when invoked as a script ----------
if (!interactive() && sys.nframe() == 0L) {
  d  <- read.csv(file.path(data_dir, "vibe_coding_merged_wide.csv"),
                 check.names = FALSE, stringsAsFactors = FALSE,
                 na.strings = c("", "NA"))
  cb <- read.csv(file.path(data_dir, "codebook.csv"),
                 stringsAsFactors = FALSE, na.strings = c("", "NA"))

  d_recoded <- recode_with_codebook(d, cb)

  # Save the factor-bearing R object (preserves labels + ordering).
  rds_path <- file.path(data_dir, "vibe_coding_merged_recoded.rds")
  saveRDS(d_recoded, rds_path)
  cat(sprintf("Wrote: %s\n", rds_path))

  # Also write a numeric companion CSV for tools that can't read .rds.
  d_num <- d_recoded
  for (nm in names(d_num)) {
    if (is.ordered(d_num[[nm]])) d_num[[nm]] <- as.integer(d_num[[nm]])
  }
  csv_path <- file.path(data_dir, "vibe_coding_merged_numeric.csv")
  write.csv(d_num, csv_path, row.names = FALSE, na = "")
  cat(sprintf("Wrote: %s  (ordinal cols are integer codes; see codebook.csv)\n",
              csv_path))

  # Quick demo: paired pre/post means for the 5 self-efficacy items.
  cat("\nPre/post mean (1-5) on Self-Efficacy items:\n")
  for (i in 1:5) {
    pre  <- as.integer(d_recoded[[paste0("pre_Q_SelfEfficacy_",  i)]])
    post <- as.integer(d_recoded[[paste0("post_Q_SelfEfficacy_Post_", i)]])
    cat(sprintf("  Item %d:  pre = %.2f   post = %.2f   delta = %+0.2f\n",
                i, mean(pre, na.rm = TRUE), mean(post, na.rm = TRUE),
                mean(post - pre, na.rm = TRUE)))
  }
}
