# Vibe Coding Hackathon — Pre/Post Survey Cleaning
#
# Reads the two raw Qualtrics CSV exports, drops the extra header rows,
# normalizes student names, joins pre <-> post on name, and keeps only
# the students who completed the post-event survey (n = 9).
#
# Outputs:
#   - vibe_coding_merged_wide.csv  (one row per student, pre_* and post_* columns)
#   - vibe_coding_merged_long.csv  (long format for ggplot / paired tests on shared items)

suppressPackageStartupMessages({
  # Base R only — no extra package install required.
})

# ---------- paths ----------
data_dir <- "/Users/lxie/Desktop/vibe_coding_report"
pre_path  <- file.path(data_dir, "Vibe Coding Hackaton Pre-Training Survey_April 20, 2026_15.59.csv")
post_path <- file.path(data_dir, "Vibe Coding Post-Event Survey_April 20, 2026_15.58.csv")

# ---------- helper: read Qualtrics CSV ----------
# Qualtrics exports have 3 header rows (records, not lines — row 2 has embedded
# newlines inside quoted question text):
#   record 1: short variable names (what we want)
#   record 2: full question text
#   record 3: ImportId JSON
# Read with header = TRUE so record 1 becomes column names, then drop the
# first two data rows (question text + ImportIds).
read_qualtrics <- function(path) {
  df <- read.csv(path, header = TRUE, stringsAsFactors = FALSE,
                 check.names = FALSE, na.strings = c("", "NA"))
  df <- df[-c(1, 2), , drop = FALSE]
  rownames(df) <- NULL
  df
}

pre  <- read_qualtrics(pre_path)
post <- read_qualtrics(post_path)

# ---------- drop Qualtrics admin columns we don't need for analysis ----------
admin_cols <- c("StartDate", "EndDate", "Status", "IPAddress", "Progress",
                "Duration (in seconds)", "Finished", "RecordedDate", "ResponseId",
                "RecipientLastName", "RecipientFirstName", "RecipientEmail",
                "ExternalReference", "LocationLatitude", "LocationLongitude",
                "DistributionChannel", "UserLanguage")
pre  <- pre[ , !(names(pre)  %in% admin_cols), drop = FALSE]
post <- post[, !(names(post) %in% admin_cols), drop = FALSE]

# ---------- normalize names for matching ----------
# Trim whitespace, collapse internal spaces, lowercase. Then patch known typos.
normalize_name <- function(x) {
  x <- trimws(x)
  x <- gsub("\\s+", " ", x)
  x <- tolower(x)
  # Patch any known name typos so pre/post records match by name.
  # Add a line per correction, e.g.:
  #   x <- ifelse(x == "jane doh", "jane doe", x)
  x
}

pre$name_key  <- normalize_name(pre$Q_Name)
post$name_key <- normalize_name(post$Q_Name)

# Use the post-survey spelling as the canonical display name.
canonical_names <- setNames(trimws(post$Q_Name), post$name_key)

# ---------- prefix non-key columns so pre/post don't collide ----------
prefix_cols <- function(df, prefix, keep = c("name_key")) {
  to_prefix <- setdiff(names(df), keep)
  names(df)[match(to_prefix, names(df))] <- paste0(prefix, "_", to_prefix)
  df
}

pre_p  <- prefix_cols(pre,  "pre")
post_p <- prefix_cols(post, "post")

# ---------- join: keep only students who completed the post survey ----------
merged <- merge(post_p, pre_p, by = "name_key", all.x = TRUE, all.y = FALSE,
                sort = FALSE)

# Replace the prefixed name columns with a single canonical "name" column.
merged$name <- canonical_names[merged$name_key]
merged$pre_Q_Name  <- NULL
merged$post_Q_Name <- NULL
merged$name_key    <- NULL

# Reorder: name first
merged <- merged[, c("name", setdiff(names(merged), "name"))]

# ---------- merge in cohort grouping info (major + class year) ----------
# Adds two character columns at the end of `merged`: cohort_class_year and
# cohort_major. New columns are not referenced anywhere in the existing
# analysis pipeline, so this is additive only.
cohort_path <- file.path(data_dir, "Vibe Coding Cohort Grouping - final grouping.csv")
if (file.exists(cohort_path)) {
  cohort <- read.csv(cohort_path, header = TRUE, stringsAsFactors = FALSE,
                     check.names = FALSE, na.strings = c("", "NA"))
  name_col  <- grep("full name",  names(cohort), ignore.case = TRUE, value = TRUE)[1]
  major_col <- grep("major",      names(cohort), ignore.case = TRUE, value = TRUE)[1]
  year_col  <- grep("class year", names(cohort), ignore.case = TRUE, value = TRUE)[1]

  cohort_keys <- normalize_name(cohort[[name_col]])
  # Alias: post-survey uses "Maggie Freeman", cohort grouping uses "Margaret Freeman"
  cohort_keys <- ifelse(cohort_keys == "margaret freeman", "maggie freeman", cohort_keys)

  merged_keys <- normalize_name(merged$name)
  merged$cohort_class_year <- trimws(cohort[[year_col]])[match(merged_keys, cohort_keys)]
  merged$cohort_major      <- trimws(cohort[[major_col]])[match(merged_keys, cohort_keys)]

  unmatched_cohort <- merged$name[is.na(merged$cohort_major)]
  if (length(unmatched_cohort) > 0) {
    cat("WARNING: students with no cohort-grouping match:\n")
    cat(paste("  -", unmatched_cohort), sep = "\n")
  } else {
    cat(sprintf("Cohort grouping matched for all %d students.\n", nrow(merged)))
  }
}

# ---------- sanity check ----------
n_post <- nrow(post)
n_merged <- nrow(merged)
n_matched_pre <- sum(!is.na(merged$pre_Q_CodingExperience))
cat(sprintf("Post-survey respondents: %d\n", n_post))
cat(sprintf("Merged rows (post + matched pre): %d\n", n_merged))
cat(sprintf("Of those, students with a pre-survey match: %d\n", n_matched_pre))
unmatched <- merged$name[is.na(merged$pre_Q_CodingExperience)]
if (length(unmatched) > 0) {
  cat("WARNING: post-survey students with no pre-survey match:\n")
  cat(paste("  -", unmatched), sep = "\n")
}

# ---------- write wide CSV ----------
out_wide <- file.path(data_dir, "vibe_coding_merged_wide.csv")
write.csv(merged, out_wide, row.names = FALSE, na = "")
cat(sprintf("Wrote: %s  (%d rows x %d cols)\n", out_wide, nrow(merged), ncol(merged)))

# ---------- build a long format for the items measured in BOTH surveys ----------
# These are the matched pre/post Likert blocks. The post-survey suffixes
# the variable names with "_Post"; we strip that for joining.
shared_stems <- c(
  paste0("SelfEfficacy_", 1:5),
  paste0("Attitudes_",   1:5),
  paste0("Knowledge_",   1:5),
  paste0("Barriers_",    1:4),
  "InterviewConfidence", "Portfolio", "HumanitiesPrep",
  "CollabConfidence", "PitchConfidence"
)

long_rows <- list()
for (stem in shared_stems) {
  pre_col  <- paste0("pre_Q_",  stem)
  post_col <- paste0("post_Q_", stem, "_Post")
  # Some non-Likert items in post don't have the "_Post" suffix — fall back.
  if (!(post_col %in% names(merged))) {
    alt <- paste0("post_Q_", stem)
    if (alt %in% names(merged)) post_col <- alt else next
  }
  if (!(pre_col %in% names(merged))) next
  long_rows[[stem]] <- data.frame(
    name     = merged$name,
    item     = stem,
    pre      = merged[[pre_col]],
    post     = merged[[post_col]],
    stringsAsFactors = FALSE
  )
}
long <- do.call(rbind, long_rows)

out_long <- file.path(data_dir, "vibe_coding_merged_long.csv")
write.csv(long, out_long, row.names = FALSE, na = "")
cat(sprintf("Wrote: %s  (%d rows)\n", out_long, nrow(long)))

# ---------- build codebook from raw Qualtrics row 2 (question text) ----------
extract_question_text <- function(path, survey_label) {
  df <- read.csv(path, header = TRUE, stringsAsFactors = FALSE,
                 check.names = FALSE, na.strings = c("", "NA"))
  # df[1, ] is the full question text row from the raw file.
  qtext <- as.character(unlist(df[1, ]))
  qtext <- gsub("[\r\n]+", " ", qtext)         # collapse embedded newlines
  qtext <- trimws(gsub("\\s+", " ", qtext))    # squeeze whitespace
  data.frame(
    source_variable = names(df),
    survey = survey_label,
    merged_variable = paste0(survey_label, "_", names(df)),
    question_text = qtext,
    stringsAsFactors = FALSE
  )
}

cb_pre  <- extract_question_text(pre_path,  "pre")
cb_post <- extract_question_text(post_path, "post")
codebook <- rbind(cb_pre, cb_post)

# Drop the Qualtrics admin variables and the name column from the codebook.
codebook <- codebook[!(codebook$source_variable %in% c(admin_cols, "Q_Name")), ]

# ---------- classify each variable by response scale ----------
# These tags are consumed by recode_likert.R to apply ordered factors.
classify_scale <- function(src) {
  # Likert-5 agreement scale (post-survey items embed "_Post" before the index,
  # e.g., Q_SelfEfficacy_Post_1; pre-survey items are Q_SelfEfficacy_1)
  if (grepl("^Q_(SelfEfficacy|Attitudes|Knowledge|Barriers|LearningOutcomes)(_Post)?_[0-9]+$", src))
    return("likert5")
  if (grepl("^Q_(InterviewConfidence|CollabConfidence|PitchConfidence)(_Post)?$", src))
    return("confidence5")
  if (grepl("^Q_HumanitiesPrep(_Post)?$", src))         return("prep5")
  if (src %in% c("Q_ContinueAI","Q_FurtherTraining","Q_PortfolioInclusion"))
    return("likely5")
  if (src == "Q_Satisfaction")                          return("satisfaction5")
  if (src == "Q_AIUsage")                               return("ai_usage_freq")
  if (src == "Q_CodingExperience")                      return("coding_experience3")
  if (src == "Q_Engagement")                            return("engagement3")
  if (src == "Q_NPS")                                   return("nps_0to10")
  if (src == "Q_Participation")                         return("participation")
  if (src == "Q_Portfolio")                             return("portfolio_pre")
  if (src == "Q_Portfolio_Post")                        return("portfolio_post")
  if (src == "Q_CareerChange")                          return("career_change")
  if (src %in% c("Q_Motivation","Q_ValuableComponents")) return("multiselect")
  if (grepl("_TEXT$", src) || src %in% c(
        "Q_HopeToLearn","Q_HackathonProject","Q_MostValuable",
        "Q_Improvements","Q_ShiftMoment","Q_AnythingElse"))
    return("free_text")
  "unclassified"
}
codebook$scale <- vapply(codebook$source_variable, classify_scale, character(1))

# Reorder columns; keep merged_variable first since that's how analysts will join.
codebook <- codebook[, c("merged_variable","source_variable","survey","scale","question_text")]

# Append cohort-grouping variables (sourced from the cohort CSV, not Qualtrics).
if (file.exists(cohort_path)) {
  codebook <- rbind(codebook, data.frame(
    merged_variable = c("cohort_class_year", "cohort_major"),
    source_variable = c("class_year", "major"),
    survey          = "cohort_grouping",
    scale           = "free_text",
    question_text   = c("What is your class year?",
                        "What is your major in the Meditz College?"),
    stringsAsFactors = FALSE
  ))
}

out_cb <- file.path(data_dir, "codebook.csv")
write.csv(codebook, out_cb, row.names = FALSE, na = "")
cat(sprintf("Wrote: %s  (%d rows)\n", out_cb, nrow(codebook)))
