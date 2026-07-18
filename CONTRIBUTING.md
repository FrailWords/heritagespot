# Contributing to HeritageSpot

HeritageSpot's most valuable contribution isn't code — it's **heritage sites**. If you know a temple, mosque, church, fort, or monument that deserves a page, or you spot something wrong on an existing one, that's the contribution we want most.

Code contributions (bug fixes, features) are welcome too, and are covered at the bottom of this doc.

---

## Contributing a new site (or fixing an existing one)

### The short version

1. Open a **["New Heritage Site" issue](../../issues/new/choose)** on this repo, or a PR with a JSON file (see below) — whichever is easier for you.
2. Write in **English**. We handle translation into the other 9 languages ourselves once a site is accepted — you don't need to provide translations.
3. Include a cover photo you have the rights to share (see [Image requirements](#image-requirements)).
4. We review it manually. If it looks good, we import it into the app's content pipeline and it ships in the next release. This is not automatic — see [How review works](#how-review-works) below.

### What we need

- **Name** and **type** (temple / mosque / church / monument / fort / other)
- **Location**: address, latitude/longitude, elevation if known
- **History**: how it came to be, any key historical events, associated mythology or legends
- **Architecture**: style, main structures, current condition
- **Who it's connected to**: deities, saints, or historical figures associated with the site (whichever apply)
- **Visiting information**: opening hours, dress code, accessibility notes, general guidelines
- **Why it matters**: religious, architectural, cultural, historical, or archaeological significance
- **Festivals or special occasions** celebrated there, if any
- **Common questions** visitors ask, with answers
- **A cover photo** (see below)
- **Sources** — where this information comes from (a website, a book, personal knowledge as a local, etc.). We're not asking for footnotes, just enough for us to sanity-check accuracy.

You don't need every field filled in perfectly — partial submissions are fine, we'll follow up with questions.

### Submitting via GitHub Issue (recommended for most people)

Use the **New Heritage Site** issue template. It walks through the fields above one at a time. Attach your photo directly to the issue.

### Submitting via Pull Request (if you're comfortable with git)

Add a JSON file to `site-submissions/` named after the site (e.g. `site-submissions/dwarkadhish-temple.json`), following this shape:

```json
{
  "name": "Example Temple Name",
  "type": "temple",
  "location": {
    "latitude": 0.0,
    "longitude": 0.0,
    "elevation": 0,
    "address": "Full address, city, state, PIN",
    "directional_significance": {
      "north": "What's notable to the north, if anything",
      "south": "...",
      "east": "...",
      "west": "..."
    },
    "nearby_landmarks": ["Landmark 1", "Landmark 2"]
  },
  "history": {
    "origin": "How and when the site came to be",
    "key_events": [
      { "date": "Year or era", "event": "What happened", "significance": "Why it matters" }
    ],
    "mythology": ["Any associated legend or mythological story"]
  },
  "architecture": {
    "style": "e.g. Dravidian, Mughal, Indo-Saracenic",
    "main_structures": [
      {
        "name": "Structure name",
        "description": "What it is",
        "significance": "Why it's notable",
        "features": ["Notable feature 1", "Notable feature 2"]
      }
    ],
    "conservation_status": "e.g. ASI-protected, actively maintained, in disrepair"
  },
  "deities": [
    {
      "name": "Deity name",
      "description": "...",
      "significance": "...",
      "forms": ["Form 1"],
      "special_days": { "Day name": "What happens" }
    }
  ],
  "saints": [],
  "historical_figures": [
    {
      "name": "Name",
      "title": "Role/title",
      "period": "Era",
      "description": "...",
      "significance": "..."
    }
  ],
  "visiting_info": {
    "timings": { "daily": { "open": "06:00", "close": "20:00" } },
    "dress_code": { "general": ["Modest dress", "No footwear inside"] },
    "guidelines": ["Photography allowed except in inner sanctum"],
    "accessibility": { "general": ["Wheelchair ramp at main entrance"] }
  },
  "significance": {
    "religious": "...",
    "architectural": "...",
    "cultural": "...",
    "historical": "",
    "archaeological": "",
    "educational": "",
    "special_features": ["Anything else worth highlighting"]
  },
  "festivals": [
    {
      "name": "Festival name",
      "timing": "When it occurs",
      "duration": "How long",
      "description": "...",
      "significance": "..."
    }
  ],
  "common_queries": [
    { "question": "Common visitor question", "answer": "...", "category": "e.g. timings, dress code, access" }
  ],
  "sources": ["Where this information came from"],
  "image": {
    "attached_as": "dwarkadhish-temple-cover.jpg",
    "credit": "Photographer/source name, if applicable",
    "license": "e.g. own photo / CC-BY / public domain"
  }
}
```

Deities, saints, historical figures, festivals, and common queries are all optional lists — leave them empty (`[]`) if not applicable. `type` must be one of: `temple`, `mosque`, `church`, `monument` (forts and palaces also use `monument`).

### Image requirements

- You must own the photo, or it must be under a license that permits redistribution in a commercial app (CC0, CC-BY, public domain). Say which in your submission.
- Landscape orientation preferred, reasonably high resolution (we compress/resize on our end).
- No watermarks.
- If we can't verify the rights to an image, we won't use it — the whole app runs offline with everything bundled in, so nothing is hot-linked and every image ships inside the app binary.

### How review works

Submissions are **proposals, not automatic merges**. This app's data doesn't live in this public repo — it's maintained separately, and every accepted site goes through the same manual pipeline as sites we add ourselves:

1. We review your submission for accuracy, sourcing, and image rights.
2. We may follow up with questions or ask for corrections.
3. Once accepted, we translate it (English → 9 Indian languages) and import it into the private content database that actually ships in the app.
4. It appears in the next app release — not immediately. We batch imports rather than shipping one site at a time.

We'll close the issue/PR with a note either way, so you're not left wondering. Rejected submissions are almost always about sourcing/accuracy concerns, not about the site itself not being "important enough" — we're happy to revisit with better sourcing.

---

## Contributing code

Bug fixes, UI improvements, and small features are welcome via the normal fork → branch → PR flow.

A few things worth knowing:

- This public repo ships with a small **sample dataset** (a few example sites) so `flutter run` works out of the box — see [README.md](README.md) for setup. The real ~300-site, 10-language dataset that ships in the actual app is maintained privately (see [Data & Privacy](README.md#data--privacy) in the README for why).
- Keep PRs focused — one fix or feature per PR is easier to review than a bundle of unrelated changes.
- If you're planning something larger than a small fix, open an issue first to discuss the approach before investing a lot of time.
