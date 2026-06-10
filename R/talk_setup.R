# ─────────────────────────────────────────────────────────────────────────────
# talk_setup.R
# Shared data prep, statistics, theme, and figure functions for the conference
# talk artifacts (handout.qmd, slides.qmd). Ported from report.qmd so the
# figures stay identical across the report and the talk materials.
#
#   source("talk_setup.R")  →  exposes plot_*() functions + w_* stat lists
# ─────────────────────────────────────────────────────────────────────────────

suppressPackageStartupMessages({
  library(ggplot2)
  library(hrbrthemes)
  library(ggalluvial)
})

# ── Data ──────────────────────────────────────────────────────────────────────
d <- read.csv("vibe_coding_merged_wide.csv", check.names = FALSE,
              stringsAsFactors = FALSE, na.strings = c("", "NA"))

# ── Scale maps ────────────────────────────────────────────────────────────────
lmap <- c("Strongly Disagree"=1,"Disagree"=2,"Neutral"=3,"Agree"=4,"Strongly Agree"=5)
cmap <- c("Not at all confident"=1,"Slightly confident"=2,"Moderately confident"=3,
          "Very confident"=4,"Extremely confident"=5)
pmap <- c("Not at all prepared"=1,"Slightly prepared"=2,"Moderately prepared"=3,
          "Well prepared"=4,"Very well prepared"=5)
to_num <- function(x, map) unname(map[trimws(x)])

item_means <- function(vars, map)
  sapply(vars, function(v) mean(to_num(d[[v]], map), na.rm = TRUE))

comp <- function(vars, map)
  rowMeans(sapply(vars, function(v) to_num(d[[v]], map)), na.rm = TRUE)

# ── Item-level means ──────────────────────────────────────────────────────────
se_pre_items  <- item_means(paste0("pre_Q_SelfEfficacy_", 1:5), lmap)
se_post_items <- item_means(paste0("post_Q_SelfEfficacy_Post_", 1:5), lmap)
kn_pre_items  <- item_means(paste0("pre_Q_Knowledge_", 1:5), lmap)
kn_post_items <- item_means(paste0("post_Q_Knowledge_Post_", 1:5), lmap)
br_pre_items  <- item_means(paste0("pre_Q_Barriers_", 1:4), lmap)
br_post_items <- item_means(paste0("post_Q_Barriers_Post_", 1:4), lmap)
att_pre_items  <- item_means(paste0("pre_Q_Attitudes_", 1:5), lmap)
att_post_items <- item_means(paste0("post_Q_Attitudes_Post_", 1:5), lmap)

# ── Composite row scores ──────────────────────────────────────────────────────
se_pre  <- comp(paste0("pre_Q_SelfEfficacy_", 1:5), lmap)
se_post <- comp(paste0("post_Q_SelfEfficacy_Post_", 1:5), lmap)
kn_pre  <- comp(paste0("pre_Q_Knowledge_", 1:5), lmap)
kn_post <- comp(paste0("post_Q_Knowledge_Post_", 1:5), lmap)
br_pre  <- comp(paste0("pre_Q_Barriers_", 1:4), lmap)
br_post <- comp(paste0("post_Q_Barriers_Post_", 1:4), lmap)

ic_pre  <- to_num(d[["pre_Q_InterviewConfidence"]],       cmap)
ic_post <- to_num(d[["post_Q_InterviewConfidence_Post"]], cmap)
cc_pre  <- to_num(d[["pre_Q_CollabConfidence"]],          cmap)
cc_post <- to_num(d[["post_Q_CollabConfidence_Post"]],    cmap)
pc_pre  <- to_num(d[["pre_Q_PitchConfidence"]],           cmap)
pc_post <- to_num(d[["post_Q_PitchConfidence_Post"]],     cmap)
hp_pre  <- to_num(d[["pre_Q_HumanitiesPrep"]],            pmap)
hp_post <- to_num(d[["post_Q_HumanitiesPrep_Post"]],      pmap)

# ── Wilcoxon + rank-biserial r ────────────────────────────────────────────────
wtest <- function(pre, post) {
  diffs <- (post - pre)[!is.na(post - pre)]
  w  <- wilcox.test(diffs, exact = FALSE)
  n  <- length(diffs)
  r  <- abs(1 - 2 * w$statistic / (n * (n + 1) / 2))
  list(p = w$p.value, r = round(r, 2), n = n,
       pre_m = round(mean(pre, na.rm=TRUE), 2),
       post_m = round(mean(post, na.rm=TRUE), 2),
       delta = round(mean(post - pre, na.rm=TRUE), 2))
}

w_se  <- wtest(se_pre, se_post)
w_kn  <- wtest(kn_pre, kn_post)
w_br  <- wtest(br_pre, br_post)
w_ic  <- wtest(ic_pre, ic_post)
w_pc  <- wtest(pc_pre, pc_post)
w_cc  <- wtest(cc_pre, cc_post)
w_hp  <- wtest(hp_pre, hp_post)
w_att <- wtest(comp(paste0("pre_Q_Attitudes_", 1:5), lmap),
               comp(paste0("post_Q_Attitudes_Post_", 1:5), lmap))

# ── Theme + shared aesthetics ─────────────────────────────────────────────────
PRE  <- "#A8C5E0"   # soft blue
POST <- "#1B4F8A"   # deep navy

# Global text-size scale. 1 = slide size (large, accessibility-tuned). Compact
# documents (playbook, handout) set TEXT_SCALE < 1 — either before sourcing this
# file or after — so labels don't overlap in their smaller figures. S() is read
# live at plot-call time, so setting TEXT_SCALE after source() still takes effect.
if (!exists("TEXT_SCALE")) TEXT_SCALE <- 1
S <- function(pt) pt * TEXT_SCALE

theme_vibe <- function(base_size = S(16)) {
  theme_ipsum(base_size = base_size, base_family = "sans") +
    theme(
      panel.grid.major.x = element_blank(),
      panel.grid.minor   = element_blank(),
      panel.grid.major.y = element_line(color = "gray90", linewidth = 0.4),
      axis.line.x  = element_line(color = "gray70", linewidth = 0.4),
      axis.ticks.x = element_line(color = "gray70", linewidth = 0.4),
      legend.position   = "top",
      legend.title      = element_blank(),
      legend.key.size   = unit(0.7, "cm"),
      legend.text       = element_text(size = S(17)),
      plot.title        = element_text(face = "bold", size = S(22), hjust = 0),
      plot.subtitle     = element_text(size = S(16), color = "gray40", hjust = 0,
                                       margin = margin(b = 8)),
      plot.caption      = element_text(size = S(13), color = "gray55",
                                       hjust = 0, margin = margin(t = 14)),
      axis.title.x      = element_text(size = S(17), margin = margin(t = 6)),
      axis.title.y      = element_text(size = S(17), margin = margin(r = 6)),
      axis.text.x       = element_text(size = S(15), lineheight = 1.15),
      axis.text.y       = element_text(size = S(15), lineheight = 1.15),
      plot.margin       = margin(8, 12, 8, 8)
    )
}

make_long <- function(pre_vals, post_vals, labels)
  data.frame(
    Item = factor(rep(labels, 2), levels = labels),
    Time = factor(rep(c("Pre-program", "Post-program"), each = length(labels)),
                  levels = c("Pre-program", "Post-program")),
    Mean = c(pre_vals, post_vals))

neutral_line <- geom_hline(yintercept = 3, linetype = "dashed",
                           color = "gray60", linewidth = 0.45)
score_axis <- scale_y_continuous(limits = c(0, 5.6), breaks = 1:5, expand = c(0, 0))
bar_labels <- function()
  geom_text(aes(label = sprintf("%.2f", Mean)),
            position = position_dodge(0.72), vjust = -0.45,
            size = S(5.6), color = "gray30")

fill_prepost <- scale_fill_manual(values = c("Pre-program"=PRE, "Post-program"=POST))

# ── Figure functions ──────────────────────────────────────────────────────────

plot_overview <- function() {
  constructs <- c("Self-Efficacy", "Knowledge", "Attitudes", "Barriers*",
                  "Interview\nConfidence", "Pitch\nConfidence",
                  "Collab\nConfidence", "Humanities\nPrep")
  pre_means  <- c(mean(se_pre), mean(kn_pre),
                  mean(comp(paste0("pre_Q_Attitudes_",1:5),lmap)), mean(br_pre),
                  mean(ic_pre), mean(pc_pre), mean(cc_pre), mean(hp_pre))
  post_means <- c(mean(se_post), mean(kn_post),
                  mean(comp(paste0("post_Q_Attitudes_Post_",1:5),lmap)), mean(br_post),
                  mean(ic_post), mean(pc_post), mean(cc_post), mean(hp_post))
  sig <- c("*","**","","*","*","*","","")
  ov <- data.frame(Construct = factor(constructs, levels = rev(constructs)),
                   Pre = pre_means, Post = post_means, Sig = sig)
  ov_long <- rbind(
    data.frame(Construct=ov$Construct, Mean=ov$Pre,  Time="Pre-program"),
    data.frame(Construct=ov$Construct, Mean=ov$Post, Time="Post-program"))
  ov_long$Time <- factor(ov_long$Time, levels=c("Pre-program","Post-program"))
  note <- "* Barriers scale: higher = stronger barrier (reduction = improvement).\n* p < .05   ** p < .01"
  ggplot() +
    geom_segment(data = ov, aes(y = Construct, yend = Construct, x = Pre, xend = Post),
                 color = "gray75", linewidth = 1.2) +
    geom_point(data = ov_long, aes(y = Construct, x = Mean, color = Time, shape = Time),
               size = S(4.4)) +
    geom_text(data = ov[ov$Sig != "", ],
              aes(y = Construct, x = pmax(Pre, Post) + 0.18, label = Sig),
              size = S(7), color = "#C0392B", fontface = "bold") +
    scale_color_manual(values = c("Pre-program" = PRE, "Post-program" = POST)) +
    scale_shape_manual(values = c("Pre-program" = 1, "Post-program" = 19)) +
    scale_x_continuous(limits = c(1, 5.6), breaks = 1:5) +
    geom_vline(xintercept = 3, linetype = "dashed", color = "gray60", linewidth = 0.4) +
    labs(x = "Mean score (1–5)", y = NULL, caption = note) +
    theme_vibe() +
    theme(panel.grid.major.y = element_line(color = "gray93"),
          panel.grid.major.x = element_line(color = "gray90", linewidth = 0.3))
}

plot_se <- function() {
  se_labels <- c("Build a web app\nor prototype","Use AI tools to\ngenerate code",
                 "Translate problems\ninto solutions","Test & debug\nAI prototypes",
                 "Manage an AI\ncoding agent")
  ggplot(make_long(se_pre_items, se_post_items, se_labels),
         aes(x = Item, y = Mean, fill = Time)) +
    neutral_line + geom_col(position = position_dodge(0.72), width = 0.65) +
    bar_labels() + fill_prepost + score_axis +
    labs(title = "Self-Efficacy: Pre vs. Post Program",
         subtitle = sprintf("Composite: %.2f → %.2f  (Δ = %+.2f,  Wilcoxon p = %.3f,  r = %.2f)",
                            w_se$pre_m, w_se$post_m, w_se$delta, w_se$p, w_se$r),
         x = NULL, y = "Mean score (1–5)", caption = "Dashed line = neutral midpoint (3.0)") +
    theme_vibe()
}

plot_knowledge <- function() {
  kn_labels <- c("Understand\nvibe coding","Explain AI vs.\ntraditional\ncoding",
                 "Understand\nproduct manager\nrole","Write effective\nAI prompts",
                 "Human-in-the-\nloop concept")
  ggplot(make_long(kn_pre_items, kn_post_items, kn_labels),
         aes(x = Item, y = Mean, fill = Time)) +
    neutral_line + geom_col(position = position_dodge(0.72), width = 0.65) +
    bar_labels() + fill_prepost + score_axis +
    labs(title = "AI and Coding Knowledge: Pre vs. Post Program",
         subtitle = sprintf("Composite: %.2f → %.2f  (Δ = %+.2f,  Wilcoxon p = %.3f,  r = %.2f)",
                            w_kn$pre_m, w_kn$post_m, w_kn$delta, w_kn$p, w_kn$r),
         x = NULL, y = "Mean score (1–5)", caption = "Dashed line = neutral midpoint (3.0)") +
    theme_vibe()
}

plot_barriers <- function() {
  br_labels <- c("Lack of tech skills\nbars career\nadvancement","Intimidated by\ncoding / software",
                 "Humanities degree\nnot valued in tech","Need CS degree\nto contribute")
  ggplot(make_long(br_pre_items, br_post_items, br_labels),
         aes(x = Item, y = Mean, fill = Time)) +
    neutral_line + geom_col(position = position_dodge(0.72), width = 0.65) +
    bar_labels() + fill_prepost + score_axis +
    labs(title = "Perceived Barriers: Pre vs. Post Program",
         subtitle = sprintf("Composite: %.2f → %.2f  (Δ = %.2f,  Wilcoxon p = %.3f,  r = %.2f)  |  Lower = fewer barriers",
                            w_br$pre_m, w_br$post_m, w_br$delta, w_br$p, w_br$r),
         x = NULL, y = "Mean score (1–5)\nhigher = stronger barrier",
         caption = "Dashed line = neutral midpoint (3.0)") +
    theme_vibe() +
    theme(axis.text.x = element_text(size = S(15), lineheight = 1.15))
}

plot_attitudes <- function() {
  att_labels <- c("Coding is\nrelevant to\nmy career","Humanities\nmajors can\ncreate technology",
                  "I could work in\nor alongside tech","AI makes\nsoftware more\naccessible",
                  "Tech literacy\naids ethical\ndecisions")
  ggplot(make_long(att_pre_items, att_post_items, att_labels),
         aes(x = Item, y = Mean, fill = Time)) +
    neutral_line + geom_col(position = position_dodge(0.72), width = 0.65) +
    bar_labels() + fill_prepost + score_axis +
    labs(title = "Attitudes Toward Technology: Pre vs. Post Program",
         subtitle = sprintf("Composite: %.2f → %.2f  (Δ = %+.2f,  Wilcoxon p = %.3f)\nCeiling effect — no significant change",
                            w_att$pre_m, w_att$post_m, w_att$delta, w_att$p),
         x = NULL, y = "Mean score (1–5)", caption = "Dashed line = neutral midpoint (3.0)") +
    theme_vibe()
}

plot_confidence <- function() {
  conf_labels <- c("Interview\nConfidence", "Pitch\nConfidence",
                   "Collaboration\nConfidence", "Humanities\nPreparedness")
  conf_pre  <- c(mean(ic_pre,na.rm=T), mean(pc_pre,na.rm=T),
                 mean(cc_pre,na.rm=T), mean(hp_pre,na.rm=T))
  conf_post <- c(mean(ic_post,na.rm=T), mean(pc_post,na.rm=T),
                 mean(cc_post,na.rm=T), mean(hp_post,na.rm=T))
  sig_conf <- data.frame(Item = factor(conf_labels, levels = conf_labels),
                         ypos = pmax(conf_pre, conf_post) + 0.22,
                         label = c("*","*","",""))
  ggplot(make_long(conf_pre, conf_post, conf_labels),
         aes(x = Item, y = Mean, fill = Time)) +
    neutral_line + geom_col(position = position_dodge(0.72), width = 0.65) +
    bar_labels() +
    geom_text(data = sig_conf[sig_conf$label!="",],
              aes(x = Item, y = ypos, label = label),
              inherit.aes = FALSE, size = S(7), color = "#C0392B", fontface = "bold") +
    fill_prepost + scale_y_continuous(limits = c(0, 5.6), breaks = 1:5, expand = c(0,0)) +
    labs(title = "Professional Confidence and Preparedness: Pre vs. Post Program",
         subtitle = "5-point confidence/preparedness scales  |  * Wilcoxon p < .05",
         x = NULL, y = "Mean score (1–5)", caption = "Dashed line = neutral midpoint (3.0)") +
    theme_vibe()
}

plot_outcomes <- function() {
  lo_mat   <- sapply(paste0("post_Q_LearningOutcomes_", 1:6), function(v) to_num(d[[v]], lmap))
  lo_means <- colMeans(lo_mat, na.rm = TRUE)
  lo_labels <- c("Changed how I think about\nmy potential in tech","Skills I will use in\nfuture work",
                 "More prepared for\nthe job market","Saw connections between\nHumanities & tech",
                 "Capable of building a\nprototype with AI","Clearer understanding of\nworking with AI")
  lo_df <- data.frame(Item = factor(lo_labels, levels = rev(lo_labels)), Mean = rev(lo_means))
  ggplot(lo_df, aes(y = Item, x = Mean)) +
    geom_col(fill = POST, width = 0.65) +
    geom_vline(xintercept = 4, linetype = "dashed", color = "gray60", linewidth = 0.45) +
    geom_text(aes(label = sprintf("%.2f", Mean)), hjust = -0.2, size = S(5.6), color = "gray25") +
    scale_x_continuous(limits = c(0, 5.6), breaks = 1:5, expand = c(0,0)) +
    labs(title = "Post-Program Learning Outcomes",
         subtitle = sprintf("Overall mean = %.2f / 5.0  (n = 9)", mean(lo_means)),
         x = "Mean agreement (1–5)", y = NULL, caption = "Dashed line = Agree threshold (4.0)") +
    theme_vibe() +
    theme(panel.grid.major.y = element_blank(),
          panel.grid.major.x = element_line(color = "gray90", linewidth = 0.3))
}

plot_intentions <- function() {
  intent_df <- data.frame(
    Item = factor(rep(c("Continue using\nAI coding tools","Pursue further\ntech training",
                        "Include project\nin portfolio"), each = 3),
                  levels = c("Continue using\nAI coding tools","Pursue further\ntech training",
                             "Include project\nin portfolio")),
    Response = factor(rep(c("Very Likely","Likely","Neutral"), 3),
                      levels = c("Neutral","Likely","Very Likely")),
    Count = c(7, 1, 1,   3, 4, 2,   7, 1, 1))
  ggplot(intent_df, aes(y = Item, x = Count, fill = Response)) +
    geom_col(position = "stack", width = 0.55) +
    geom_text(aes(label = ifelse(Count > 0, Count, "")),
              position = position_stack(vjust = 0.5), size = S(5.6), color = "white", fontface = "bold") +
    scale_fill_manual(values = c("Neutral"="#D0D0D0","Likely"="#7BAFD4","Very Likely"=POST)) +
    scale_x_continuous(breaks = 0:9, expand = c(0, 0.2)) +
    labs(title = "Future Intentions",
         subtitle = "Number of participants by response category (n = 9)",
         x = "Number of participants", y = NULL) +
    guides(fill = guide_legend(reverse = TRUE)) +
    theme_vibe() +
    theme(panel.grid.major.y = element_blank(),
          panel.grid.major.x = element_line(color = "gray90", linewidth = 0.3))
}

plot_alluvial <- function() {
  conf_pre  <- trimws(d[["pre_Q_InterviewConfidence"]])
  conf_post <- trimws(d[["post_Q_InterviewConfidence_Post"]])
  ca        <- trimws(d[["post_Q_CareerChange"]])
  collapse_conf <- function(x)
    ifelse(grepl("Extremely|Very", x), "High",
    ifelse(grepl("Moderately", x),    "Medium", "Low"))
  alluv <- data.frame(
    PreConf  = factor(collapse_conf(conf_pre),  levels = c("Low", "Medium", "High")),
    PostConf = factor(collapse_conf(conf_post), levels = c("Low", "Medium", "High")),
    Career   = factor(
      ifelse(grepl("same", ca), "No change",
      ifelse(grepl("Somewhat", ca), "Somewhat\nopen", "Actively\nconsidering")),
      levels = c("No change", "Somewhat\nopen", "Actively\nconsidering")))
  alluv$ConfChange <- factor(
    ifelse(as.integer(alluv$PostConf) > as.integer(alluv$PreConf), "Confidence increased",
    ifelse(as.integer(alluv$PostConf) < as.integer(alluv$PreConf), "Confidence decreased",
                                                                    "Confidence unchanged")),
    levels = c("Confidence decreased", "Confidence unchanged", "Confidence increased"))
  agg <- as.data.frame(table(alluv$PreConf, alluv$PostConf, alluv$Career, alluv$ConfChange))
  names(agg) <- c("PreConf", "PostConf", "Career", "ConfChange", "Freq")
  agg <- agg[agg$Freq > 0, ]
  ggplot(agg, aes(y = Freq, axis1 = PreConf, axis2 = PostConf, axis3 = Career)) +
    geom_alluvium(aes(fill = ConfChange), width = 0.28, alpha = 0.78, knot.pos = 0.4) +
    geom_stratum(width = 0.28, fill = "gray93", color = "gray55", linewidth = 0.35) +
    geom_text(stat = "stratum", aes(label = after_stat(stratum)), size = S(4.3), lineheight = 0.95) +
    scale_x_discrete(limits = c("Interview Confidence\n(pre-program)",
                                "Interview Confidence\n(post-program)",
                                "Career Impact\n(post-program)"),
                     expand = c(0.12, 0.12)) +
    scale_y_continuous(breaks = 0:9) +
    scale_fill_manual(values = c("Confidence decreased" = "#C0392B",
                                 "Confidence unchanged" = "#9AA5B1",
                                 "Confidence increased" = POST)) +
    labs(title = "From Interview Confidence to Career Impact",
         subtitle = "Each ribbon = one or more participants sharing the same profile (n = 9)",
         x = NULL, y = "Number of participants") +
    theme_vibe() +
    theme(legend.position = "top", panel.grid.major.x = element_blank(),
          axis.text.x = element_text(size = S(15), lineheight = 1.1),
          axis.line.x = element_blank(), axis.ticks.x = element_blank())
}

plot_baseline <- function() {
  coding_lvl <- c(
    "No experience at all" = "None",
    "I have tried a tutorial or introductory lesson but did not continue" = "Tried a\ntutorial",
    "I have completed a course or self-taught project" = "Course /\nself-taught")
  ai_lvl <- c(
    "Never" = "Never",
    "Sometimes (a few times a month)" = "A few times\na month",
    "Often (weekly or more)" = "Weekly\nor more")
  lv <- c("None","Tried a\ntutorial","Course /\nself-taught",
          "Never","A few times\na month","Weekly\nor more")
  df <- rbind(
    data.frame(Facet = "Prior coding experience",
               Level = unname(coding_lvl[trimws(d$pre_Q_CodingExperience)]),
               stringsAsFactors = FALSE),
    data.frame(Facet = "AI-tool use (before program)",
               Level = unname(ai_lvl[trimws(d$pre_Q_AIUsage)]),
               stringsAsFactors = FALSE))
  df$Level <- factor(df$Level, levels = lv)
  df$Facet <- factor(df$Facet,
                     levels = c("Prior coding experience", "AI-tool use (before program)"))
  agg <- as.data.frame(table(df$Facet, df$Level))
  names(agg) <- c("Facet", "Level", "n")
  agg <- agg[agg$n > 0, ]
  ggplot(agg, aes(x = Level, y = n)) +
    geom_col(fill = POST, width = 0.68) +
    geom_text(aes(label = n), vjust = -0.4, size = S(6), color = "gray25") +
    facet_wrap(~ Facet, scales = "free_x") +
    scale_y_continuous(limits = c(0, 7), breaks = 0:6, expand = c(0, 0)) +
    labs(title = "Baseline tech profile (pre-program, n = 9)",
         subtitle = "AI-comfortable, but not coders",
         x = NULL, y = "Participants") +
    theme_vibe() +
    theme(panel.grid.major.x = element_blank(),
          axis.text.x = element_text(size = S(14), lineheight = 1.0),
          strip.text = element_text(face = "bold", size = S(18)))
}
