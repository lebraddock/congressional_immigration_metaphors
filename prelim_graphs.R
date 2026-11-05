library(tidyverse)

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
threshold <- .95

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

df$water_met <- ifelse(df$met_flag == 3, 1, 0)

summed <- df |> group_by(Year = year(date)) |> summarize(Metaphor = sum(water_met))
ggplot(summed, aes(x=Year, y=Metaphor)) + 
geom_point()
  
  
  
  
  
  
  
  
  