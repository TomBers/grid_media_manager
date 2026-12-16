"""Portrait edits. Each cue names a source, in-point, caption and pause after speech.
A slash marks a line break. A tilde starts a new caption within a spoken sentence.
"""
ESSAYS = {
    "proof": {
        "work": "BORGES   /   THE LIBRARY OF BABEL",
        "author": "JORGE LUIS BORGES",
        "headline": "TRUTH BY/ACCIDENT",
        "portrait": "borges.jpg",
    },
    "waiter": {
        "work": "SARTRE   /   BEING AND NOTHINGNESS",
        "author": "SARTRE ON BAD FAITH",
        "headline": "JUST A/WAITER?",
        "portrait": (6816195, 7.05),
        "direction": (
            "Stress 'really' in the opening. Pronounce Sartre as the French name. "
            "Drop your voice a little for the waiter's two private thoughts. "
            "Make 'Watch again' a gentle invitation. Slow down on 'bad faith'."
        ),
    },
}

# These voices reproduce the original local comparison copies only.
LOCAL_VOICES = {"waiter": "bm_george", "diary": "bf_emma", "proof": "bm_george"}

CUTS = {
    "waiter": [
        (6816195, 5.5, "He really is/a waiter.~So how can he/be pretending/to be one?", .31),
        (41568524, .45, "Sartre watches/a café waiter.", .17),
        (6816202, 12.3, "Every gesture is/just a little~too precise.", .34),
        (5269588, 1.7, "Now imagine/you could hear~what he’s thinking.", .38),
        (6816202, 2.1, "“I need this shift.~The rent’s due.”", .62),
        (6931110, 3.7, "Watch again.", .43),
        (6816202, 2.1, "“I’m a waiter.~That’s all I could/ever be.”", .57),
        (32589417, 2.1, "Rent limits/his choices.", .31),
        (6816195, .24, "But does it/decide who he is?", .43),
        (6816202, 19.4, "For Sartre,~turning a job into/your entire identity~is a form of/bad faith.", .44),
        (6816202, 2.1, "But the gestures/were identical.", .34),
        (6816195, 5.5, "How could Sartre/tell the difference~from the next table?", .65),
        (41568524, 4.8, "Question it./Edit the grid.", 2.8),
    ],
    "diary": [
        (7198937, 0.12, "Imagine finding/your diary~on a library shelf.", .23),
        (28452229, 0.6, "Every word/is yours.", .26),
        (36522768, 2.1, "Even the entry/for tomorrow.", .44),
        (30718610, .24, "It says you miss/the 8.15 train.", .36),
        (35823378, .65, "Then you find/a second copy.", .28),
        (28452229, 3.7, "Same childhood./Same heartbreak.", .23),
        (37167149, 2.2, "But in this one,~you catch/the train.", .41),
        (29592157, 1.3, "In Borges’s/Library of Babel,~every possible book~of a fixed length/exists.", .20),
        (11384843, 1.5, "Every ending/fits the same past.~Even the one where/you stay home.", .54),
        (7594018, .5, "Would you set/your alarm~any earlier?", .45),
        (7198936, 1.4, "Question it./Edit the grid.", 2.8),
    ],
    "proof": [
        (36597637, .55, "Could a book/get your whole/life right,~and still tell you/nothing about/tomorrow?", .34),
        ("borges", 0, "In 1941,~Borges imagined/a library", .05),
        (29582647, 1.0, "containing every/possible book~of a fixed length.", .33),
        (35823378, 2, "Find your diary.", .30),
        (30718610, 1.1, "One version says/you miss~tomorrow’s train.", .18),
        (39101936, .1, "Another says/you catch it.", .28),
        (11384843, 3, "Both match/your past,~word for word.", .42),
        (7612013, 15.4, "Take yesterday’s/entry.~Imagine a witness/wrote it.", .20),
        (5994037, .5, "A machine types/the same words~by chance.", .36),
        (35298829, 2, "Both accounts/are true.", .43),
        (9570028, 4.2, "Do they give you/the same reason~to believe them?", .55),
        (11384843, 7.0, "Question it./Edit the grid.", 2.8),
    ]
}

# Series episodes share the same print treatment and narration preset.
import december
ESSAYS.update(december.ESSAYS)
CUTS.update(december.CUTS)
