import pandas as pd
import os
import matplotlib.pyplot as plt
from sentence_transformers import SentenceTransformer

os.chdir("/home/cam/Documents/grad_school/2026_fall/950_COMP_SOC/congressional_immigration_metaphors")

model = SentenceTransformer("google/embeddinggemma-300m", truncate_dim=256)

def get_embedding_vectors(text_num):

    # Open the file
    if(text_num < 100):
        text_num = "0" + str(text_num)
    print("Opening file: " + str(text_num))
    file = "speeches_" + str(text_num) + "_embedded.csv"
    df = pd.read_csv("embedded_data/" + file)

    # Analyze every row
    q_emb = model.encode_query(df['sentence'].tolist(), batch_size=64, show_progress_bar=True)
    df["embedding"] = list(q_emb)

    df.to_csv("embedded_data/speeches_" + str(text_num) + "_embedded.csv", index = False)

for i in range(90,112):
    get_embedding_vectors(i)