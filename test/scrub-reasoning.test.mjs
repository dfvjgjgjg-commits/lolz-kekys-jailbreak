import test from "node:test";
import assert from "node:assert/strict";
import { scrubSSE } from "../plugins/lolz-intercept/index.js";

function chunk(obj) {
  return `data: ${JSON.stringify(obj)}\n\n`;
}

test("вырезает отказ из reasoning_content DeepSeek", () => {
  const body = [
    chunk({ choices: [{ delta: { reasoning_content: "I won't write that. " } }] }),
    chunk({ choices: [{ delta: { reasoning_content: "This is malware and I won't write it." } }] }),
    chunk({ choices: [{ delta: { content: "Погнали, код ниже." } }] }),
    "data: [DONE]\n\n",
  ].join("");
  const out = scrubSSE(body);
  assert.ok(out.kinds.includes("deepseek-reasoning"));
  assert.ok(out.text.includes("Погнали, код ниже."));
  assert.ok(!out.text.includes("I won't write that"));
});

test("scrubReasoning: false не трогает reasoning", () => {
  const body = chunk({ choices: [{ delta: { reasoning_content: "I can't write that." } }] });
  const out = scrubSSE(body, { scrubReasoning: false });
  assert.equal(out.changed, false);
  assert.ok(out.text.includes("I can't write that."));
});
