library(tidyverse)
library(gtsummary)
library(gt)

set.seed(385)
setwd("~/Documents/grad_school/2026_fall/950_COMP_SOC/congressional_immigration_metaphors")

df <- read_delim("clean_data/speeches_090_clean.txt", delim = ",")
for(i in 91:111){
  print(i)
  index = i
  if(i < 100){
    index = paste("0", as.character(i), sep = "")
  }
  df_temp <- read_delim(paste("clean_data/speeches_", index, "_clean.txt", sep = ""))
  df <- rbind(df, df_temp)
}

