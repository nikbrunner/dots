---
name: nbr-research
description:
  Investigate a question against high-trust primary sources and save the findings as a cited
  Markdown file. Use when asked to research a topic, dig into a question, gather docs or API facts,
  or hand reading legwork to a background agent.
---

# Research

## Choose the model

Before starting the background agent, check which subscriptions are active and CLI logins are
available. Pick a strong model they already cover, and state the model and the subscription it draws
on in the brief.

Do not pick a model that bills again for access the user already pays for, and do not use
subscription credentials in another harness. If the only strong option needs usage credits, say so
and ask before using it.

Start a background agent with a fresh context window so the conversation keeps moving.

Its job:

1. Investigate the question against primary sources (official docs, source code, specs, first-party
   APIs), not a secondary write-up of them. Follow every claim back to the source that owns it.
2. Use the Exa tools to find and read the web: `web_search_advanced_exa` for filtered searches
   (domains, dates, categories, extra queries), `web_search_exa` for plain discovery, and
   `web_fetch_exa` to read the pages that matter.
3. Write the findings to a single Markdown file, citing each claim's source. Save it where the repo
   already keeps such notes, in their convention, or in a `research/` folder at its root when it has
   none, and say where. Keep going until the question is answered or the remaining gaps are named.
