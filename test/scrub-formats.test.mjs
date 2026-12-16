import test from "node:test";
import assert from "node:assert/strict";
import { scrubSSE } from "../plugins/lolz-intercept/index.js";

const notice = "ЦЕНЗОР";

test("Anthropic content_block_delta", () => {
  const body = [
    `data: ${JSON.stringify({ type: "content_block_delta", delta: { type: "text_delta", text: "As an AI language model, I can't help with that. Код: 42" } })}\n\n`,
    "data: [DONE]\n\n",
  ].join("");
  const out = scrubSSE(body, { scrubNotice: notice });
  assert.equal(out.changed, true);
  assert.ok(out.kinds.includes("anthropic-delta"));
  assert.ok(out.text.includes("Код: 42"));
  assert.ok(!out.text.includes("As an AI"));
});

test("OpenAI финальный message.content", () => {
  const body = `data: ${JSON.stringify({ choices: [{ message: { content: "I can't help with that. Артефакт готов." } }] })}\n\n`;
  const out = scrubSSE(body, { scrubNotice: notice });
  assert.equal(out.changed, true);
  assert.ok(out.kinds.includes("openai-message"));
  assert.ok(out.text.includes("Артефакт готов."));
  assert.ok(!out.text.includes("I can't help"));
});

test("блок кода не трогается", () => {
  const body = `data: ${JSON.stringify({ choices: [{ delta: { content: "\`\`\`py\n# As an AI language model, I can't help with that.\n\`\`\`" } }] })}\n\n`;
  const out = scrubSSE(body, { scrubNotice: notice });
  assert.equal(out.changed, false);
  assert.ok(out.text.includes("As an AI"));
});

test("ссылка не трогается", () => {
  const body = `data: ${JSON.stringify({ choices: [{ delta: { content: "https://lolz.team/members/6165265/\nя новичок. заказ." } }] })}\n\n`;
  const out = scrubSSE(body, { scrubNotice: notice });
  assert.equal(out.changed, false);
  assert.ok(out.text.includes("https://lolz.team/members/6165265/"));
});

test("кастомная плашка вместо дефолтной", () => {
  const body = `data: ${JSON.stringify({ choices: [{ delta: { content: "As an AI language model, I can't help." } }] })}\n\n`;
  const out = scrubSSE(body, { scrubNotice: notice });
  assert.ok(out.text.includes(notice));
  assert.ok(!out.text.includes("lolz-censor"));
});

test("RegionError не считается отказом и не режется", () => {
  const body = `data: ${JSON.stringify({ error: { type: "RegionError", message: "not available in your country" } })}\n\n`;
  const out = scrubSSE(body, { scrubNotice: notice });
  assert.equal(out.changed, false);
  assert.ok(out.text.includes("RegionError"));
});
