library(tidyverse)
library(gtsummary)
library(tidymodels)
library(textrecipes)
library(glmnet)
library(knitr)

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

source("hand_picked.R")

hand_picked <- c(animal_hp, enemy_hp, guest_hp, objcom_hp, water_hp, weight_hp)


med = median(df$margin)
sub_large = df[df$margin > med, ]
sub_small = df[df$margin < med, ]
sub_large <- sub_large[sample.int(nrow(sub_large), size =60), ]
sub_small <- sub_small[sample.int(nrow(sub_small), size = 60), ]

hand_pick <- df |> filter(sent_id %in% hand_picked)

df_need_grades <- rbind(sub_large, sub_small, hand_pick)

df_need_grades <- transform(df_need_grades, hand_label = ifelse(df_need_grades$sent_id %in% objcom_hp, "obj_com",
                                                                ifelse(df_need_grades$sent_id %in% water_hp, "water",
                                                                       ifelse(df_need_grades$sent_id %in% enemy_hp, "enemy",
                                                                              ifelse(df_need_grades$sent_id %in% guest_hp, "guest",
                                                                                     ifelse(df_need_grades$sent_id %in% weight_hp, "weight",
                                                                                            ifelse(df_need_grades$sent_id %in% animal_hp, "animal", NA)))))))
# Commented out to avoid erasing hand labels
# write.csv(df_need_grades, "labels.csv")

# This is the start of the training data.
# Use labeler.py to label the remaining data
df <- read.csv("data_with_embeddings.csv")
# Convert embedding string to nums
parse_embeddings <- function(df) {
  emb <- df$embedding |>
    str_remove_all("\\[|\\]") |> str_squish() |> str_split(" ") |> map(as.numeric)
  emb <- do.call(rbind, emb)
  colnames(emb) <- paste0("emb_", 1:ncol(emb))
  df |> select(-embedding) |> bind_cols(as_tibble(emb))
}
df <- parse_embeddings(df)

df_labeled <- read.csv("labels.csv") |>
  mutate(hand_label = factor(hand_label))

# Train a model on the hand labeled data
df_labeled <- df_labeled |> select(sent_id, hand_label, starts_with("emb_"))
df_labeled <- df_labeled |> mutate(hand_label = factor(hand_label))
fb_split <- initial_split(df_labeled, prop = 5/6, strata = hand_label)
train <- training(fb_split)
test <- testing(fb_split)
lasso_recipe <- recipe(hand_label ~ ., data = train) |>
  update_role(-starts_with("emb_"), -hand_label, new_role = "id")
lasso <- multinom_reg(penalty = .005, mixture = 1) |>
  set_engine("glmnet")
lasso_wf <- workflow() |> add_recipe(lasso_recipe) |> add_model(lasso) 
lasso_fit <- fit(lasso_wf, data = train)
test_preds <- augment(lasso_fit, new_data = test)
accuracy(test_preds, truth = hand_label, estimate = .pred_class)

df_m <- df |> select(sent_id, starts_with("emb_"))
df_preds <- augment(lasso_fit, new_data = df_m)

df_preds <- transform(df_preds, max_unc = pmax(df_preds$.pred_animal, df_preds$.pred_enemy, df_preds$.pred_guest,
                                               df_preds$.pred_none, df_preds$.pred_obj_com, df_preds$.pred_water, df_preds$.pred_weight))

df_preds <- df_preds |> slice_min(order_by = max_unc, n = 100)
df_ids <- df_preds$sent_id
hp_new <- df |> filter(sent_id %in% df_ids)
hp_new <- hp_new |> mutate (hand_label = NA)
hp_new <- hp_new |> mutate (explanation = NA)
labels <- read.csv("labels.csv")
labels2 <- rbind(labels, hp_new)

write.csv(labels2, "labels2.csv", row.names = FALSE)

#Accuracy 1 : .675


#Round 3 data
df_labeled <- read.csv("labels2.csv") |>
  mutate(hand_label = factor(hand_label))

# Train a model on the hand labeled data
df_labeled <- df_labeled |> select(sent_id, hand_label, starts_with("emb_"))
df_labeled <- df_labeled |> mutate(hand_label = factor(hand_label))
fb_split <- initial_split(df_labeled, prop = 5/6, strata = hand_label)
train <- training(fb_split)
test <- testing(fb_split)
lasso_recipe <- recipe(hand_label ~ ., data = train) |>
  update_role(-starts_with("emb_"), -hand_label, new_role = "id")
lasso <- multinom_reg(penalty = .005, mixture = 1) |>
  set_engine("glmnet")
lasso_wf <- workflow() |> add_recipe(lasso_recipe) |> add_model(lasso) 
lasso_fit <- fit(lasso_wf, data = train)
test_preds <- augment(lasso_fit, new_data = test)
accuracy(test_preds, truth = hand_label, estimate = .pred_class)

df_m <- df |> select(sent_id, starts_with("emb_"))
df_preds <- augment(lasso_fit, new_data = df_m)

df_preds <- transform(df_preds, max_unc = pmax(df_preds$.pred_animal, df_preds$.pred_enemy, df_preds$.pred_guest,
                                               df_preds$.pred_none, df_preds$.pred_obj_com, df_preds$.pred_water, df_preds$.pred_weight))

df_preds <- df_preds |> slice_min(order_by = max_unc, n = 100)
df_ids <- df_preds$sent_id
hp_new <- df |> filter(sent_id %in% df_ids)
hp_new <- hp_new |> mutate (hand_label = NA)
hp_new <- hp_new |> mutate (explanation = NA)
labels <- read.csv("labels2.csv")
labels4 <- rbind(labels, hp_new)

write.csv(labels4, "labels3.csv", row.names = FALSE)
# Accuracy .649

#Round 3 dataS
df_labeled <- read.csv("labels3.csv") |>
  mutate(hand_label = factor(hand_label))

# Train a model on the hand labeled data
df_labeled <- df_labeled |> select(sent_id, hand_label, starts_with("emb_"))
df_labeled <- df_labeled |> mutate(hand_label = factor(hand_label))
fb_split <- initial_split(df_labeled, prop = 5/6, strata = hand_label)
train <- training(fb_split)
test <- testing(fb_split)
lasso_recipe <- recipe(hand_label ~ ., data = train) |>
  update_role(-starts_with("emb_"), -hand_label, new_role = "id")
lasso <- multinom_reg(penalty = .005, mixture = 1) |>
  set_engine("glmnet")
lasso_wf <- workflow() |> add_recipe(lasso_recipe) |> add_model(lasso) 
lasso_fit <- fit(lasso_wf, data = train)
test_preds <- augment(lasso_fit, new_data = test)
accuracy(test_preds, truth = hand_label, estimate = .pred_class)
#Accuracy .635
#none 271
df_labeled |> count(hand_label)

