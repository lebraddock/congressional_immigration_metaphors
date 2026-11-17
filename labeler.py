#!/usr/bin/env python3
"""
Conceptual metaphor labeling tool.

Reads labels.parquet (must contain a "sentence" column), shows a randomly
chosen unlabeled sentence, and lets you flag which conceptual metaphor(s)
it contains. The file is saved after every submitted label.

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

# Display label -> dataframe column name
FLAGS = {
    "migrants are water":      "migrants_are_water",
    "migrants are animals":    "migrants_are_animals",
    "migrants are enemies":    "migrants_are_enemies",
    "migrants are objects":    "migrants_are_objects",
    "migrants are a commodity": "migrants_are_a_commodity",
    "migrants are guests":     "migrants_are_guests",
    "migrants are a weight":   "migrants_are_a_weight",
    "no metaphor":             "no_metaphor",
}
NO_METAPHOR_LABEL = "no metaphor"
FLAG_COLS = list(FLAGS.values())
TEXT_COL = "sentence"
EXPL_COL = "explanation"
DEFAULT_PATH = "labels.csv"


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

    # Flag columns: nullable integers so missing = <NA>, labeled = 0 or 1
    for col in FLAG_COLS:
        if col not in df.columns:
            df[col] = pd.array([pd.NA] * len(df), dtype="Int8")
            changed = True
        else:
            df[col] = df[col].astype("Int8")

    # Explanation column: nullable string
    if EXPL_COL not in df.columns:
        df[EXPL_COL] = pd.array([pd.NA] * len(df), dtype="string")
        changed = True
    else:
        df[EXPL_COL] = df[EXPL_COL].astype("string")

    if changed:
        save_data(df, path)
    return df


def save_data(df: pd.DataFrame, path: str) -> None:
    """Write atomically so a crash mid-save can't corrupt the file."""
    tmp_path = path + ".tmp"
    df.to_csv(tmp_path, index=False)
    os.replace(tmp_path, path)


def unlabeled_index(df: pd.DataFrame) -> list:
    """A row is unlabeled if ANY of the 8 flag columns is missing."""
    mask = df[FLAG_COLS].isna().any(axis=1)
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

        # Flags
        ttk.Label(main, text="Select all that apply:",
                  font=("TkDefaultFont", 11, "bold")
                  ).pack(anchor="w", pady=(12, 2))
        self.vars = {}
        for label in FLAGS:
            var = tk.BooleanVar(value=False)
            cb = ttk.Checkbutton(main, text=label, variable=var,
                                 command=lambda l=label: self.on_toggle(l))
            cb.pack(anchor="w")
            self.vars[label] = var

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

        self.next_row()

    # -- checkbox logic: "no metaphor" is mutually exclusive with the rest --
    def on_toggle(self, label: str) -> None:
        if not self.vars[label].get():
            return
        if label == NO_METAPHOR_LABEL:
            for other, var in self.vars.items():
                if other != NO_METAPHOR_LABEL:
                    var.set(False)
        else:
            self.vars[NO_METAPHOR_LABEL].set(False)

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

        self.sentence_box.configure(state="normal")
        self.sentence_box.delete("1.0", "end")
        self.sentence_box.insert("1.0", text)
        self.sentence_box.configure(state="disabled")

        for var in self.vars.values():
            var.set(False)
        self.expl_box.delete("1.0", "end")

    # -- actions --
    def submit(self) -> None:
        selected = [l for l, v in self.vars.items() if v.get()]
        if not selected:
            messagebox.showwarning(
                "Nothing selected",
                "Select at least one metaphor, or 'no metaphor'."
            )
            return

        for label, col in FLAGS.items():
            self.df.at[self.current_idx, col] = 1 if label in selected else 0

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