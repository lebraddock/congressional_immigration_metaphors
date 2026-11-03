import pandas as pd
import os
import pysbd

os.chdir("/home/cam/Documents/grad_school/2026_fall/950_COMP_SOC/congressional_immigration_metaphors")

def read_and_clean(text_num):
    print("Opening file: " + str(text_num))
    speech_file = "speeches_" + str(text_num) + ".txt"
    map_file = str(text_num) + "_SpeakerMap.txt"
    date_file = "descr_" + str(text_num) + ".txt"
    save_file = "speeches_" + str(text_num) + "_clean.txt"

    # Open speech file
    rows = []
    with open("data/congress_data/" + speech_file, encoding="cp1252") as f:
        header = f.readline()
        for line in f:
            sid, _, text = line.rstrip("\n").partition("|")
            rows.append((sid, text))
    df = pd.DataFrame(rows, columns=["speech_id", "speech"])

    # Open speaker map
    df_party = pd.read_csv("data/congress_data/" + map_file, delimiter="|")
    df["speech_id"] = df["speech_id"].astype(int)
    df = df.merge(df_party, on = "speech_id")

    # Parse into sentences
    data = []
    i = 0
    seg = pysbd.Segmenter(language = "en", clean = "false")
    for index, row in df.iterrows():
        i = i + 1
        if(i % 1000 == 0):
            print("Parsed " + str(i) + " rows into sentences")
        text = row['speech']
        sentences = seg.segment(text)
        for sentence in sentences:
            data.append([row['speech_id'], sentence, row["speakerid"], row["lastname"], row["firstname"], row["chamber"], row["state"], row["gender"], row["party"], row["district"], row["nonvoting"]])

    df_sent = pd.DataFrame(data, columns = ["speech_id", "sentence", "speakerid", "lastname", "firstname", "chamber", "state", "gender", "party", "district", "nonvoting"])

    df_dates = pd.read_csv("data/congress_data/" + date_file, delimiter="|")
    df_sent = pd.merge(df_sent,df_dates[['speech_id','date']],on='speech_id', how='left')

    df_sent.to_csv("clean_data/" + save_file, index=False)

for i in range(110,111):
    read_and_clean(i)