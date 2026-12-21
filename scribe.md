# scribe

A dark-mode UI for bulk manual work that needs a human in the loop: tagging,
verifying, rating, deciding. One JSON file (the recipe) says which controls to
show and lists the items to go through. scribe shows one item at a time in your
browser and writes each answer back into that same file.

One Python file, no dependencies (Python 3.9+).

```sh
scribe --example > tasks.json   # a starter recipe
scribe tasks.json               # opens http://127.0.0.1:7373/
scribe tasks.json --stats       # "112 items: 12 done, 0 skipped, 100 to do"
scribe -h
```

## Using it

- **Next** saves your answers and marks the item finished, then moves to the next unfinished item (`Ctrl+Enter`).
- **Skip** marks it skipped and moves on (`Ctrl+Right`). Skipped items stay in the list.
- **The list on the left** selects any item. Filter it by status, title or tag.
- **Reopen** puts a finished or skipped item back to do.
- Answers are saved as you go. Stop with `Ctrl+C` and pick up later; the recipe file is the record.

## The recipe

A recipe is one JSON object with two lists. `fields` is the schema: the controls
shown under every item. `items` is the work.

```json
{
  "title": "Check the captions",
  "instructions": "Shown above every item.",
  "fields": [
    {"id": "match", "type": "buttons", "label": "Caption matches?", "options": ["yes", "partly", "no"]},
    {"id": "problems", "type": "buttons", "multiple": true, "options": ["wrong subject", "spelling"]},
    {"id": "quality", "type": "slider", "min": 1, "max": 5, "step": 1, "default": 3},
    {"id": "note", "type": "text", "lines": 2, "placeholder": "optional"}
  ],
  "items": [
    {
      "id": "1",
      "title": "Sofa photo",
      "tags": ["easy"],
      "content": [
        {"type": "image", "src": "pics/sofa.jpg"},
        {"type": "text", "label": "Caption", "text": "Three cats on a sofa."}
      ]
    }
  ]
}
```

### Fields

| type | what you get | keys |
|---|---|---|
| `buttons` | one choice; several with `"multiple": true` | `options`: strings, or `{"value": ..., "label": ...}` |
| `slider` | a number | `min`, `max`, `step`, `default` |
| `text` | a text field; a box with `"lines"` above 1 | `lines`, `placeholder` |

Every field needs an `id`; `label` is optional.

### Items

| key | meaning |
|---|---|
| `id` | a stable name for the item (recommended) |
| `title`, `tags` | shown in the list; both can be filtered on |
| `content` | a list of parts, shown top to bottom; mix as many as you like |
| `options` | per-item replacement for a field's options, for example `{"match": ["yes", "no", "unclear"]}` |
| `status` | `todo` (default), `done` or `skipped`; scribe updates it |
| `answers` | filled in by scribe, keyed by field `id`; pre-fill it to show earlier work |
| `finished` | when it was marked, written by scribe |

Content parts:

| type | keys |
|---|---|
| `text` | `text`; `"mono": true` for fixed width, `"big": true` for large |
| `image`, `audio`, `video` | `src`: a path beside the recipe, or an `http(s)` URL |
| `table` | `rows`: a list of rows, first row is the header |
| `link` | `href`, optional `text` |

Any part can carry a `label` above it and a `caption` below it.

## Reading the results

The answers are in the recipe itself:

```sh
jq -r '.items[] | select(.status=="done") | [.id, .answers.match, .answers.quality] | @tsv' tasks.json
```

Another program may append items to the recipe while scribe is running; reload the page to see them.

## Safety

- It listens on `127.0.0.1` only and each run uses a fresh secret, so other machines and other web pages cannot read or change your recipe.
- It serves only picture, sound and video files from the recipe's own folder.
- Text from the recipe is shown as plain text, never run as HTML.
- The recipe is rewritten whole on every save (indent of one space). Keep it in git if you care about its history or layout.
