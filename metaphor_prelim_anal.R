library(word2vec)
set.seed(42)

setwd("~/Documents/grad_school/2026_fall/950_COMP_SOC/congressional_immigration_metaphors")

df = read_delim("data/speeches_111.txt", delim = "|")
df$speech <- iconv(df$speech, from = "UTF-8", to = "UTF-8", sub = "")

map <- read_delim("data/111_SpeakerMap.txt", delim = "|")

df_comb <- merge(df, map, by="speech_id")

df_rep <- subset(df_comb, party == "R")
df_dem <- subset(df_comb, party == "D")

model_rep <- word2vec::word2vec(
  x = tolower(df_rep$speech),
  type = "cbow",
  dim = 100,
  window = 5L,
  iter = 10L,
  negative = 10L,
  min_count = 10L
)

model_dem <- word2vec::word2vec(
  x = tolower(df_dem$speech),
  type = "cbow",
  dim = 100,
  window = 5L,
  iter = 10L,
  negative = 10L,
  min_count = 10L
)

cosine_sim <- function(a, b) {
  a <- as.numeric(a); b <- as.numeric(b)
  sum(a * b) / (sqrt(sum(a^2)) * sqrt(sum(b^2)))
}

compare <- function(word1, word2, model){
  emb1 <- predict(model, c(word1), type = "embedding")
  emb2 <- predict(model, c(word2), type = "embedding")
  return(cosine_sim(emb1, emb2))
}

compare("immigration", "flood", model_rep) # .206
compare("immigration", "flood", model_dem) # .124

predict(model_rep, c("immigration"), type = "nearest", top_n = 10)
predict(model_dem, c("immigration"), type = "nearest", top_n = 10)