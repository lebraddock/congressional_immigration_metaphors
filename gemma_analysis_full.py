import pandas as pd
import os
import matplotlib.pyplot as plt
from sentence_transformers import SentenceTransformer

os.chdir("/home/cam/Documents/grad_school/2026_fall/950_COMP_SOC/congressional_immigration_metaphors")

model = SentenceTransformer("google/embeddinggemma-300m")

# keywords = ["crime", "criminal", "felon", "felony", "illegal", "unlawful", "lawbreak"] #"drug", "drugs", Not using these keywords right now
keywords = ["immigrant", "immigration", "migrant", "migration" , "illegal alien", "undocumented"]

# Encode documents
columns = ['water', 'animals', 'enemies', 'objects', 'commodities', 'guests', 'weights']
documents = [f"migrants are {c}" for c in
             ["water", "animals", "enemies", "objects", "commodities", "guests", "weights"]]

doc_emb = model.encode_document(documents)

def create_flag(text):
    text = str(text).lower()
    flag = 0
    for word in keywords:
        if word in text:
            flag = 1
    return flag

def get_migration_vectors(query):
    documents = [
        "migrants are water",
        "migrants are animals",
        "migrants are enemies",
        "migrants are objects",
        "migrants are commodities",
        "migrants are guests",
        "migrants are weights"
    ]
    
    query_embeddings = model.encode_query(query)
    document_embeddings = model.encode_document(documents)

    # Compute similarities to determine a ranking
    similarities = model.similarity(query_embeddings, document_embeddings)
    array = similarities.numpy()
    return(array[0])

def get_embedding_vectors(text_num):

    # Open the file
    if(text_num < 100):
        text_num = "0" + str(text_num)
    print("Opening file: " + str(text_num))
    file = "speeches_" + str(text_num) + "_clean.txt"
    df = pd.read_csv("clean_data/" + file)

    # Drop documents that are not flagged to be about immigration.
    df['flag'] = df['sentence'].map(create_flag)
    df = df.drop(df[df.flag == 0].index)

    # Analyze every row
    q_emb = model.encode_query(df['sentence'].tolist(), batch_size=32, show_progress_bar=True)
    sims = model.similarity(q_emb, doc_emb).numpy()   # shape: (n_sentences, 7)
    df[columns] = sims

    # While we're here, clean the dates
    df['date'] = pd.to_datetime(df['date'], format="%Y%m%d")

    df.to_csv("embedded_data/speeches_" + str(text_num) + "_embedded.csv", index = False)

for i in range(90,112):
    get_embedding_vectors(i)