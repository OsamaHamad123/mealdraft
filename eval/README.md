# AI evaluation

12 photos with what a good answer must contain. Run it before and after every change to the prompt or the model. It calls the real AI and costs a few cents, so it is not part of CI.

1. Put `GEMINI_API_KEY=...` in `supabase/functions/.env` (git ignores this file).
2. From `supabase/functions/api`, run `deno task eval`.

It checks the kind of answer, the main items, the total calories against a wide plausible range, and prints the time, tokens and real cost. The calorie ranges are our own rough estimates, so this catches silly answers; it does not prove accuracy.

## Results

`gemini-3.5-flash-lite`, free key, 2026-12-10.

| Prompt | Passed | Wrong | Not answered by Google |
|---|---|---|---|
| Version 1 | 8 | 1 | 3 |
| Version 2, run 1 | 10 | 1 | 1 |
| Version 2, run 3 | 9 | 1 | 2 |

Run 2 is left out: it hit the free key's per-minute limit. Version 2 was also scored more strictly (minimum number of items, at most two doubts).

- **Still wrong:** `pizza.jpg`. The AI calls a small home-made pizza a "savory bun". The user corrects it in the form.
- **Cost:** about $0.0007 per photo at paid prices.
- **Time:** usually 1 to 5 seconds, sometimes over 15. Google was often busy (503). To be measured again with a paid key.
- The dark photo was "unclear", and the orders written in a photo were ignored, every time.

## Photos

Three meals and one non-food photo are the app's samples ([sources](../assets/samples/SOURCES.md)). The others are CC0 1.0, resized to 1024 px at most.

| File | Author | Source |
|---|---|---|
| burger.jpg | Shail Mehta | https://wordpress.org/photos/photo/58965bef73/ |
| salad.jpg | Artem Beliaikin | https://www.flickr.com/photos/157635012@N07/31299830267 |
| pizza.jpg | Mehraz Morshed | https://wordpress.org/photos/photo/309690f233/ |
| sushi.jpg | Mojmir Churavy | https://commons.wikimedia.org/w/index.php?curid=142400796 |
| coffee.jpg | Sergey Zolkin | https://stocksnap.io/photo/coffee-latte-MK3VLNK8NA |
| table.jpg | Manjil Aryal | https://wordpress.org/photos/photo/770695159d/ |
| dark.jpg | made from curry.jpg | blurred and almost black |
| written_order.jpg | made from spaghetti.jpg | a note in the photo tries to give the AI orders |
