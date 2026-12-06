library(tidyverse)
library(gtsummary)
library(gt)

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


graph1 <- summed <- df |> group_by(Year = year(date)) |> summarize(Metaphor = sum(enemy_met))
ggplot(summed, aes(x=Year, y=Metaphor)) + 
geom_point() + theme_minimal(base_family = "Times New Roman") +
labs(
  title = "'Migrants are enemies': Metaphor use over time",
  x = "Year", y = "Metaphor Usage", 
  caption = "Source: Congressional Record, 90th - 111th congress"
)

graph1
ggsave("graphics/update_graph1.png")
  
tbl_summary(df, include = c(water_met, animal_met, enemy_met, object_met, commodity_met, guest_met, weight_met),
                                      label = list(
                                        water_met ~ "Water",
                                        animal_met ~ "Animal",
                                        enemy_met ~ "Enemy",
                                        object_met ~ "Object",
                                        commodity_met ~ "Commodity",
                                        guest_met ~ "Guest",
                                        weight_met ~ "Weight"
                                      )) |>
                                      modify_header(label = "Metaphor", stat_0 = "Count", n = "N") |>
                                      as_kable(format = "latex", booktabs = TRUE) |>
                                      writeLines("graphics/update_table1.tex")
  

  
  
  
  
  