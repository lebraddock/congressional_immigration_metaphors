library(tidyverse)
library(gtsummary)
library(gt)
library(haven)

setwd("~/Documents/grad_school/2026_fall/950_COMP_SOC/congressional_immigration_metaphors")

df <- read_delim("llm_results/speeches_ 090 _llm.csv", delim = ",")
for(i in 91:111){
  print(i)
  index = i
  if(i < 100){
    index = paste("0", as.character(i), sep = "")
  }
  df_temp <- read_delim(paste("llm_results/speeches_ ", index, " _llm.csv", sep = ""))
  df <- rbind(df, df_temp)
}

df$llm_label <- factor(df$llm_label)



# Bar chart of use
df  |> mutate(
  party = case_when(
    party == "D" ~ "D",
    party == "R" ~ "R",
    .default = "I"
  )) |> filter(llm_label != "none") |>
  ggplot(mapping = aes(x = llm_label, fill = party)) + geom_bar() + 
  scale_x_discrete(labels = c(
    animal  = "Animals",
    enemy   = "Enemies",
    guest   = "Guests",
    obj_com = "Obj/Commod",
    water   = "Water",
    weight  = "Weights"
  )) +
  labs(
    x = "Metaphor",
    y = "Count",
    title = "Metaphor use in the Congressional Record, 90th - 111th Congress",
    fill = "Party"
  ) + 
  scale_fill_manual(
    values = c(
      "D" = "blue",
      "R" = "red",
      "I" = "green"
    )) + theme_classic()



# Proportion of metaphors used each year
df |> mutate(Year = year(date)) |> 
  count(Year, llm_label) |> mutate(prop = n / sum(n), .by = Year) |> filter(llm_label != "none") |> 
  ggplot(mapping = aes(x = Year, y = prop, color = llm_label)) +
  stat_smooth() + theme_classic() +
  labs(
    x = "Year",
    y = "Proportion",
    color = "Metaphor",
    title = "Proportion of metaphors used each year"
  ) +
  scale_color_discrete(
    labels = c(
      "animal" = "Animals",
      "enemy" = "Enemies",
      "guest" = "Guests",
      "obj_com" = "Obj/Commod",
      "water" = "Water",
      "weight" = "Weights"
    )
  )

# Proportion of metaphors used each year
df |> mutate(Year = trunc(year(date)/10) * 10) |> 
  count(Year, llm_label) |> mutate(prop = n / sum(n), .by = Year) |> filter(llm_label != "none") |> 
  ggplot(mapping = aes(x = Year, y = prop, color = llm_label)) +
  geom_line(linewidth = 1.5) + theme_classic() +
  labs(
    x = "Decade",
    y = "Proportion",
    color = "Metaphor",
    title = "Proportion of metaphors used each decade"
  ) +
  scale_color_discrete(
    labels = c(
      "animal" = "Animals",
      "enemy" = "Enemies",
      "guest" = "Guests",
      "obj_com" = "Obj/Commod",
      "water" = "Water",
      "weight" = "Weights"
    )
  )

df |> mutate(Year = year(date)) |> 
  count(Year, llm_label, party) |> mutate(prop = n / sum(n), .by = Year) |> 
  filter(llm_label == "enemy") |> 
  ggplot(mapping = aes(x = Year, y = prop, color = party)) +
  stat_smooth() + theme_classic() +
  labs(
    x = "Year",
    y = "Proportion",
    color = "Party",
    title = "Proportion of enemy metaphors used each year"
  ) +
  scale_color_manual(
    values = c(
      "D" = "blue",
      "R" = "red"
    )
  )

df |> mutate(Year = year(date)) |> 
  count(Year, llm_label, party) |> mutate(prop = n / sum(n), .by = Year) |> 
  filter(llm_label == "obj_com") |> 
  ggplot(mapping = aes(x = Year, y = prop, color = party)) +
  stat_smooth() + theme_classic() +
  labs(
    x = "Year",
    y = "Proportion",
    color = "Party",
    title = "Proportion of object/commodity metaphors used each year"
  ) +
  scale_color_manual(
    values = c(
      "D" = "blue",
      "R" = "red"
    )
  )

df |> mutate(Year = year(date)) |> 
  count(Year, llm_label, party) |> mutate(prop = n / sum(n), .by = Year) |> 
  filter(llm_label == "water") |> 
  ggplot(mapping = aes(x = Year, y = prop, color = party)) +
  stat_smooth() + theme_classic() +
  labs(
    x = "Year",
    y = "Proportion",
    color = "Party",
    title = "Proportion of water metaphors used each year"
  ) +
  scale_color_manual(
    values = c(
      "D" = "blue",
      "R" = "red"
    )
  )

df |> mutate(Year = year(date)) |> 
  count(Year, llm_label, party) |> mutate(prop = n / sum(n), .by = Year) |> 
  filter(llm_label == "guest") |> 
  ggplot(mapping = aes(x = Year, y = prop, color = party)) +
  stat_smooth() + theme_classic() +
  labs(
    x = "Year",
    y = "Proportion",
    color = "Party",
    title = "Proportion of guest metaphors used each year"
  ) +
  scale_color_manual(
    values = c(
      "D" = "blue",
      "R" = "red"
    )
  )
df$party <- factor(df$party)


df_year <- df |> mutate(Year = year(date))



df_year |> select(c("sent_id", "state", "gender", "party", "Year", "llm_label", "speakerid", "speech_id")) |> 
  write_dta("cleaned_final.dta")