import os
import re
import unicodedata
from multiprocessing import Pool

import pandas as pd
import pysbd

os.chdir("/home/cam/Documents/grad_school/2026_fall/950_COMP_SOC/congressional_immigration_metaphors")

# Control characters (keeps \t, \n, \r, which are collapsed to spaces later)
# plus the Unicode replacement character produced by errors="replace".
_BAD_CHARS = re.compile(r"[\x00-\x08\x0b\x0c\x0e-\x1f\x7f-\x9f\ufffd]")
_WHITESPACE = re.compile(r"\s+")
_ENCLOSERS = re.compile(r'["\[\]()]')

# One segmenter per worker process, created in _init
_seg = None


def sanitize(text):
    """Normalize unicode, straighten quotes, strip illegal characters."""
    text = unicodedata.normalize("NFKC", text)
    text = (text.replace("\u2018", "'").replace("\u2019", "'")
                .replace("\u201c", '"').replace("\u201d", '"')
                .replace("\u00a0", " "))
    # Drop quotes, brackets and parens: they are often unbalanced (OCR loss,
    # per-paragraph opening quotes), and pysbd then won't split inside the span.
    text = _ENCLOSERS.sub("", text)
    text = _BAD_CHARS.sub(" ", text)
    text = _WHITESPACE.sub(" ", text).strip()
    # Uncomment for strictly ASCII output (drops accented characters):
    # text = text.encode("ascii", "ignore").decode()
    return text


def _init():
    global _seg
    _seg = pysbd.Segmenter(language="en", clean=False)


def split_one(args):
    """Split one speech into sentences. Returns (speech_id, sent_num, sentence) tuples."""
    sid, text = args
    try:
        sents = [s.strip() for s in _seg.segment(sanitize(text)) if s.strip()]
        return [(sid, n, s) for n, s in enumerate(sents, start=1)]
    except Exception as e:
        print(f"FAILED speech_id={sid}: {e!r}")
        return []


def read_and_clean(text_num):
    num = f"{text_num:03d}"   # 90 -> "090", 110 -> "110"
    print("Opening file: " + num)
    speech_file = "speeches_" + num + ".txt"
    map_file = num + "_SpeakerMap.txt"
    date_file = "descr_" + num + ".txt"
    save_file = "speeches_" + num + "_clean.txt"

    # Open speech file (errors="replace" avoids crashes on undefined cp1252 bytes)
    rows = []
    with open("data/congress_data/" + speech_file, encoding="latin-1", errors="replace") as f:
        header = f.readline()
        for line in f:
            sid, _, text = line.rstrip("\n").partition("|")
            rows.append((sid, text))
    df = pd.DataFrame(rows, columns=["speech_id", "speech"])

    # Open speaker map
    df_party = pd.read_csv("data/congress_data/" + map_file, delimiter="|")
    df["speech_id"] = df["speech_id"].astype(int)
    df = df.merge(df_party, on="speech_id")

    # Parse into sentences in parallel
    print("Segmenting " + str(len(df)) + " speeches into sentences")
    with Pool(initializer=_init) as pool:
        results = pool.map(split_one, zip(df["speech_id"], df["speech"]), chunksize=200)

    df_sent = pd.DataFrame(
        [r for chunk in results for r in chunk],
        columns=["speech_id", "sent_num", "sentence"],
    )

    # Flag sentences that still look unsegmented
    n_long = (df_sent["sentence"].str.len() > 1000).sum()
    print(f"{n_long} sentences over 1000 characters ({n_long / len(df_sent):.4%})")

    # Attach speaker metadata
    meta = df.drop(columns="speech")
    df_sent = df_sent.merge(meta, on="speech_id", how="left")

    # Attach dates
    df_dates = pd.read_csv("data/congress_data/" + date_file, delimiter="|")
    df_dates = df_dates[["speech_id", "date"]].drop_duplicates(subset="speech_id")
    df_sent = df_sent.merge(df_dates, on="speech_id", how="left")

    # Unique string ID per sentence
    df_sent["sent_id"] = df_sent["speech_id"].astype(str) + "_" + df_sent["sent_num"].astype(str)

    # Tidy column order
    first = ["sent_id", "speech_id", "sent_num", "sentence"]
    cols = first + [c for c in df_sent.columns if c not in first]

    os.makedirs("clean_data", exist_ok=True)
    df_sent[cols].to_csv("clean_data/" + save_file, index=False)
    print("Saved " + save_file)


if __name__ == "__main__":
    for i in range(90, 112):
        read_and_clean(i)