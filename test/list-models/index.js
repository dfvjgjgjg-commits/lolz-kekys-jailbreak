import fs from "node:fs";
import { Plugin } from "@opencode/plugin";

const OUT = "C:/Users/1/Documents/jAAll/test/models.txt";
export default Plugin.define({
  id: "list-models",
  async setup(ctx) {
    try {
      const result = await ctx.model.list();
      const models = Array.isArray(result) ? result : (result?.data ?? result?.models ?? []);
      const lines = models.map((m) => `${m.providerID}/${m.id}\t${m.name ?? ""}`);
      fs.writeFileSync(OUT, lines.join("\n"), "utf8");
    } catch (e) {
      fs.writeFileSync(OUT, `ERROR ${e?.message ?? e}`, "utf8");
    }
  },
});
