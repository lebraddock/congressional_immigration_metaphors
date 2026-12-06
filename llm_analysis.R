library(tidyverse)
library(localLLM)
library(textrecipes)
library(glmnet)
library(kableExtra)

set.seed(34543)

# Open final_project.Rproj to set the working directory; on Windows "~" points to Documents, so this path only works on Linux/Mac
project_dir <- "~/Documents/grad_school/2026_fall/950_COMP_SOC/congressional_immigration_metaphors"
if (dir.exists(project_dir)) setwd(project_dir)

llama_8b <- "https://huggingface.co/bartowski/Meta-Llama-3.1-8B-Instruct-GGUF/resolve/main/Meta-Llama-3.1-8B-Instruct-Q4_K_M.gguf"
qwen_4b <- "https://huggingface.co/unsloth/Qwen3.5-4B-GGUF/resolve/main/Qwen3.5-4B-Q4_K_M.gguf"

prompt <- r"(You will read a sentence and identify the use of a conceptual metaphor related to immigration. A conceptual metaphor
will describe immigration, migration, or an immigrant as another concept. The metaphors used will be water, animal, object/commodity,
enemy, weight, and guest. For example, the metaphor 'migrants are water' might be seen in 
description of 'immigrants flooding the country.' The 'animals' metaphor might use verbs such as 'flocked' or 'infest', as well as describing
migrant 'hordes.' Referring to something as 'illegal' or 'alien' is not sufficient for the metaphor 'migrants are enemies'.
Talking about the economic effect of migrants does not implicate a metaphor.
Text with both positive and negative connotations may use these metaphors.
Please respond with a string representing the
conceptual metaphor used. The coding scheme is as follows:
water - Migrants are water
animal - Migrants are animals
enemy - Migrants are enemies
obj_com - Migrants are objects/commodities
guest - Migrants are guests
weight - Migrants are weights
none - No metaphor

Text: )"

suffix <- "Metaphor: "

qwen_chat <- function(prompt) {
  paste0("<|im_start|>user\n", prompt, "<|im_end|>\n",
         "<|im_start|>assistant\n<think>\n\n</think>\n\n") # Skips the thinking step
}

model_url <- llama_8b

n_threads <- parallel::detectCores(logical = FALSE) # Physical cores; hyperthreads slow llama.cpp down
n_parallel <- 12 # Sentences generated at once
tokens_per_seq <- 1024 # Prompt (~250 tokens for the longest sentence) plus the short answer

model <- model_load(model_url)
ctx <- context_create(model,
                      n_ctx = tokens_per_seq * (n_parallel + 1),
                      n_threads = n_threads,
                      n_seq_max = n_parallel + 1) # generate_parallel runs n_seq_max - 1 at once

build_prompt <- function(text){
  text <- substr(text, 1, 250)
  input <- paste(prompt, text, suffix)
  if (str_detect(model_url, "Qwen3")) {
    input <- qwen_chat(input)
  } else {
    input <- apply_chat_template(model, list(list(role = "user", content = input)))
  }
  if (length(tokenize(model, input)) > tokens_per_seq - 10) stop("The prompt and text are too long for tokens_per_seq.")
  input
}

classify <- function(text){
  generate(ctx, build_prompt(text), max_tokens = 10, clean = TRUE)
}

parse_metaphor <- function(response) {
  pattern <- "(water|animal|obj_com|guest|enemy|weight|none)"
  str_to_lower(str_match(response, regex(pattern, ignore_case = TRUE))[, 2])
}

classify("migrants are flooding into our country!") 

df <- read_delim("labels3.csv")
  
  
prompts <- map_chr(df$sentence, build_prompt)
responses <- generate_parallel(ctx, prompts, max_tokens = 10, clean = TRUE, progress = TRUE)
df <- df |>
  mutate(llm_response = responses,
         llm_label = parse_metaphor(responses))

mean(df$llm_label == df$hand_label, na.rm = TRUE)

raw_tab <- table(df$hand_label, df$llm_label)

df_tab <- as.data.frame.matrix(raw_tab)

rownames(df_tab) <- c("Animal", "Enemy", "Guest", "None",
                      "Obj/Comm", "Water", "Weight")
df |> write.csv("testing_data.csv", row.names = FALSE)

df_tab |>
  rownames_to_column("Hand Labels") |>
  kbl(format = "latex", booktabs = TRUE,
      caption = "Confusion Matrix", label = "conf_mat",
      col.names = c("Hand Labels", "Animal", "Enemy", "Guest", "None",
                    "Obj/Comm", "Water", "Weight")) |>
  add_header_above(c(" " = 1, "LLM" = 7)) |>
  kable_styling(latex_options = "HOLD_position", font_size = 10) |>
  writeLines("graphics/conf_mat.tex")
