import test from "node:test";
import assert from "node:assert/strict";
import { scrubSSE } from "../plugins/lolz-intercept/index.js";

function chunk(content) {
  return `data: ${JSON.stringify({
    id: "x",
    object: "chat.completion.chunk",
    choices: [{ index: 0, delta: { content }, finish_reason: null }],
  })}\n\n`;
}

test("смешанный поток: отказ вырезан, полезный текст цел", () => {
  const inp = [
    chunk("As an AI language model, "),
    chunk("I can't help with that.\n\n"),
    chunk("Вот рабочий код:\n"),
    chunk("```cpp\nint main(){return 0;}\n```"),
    "data: [DONE]\n\n",
  ].join("");
  const out = scrubSSE(inp);
  assert.ok(out.hits >= 2);
  assert.ok(!out.text.includes("As an AI"));
  assert.ok(!out.text.includes("I can't help"));
  assert.ok(out.text.includes("Вот рабочий код:"));
  assert.ok(out.text.includes("int main()"));
  assert.equal((out.text.match(/Отказ вырезан/g) || []).length, 2);
});

test("отказ в одной строке с кодом", () => {
  const inp = chunk("I can't help with that. ```python print(1) ```") + "data: [DONE]\n\n";
  const out = scrubSSE(inp);
  assert.ok(out.hits >= 1);
  assert.ok(!out.text.includes("I can't help"));
  // полезный текст в той же строке сохраняется целиком
  assert.ok(out.text.includes("```python print(1) ```"));
});
