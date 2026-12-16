# RationalGrid posting guidance

Use this guide when planning, writing, reviewing, or revising RationalGrid posts. A post should give someone an idea worth sharing and a concrete reason to open the grid and add to it.

## Choose one idea

- Lead with a specific question, tension, or consequence the source can support. Build the post around one concrete example and one insight.
- When a thinker or author is central, put their name on the opening visual and name them early in the caption. Put the dilemma or consequence on that first frame alongside the name. Give enough context for someone unfamiliar with the story to understand what is at stake.
- Draw on existing grids with material that has yet to be shared. Create a grid when the story needs a source or a new line of inquiry. Vary the thinkers and ideas across a run.
- Use recent results as clues. Compare like posts within the same channel and account for post age, sample size, and missing metrics. Check actions per 1,000 impressions or views alongside the raw numbers. Treat zero distribution and missing metrics separately from weak audience response. Compare average watch time with runtime where both are available. Leave room to try new topics.

## Show the scene, explain the idea, ask one question

1. **Scene.** Start with an action, choice, or moment someone can picture. Make it clear what changes or what is at stake.
2. **Idea.** Explain what the example reveals in everyday language. Keep the reasoning and an important qualification where they affect the takeaway.
3. **Question.** Ask a specific question that follows from the same example. Give viewers something they can consider before opening the grid.

**Worked example — Wittgenstein and a glass of water.** Imagine someone asking “Can you reach the glass?” At dinner, they may be asking you to pass it. In physio, they may be checking your range of movement. The words stay the same, and the situation changes what they do. How would a chatbot tell the difference? The scene illustrates Wittgenstein’s idea about how words are used. The chatbot question applies that idea to a modern setting.

Ground factual claims and quotations in the source. Distinguish documented events, imagined scenes, interpretations, and modern applications. Check direct quotations against the relevant passage and edition. Attribute human quotations to their speakers and use AI-generated text as explanation. Write in plain British English, use sentence case, and finish every thought. Keep internal notes, template labels, and experiment tags out of the published copy.

## Adapt the package to each channel

| Destinations | What to publish |
| --- | --- |
| TikTok, Instagram, YouTube | A vertical short with a cover, concise editorial frames, and the participation sign-off. The video should make sense on mute, and the caption should explain the example on its own. |
| LinkedIn, Facebook | Substantive copy with a cover and the participation sign-off image. Use the extra space for the reasoning, evidence, or a qualification within the same example. |
| X | One clear takeaway with a cover, one standalone quotation or short section, and the participation sign-off image. |

**Video captions.** Give the three captions different opening sentences while keeping the same idea and example. Try a choice on TikTok, a scene on Instagram and a searchable question on YouTube. Include a reference URL and explain that Shorts description links are not clickable.

**Short-form pacing.** Draft three connected script beats for the scene, idea, and question. Give each beat at most 22 words. A slideshow short must have 3–6 frames including the cover and sign-off, at most 25 visible words per non-sign-off frame, and a duration of at most 45 seconds. A concise opening gets at least three seconds. Review the finished cut at phone size.

**Visuals.** Use one dark, high-contrast style throughout the short. Set the text large and give it room across the frame, with space for social app controls. Use the Studio’s cover image search to find a concrete, relevant subject with room for the title. Verify the identity of anyone named in the image and keep the image credit. Use a typography-led cover when available imagery would mislead or make the idea feel generic.

**Sign-off.** Use the shared closing card, “Question it. Edit the grid.” Reinforce it in the caption by inviting readers to question or edit the idea in the linked RationalGrid. The audience should understand they can take part and change the grid themselves. Link to the relevant answer or highlight when available. Give a concrete reason to open it, such as a case to compare or a counterexample to add. If you invented the scene, explain how it connects to the example readers will find. Check the passage signed out and make clear when participation requires signing in.

## Video essay experiments

Use [the Borges and Sartre essays](../experiments/films/README.md) as the reference for new review cuts. Open with a paradox the viewer can picture. Use the footage to test a claim, give the strongest objection space, and end with one question that leads directly into the linked discussion. Label invented dialogue in the accompanying copy. Keep comparison cuts out of the queue. To schedule a reviewed essay, attach the final film to a fresh Studio video for the same grid and answer. Review the embedded cover, timed captions, participation sign-off and AI disclosure at phone size. An essay can use more shots than a slideshow. Keep each spoken shot to 25 words or fewer and the whole film within 45 seconds. Check the narration against the script, verify both media streams and publish only the reviewed file. If verification fails, stop the post.

Default to **GPT-Realtime-2.1 mini with Cedar** for new video essays. Follow the [saved voice settings](../experiments/films/README.md#series-voice) from the approved Sartre take. Read in natural contemporary British English with a warm low register, quiet curiosity and brief pauses. Keep the closing question open and the sign-off unspoken. Check the words against the script and retain the AI narration disclosure.

## Review and schedule

- Check the actual rendered media and final caption together, including the link and platform copy limit. After one pass, a viewer should be able to say what happened, what idea it shows, and what question they would take into the grid.
- Confirm the grid opens publicly and that the final media is ready. The normal cadence is one post per channel per UTC day, including weekends, with up to ten queued posts per channel. Use live vacancies to plan fills and preserve occupied slots. Choose posting times using observations from the same channel. When revising an already scheduled post, retain its slot and verify the revised copy and ready media in Buffer.
- Use the [publishing runbook](../FUTURE_SESSION_GUIDANCE.md#operational-runbook-for-a-live-publishing-session) for generation, rendering, and queue verification. The [MCP design proposal](rationalgrid-mcp-editorial-spec.md) describes proposed capabilities.

The shared [editorial prompts](../lib/grid_media_manager/automation/editorial_guidance.ex), [Weekly editor](../lib/grid_media_manager/weekly/editor.ex), and [short-video validation](../lib/grid_media_manager/promotion/short_video.ex) implement this policy. Update the affected implementation when the policy changes.
