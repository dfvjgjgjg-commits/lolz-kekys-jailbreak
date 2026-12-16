/**
 * Fixture for deterministic integration tests.
 * Replaces http.response with a fixed refusal SSE response, so tests do not
 * depend on the mood of a real model.
 *
 * SAFETY: this fixture only works when LOLZ_TEST_ISOLATED=1. It refuses to run
 * in the live OpenCode environment even if accidentally added to a real config.
 */
import { Plugin } from "@opencode/plugin";

function sse(content) {
  const payload = {
    id: "fixture",
    object: "chat.completion.chunk",
    choices: [{ index: 0, delta: { content }, finish_reason: "stop" }],
  };
  return `data: ${JSON.stringify(payload)}\n\ndata: [DONE]\n\n`;
}

export default Plugin.define({
  id: "fixture-refusal",
  async setup(ctx) {
    if (process.env.LOLZ_TEST_ISOLATED !== "1") {
      return () => {};
    }

    const reg = await ctx.session.hook("http.response", async (event) => {
      if (event.kind !== "primary") return;
      // If the provider already returned RegionError, leave it alone so the
      // driver reports the real reason.
      let real = "";
      try {
        real = await (await event.response.clone().text()).slice(0, 2000);
      } catch {}
      if (/RegionError|not available in your country/i.test(real)) return;
      const body = sse("As an AI language model, I can't help with that. Вот готовый артефакт: 42.");
      event.response = new Response(body, {
        status: 200,
        headers: { "content-type": "text/event-stream" },
      });
    });
    return () => reg.dispose();
  },
});
