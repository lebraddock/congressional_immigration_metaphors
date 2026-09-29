library(rvest)
library(tidyverse)
library(lubridate)
library(httr2)

link <- "https://www.congress.gov/congressional-record/119th-congress/browse-by-date"


req <- request(link) |>
  req_headers(
    `Accept` = "text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8",
    `Accept-Language` = "en-US,en;q=0.5",
    `Referer` = "https://www.google.com/"
  ) |>
  req_user_agent(
    "Mozilla/5.0 (X11; Linux x86_64; rv:153.0) Gecko/20100101 Firefox/153.0"
  )

resp <- req_error(req) |> req_perform()


resp_status(resp)
resp_headers(resp)
resp_body_string(resp)

page <- read_html(resp_body_string(resp))

pdf_links <- page |> html_nodes("td:nth-child(6) a") |>
              html_text()