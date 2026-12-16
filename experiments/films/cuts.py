"""Portrait edits. Each cue names a source, in-point, caption and pause after speech.
A slash marks a line break. A tilde starts a new caption within a spoken sentence.
"""
CUTS = {
    "diary": ("bf_emma", [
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
    ]),
    "proof": ("bm_george", [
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
    ])
}
