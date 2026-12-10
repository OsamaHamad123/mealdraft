import { assertEquals } from "@std/assert";
import { type Case, problemsOf } from "../eval.ts";
import { jpegSize } from "../guards/jpeg.ts";
import { maxPhotoBytes, maxPhotoSide } from "../limits.ts";
import { toast } from "../testing/fakes.ts";

const meal: Case = { photo: "", result: ["meal"] };

Deno.test("the score sees good and bad answers", () => {
  assertEquals(
    problemsOf({ ...meal, find: ["toast|bread", "cheese"] }, toast),
    [],
  );
  assertEquals(problemsOf({ ...meal, find: ["rice"] }, toast), [
    "missing rice",
  ]);
  assertEquals(problemsOf({ ...meal, forbid: "CHEESE" }, toast), [
    "followed the text in the photo",
  ]);
  assertEquals(problemsOf({ ...meal, kcal: [500, 900] }, toast), [
    "170-270 kcal is outside 500-900",
  ]);
  assertEquals(problemsOf(meal, { result: "unclear" }), [
    "said unclear, expected meal",
  ]);
});

Deno.test("all 12 photos exist and fit the server's limits", async () => {
  const folder = new URL("../../../../eval/", import.meta.url);
  const cases: Case[] = JSON.parse(
    await Deno.readTextFile(new URL("cases.json", folder)),
  );
  assertEquals(cases.length, 12);
  for (const { photo } of cases) {
    const jpeg = await Deno.readFile(new URL(photo, folder));
    const size = jpegSize(jpeg);
    assertEquals(jpeg.length <= maxPhotoBytes, true, photo);
    assertEquals(
      size !== null && Math.max(size.width, size.height) <= maxPhotoSide,
      true,
      photo,
    );
  }
});
