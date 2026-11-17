library(tidyverse)
library(gtsummary)
library(gt)

set.seed(385)
setwd("~/Documents/grad_school/2026_fall/950_COMP_SOC/congressional_immigration_metaphors")

df <- read_delim("embedded_data/speeches_090_embedded.csv", delim = ",")
for(i in 91:111){
  print(i)
  index = i
  if(i < 100){
    index = paste("0", as.character(i), sep = "")
  }
  df_temp <- read_delim(paste("embedded_data/speeches_", index, "_embedded.csv", sep = ""))
  df <- rbind(df, df_temp)
}

cols = c("water", "animals", "enemies", "objects", "commodities", "guests", "weights")
threshold <- .90

df <- transform(df, met_flag = ifelse(df$water * threshold > 
                                        pmax(df$weights, df$animals, df$enemies,
                                             df$objects, df$commodities, df$guests), 1, 
                                      ifelse(df$animals * threshold > 
                                               pmax(df$weights, df$water, df$enemies,
                                                    df$objects, df$commodities, df$guests), 2, 
                                             ifelse(df$enemies * threshold > 
                                                      pmax(df$weights, df$animals, df$water,
                                                           df$objects, df$commodities, df$guests), 3, 
                                                    ifelse(df$objects * threshold > 
                                                             pmax(df$weights, df$animals, df$enemies,
                                                                  df$water, df$commodities, df$guests), 4, 
                                                           ifelse(df$commodities * threshold > 
                                                                    pmax(df$weights, df$animals, df$enemies,
                                                                         df$objects, df$water, df$guests), 5, 
                                                                  ifelse(df$guests * threshold > 
                                                                           pmax(df$weights, df$animals, df$enemies,
                                                                                df$objects, df$commodities, df$water), 6, 
                                                                         ifelse(df$weights * threshold > 
                                                                                  pmax(df$water, df$animals, df$enemies,
                                                                                       df$objects, df$commodities, df$guests), 7, 0))))))))

df$water_met <- ifelse(df$met_flag == 1, 1, 0)
df$animal_met <- ifelse(df$met_flag == 2, 1, 0)
df$enemy_met <- ifelse(df$met_flag == 3, 1, 0)
df$object_met <- ifelse(df$met_flag == 4, 1, 0)
df$commodity_met <- ifelse(df$met_flag == 5, 1, 0)
df$guest_met <- ifelse(df$met_flag == 6, 1, 0)
df$weight_met <- ifelse(df$met_flag == 7, 1, 0)

df$margin <- apply(df[cols], 1, function(x) {
  (sort(x, decreasing = TRUE)[1])/(sort(x, decreasing = TRUE)[2])
})

df$length <- nchar(df$sentence)
ggplot(df, aes(x = length)) + geom_histogram()
print(sum(df$length > 300))

hand_picked <- c(900002495, 900057626, 930041812, 930063428, 910058736, 930015388, 1020086688, 910065565, 1070138001, 950100401,
                 960305025, 1030170668, 950285003, 1060051760, 960183683, 910140959, 910015991, 900309454, 1030010953, 1070126670)

row_nums <- c(27, 410, 8379, 8674, 3149, 7995, 49407, 3164, 80692, 14563,
              19707, 56055, 15460, 72675, 17858, 3559, 2553, 2249, 51783, 61125)

med = median(df$margin)
sub_large = df[df$margin > med, ]
sub_small = df[df$margin < med, ]
sub_large <- sub_large[sample.int(nrow(sub_large), size = 20), ]
sub_small <- sub_small[sample.int(nrow(sub_small), size = 20), ]
hand_pick <- df[row_nums,]

df_need_grades <- rbind(sub_large, sub_small, hand_pick)

write.csv(df_need_grades, "labels.csv")







