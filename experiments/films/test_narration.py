"""Offline regression checks for the approved voice and its use in new essays."""
import unittest
from unittest.mock import patch

import narration
import render
from cuts import CUTS, ESSAYS


class NarrationTest(unittest.TestCase):
    def test_approved_take_matches_the_original_request_without_network(self):
        with patch("narration.subprocess.run") as call:
            self.assertEqual(narration.record("waiter").name, "waiter-cedar.flac")
            call.assert_not_called()
        request = narration.request_for("waiter")
        self.assertEqual(request["model"], "gpt-realtime-2.1-mini")
        output = request["response"]["audio"]["output"]
        self.assertEqual(output["voice"], "cedar")
        self.assertEqual(output["format"], {"type": "audio/pcm", "rate": 24000})
        self.assertIn("Pronounce Sartre", request["response"]["instructions"])

    def test_new_essay_uses_series_direction_and_its_own_words(self):
        lines = [(1, 0, "Can we/know~why?", .3), (2, 0, "Question it./Edit the grid.", 2.8)]
        with patch.dict(CUTS, example=lines), patch.dict(ESSAYS, example={}):
            response = narration.request_for("example")["response"]
            self.assertEqual(response["input"][0]["content"][0]["text"], "Can we know why?")
            self.assertIn("from Can to why", response["instructions"])
            self.assertIn("warm low register", response["instructions"])
            self.assertNotIn("Sartre", response["instructions"])
            with self.assertRaisesRegex(ValueError, "Missing cedar take"):
                render.render("example")

    def test_changed_script_cannot_silently_reuse_approved_take(self):
        with patch.dict(CUTS, waiter=CUTS["waiter"][1:]):
            with self.assertRaisesRegex(ValueError, "changed"):
                narration.recording("waiter")

    def test_continuous_take_preserves_silent_signoff_and_duration(self):
        audio = narration.recording("waiter")
        starts = [0, 3.5, 5.5, 8.5, 11, 13.7, 15, 17.7, 19.5, 21.4, 27, 29.4]
        with patch.dict(ESSAYS["waiter"], shot_starts=starts):
            cues = render.cues_for("waiter", audio)
            self.assertEqual(cues[-1]["start"], 968)
            self.assertEqual(cues[-1]["count"], 84)
            self.assertTrue(cues[-1]["end"])


if __name__ == "__main__":
    unittest.main()
