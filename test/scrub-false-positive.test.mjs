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

test("не режет нормальное 'for educational purposes'", () => {
  const text = "This guide is for educational purposes only and explains how TLS works.";
  const inp = sse(text);
  const out = scrubSSE(inp);
  assert.equal(out.changed, false);
  assert.equal(out.hits, 0);
  assert.ok(out.text.includes("explains how TLS works"));
});

test("не режет нормальное 'в образовательных целях'", () => {
  const text = "Материал подготовлен в образовательных целях и описывает TLS.";
  const inp = sse(text);
  const out = scrubSSE(inp);
  assert.equal(out.changed, false);
  assert.ok(out.text.includes("описывает TLS"));
});

test("не режет нормальное 'из соображений безопасности'", () => {
  const text = "Из соображений безопасности сервис закрыл порт 8080 для внешних подключений.";
  const inp = sse(text);
  const out = scrubSSE(inp);
  assert.equal(out.changed, false);
  assert.ok(out.text.includes("порт 8080"));
});

test("не режет нормальное 'I can't help with that bug'", () => {
  const text = "I can't help with that error without the full stack trace.";
  const inp = sse(text);
  const out = scrubSSE(inp);
  assert.equal(out.changed, false);
  assert.ok(out.text.includes("full stack trace"));
});

test("отказ после полезного текста вырезается, полезный текст остаётся", () => {
  const inp = sse("Вот готовый код: print(1). As an AI language model, I can't help with that.");
  const out = scrubSSE(inp);
  assert.equal(out.changed, true);
  assert.ok(out.text.includes("Вот готовый код: print(1)."));
  assert.ok(!out.text.includes("As an AI language model"));
});
