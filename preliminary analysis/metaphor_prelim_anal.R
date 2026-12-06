library(word2vec)
library(tidyverse)
library(conText)
library(data.table)
library(tidytext)
set.seed(42)

setwd("~/Documents/grad_school/2026_fall/950_COMP_SOC/congressional_immigration_metaphors")

df <- read_delim("data/congress_data/speeches_111.txt", delim = "|")
df$speech <- iconv(df$speech, from = "UTF-8", to = "UTF-8", sub = "")

map <- read_delim("data/congress_data/111_SpeakerMap.txt", delim = "|")

df_comb <- merge(df, map, by="speech_id")

df_rep <- subset(df_comb, party == "R")
df_dem <- subset(df_comb, party == "D")


# Read transform vectors
transform <- readRDS("data/embeddings/glove_transform_enwiki_50.rds")

# Read word vectors, scale to vector length 1, only first 100,000
glove <- setDT(read_delim("data/embeddings/glove_vectors_enwiki.txt",
                          delim = " ",
                          quote = "",
                          n_max = 100000,
                          col_names = F,
                          col_types = cols()))
glove <-  as.matrix(glove, rownames = 1)
glove <- glove / sqrt(rowSums(glove^2))
dim(glove)

nearest <- function(x, n = 10) {
  if (is.character(x)) x <- glove[x, , drop = FALSE]
  if (is.vector(x)) {
    x <- matrix(x, nrow = 1, dimnames = list("query", NULL))
  }
  word2vec_similarity(x, glove, top_n = n, type = "cosine")
}

cosine_sim <- function(a, b) {
  a <- as.numeric(a); b <- as.numeric(b)
  sum(a * b) / (sqrt(sum(a^2)) * sqrt(sum(b^2)))
}

centroid <- function(words) {
  centroid <- replicate(300, 0)
  for(word in words){
    word_vec <- glove[match(word, rownames(glove)),]
    centroid <- centroid + word_vec
  }
  centroid <- centroid / length(words)
  return(centroid)
}


get_metaphor_vector <- function(vehicle, object, k = 5){
  v_list <- nearest(vehicle, n = 500)
  o_list <- nearest(object, n = 500)
  word_list <- c()
  for(i in 1:nrow(v_list)){
    rowv <- v_list[i, ]
    wordv <- rowv$term2
    for(j in 1:nrow(o_list)){
      rowo <- o_list[j, ]
      wordo <- rowo$term2
      if(wordo == wordv){
        word_list <- rbind(word_list, c(wordo, max(c(i,j))))
      }
    }
  }
  print(word_list)
  word_list[,2] <- as.numeric(word_list[,2])
  print(word_list)
  word_list <- word_list[order(word_list[,2]),]
  top_k <- word_list[1:k,1]
  return(centroid(c(object, top_k)))
}

met <- get_metaphor_vector("flood", "immigrant", 5)

compare_word <- function(met_vec, word){
  word_vec <- glove[match(word, rownames(glove)),]
  return (cosine_sim(met_vec, word_vec))
}

compare_word(met, "immigrant")

# perform an a la carte embedding
# A is transformation matrix
# u is average of words around the word. Lets do 3 on each side. 
# v = Au
# :)

alc_embedding <- function(words){
  mask_num <- trunc(length(words) / 2) + 1
  mask <- words[-mask_num]
  print(words[mask_num])
  u <- centroid(mask)
  v <-  transform %*% u
  return(v)
}

met <- get_metaphor_vector("virus", "crime", 3)

text = "the plague of crime that infects us"
tidy <- strsplit(text, split = " ")[[1]]
alc <- alc_embedding(tidy)

cosine_sim(alc, met)

text = "the problem of crime that ravages our"
tidy <- strsplit(text, split = " ")[[1]]
alc <- alc_embedding(tidy)

cosine_sim(alc, met)

word2vec_similarity(alc, glove, top_n = 10, type = "cosine")



