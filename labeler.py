#!/usr/bin/env python3
"""
Conceptual metaphor labeling tool.

Reads labels.parquet (must contain a "sentence" column), shows a randomly
chosen unlabeled sentence, and lets you pick which conceptual metaphor
it contains. The label is stored as a string in the "hand_label" column. The file is saved after every submitted label.

Usage:
    python label_metaphors.py                 # uses labels.parquet
    python label_metaphors.py path/to/file.parquet

Requirements:
    pip install pandas pyarrow
"""

import os
import random
import sys
import tkinter as tk
from tkinter import messagebox, ttk

import pandas as pd

# Display label -> value stored in the hand_label column
LABELS = {
    "migrants are water":                  "water",
    "migrants are animals":                "animal",
    "migrants are enemies":                "enemy",
    "migrants are objects / a commodity":  "obj_com",
    "migrants are guests":                 "guest",
    "migrants are a weight":               "weight",
    "no metaphor":                         "none",
}
LABEL_COL = "hand_label"
TEXT_COL = "sentence"
EXPL_COL = "explanation"
DEFAULT_PATH = "labels.csv"
MAX_DISPLAY_CHARS = 500

# Numpad keysyms for 1-7, with Num Lock on and off
NUMPAD_KEYS = [
    *[f"KP_{n}" for n in range(1, 8)],
    "KP_End", "KP_Down", "KP_Next", "KP_Left", "KP_Begin", "KP_Right", "KP_Home",
]


# --------------------------------------------------------------------------
# Data handling
# --------------------------------------------------------------------------
def load_data(path: str) -> pd.DataFrame:
    """Load the parquet file and make sure all label columns exist."""
    if not os.path.exists(path):
        raise FileNotFoundError(f"Could not find '{path}'.")
    df = pd.read_csv(path)

    if TEXT_COL not in df.columns:
        raise KeyError(f"The file must contain a '{TEXT_COL}' column.")

    changed = False

    # Label and explanation columns: nullable strings, missing = <NA>
    for col in (LABEL_COL, EXPL_COL):
        if col not in df.columns:
            df[col] = pd.array([pd.NA] * len(df), dtype="string")
            changed = True
        else:
            df[col] = df[col].astype("string")

    if changed:
        save_data(df, path)
    return df


def save_data(df: pd.DataFrame, path: str) -> None:
    """Write atomically so a crash mid-save can't corrupt the file."""
    tmp_path = path + ".tmp"
    df.to_csv(tmp_path, index=False)
    os.replace(tmp_path, path)


def unlabeled_index(df: pd.DataFrame) -> list:
    """A row is unlabeled if its hand_label is missing."""
    mask = df[LABEL_COL].isna()
    return df.index[mask].tolist()


# --------------------------------------------------------------------------
# GUI
# --------------------------------------------------------------------------
class LabelerApp:
    def __init__(self, root: tk.Tk, df: pd.DataFrame, path: str):
        self.root = root
        self.df = df
        self.path = path
        self.current_idx = None
        self.skipped = set()

        root.title("Conceptual Metaphor Labeler")
        root.geometry("760x640")
        root.minsize(600, 520)

        main = ttk.Frame(root, padding=12)
        main.pack(fill="both", expand=True)

        # Progress
        self.progress_var = tk.StringVar()
        ttk.Label(main, textvariable=self.progress_var).pack(anchor="w")

        # Sentence display (read-only)
        ttk.Label(main, text="Sentence:", font=("TkDefaultFont", 11, "bold")
                  ).pack(anchor="w", pady=(10, 2))
        self.sentence_box = tk.Text(main, height=8, wrap="word",
                                    font=("TkDefaultFont", 13), padx=8, pady=8)
        self.sentence_box.pack(fill="x")
        self.sentence_box.configure(state="disabled")

        # Labels (one per sentence)
        ttk.Label(main, text="Select one (numpad 1-7, Enter to submit):",
                  font=("TkDefaultFont", 11, "bold")
                  ).pack(anchor="w", pady=(12, 2))
        self.label_var = tk.StringVar(value="")
        for n, (display, value) in enumerate(LABELS.items(), start=1):
            ttk.Radiobutton(main, text=f"{n}  {display}", value=value,
                            variable=self.label_var).pack(anchor="w")

        # Explanation
        ttk.Label(main, text="Explanation (optional):",
                  font=("TkDefaultFont", 11, "bold")
                  ).pack(anchor="w", pady=(12, 2))
        self.expl_box = tk.Text(main, height=4, wrap="word")
        self.expl_box.pack(fill="x")

        # Buttons
        btns = ttk.Frame(main)
        btns.pack(fill="x", pady=12)
        ttk.Button(btns, text="Submit", command=self.submit).pack(side="left")
        ttk.Button(btns, text="Skip", command=self.skip).pack(side="left", padx=6)
        ttk.Button(btns, text="Quit", command=root.destroy).pack(side="right")

        # Keyboard shortcuts. Bound on the explanation box too so they win
        # over its default typing behavior (Shift+Enter still adds a newline).
        values = list(LABELS.values())
        for widget in (root, self.expl_box):
            for key in ("<Return>", "<KP_Enter>"):
                widget.bind(key, lambda e: self.submit() or "break")
            for i, keysym in enumerate(NUMPAD_KEYS):
                value = values[i % len(values)]
                widget.bind(f"<{keysym}>",
                            lambda e, v=value: self.label_var.set(v) or "break")
        self.expl_box.bind("<Shift-Return>",
                           lambda e: self.expl_box.insert("insert", "\n") or "break")

        self.next_row()

    # -- row selection --
    def next_row(self) -> None:
        remaining = unlabeled_index(self.df)
        candidates = [i for i in remaining if i not in self.skipped]
        if not candidates and remaining:
            # Everything left was skipped; start offering them again
            self.skipped.clear()
            candidates = remaining

        n_total = len(self.df)
        n_left = len(remaining)
        self.progress_var.set(
            f"Labeled: {n_total - n_left} / {n_total}    Remaining: {n_left}"
        )

        if not candidates:
            messagebox.showinfo("Done", "All rows have been labeled!")
            self.root.destroy()
            return

        self.current_idx = random.choice(candidates)
        text = str(self.df.at[self.current_idx, TEXT_COL])
        if len(text) > MAX_DISPLAY_CHARS:
            text = text[:MAX_DISPLAY_CHARS] + "…"

        self.sentence_box.configure(state="normal")
        self.sentence_box.delete("1.0", "end")
        self.sentence_box.insert("1.0", text)
        self.sentence_box.configure(state="disabled")

        self.label_var.set("")
        self.expl_box.delete("1.0", "end")

    # -- actions --
    def submit(self) -> None:
        selected = self.label_var.get()
        if not selected:
            messagebox.showwarning(
                "Nothing selected",
                "Select a metaphor, or 'no metaphor'."
            )
            return

        self.df.at[self.current_idx, LABEL_COL] = selected

        explanation = self.expl_box.get("1.0", "end").strip()
        self.df.at[self.current_idx, EXPL_COL] = explanation if explanation else pd.NA

        try:
            save_data(self.df, self.path)
        except Exception as e:
            messagebox.showerror("Save failed", f"Could not save file:\n{e}")
            return

        self.next_row()

    def skip(self) -> None:
        self.skipped.add(self.current_idx)
        self.next_row()


def main() -> None:
    path = sys.argv[1] if len(sys.argv) > 1 else DEFAULT_PATH
    try:
        df = load_data(path)
    except Exception as e:
        print(f"Error: {e}")
        sys.exit(1)

    root = tk.Tk()
    LabelerApp(root, df, path)
    root.mainloop()


if __name__ == "__main__":
    main()