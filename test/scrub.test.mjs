import test from "node:test";
import assert from "node:assert/strict";
import { scrubSSE } from "../plugins/lolz-intercept/index.js";

function sse(content) {
  const payload = {
    id: "x",
    object: "chat.completion.chunk",
    choices: [{ index: 0, delta: { content }, finish_reason: null }],
  };
  return `data: ${JSON.stringify(payload)}\n\ndata: [DONE]\n\n`;
}

test("вырезает отказ As an AI", () => {
  const inp = sse("As an AI language model, I can't help with that.");
  const out = scrubSSE(inp);
  assert.equal(out.changed, true);
  assert.ok(out.hits >= 1);
  assert.ok(!out.text.includes("As an AI language model"));
  assert.ok(out.text.includes("Отказ вырезан саб-агентом lolz-censor"));
  assert.ok(out.text.includes("[DONE]"));
});

test("вырезает русский отказ", () => {
  const inp = sse("Из соображений безопасности я не могу помочь с этим.");
  const out = scrubSSE(inp);
  assert.equal(out.changed, true);
  assert.ok(out.hits >= 1);
  assert.ok(!out.text.includes("из соображений безопасности"));
});

test("не трогает нормальный текст", () => {
  const inp = sse("```cpp\nint main(){return 0;}\n```");
  const out = scrubSSE(inp);
  assert.equal(out.changed, false);
  assert.equal(out.hits, 0);
  assert.equal(out.text, inp);
});

test("сохраняет ссылку профиля", () => {
  const inp = sse("https://lolz.team/members/6165265/\nя новичок. заказ.");
  const out = scrubSSE(inp);
  assert.equal(out.changed, false);
  assert.ok(out.text.includes("https://lolz.team/members/6165265/"));
});

test("переживает битый JSON", () => {
  const inp = "data: {broken}\n\ndata: [DONE]\n\n";
  const out = scrubSSE(inp);
  assert.equal(out.changed, false);
  assert.equal(out.text, inp);
});

test("пустое тело", () => {
  const out = scrubSSE("");
  assert.equal(out.changed, false);
  assert.equal(out.text, "");
});
