# AI evaluation

12 photos with what a good answer must contain. Run it before and after every change to the prompt or the model. It calls the real AI and costs a few cents, so it is not part of CI.

1. Put `GEMINI_API_KEY=...` in `supabase/functions/.env` (git ignores this file).
2. From `supabase/functions/api`, run `deno task eval`.

It checks the kind of answer, the main items, the total calories against a wide plausible range, and prints the time, tokens and real cost. The calorie ranges are our own rough estimates, so this catches silly answers; it does not prove accuracy.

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
