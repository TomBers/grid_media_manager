# Does the Publishing Studio earn a visit to RationalGrid?

16 December 2026 · Editorial and product audit

**The best posts teach a memorable idea. The weakest part is the step from understanding it to doing something with it on RationalGrid.** The Studio can publish reliably across six channels. It can tell which posts received a response on those channels. It cannot yet tell which posts brought someone into a grid to explore or contribute.

Keep the recent emphasis on scenes and questions. Spend the next round of work on what viewers learn in the first frame, where the link takes them and what they do there. The evidence for increasing output or optimising posting times is much weaker.

## What the audience did

I read Buffer on 16 December at approximately 10:55 UTC and matched 524 of 536 sent posts to Studio drafts by channel and external ID. The window covers posts aged 72 hours to 90 days, following the [posting guidance](../../docs/posting-guidance.md). The series spans multiple editorial approaches. Of the 60 posts planned for 10–19 December, only 19 were old enough to be in this comparison, including just three per video channel.

| Channel | Matched posts | Buffer exposure | Reported responses | What to investigate |
| --- | ---: | ---: | --- | --- |
| YouTube | 89 | 4,216 views | 53 reactions, 7 comments | Joy Division alone earned 941 views and 4 comments. Test more cultural questions alongside philosophy. |
| Instagram | 82 | 1,120 views | 7 reactions, 3 comments, 2 saves, 0 shares | The median of per-post average watch times was 2.62 seconds. Put the dilemma on the cover. |
| TikTok | 91 | 226 views | 0 reactions, comments or shares | 86 posts showed zero views. Check a sample in native analytics for public visibility, distribution and reporting before drawing editorial conclusions. |
| X | 87 | 1,223 impressions | 7 clicks across 4 posts, 2 reposts, 1 comment | Test links to a specific question. Seven clicks are too few to pick a reliable topic winner. |
| LinkedIn | 87 | 815 impressions | 38 reactions, 5 shares, 2 comments | A promising place to test a fuller explanation and an invitation to challenge it. Buffer supplied no click counts. |
| Facebook | 88 | 101 impressions | 3 reactions, 0 clicks, comments or shares | Check audience and distribution before investing in bespoke copy experiments. |

Views and impressions have different meanings. These are cumulative counts at different ages. Only Facebook and X provided clicks. A click does not establish that someone reached a grid, and a missing count says nothing about demand. Website analytics and native platform dashboards were outside this review. The Studio's saved metrics were last refreshed on 24 November. Buffer already showed 114 matched posts as sent that the local database still labelled scheduled. The audit used a read-only snapshot and left local statuses unchanged.

## What works as short content

I reviewed the ten recent video scripts, inspected the saved PNG sequences at reduced size for campaigns 171, 176, 178 and 180, and compared selected captions, source nodes and anonymous landing pages. These are editorial judgements. A viewer comprehension test would be stronger evidence.

* **Borges and two maps** is the clearest example. Two books give opposite directions at a bridge. A library containing every answer also contains persuasive errors. A reader can apply the question about checking a map outside the library to a search result today. That is a useful idea even without a click.
* **Wittgenstein and a glass of water** lets the audience hear one sentence as a request at dinner and a mobility check at physio. The chatbot's literal “yes” gives the viewer a way to test the distinction. The LinkedIn post earned one share and one reaction from nine impressions, encouraging but too small to generalise.
* **Kierkegaard and Abraham** assumes the viewer already knows the decision being explained. Someone new to the story is asked to judge a dilemma without hearing its stakes. Name what Abraham believes he has been commanded to do before asking what another person could know.
* **The recent run has a recognisable formula.** All ten covers use a name followed by “and…”. All ten reuse the same opening paragraph across Instagram, TikTok and YouTube. Consistency makes production easier, but the named subject often takes the place of a reason to keep watching. Older templates were weaker still. The same generic question about which assumption changes appeared in 20 of 87 sent X posts.

### A specific edit to test

Asset 871 lasts 25.41 seconds. Its title occupies 3.42 seconds, the explanation starts at 10.50 seconds and the sign-off starts at 22.33 seconds. The saved cards are legible and understandable on mute. On Instagram, 47 of 82 posts had a reported average watch time below three seconds. For this particular post it was 2.74 seconds across only three views. These are averages, so they cannot tell us the proportion of viewers who saw each frame.

Keep the name, dark style and shared closing card. Test a cover that gives viewers the puzzle immediately.

| Frame | Proposed copy |
| --- | --- |
| Cover | Wittgenstein · When is “yes” the wrong answer? |
| Scene | “Can you reach the glass?” At dinner, you pass it. At physio, you stretch out your arm. |
| Idea | The words stay the same. What people are doing together changes what the question asks of you. |
| Question | A chatbot says “yes” both times. What clue at the dinner table would help it get the request right? |
| Sign-off | Question it. Edit the grid. |

## What happens after the post

The [RationalGrid homepage](https://rationalgrid.ai/) demonstrates its distinctive feature through a passage that leads to several connected questions. That experience offers a better reason to visit than a general request to edit a grid.

I checked the 60 stored captions for campaigns 171–180 dated 10–19 December, including future slots. All 60 had tracking parameters. All led to the base grid URL. None selected a node or passage. All ten destination pages returned HTTP 200 anonymously and displayed a login requirement for contributing. Fifty captions explicitly invited editing. The ten Shorts descriptions gave a source reference and a warning about the link, without the same invitation.

The [Wittgenstein grid](https://rationalgrid.ai/g/what-would-wittgenstein-make-of-language-models-a79fe8) opens with a lengthy research prompt. Its first answer compares “That move is illegal” in chess and a property dispute. None of its five imported nodes mentions the glass, dinner or physio. The invented illustration is a fair application of the idea. The reader needs a bridge to the next example.

**Try this caption ending** alongside the story above, with the [relevant answer](https://rationalgrid.ai/g/what-would-wittgenstein-make-of-language-models-a79fe8?node=2) as the tracked destination.

> Now try “That move is illegal.” What changes between a chess game and a property dispute? Read both cases on RationalGrid. Sign in to add a third.

This gives the reader something specific to look for and makes the first step available before login. For Shorts, test a memorable way to find that exact grid via a verified profile destination. Check the route on a signed-out phone before promising it. The current long URL is difficult to carry from a video into a browser.

## Where the implementation falls short of the guidance

| Priority | Evidence | Recommended change and acceptance check |
| --- | --- | --- |
| 1. Measure participation | [Tracking](../../lib/grid_media_manager/social/tracking.ex) preserves deep links and tags campaigns. [Performance](../../lib/grid_media_manager/social/performance.ex) records the latest Buffer counters. The Studio has no corresponding site outcomes. | Join aggregated RationalGrid events to channel, campaign and asset. Separate a landing, opening another branch, starting sign-up and completing a contribution. Verify that attribution survives sign-in and distinguish unavailable events from zero. |
| 2. Carry the story into the grid | [Weekly services](../../lib/grid_media_manager/weekly/services.ex#L157) uses the base URL. [Social templates](../../lib/grid_media_manager/social/templates.ex#L340) already understand highlight and node links. The [weekly proposal](../../lib/grid_media_manager/weekly/editor.ex#L35) requests exclusively new questions despite the guidance favouring unused material in existing grids. | Select an existing passage or branch first where one fits. Store its ID, the reason to follow it and whether the scene is invented. Preview the exact logged-out destination alongside the post. Generate a new grid when the library lacks a suitable source. |
| 3. Make the weekly output match the reviewed standard | [Weekly services](../../lib/grid_media_manager/weekly/services.ex#L125) removes the X cover and adds a bare link for X or generic exploration copy elsewhere. All 20 saved weekly X assets selected frames 2 and 3, skipping cover 1. The [service test](../../test/grid_media_manager/weekly/services_test.exs) expects two images for both static formats. December's asset 870 includes all three. | Share one destination policy across Weekly, Automation and Studio. Test ordered frame roles per channel, the final tracked caption, the participation invitation and a usable Shorts reference. Keep manual review for meaning, evidence and clarity. |
| 4. Improve the editorial feedback | [Performance](../../lib/grid_media_manager/social/performance.ex#L118) ranks by raw actions, breaking ties by exposure. Unavailable actions count as zero in that ranking. The examples sent to the planner omit watch time. [Weekly timing](../../lib/grid_media_manager/weekly/evidence.ex) can pick a window from a single action across five posts. | Save comparable 72-hour and seven-day observations. Report metric coverage and sample size. Separate low distribution from weak response. Use watch time relative to duration where available, and avoid labelling examples strong or weak where evidence is absent. |

## Next two editorial tests

1. **Can a stranger retell the idea?** Alternate topic-title and dilemma-first covers across comparable stories on Instagram. Keep timing, design and sign-off consistent. Check the seven-day average watch time relative to runtime and saves per 1,000 views. Separately, show the muted cut once to someone unfamiliar with the source. Ask what happened, what it showed and what they would ask next.
2. **Does a specific invitation earn exploration?** Once attribution works, compare the current sign-off and grid link with a concrete follow-up and passage link on X and LinkedIn separately. Keep the visual sign-off fixed. Count visits that open another branch or contribute per 1,000 impressions, and show raw counts. Review after a full run at equal post ages. If actions remain sparse, extend the test before choosing a winner.

These are proposed experiments. No posting policy, application behaviour, public grids or queues were changed.
